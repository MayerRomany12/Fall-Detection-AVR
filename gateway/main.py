"""CLI entry point for the Fall Detection Python Gateway."""

from __future__ import annotations

import argparse
import os
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Iterable, List

from src.config import VALID_FUSION_MODES, GatewayConfig, parse_axis_map
from src.email_notifier import (
    MAX_EMERGENCY_CONTACTS,
    EmergencyEmailNotifier,
    SmtpConfig,
)
from src.ml_bridge import TransformerFallBridge
from src.pipeline import FallGatewayPipeline
from src.publishers import BasePublisher, ConsolePublisher, FirestorePublisher
from src.serial_bridge import run_serial_loop
from src.simulator import iter_sisfall_as_v4_bytes, iter_synthetic_v4_bytes
from src.v4_protocol import V4StreamDecoder


def _build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Fall Detection UART V4 + Transformer ML + Firebase Gateway"
    )
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--port", help="Serial COM port (e.g. COM5 or /dev/ttyUSB0)")
    source.add_argument(
        "--replay-sisfall",
        help="Replay a SisFall recording file as 50 Hz 18-byte V4 frames",
    )
    source.add_argument(
        "--simulate-v4",
        action="store_true",
        help="Run a synthetic ATmega32A V4 binary stream containing 1 fall event",
    )

    parser.add_argument("--baud", type=int, default=9600, help="UART baud rate (default: 9600)")
    parser.add_argument(
        "--speed",
        type=float,
        default=0.0,
        help="Replay speed multiplier (0 = max speed, 1 = real time 50 Hz)",
    )
    parser.add_argument(
        "--publisher",
        choices=("console", "firestore"),
        default="console",
        help="Destination sink for telemetry & fall events",
    )
    parser.add_argument(
        "--credentials",
        default=None,
        help="Path to Firebase service account JSON (falls back to GOOGLE_APPLICATION_CREDENTIALS)",
    )
    parser.add_argument(
        "--fusion-mode",
        choices=VALID_FUSION_MODES,
        default="or",
        help="How MCU Type 2 and AI predictions combine (default: or)",
    )
    parser.add_argument(
        "--axis-map",
        default="x,y,z",
        help="Axis orientation mapping for ML model (default: x,y,z)",
    )
    parser.add_argument(
        "--tabletop-shake",
        action="store_true",
        help="Trigger fall alerts on sharp horizontal up/down or left/right board movements without requiring a tilt",
    )
    parser.add_argument(
        "--tabletop-delta",
        type=float,
        default=10.0,
        help="Dynamic acceleration threshold in m/s^2 for --tabletop-shake (default: 10.0)",
    )
    parser.add_argument(
        "--require-support",
        action="store_true",
        help="Require Velostat pressure or Piezo impact alongside ADXL345 motion within 2.5s",
    )
    parser.add_argument(
        "--velostat-delta",
        type=int,
        default=60,
        help="Velostat ADC delta threshold for --require-support (default: 60)",
    )
    parser.add_argument(
        "--piezo-threshold",
        type=int,
        default=24,
        help="Piezo ADC threshold for --require-support (default: 24)",
    )
    parser.add_argument("--device-id", default="device_001")
    parser.add_argument("--owner-uid", default=None)
    parser.add_argument(
        "--send-advisory",
        action="store_true",
        help="Send AFxxx/ANxxx advisory frames back to ATmega32A on UART RX",
    )
    parser.add_argument(
        "--enable-smtp-email",
        action="store_true",
        help="Enable trusted local SMTP fall alert dispatch (fallback when Cloud Functions are unavailable)",
    )
    parser.add_argument(
        "--fallback-emails",
        default="",
        help="Comma-separated recipient emails (max 3) used if Firestore contacts are not queried",
    )
    parser.add_argument("--verbose", action="store_true")
    return parser


def _run_offline_stream(
    byte_chunks: Iterable[bytes],
    pipeline: FallGatewayPipeline,
    speed: float,
) -> V4StreamDecoder:
    decoder = V4StreamDecoder()
    replay_start_utc = datetime.now(timezone.utc)

    for chunk in byte_chunks:
        for frame in decoder.feed(chunk):
            # In fast offline mode (speed==0), project frame.ms onto monotonic simulated time
            # so 1 Hz telemetry sampling, 60s windowing, and 10s cooldown work accurately.
            now_utc = (
                replay_start_utc + timedelta(milliseconds=frame.ms)
                if speed == 0
                else datetime.now(timezone.utc)
            )
            pipeline.process_frame(frame, now_utc=now_utc)

    return decoder


def _parse_email_list(raw: str) -> List[str]:
    return [
        entry.strip()
        for entry in raw.split(",")
        if entry.strip()
    ][:MAX_EMERGENCY_CONTACTS]


def main() -> int:
    args = _build_parser().parse_args()

    config = GatewayConfig(
        device_id=args.device_id,
        owner_uid=args.owner_uid,
        serial_port=args.port or "COM5",
        serial_baud=args.baud,
        fusion_mode=args.fusion_mode,
        axis_map=parse_axis_map(args.axis_map),
        tabletop_shake=args.tabletop_shake,
        tabletop_delta_ms2=args.tabletop_delta,
        require_support=args.require_support,
        velostat_delta=args.velostat_delta,
        piezo_threshold=args.piezo_threshold,
    )

    fallback_raw = args.fallback_emails.strip() or os.getenv(
        "GATEWAY_FALLBACK_EMAILS", ""
    )
    fallback_emails = _parse_email_list(fallback_raw)

    email_notifier = None
    if args.enable_smtp_email:
        smtp_config = SmtpConfig.from_env()
        if smtp_config is None:
            print(
                "[EMAIL] --enable-smtp-email ignored: SMTP_HOST, SMTP_USER, and SMTP_PASSWORD must be set.",
                flush=True,
            )
        else:
            email_notifier = EmergencyEmailNotifier(smtp_config=smtp_config)

    publisher: BasePublisher
    if args.publisher == "firestore":
        publisher = FirestorePublisher(
            credentials_path=args.credentials,
            email_notifier=email_notifier,
            fallback_emails=fallback_emails,
        )
    else:
        publisher = ConsolePublisher(
            verbose=args.verbose,
            email_notifier=email_notifier,
            fallback_emails=fallback_emails,
        )

    ml_bridge = (
        None
        if config.fusion_mode == "mcu_only"
        else TransformerFallBridge(axis_map=config.axis_map)
    )
    pipeline = FallGatewayPipeline(
        config=config,
        publisher=publisher,
        ml_bridge=ml_bridge,
    )

    if args.port:
        decoder = run_serial_loop(
            port=args.port,
            baud=args.baud,
            pipeline=pipeline,
            send_advisory=args.send_advisory,
        )
    elif args.replay_sisfall:
        decoder = _run_offline_stream(
            iter_sisfall_as_v4_bytes(Path(args.replay_sisfall), speed=args.speed),
            pipeline=pipeline,
            speed=args.speed,
        )
    else:
        decoder = _run_offline_stream(
            iter_synthetic_v4_bytes(speed=args.speed),
            pipeline=pipeline,
            speed=args.speed,
        )

    telemetry_total = (
        publisher.telemetry_count
        if isinstance(publisher, ConsolePublisher)
        else "sent"
    )
    event_total = (
        publisher.fall_event_count
        if isinstance(publisher, ConsolePublisher)
        else pipeline.emitted_event_counter
    )
    print(
        f"Summary -> frames_ok={decoder.frames_ok} | bad_crc={decoder.bad_crc} | "
        f"resync_bytes={decoder.resync_bytes} | telemetry={telemetry_total} | "
        f"fall_events={event_total}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
