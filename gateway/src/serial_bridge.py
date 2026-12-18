"""Resilient UART serial loop for connecting physical ATmega32A hardware."""

from __future__ import annotations

import time
from typing import Optional

from .pipeline import FallGatewayPipeline
from .v4_protocol import V4StreamDecoder


def run_serial_loop(
    port: str,
    baud: int,
    pipeline: FallGatewayPipeline,
    send_advisory: bool = False,
) -> V4StreamDecoder:
    """Continuously reads V4 binary frames from USB-TTL serial with auto-reconnect."""
    # Lazy-import pyserial so offline simulations and tests run without hardware drivers.
    import serial

    decoder = V4StreamDecoder()
    print(f"Starting serial listener on {port} @ {baud} baud (Ctrl+C to stop)...")

    try:
        while True:
            try:
                with serial.Serial(port=port, baudrate=baud, timeout=0.5) as port_handle:
                    print(f"Connected to {port} @ {baud} baud.", flush=True)
                    port_handle.reset_input_buffer()

                    while True:
                        chunk = port_handle.read(64)
                        if not chunk:
                            if pipeline.check_offline():
                                print(
                                    "[WATCHDOG] Device marked disconnected due to serial timeout.",
                                    flush=True,
                                )
                            continue

                        for frame in decoder.feed(chunk):
                            advisory: Optional[bytes] = pipeline.process_frame(frame)
                            if send_advisory and advisory is not None:
                                port_handle.write(advisory)
                                port_handle.flush()
            except (serial.SerialException, OSError) as exc:
                pipeline.check_offline()
                print(
                    f"[SERIAL] {port} disconnected or unavailable ({exc}); retrying in 2s...",
                    flush=True,
                )
                time.sleep(2.0)
    except KeyboardInterrupt:
        print("\nSerial gateway stopped by user.")

    return decoder
