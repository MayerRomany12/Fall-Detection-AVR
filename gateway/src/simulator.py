"""Offline V4 binary stream generators for SisFall replay and synthetic testing."""

from __future__ import annotations

import time
from pathlib import Path
from typing import Iterator

from .v4_protocol import (
    STATE_ALERT,
    STATE_CONFIRMED,
    STATE_NORMAL,
    EventFrame,
    SampleFrame,
    encode_event_frame,
    encode_sample_frame,
)


def iter_sisfall_as_v4_bytes(
    path: str | Path,
    speed: float = 0.0,
) -> Iterator[bytes]:
    """Encodes a SisFall 200 Hz text file into 50 Hz 18-byte V4 SampleFrame packets."""
    source_path = Path(path)
    with source_path.open("r", encoding="utf-8") as handle:
        rows = [
            line.replace(";", "").strip().split(",")
            for line in handle
            if line.strip()
        ]

    # SisFall recordings run at 200 Hz; sample every 4th row for the 50 Hz model cadence.
    for index, cols in enumerate(rows[::4]):
        frame = SampleFrame(
            ms=index * 20,
            x_raw=int(cols[0]),
            y_raw=int(cols[1]),
            z_raw=int(cols[2]),
            pressure=120,
            piezo_q=10,
            state=STATE_NORMAL,
            strap=True,
            acc_ok=True,
            pressure_ok=True,
            piezo_ok=True,
        )
        yield encode_sample_frame(frame)
        if speed > 0:
            time.sleep(0.02 / speed)


def iter_synthetic_v4_bytes(speed: float = 0.0) -> Iterator[bytes]:
    """Generates a deterministic V4 binary sequence containing normal samples + 1 MCU fall event."""
    ms = 0
    # 3 seconds (150 frames @ 50 Hz) of resting vertical gravity (~256 counts = 9.81 m/s^2).
    for step_idx in range(150):
        z_jitter = 256 + ((step_idx % 5) - 2) * 2
        yield encode_sample_frame(
            SampleFrame(
                ms=ms,
                x_raw=4,
                y_raw=5,
                z_raw=z_jitter,
                pressure=240,
                piezo_q=12,
                state=STATE_NORMAL,
                strap=True,
                acc_ok=True,
                pressure_ok=True,
                piezo_ok=True,
            )
        )
        ms += 20
        if speed > 0:
            time.sleep(0.02 / speed)

    # Brief free-fall dip followed by strong impact spike (~18.42, -11.65, 4.30 m/s^2).
    spike_sequence = (
        (20, -15, 70),
        (120, -80, 45),
        (481, -304, 112),
        (210, -120, 140),
    )
    for ax, ay, az in spike_sequence:
        yield encode_sample_frame(
            SampleFrame(
                ms=ms,
                x_raw=ax,
                y_raw=ay,
                z_raw=az,
                pressure=420,
                piezo_q=85,
                state=STATE_CONFIRMED,
                strap=True,
                acc_ok=True,
                pressure_ok=True,
                piezo_ok=True,
            )
        )
        ms += 20
        if speed > 0:
            time.sleep(0.02 / speed)

    # Type 2 MCU confirmed fall event frame (no axes inside Type 2 payload).
    yield encode_event_frame(EventFrame(ms=ms, event_id=1))
    ms += 20

    # 2 seconds of post-fall stationary ALERT frames.
    for _ in range(100):
        yield encode_sample_frame(
            SampleFrame(
                ms=ms,
                x_raw=248,
                y_raw=18,
                z_raw=20,
                pressure=245,
                piezo_q=8,
                state=STATE_ALERT,
                strap=True,
                acc_ok=True,
                pressure_ok=True,
                piezo_ok=True,
            )
        )
        ms += 20
        if speed > 0:
            time.sleep(0.02 / speed)
