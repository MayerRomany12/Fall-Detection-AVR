"""Stateful V4 telemetry aggregation, ML fusion, deduplication, and offline watchdog."""

from __future__ import annotations

import math
from collections import deque
from datetime import datetime, timezone
from typing import Any, Deque, Dict, Optional, Tuple

from .config import GatewayConfig
from .ml_bridge import TransformerFallBridge
from .publishers import BasePublisher
from .v4_protocol import (
    STATE_ALERT,
    STATE_CONFIRMED,
    DecodedFrame,
    EventFrame,
    SampleFrame,
    format_rx_advisory,
)


def _utc_now() -> datetime:
    return datetime.now(timezone.utc)


def _iso_utc(dt: datetime) -> str:
    return dt.astimezone(timezone.utc).isoformat().replace("+00:00", "Z")


class FallGatewayPipeline:
    """Connects decoded V4 UART frames with Transformer ML and Firestore publishers."""

    def __init__(
        self,
        config: GatewayConfig,
        publisher: BasePublisher,
        ml_bridge: Optional[TransformerFallBridge] = None,
    ) -> None:
        self.config = config
        self.publisher = publisher
        self.ml_bridge = ml_bridge

        self.boot_session: int = 1
        self.last_mcu_ms: Optional[int] = None
        self.last_mcu_event_id: int = 0
        self.emitted_event_counter: int = 0

        self._connected: bool = False
        self._last_rx_ts: Optional[float] = None
        self._last_data_received_dt: Optional[datetime] = None
        self._last_telemetry_ts: Optional[float] = None
        self._last_xyz: Tuple[float, float, float] = (0.0, 0.0, 0.0)

        self._high_rate_buf: Deque[Tuple[int, float, float, float]] = deque(
            maxlen=150
        )
        self._chart_buf: Deque[Tuple[float, float, float, float]] = deque(
            maxlen=61
        )

        self._last_emitted_fall_ts: Optional[float] = None
        self._pending_mcu_trigger: Optional[
            Tuple[float, int, Optional[Tuple[float, float, float]]]
        ] = None
        self._pending_ai_trigger: Optional[
            Tuple[float, int, float, Optional[Tuple[float, float, float]]]
        ] = None
        self._latest_state: int = 0
        self.last_ai_probability: Optional[float] = None
        self._baseline_xyz: Optional[Tuple[float, float, float]] = None
        self._baseline_samples: int = 0
        self._recent_high_dyn_count: int = 0
        self._active_event_id: Optional[str] = None
        self._last_velostat: int = 0
        self._last_velostat_ok: bool = False
        self._last_piezo: int = 0
        self._last_piezo_ok: bool = False
        self._window_peak_piezo: int = 0
        self._window_peak_velo_delta: int = 0
        self._last_strap: bool = True
        self._velo_baseline: Optional[float] = None
        self._velo_samples: int = 0
        self._piezo_baseline: Optional[float] = None
        self._piezo_samples: int = 0
        self._last_acc_impact_ts: Optional[float] = None
        self._last_acc_impact_conf: float = 0.96
        self._last_support_ts: Optional[float] = None
        self._last_support_label: str = ""
        self._clear_suppress_until_ts: float = 0.0

    def _detect_boot_reset(self, frame_ms: int) -> None:
        if self.last_mcu_ms is not None and frame_ms < self.last_mcu_ms:
            self.boot_session += 1
            self.last_mcu_event_id = 0
            self._baseline_xyz = None
            self._baseline_samples = 0
            self._recent_high_dyn_count = 0
            self._velo_baseline = None
            self._velo_samples = 0
            self._piezo_baseline = None
            self._piezo_samples = 0
            self._last_acc_impact_ts = None
            self._last_support_ts = None
            self._clear_suppress_until_ts = 0.0
        self.last_mcu_ms = frame_ms

    def process_frame(
        self,
        frame: DecodedFrame,
        now_utc: Optional[datetime] = None,
    ) -> Optional[bytes]:
        """Processes one decoded V4 SampleFrame or EventFrame; returns RX advisory if ready."""
        now = (now_utc or _utc_now()).astimezone(timezone.utc)
        now_ts = now.timestamp()
        self._last_rx_ts = now_ts
        self._detect_boot_reset(frame.ms)

        if isinstance(frame, SampleFrame):
            return self._handle_sample(frame, now, now_ts)
        return self._handle_mcu_event(frame, now, now_ts)

    def _handle_sample(
        self,
        frame: SampleFrame,
        now: datetime,
        now_ts: float,
    ) -> Optional[bytes]:
        self._latest_state = frame.state

        if not frame.acc_ok:
            # Never pass invalid ADXL345 readings or fabricated 0,0,0 into ML or plots.
            return None

        x_ms2 = frame.x_ms2
        y_ms2 = frame.y_ms2
        z_ms2 = frame.z_ms2
        self._last_xyz = (x_ms2, y_ms2, z_ms2)
        self._last_data_received_dt = now
        self._connected = True
        self._high_rate_buf.append((frame.ms, x_ms2, y_ms2, z_ms2))

        self._last_strap = frame.strap
        self._last_velostat_ok = frame.pressure_ok
        self._last_piezo_ok = frame.piezo_ok
        if frame.pressure_ok:
            self._last_velostat = frame.pressure
            if self._velo_baseline is None:
                self._velo_baseline = float(frame.pressure)
                self._velo_samples = 1
            elif self._velo_samples < 25:
                self._velo_baseline = (
                    self._velo_baseline + 0.15 * (frame.pressure - self._velo_baseline)
                )
                self._velo_samples += 1
            else:
                velo_delta = abs(frame.pressure - self._velo_baseline)
                self._window_peak_velo_delta = max(
                    self._window_peak_velo_delta, int(round(velo_delta))
                )
                if velo_delta >= self.config.velostat_delta:
                    self._last_support_ts = now_ts
                    self._last_support_label = f"velostat(delta={int(round(velo_delta))})"
                # Always adapt baseline smoothly so Velostat resting hysteresis (e.g. 436 -> 329) never locks alerts.
                self._velo_baseline = (
                    self._velo_baseline
                    + 0.05 * (frame.pressure - self._velo_baseline)
                )

        if frame.piezo_ok:
            piezo_adc = frame.piezo_q * 4
            self._last_piezo = piezo_adc
            self._window_peak_piezo = max(self._window_peak_piezo, piezo_adc)
            if self._piezo_baseline is None:
                self._piezo_baseline = float(piezo_adc)
                self._piezo_samples = 1
            elif self._piezo_samples < 25:
                self._piezo_baseline = (
                    self._piezo_baseline + 0.15 * (piezo_adc - self._piezo_baseline)
                )
                self._piezo_samples += 1
            else:
                piezo_delta = abs(piezo_adc - self._piezo_baseline)
                if piezo_delta >= self.config.piezo_threshold:
                    self._last_support_ts = now_ts
                    self._last_support_label = (
                        f"piezo(val={piezo_adc},delta={int(round(piezo_delta))})"
                    )
                self._piezo_baseline = (
                    self._piezo_baseline + 0.05 * (piezo_adc - self._piezo_baseline)
                )

        advisory: Optional[bytes] = None
        ai_triggered = False
        ai_prob: Optional[float] = None
        emitted = False

        if not frame.strap:
            self._last_acc_impact_ts = None
            self._last_support_ts = None
            self._recent_high_dyn_count = 0
            if self._active_event_id is not None:
                cleared_id = self._active_event_id
                self._reset_alert_state()
                self._clear_suppress_until_ts = now_ts + 1.5
                self.publisher.mark_event_reviewed(cleared_id, reviewed_by="microswitch")
                self._publish_current_telemetry(now=now, now_ts=now_ts, connected=True)
                print(
                    f"[ACK] Event {cleared_id} cleared via board microswitch -> synced to app & Firestore.",
                    flush=True,
                )
                return b"AN100\n"

        if self.ml_bridge is not None and self.config.fusion_mode != "mcu_only":
            ai_prob, ai_triggered = self.ml_bridge.add_raw(
                frame.ms, frame.x_raw, frame.y_raw, frame.z_raw
            )
            if ai_prob is not None:
                self.last_ai_probability = ai_prob
                if (
                    now_ts >= self._clear_suppress_until_ts
                    and not self.config.require_support
                    and ai_triggered
                ):
                    advisory = format_rx_advisory(
                        is_fall=True,
                        probability=ai_prob,
                    )

        tabletop_conf = self._check_tabletop_shake(x_ms2, y_ms2, z_ms2)

        if now_ts < self._clear_suppress_until_ts:
            self._last_acc_impact_ts = None
            self._last_support_ts = None
            self._recent_high_dyn_count = 0
        elif self.config.require_support:
            if frame.strap:
                if ai_triggered and ai_prob is not None:
                    self._last_acc_impact_ts = now_ts
                    self._last_acc_impact_conf = ai_prob
                elif tabletop_conf is not None:
                    self._last_acc_impact_ts = now_ts
                    self._last_acc_impact_conf = tabletop_conf

                if (
                    self._last_acc_impact_ts is not None
                    and self._last_support_ts is not None
                    and abs(now_ts - self._last_acc_impact_ts) <= self.config.fusion_window_s
                    and abs(now_ts - self._last_support_ts) <= self.config.fusion_window_s
                ):
                    impact_conf = self._last_acc_impact_conf
                    support_label = self._last_support_label
                    self._last_acc_impact_ts = None
                    self._last_support_ts = None
                    emitted = self._evaluate_trigger(
                        source="ai",
                        now=now,
                        now_ts=now_ts,
                        mcu_ms=frame.ms,
                        ai_prob=impact_conf,
                        snapshot=(x_ms2, y_ms2, z_ms2),
                    )
                    if emitted:
                        advisory = format_rx_advisory(
                            is_fall=True,
                            probability=impact_conf,
                        )
                        print(
                            f"[FUSION] ADXL345 + {support_label} confirmed fall!",
                            flush=True,
                        )
        else:
            if ai_triggered and ai_prob is not None:
                emitted = self._evaluate_trigger(
                    source="ai",
                    now=now,
                    now_ts=now_ts,
                    mcu_ms=frame.ms,
                    ai_prob=ai_prob,
                    snapshot=(x_ms2, y_ms2, z_ms2),
                )
            elif tabletop_conf is not None:
                emitted = self._evaluate_trigger(
                    source="ai",
                    now=now,
                    now_ts=now_ts,
                    mcu_ms=frame.ms,
                    ai_prob=tabletop_conf,
                    snapshot=(x_ms2, y_ms2, z_ms2),
                )
                if emitted:
                    advisory = format_rx_advisory(
                        is_fall=True,
                        probability=tabletop_conf,
                    )

        should_publish = (
            self._last_telemetry_ts is None
            or (now_ts - self._last_telemetry_ts) >= self.config.telemetry_interval_s
        )
        ack_bytes: Optional[bytes] = None
        if should_publish:
            self._chart_buf.append((now_ts, x_ms2, y_ms2, z_ms2))
            ack_bytes = self.check_review_ack(now_utc=now)
            if ack_bytes is not None:
                advisory = ack_bytes
        if emitted or (should_publish and ack_bytes is None):
            self._publish_current_telemetry(now=now, now_ts=now_ts, connected=True)

        return advisory

    def _check_tabletop_shake(
        self,
        x_ms2: float,
        y_ms2: float,
        z_ms2: float,
    ) -> Optional[float]:
        """Detects sharp dynamic horizontal/vertical movements on a flat desk."""
        if not self.config.tabletop_shake:
            return None

        if self._baseline_xyz is None:
            self._baseline_xyz = (x_ms2, y_ms2, z_ms2)
            self._baseline_samples = 1
            return None

        bx, by, bz = self._baseline_xyz
        dyn = math.sqrt((x_ms2 - bx) ** 2 + (y_ms2 - by) ** 2 + (z_ms2 - bz) ** 2)

        if self._baseline_samples < 25:
            alpha = 0.15
            self._baseline_xyz = (
                bx + alpha * (x_ms2 - bx),
                by + alpha * (y_ms2 - by),
                bz + alpha * (z_ms2 - bz),
            )
            self._baseline_samples += 1
            return None

        if dyn < 3.0:
            alpha = 0.05
            self._baseline_xyz = (
                bx + alpha * (x_ms2 - bx),
                by + alpha * (y_ms2 - by),
                bz + alpha * (z_ms2 - bz),
            )
            self._recent_high_dyn_count = 0
            return None

        if dyn >= self.config.tabletop_delta_ms2:
            self._recent_high_dyn_count += 1
            if (
                self._recent_high_dyn_count >= 2
                or dyn >= self.config.tabletop_delta_ms2 * 1.25
            ):
                self._recent_high_dyn_count = 0
                return min(
                    0.99,
                    round(
                        0.95 + min(0.04, (dyn - self.config.tabletop_delta_ms2) / 100.0),
                        4,
                    ),
                )
        else:
            self._recent_high_dyn_count = max(0, self._recent_high_dyn_count - 1)

        return None

    def _handle_mcu_event(
        self,
        frame: EventFrame,
        now: datetime,
        now_ts: float,
    ) -> Optional[bytes]:
        if frame.event_id == 0 or frame.event_id <= self.last_mcu_event_id:
            return None

        self.last_mcu_event_id = frame.event_id
        self._latest_state = STATE_CONFIRMED
        self._connected = True
        self._last_data_received_dt = self._last_data_received_dt or now

        snapshot = self._extract_peak_snapshot()
        emitted = self._evaluate_trigger(
            source="mcu",
            now=now,
            now_ts=now_ts,
            mcu_ms=frame.ms,
            ai_prob=self.last_ai_probability,
            snapshot=snapshot,
        )
        if emitted:
            self._publish_current_telemetry(now=now, now_ts=now_ts, connected=True)
        return None

    def _extract_peak_snapshot(self) -> Optional[Tuple[float, float, float]]:
        if not self._high_rate_buf:
            return None
        best = max(
            self._high_rate_buf,
            key=lambda item: item[1] ** 2 + item[2] ** 2 + item[3] ** 2,
        )
        return (best[1], best[2], best[3])

    def _in_cooldown(self, now_ts: float) -> bool:
        if self._last_emitted_fall_ts is None:
            return False
        return (now_ts - self._last_emitted_fall_ts) < self.config.cooldown_s

    def _evaluate_trigger(
        self,
        source: str,
        now: datetime,
        now_ts: float,
        mcu_ms: int,
        ai_prob: Optional[float],
        snapshot: Optional[Tuple[float, float, float]],
    ) -> bool:
        mode = self.config.fusion_mode

        if mode == "ai_only" and source != "ai":
            return False
        if mode == "mcu_only" and source != "mcu":
            return False

        if mode == "and":
            correlation_window_s = 5.0
            if source == "mcu":
                self._pending_mcu_trigger = (now_ts, mcu_ms, snapshot)
            else:
                self._pending_ai_trigger = (
                    now_ts,
                    mcu_ms,
                    ai_prob if ai_prob is not None else 0.0,
                    snapshot,
                )

            if self._pending_mcu_trigger and self._pending_ai_trigger:
                mcu_ts, _mcu_ms, mcu_snap = self._pending_mcu_trigger
                ai_ts, _ai_ms, ai_p, ai_snap = self._pending_ai_trigger
                if abs(mcu_ts - ai_ts) <= correlation_window_s:
                    self._pending_mcu_trigger = None
                    self._pending_ai_trigger = None
                    if self._in_cooldown(now_ts):
                        return False
                    self._emit_fall_event(
                        now=now,
                        now_ts=now_ts,
                        trigger_source="mcu+ai",
                        ai_prob=ai_p,
                        snapshot=mcu_snap or ai_snap,
                    )
                    return True
            return False

        # 'or', 'ai_only', or 'mcu_only': suppress duplicate falls while unreviewed or in cooldown.
        if self.config.tabletop_shake and self._active_event_id is not None:
            return False
        if self._in_cooldown(now_ts):
            return False

        self._emit_fall_event(
            now=now,
            now_ts=now_ts,
            trigger_source=source,
            ai_prob=ai_prob,
            snapshot=snapshot,
        )
        return True

    def _emit_fall_event(
        self,
        now: datetime,
        now_ts: float,
        trigger_source: str,
        ai_prob: Optional[float],
        snapshot: Optional[Tuple[float, float, float]],
    ) -> None:
        self._last_emitted_fall_ts = now_ts
        self.emitted_event_counter += 1
        event_id = (
            f"{self.config.device_id}_b{self.boot_session}_"
            f"e{self.emitted_event_counter}_{int(now_ts)}"
        )
        self._active_event_id = event_id

        sensor_data = (
            {
                "sensorName": "ADXL345",
                "x": snapshot[0],
                "y": snapshot[1],
                "z": snapshot[2],
            }
            if snapshot is not None
            else None
        )

        payload: Dict[str, Any] = {
            "id": event_id,
            "deviceId": self.config.device_id,
            "eventType": "Fall Detected",
            "timestamp": _iso_utc(now),
            "status": "needsAttention",
            "reviewedAt": None,
            "deviceInfo": self.config.device_info,
            "sensorData": sensor_data,
            "triggerSource": trigger_source,
            "aiProbability": round(ai_prob, 4) if ai_prob is not None else None,
            "emailDeliveryStatus": "pending",
            "notifiedCount": 0,
        }
        if self.config.owner_uid:
            payload["ownerUid"] = self.config.owner_uid

        self.publisher.publish_fall_event(event_id, payload)

    def _reset_alert_state(self) -> None:
        self._active_event_id = None
        self._last_emitted_fall_ts = None
        self._last_acc_impact_ts = None
        self._last_support_ts = None
        self._recent_high_dyn_count = 0
        if self._last_velostat_ok:
            self._velo_baseline = float(self._last_velostat)
        if self._last_piezo_ok:
            self._piezo_baseline = float(self._last_piezo)
        self._latest_state = 0

    def check_review_ack(self, now_utc: Optional[datetime] = None) -> Optional[bytes]:
        """Clears active latched fall state when reviewed in the app, returning AN100."""
        if self._active_event_id is None:
            return None
        if self.publisher.is_event_reviewed(self._active_event_id):
            cleared_id = self._active_event_id
            self._reset_alert_state()
            now = (now_utc or _utc_now()).astimezone(timezone.utc)
            self._publish_current_telemetry(
                now=now,
                now_ts=now.timestamp(),
                connected=self._connected,
            )
            print(
                f"[ACK] Event {cleared_id} reviewed in app -> clearing alert (AN100).",
                flush=True,
            )
            return b"AN100\n"
        return None

    def _is_fall_active(self, now_ts: float) -> bool:
        recent_fall = self._in_cooldown(now_ts)
        if self.config.tabletop_shake:
            return self._active_event_id is not None
        mcu_alert = (
            self.config.fusion_mode != "ai_only"
            and self._latest_state in (STATE_CONFIRMED, STATE_ALERT)
        )
        return recent_fall or mcu_alert

    def _build_recent_samples(self, now_ts: float) -> list[Dict[str, Any]]:
        samples: list[Dict[str, Any]] = []
        for sample_ts, x, y, z in self._chart_buf:
            seconds_ago = int(round(now_ts - sample_ts))
            if 0 <= seconds_ago <= 60:
                samples.append(
                    {
                        "secondsAgo": seconds_ago,
                        "x": x,
                        "y": y,
                        "z": z,
                    }
                )
        samples.sort(key=lambda entry: entry["secondsAgo"], reverse=True)
        return samples

    def _publish_current_telemetry(
        self,
        now: datetime,
        now_ts: float,
        connected: bool,
    ) -> None:
        self._last_telemetry_ts = now_ts
        last_dt = self._last_data_received_dt or now
        payload: Dict[str, Any] = {
            "sensorName": "ADXL345",
            "deviceInfo": self.config.device_info,
            "x": self._last_xyz[0],
            "y": self._last_xyz[1],
            "z": self._last_xyz[2],
            "velostat": self._last_velostat,
            "velostatOk": self._last_velostat_ok,
            "piezo": max(self._last_piezo, self._window_peak_piezo),
            "piezoOk": self._last_piezo_ok,
            "strapClosed": self._last_strap,
            "isConnected": connected,
            "isFallDetected": self._is_fall_active(now_ts) if connected else False,
            "lastDataReceived": _iso_utc(last_dt),
            "recentSamples": self._build_recent_samples(last_dt.timestamp()),
        }
        self.publisher.publish_telemetry(self.config.device_id, payload)
        self._window_peak_piezo = 0
        self._window_peak_velo_delta = 0

    def check_offline(self, now_utc: Optional[datetime] = None) -> bool:
        """Marks device disconnected in telemetry once serial silence exceeds offline_timeout_s."""
        if not self._connected or self._last_rx_ts is None:
            return False

        now = (now_utc or _utc_now()).astimezone(timezone.utc)
        now_ts = now.timestamp()
        if (now_ts - self._last_rx_ts) < self.config.offline_timeout_s:
            return False

        self._connected = False
        self._publish_current_telemetry(now=now, now_ts=now_ts, connected=False)
        return True
