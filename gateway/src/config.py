"""Configuration, unit conversion constants, and axis mapping for the gateway."""

from __future__ import annotations

import os
from dataclasses import dataclass, field
from typing import Tuple

GRAVITY_MS2: float = 9.80665
COUNTS_PER_G: float = 256.0
RAW_TO_MS2: float = GRAVITY_MS2 / COUNTS_PER_G

VALID_FUSION_MODES: Tuple[str, ...] = ("or", "ai_only", "mcu_only", "and")


@dataclass(frozen=True)
class AxisMapping:
    """Maps sensor axes (x, y, z) to the target coordinate orientation."""

    order: Tuple[int, int, int] = (0, 1, 2)
    signs: Tuple[float, float, float] = (1.0, 1.0, 1.0)
    spec: str = "x,y,z"

    def apply(self, x: float, y: float, z: float) -> Tuple[float, float, float]:
        values = (x, y, z)
        return (
            values[self.order[0]] * self.signs[0],
            values[self.order[1]] * self.signs[1],
            values[self.order[2]] * self.signs[2],
        )


def parse_axis_map(spec: str) -> AxisMapping:
    """Parses axis map specs such as 'x,y,z', '-y,x,z', or 'x,-z,y'."""
    raw_tokens = [token.strip().lower() for token in spec.split(",")]
    if len(raw_tokens) != 3:
        raise ValueError(
            f"Axis map '{spec}' must contain exactly 3 comma-separated axes."
        )

    axis_to_index = {"x": 0, "y": 1, "z": 2}
    order: list[int] = []
    signs: list[float] = []
    seen: set[str] = set()

    for token in raw_tokens:
        if not token:
            raise ValueError(f"Invalid empty axis token in '{spec}'.")
        sign = 1.0
        axis = token
        if token[0] in ("+", "-"):
            sign = -1.0 if token[0] == "-" else 1.0
            axis = token[1:]
        if axis not in axis_to_index or axis in seen:
            raise ValueError(
                f"Axis map '{spec}' must use each of x, y, z exactly once."
            )
        seen.add(axis)
        order.append(axis_to_index[axis])
        signs.append(sign)

    return AxisMapping(
        order=(order[0], order[1], order[2]),
        signs=(signs[0], signs[1], signs[2]),
        spec=",".join(raw_tokens),
    )


@dataclass(frozen=True)
class GatewayConfig:
    """Runtime settings for telemetry publishing, UART serial, and fall fusion."""

    device_id: str = "device_001"
    owner_uid: str | None = None
    device_info: str = "Wearable Node • ATmega32 + ADXL345 (UART Gateway)"
    serial_port: str = "COM5"
    serial_baud: int = 9600
    fusion_mode: str = "or"
    axis_map: AxisMapping = field(default_factory=AxisMapping)
    offline_timeout_s: float = 8.0
    telemetry_interval_s: float = 1.0
    cooldown_s: float = 10.0
    tabletop_shake: bool = False
    tabletop_delta_ms2: float = 10.0
    require_support: bool = False
    velostat_delta: int = 60
    piezo_threshold: int = 24
    fusion_window_s: float = 2.5

    def __post_init__(self) -> None:
        if self.fusion_mode not in VALID_FUSION_MODES:
            raise ValueError(
                f"Unsupported fusion_mode '{self.fusion_mode}'. "
                f"Expected one of {VALID_FUSION_MODES}."
            )
        if self.serial_baud <= 0:
            raise ValueError("serial_baud must be positive.")
        if self.telemetry_interval_s <= 0:
            raise ValueError("telemetry_interval_s must be positive.")
        if self.offline_timeout_s <= 0:
            raise ValueError("offline_timeout_s must be positive.")
        if self.cooldown_s < 0:
            raise ValueError("cooldown_s cannot be negative.")
        if self.tabletop_delta_ms2 <= 0:
            raise ValueError("tabletop_delta_ms2 must be positive.")
        if self.velostat_delta <= 0:
            raise ValueError("velostat_delta must be positive.")
        if self.piezo_threshold <= 0:
            raise ValueError("piezo_threshold must be positive.")
        if self.fusion_window_s <= 0:
            raise ValueError("fusion_window_s must be positive.")

    @classmethod
    def from_env(cls) -> "GatewayConfig":
        """Loads configuration overrides from environment variables."""
        owner = os.getenv("GATEWAY_OWNER_UID", "").strip() or None
        axis_spec = os.getenv("GATEWAY_AXIS_MAP", "x,y,z")
        return cls(
            device_id=os.getenv("GATEWAY_DEVICE_ID", "device_001").strip()
            or "device_001",
            owner_uid=owner,
            device_info=os.getenv(
                "GATEWAY_DEVICE_INFO",
                "Wearable Node • ATmega32 + ADXL345 (UART Gateway)",
            ).strip(),
            serial_port=os.getenv("GATEWAY_SERIAL_PORT", "COM5").strip() or "COM5",
            serial_baud=int(os.getenv("GATEWAY_SERIAL_BAUD", "9600")),
            fusion_mode=os.getenv("GATEWAY_FUSION_MODE", "or").strip().lower(),
            axis_map=parse_axis_map(axis_spec),
            offline_timeout_s=float(os.getenv("GATEWAY_OFFLINE_TIMEOUT_S", "8.0")),
            telemetry_interval_s=float(
                os.getenv("GATEWAY_TELEMETRY_INTERVAL_S", "1.0")
            ),
            cooldown_s=float(os.getenv("GATEWAY_COOLDOWN_S", "10.0")),
            tabletop_shake=os.getenv("GATEWAY_TABLETOP_SHAKE", "").strip().lower()
            in ("1", "true", "yes"),
            tabletop_delta_ms2=float(
                os.getenv("GATEWAY_TABLETOP_DELTA_MS2", "10.0")
            ),
            require_support=os.getenv("GATEWAY_REQUIRE_SUPPORT", "").strip().lower()
            in ("1", "true", "yes"),
            velostat_delta=int(os.getenv("GATEWAY_VELOSTAT_DELTA", "60")),
            piezo_threshold=int(os.getenv("GATEWAY_PIEZO_THRESHOLD", "24")),
        )
