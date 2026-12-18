"""Unit and integration tests for the Fall Detection Python Gateway."""

from __future__ import annotations

import sys
import unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path

_GATEWAY_DIR = Path(__file__).resolve().parents[1]
_REPO_ROOT = _GATEWAY_DIR.parent
if str(_GATEWAY_DIR) not in sys.path:
    sys.path.insert(0, str(_GATEWAY_DIR))

from provision_device import build_device_document
from src.config import RAW_TO_MS2, GatewayConfig, parse_axis_map
from src.email_notifier import (
    MAX_EMERGENCY_CONTACTS,
    EmergencyEmailNotifier,
    SmtpConfig,
    build_fall_alert_email,
)
from src.ml_bridge import TransformerFallBridge
from src.pipeline import FallGatewayPipeline
from src.publishers import InMemoryPublisher
from src.simulator import iter_sisfall_as_v4_bytes
from src.v4_protocol import (
    FRAME_LEN,
    STATE_ALERT,
    STATE_CONFIRMED,
    STATE_NORMAL,
    STATE_SUSPECTED,
    EventFrame,
    SampleFrame,
    V4StreamDecoder,
    decode_frame,
    encode_event_frame,
    encode_sample_frame,
    format_rx_advisory,
)


class V4CodecTests(unittest.TestCase):
    def test_sample_frame_encode_decode_byte_layout(self) -> None:
        sample = SampleFrame(
            ms=0x12345678,
            x_raw=-256,
            y_raw=512,
            z_raw=256,
            pressure=700,
            piezo_q=155,
            state=STATE_SUSPECTED,
            strap=True,
            acc_ok=True,
            pressure_ok=False,
            piezo_ok=True,
        )
        raw = encode_sample_frame(sample)
        self.assertEqual(len(raw), FRAME_LEN)
        self.assertEqual(raw[0:2], b"\xA5\x5A")
        self.assertEqual(raw[2], 1)

        decoded = decode_frame(raw)
        self.assertEqual(decoded, sample)
        self.assertEqual(decoded.x_ms2, -9.81)
        self.assertEqual(decoded.z_ms2, 9.81)

    def test_event_frame_encode_decode(self) -> None:
        event = EventFrame(ms=45020, event_id=3)
        raw = encode_event_frame(event)
        self.assertEqual(len(raw), FRAME_LEN)
        self.assertEqual(raw[2], 2)
        self.assertEqual(raw[11:17], b"\x00" * 6)
        self.assertEqual(decode_frame(raw), event)

    def test_stream_decoder_handles_chunk_splits_noise_and_corrupted_crc(self) -> None:
        f1 = encode_sample_frame(SampleFrame(ms=20, x_raw=1, y_raw=2, z_raw=256))
        f2 = encode_event_frame(EventFrame(ms=40, event_id=1))

        # Inject leading garbage + fake sync bytes inside corrupted frame followed immediately by f2.
        fake_bad = bytearray(encode_sample_frame(SampleFrame(ms=99, x_raw=0, y_raw=0, z_raw=0)))
        fake_bad[5:7] = b"\xA5\x5A"
        fake_bad[17] ^= 0x01  # Corrupt checksum (avoid 0xFF since 0xA5 ^ 0x5A == 0xFF)

        stream = b"\x00\xFF\x12" + f1 + bytes(fake_bad) + f2

        decoder = V4StreamDecoder()
        recovered = []
        # Feed 3 bytes at a time to test arbitrary chunk boundaries.
        for idx in range(0, len(stream), 3):
            recovered.extend(decoder.feed(stream[idx : idx + 3]))

        self.assertEqual(len(recovered), 2)
        self.assertIsInstance(recovered[0], SampleFrame)
        self.assertEqual(recovered[0].ms, 20)
        self.assertIsInstance(recovered[1], EventFrame)
        self.assertEqual(recovered[1].event_id, 1)
        self.assertGreaterEqual(decoder.bad_crc, 1)

    def test_rx_advisory_formatting_and_clamping(self) -> None:
        self.assertEqual(format_rx_advisory(True, 0.968), b"AF097\n")
        self.assertEqual(format_rx_advisory(False, 0.032), b"AN003\n")
        self.assertEqual(format_rx_advisory(True, 1.5), b"AF100\n")
        self.assertEqual(format_rx_advisory(False, -0.2), b"AN000\n")


class ScalingAndAxisMapTests(unittest.TestCase):
    def test_scaling_and_axis_mapping(self) -> None:
        self.assertAlmostEqual(256 * RAW_TO_MS2, 9.80665, places=4)
        mapping = parse_axis_map("-y,x,z")
        self.assertEqual(mapping.apply(1.0, 2.0, 3.0), (-2.0, 1.0, 3.0))

        with self.assertRaises(ValueError):
            parse_axis_map("x,x,z")


class PipelineIntegrationTests(unittest.TestCase):
    def test_sisfall_fall_replay_emits_single_fall_event(self) -> None:
        sample_file = _REPO_ROOT / "fall_detection_ai" / "samples" / "F05_SA03_R01.txt"
        publisher = InMemoryPublisher()
        config = GatewayConfig(device_id="device_test", owner_uid="uid-1", fusion_mode="or")
        pipeline = FallGatewayPipeline(
            config=config,
            publisher=publisher,
            ml_bridge=TransformerFallBridge(),
        )
        decoder = V4StreamDecoder()
        t0 = datetime(2026, 12, 17, 12, 0, 0, tzinfo=timezone.utc)

        advisories = []
        for chunk in iter_sisfall_as_v4_bytes(sample_file, speed=0.0):
            for frame in decoder.feed(chunk):
                adv = pipeline.process_frame(
                    frame, now_utc=t0 + timedelta(milliseconds=frame.ms)
                )
                if adv is not None:
                    advisories.append(adv)

        self.assertEqual(decoder.frames_ok, 750)
        self.assertEqual(decoder.bad_crc, 0)
        self.assertEqual(len(publisher.fall_events), 1)

        event_id, payload = publisher.fall_events[0]
        self.assertIn("device_test_b1_e1_", event_id)
        self.assertEqual(payload["eventType"], "Fall Detected")
        self.assertEqual(payload["status"], "needsAttention")
        self.assertEqual(payload["ownerUid"], "uid-1")
        self.assertIsNotNone(payload["sensorData"])
        self.assertGreaterEqual(payload["aiProbability"], 0.95)
        self.assertTrue(any(adv.startswith(b"AF") for adv in advisories))

    def test_sisfall_normal_walking_replay_emits_zero_fall_events(self) -> None:
        sample_file = _REPO_ROOT / "fall_detection_ai" / "samples" / "D01_SA03_R01.txt"
        publisher = InMemoryPublisher()
        pipeline = FallGatewayPipeline(
            config=GatewayConfig(device_id="device_test", fusion_mode="or"),
            publisher=publisher,
            ml_bridge=TransformerFallBridge(),
        )
        decoder = V4StreamDecoder()
        t0 = datetime(2026, 12, 17, 12, 0, 0, tzinfo=timezone.utc)

        for chunk in iter_sisfall_as_v4_bytes(sample_file, speed=0.0):
            for frame in decoder.feed(chunk):
                pipeline.process_frame(
                    frame, now_utc=t0 + timedelta(milliseconds=frame.ms)
                )

        self.assertEqual(decoder.frames_ok, 5000)
        self.assertEqual(decoder.bad_crc, 0)
        self.assertEqual(len(publisher.fall_events), 0)
        self.assertGreater(len(publisher.telemetry_history), 0)

        _, latest_telemetry = publisher.telemetry_history[-1]
        self.assertTrue(latest_telemetry["isConnected"])
        self.assertFalse(latest_telemetry["isFallDetected"])
        self.assertGreater(len(latest_telemetry["recentSamples"]), 10)

    def test_or_fusion_deduplicates_mcu_and_ai_and_attaches_peak_snapshot(self) -> None:
        publisher = InMemoryPublisher()
        config = GatewayConfig(device_id="dev1", fusion_mode="or", cooldown_s=10.0)
        pipeline = FallGatewayPipeline(config=config, publisher=publisher, ml_bridge=None)
        t0 = datetime(2026, 12, 17, 14, 0, 0, tzinfo=timezone.utc)

        # Feed baseline sample + impact sample, then Type 2 MCU event.
        pipeline.process_frame(
            SampleFrame(ms=100, x_raw=0, y_raw=0, z_raw=256, state=STATE_NORMAL, acc_ok=True),
            now_utc=t0,
        )
        pipeline.process_frame(
            SampleFrame(ms=120, x_raw=481, y_raw=-304, z_raw=112, state=STATE_CONFIRMED, acc_ok=True),
            now_utc=t0 + timedelta(milliseconds=20),
        )
        pipeline.process_frame(
            EventFrame(ms=140, event_id=1),
            now_utc=t0 + timedelta(milliseconds=40),
        )
        # Simulated AI trigger inside 10s cooldown -> must be deduplicated cleanly.
        pipeline._evaluate_trigger(
            source="ai",
            now=t0 + timedelta(seconds=2),
            now_ts=(t0 + timedelta(seconds=2)).timestamp(),
            mcu_ms=2100,
            ai_prob=0.98,
            snapshot=(15.0, -8.0, 3.0),
        )

        self.assertEqual(len(publisher.fall_events), 1)
        _, event_payload = publisher.fall_events[0]
        self.assertEqual(event_payload["sensorData"]["x"], 18.43)
        self.assertEqual(event_payload["sensorData"]["y"], -11.65)
        self.assertEqual(event_payload["sensorData"]["z"], 4.29)

    def test_invalid_acc_guard_offline_watchdog_and_reboot_event_ids(self) -> None:
        publisher = InMemoryPublisher()
        config = GatewayConfig(device_id="dev1", offline_timeout_s=5.0, cooldown_s=1.0)
        pipeline = FallGatewayPipeline(config=config, publisher=publisher, ml_bridge=None)
        t0 = datetime(2026, 12, 17, 15, 0, 0, tzinfo=timezone.utc)

        # Invalid acc_ok=False must NOT publish fake 0,0,0 telemetry.
        pipeline.process_frame(
            SampleFrame(ms=20, x_raw=0, y_raw=0, z_raw=0, acc_ok=False),
            now_utc=t0,
        )
        self.assertEqual(len(publisher.telemetry_history), 0)

        # Valid telemetry marks connected=True; silence > offline_timeout_s marks connected=False.
        pipeline.process_frame(
            SampleFrame(ms=40, x_raw=0, y_raw=0, z_raw=256, acc_ok=True),
            now_utc=t0 + timedelta(seconds=1),
        )
        self.assertTrue(publisher.telemetry_history[-1][1]["isConnected"])
        self.assertFalse(pipeline.check_offline(t0 + timedelta(seconds=4)))
        self.assertTrue(pipeline.check_offline(t0 + timedelta(seconds=7)))
        self.assertFalse(publisher.telemetry_history[-1][1]["isConnected"])

        # Boot 1 event id=1, then MCU reboots (ms resets < 1000) and emits event id=1 again.
        pipeline.process_frame(EventFrame(ms=1000, event_id=1), now_utc=t0 + timedelta(seconds=10))
        pipeline.process_frame(
            SampleFrame(ms=20, x_raw=0, y_raw=0, z_raw=256, state=STATE_ALERT, acc_ok=True),
            now_utc=t0 + timedelta(seconds=12),
        )
        pipeline.process_frame(EventFrame(ms=100, event_id=1), now_utc=t0 + timedelta(seconds=13))

        self.assertEqual(len(publisher.fall_events), 2)
        first_id = publisher.fall_events[0][0]
        second_id = publisher.fall_events[1][0]
        self.assertNotEqual(first_id, second_id)
        self.assertIn("_b1_e1_", first_id)
        self.assertIn("_b2_e2_", second_id)


class EmailNotifierTests(unittest.TestCase):
    def _sample_smtp(self) -> SmtpConfig:
        return SmtpConfig(
            host="smtp.example.com",
            port=587,
            username="alerts@example.com",
            password="app-password",
            from_email="alerts@example.com",
        )

    def test_email_builder_with_and_without_sensor_data(self) -> None:
        with_sensor = build_fall_alert_email(
            from_email="alerts@example.com",
            to_email="family@example.com",
            user_name="Ahmed Hassan",
            event_payload={
                "timestamp": "2026-12-17T20:00:00Z",
                "deviceInfo": "Wearable Node • ATmega32",
                "sensorData": {"x": 18.43, "y": -11.65, "z": 4.29},
            },
        )
        self.assertIn("FALL ALERT", with_sensor["Subject"])
        plain_body = with_sensor.get_body(preferencelist=("plain",)).get_content()
        self.assertIn("Ahmed Hassan", plain_body)
        self.assertIn("X=18.43 m/s²", plain_body)

        no_sensor = build_fall_alert_email(
            from_email="alerts@example.com",
            to_email="family@example.com",
            event_payload={"timestamp": "2026-12-17T20:00:00Z"},
        )
        no_sensor_body = no_sensor.get_body(preferencelist=("plain",)).get_content()
        self.assertIn("Unavailable at event time", no_sensor_body)

    def test_notifier_caps_at_3_deduplicates_emails_and_prevents_retry_spam(self) -> None:
        sent_to: list[str] = []
        notifier = EmergencyEmailNotifier(
            smtp_config=self._sample_smtp(),
            transport=lambda msg: sent_to.append(str(msg["To"])),
        )

        # Pass 5 emails with case duplicate + invalid entry -> strictly first 3 valid unique sent.
        result = notifier.send_fall_alert(
            event_id="evt_cap_1",
            event_payload={"timestamp": "2026-12-17T20:05:00Z"},
            recipient_emails=[
                "a@example.com",
                "A@example.com",
                "invalid-email",
                "b@example.com",
                "c@example.com",
                "d@example.com",
            ],
        )
        self.assertEqual(MAX_EMERGENCY_CONTACTS, 3)
        self.assertEqual(result.status, "sent")
        self.assertEqual(result.notified_count, 3)
        self.assertEqual(sent_to, ["a@example.com", "b@example.com", "c@example.com"])

        # Duplicate event_id must NOT re-send emails.
        retry = notifier.send_fall_alert(
            event_id="evt_cap_1",
            event_payload={"timestamp": "2026-12-17T20:05:00Z"},
            recipient_emails=["a@example.com"],
        )
        self.assertTrue(retry.skipped_duplicate)
        self.assertEqual(len(sent_to), 3)

    def test_notifier_handles_zero_contacts_and_partial_failures(self) -> None:
        notifier_empty = EmergencyEmailNotifier(
            smtp_config=self._sample_smtp(),
            transport=lambda _msg: None,
        )
        empty_res = notifier_empty.send_fall_alert(
            event_id="evt_empty",
            event_payload={},
            recipient_emails=[],
        )
        self.assertEqual(empty_res.status, "no_contacts")
        self.assertEqual(empty_res.notified_count, 0)

        def flaky_transport(msg: object) -> None:
            if str(msg["To"]) == "fail@example.com":
                raise RuntimeError("SMTP 550 mailbox unavailable")

        notifier_partial = EmergencyEmailNotifier(
            smtp_config=self._sample_smtp(),
            transport=flaky_transport,
        )
        partial_res = notifier_partial.send_fall_alert(
            event_id="evt_partial",
            event_payload={},
            recipient_emails=["ok1@example.com", "fail@example.com", "ok2@example.com"],
        )
        self.assertEqual(partial_res.status, "partial_failed")
        self.assertEqual(partial_res.notified_count, 2)
        self.assertEqual(partial_res.failed_recipients, ["fail@example.com"])


class ProvisionDeviceTests(unittest.TestCase):
    def test_build_device_document_schema(self) -> None:
        doc = build_device_document(device_id=" device_001 ", owner_uid=" uid-abc ")
        self.assertEqual(
            doc,
            {
                "deviceId": "device_001",
                "ownerUid": "uid-abc",
                "sensorName": "ADXL345",
                "deviceInfo": "Wearable Node • ATmega32 + ADXL345 (UART Gateway)",
            },
        )
        with self.assertRaises(ValueError):
            build_device_document(device_id="", owner_uid="uid-abc")
        with self.assertRaises(ValueError):
            build_device_document(device_id="device_001", owner_uid="  ")


if __name__ == "__main__":
    unittest.main()
