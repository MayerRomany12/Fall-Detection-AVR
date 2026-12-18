"""Binary 18-byte UART V4 frame codec matching ATmega32A Communication_Manager.c."""

from __future__ import annotations

import struct
from dataclasses import dataclass
from typing import List, Union

from .config import RAW_TO_MS2

FRAME_LEN: int = 18
SYNC_BYTES: bytes = b"\xA5\x5A"

TYPE_SAMPLE: int = 1
TYPE_EVENT: int = 2

STATE_NORMAL: int = 0
STATE_SUSPECTED: int = 1
STATE_CONFIRMED: int = 2
STATE_ALERT: int = 3

_SAMPLE_STRUCT = struct.Struct("<BBBIhhhHBB")  # 17 bytes (bytes 0..16)
_EVENT_STRUCT = struct.Struct("<BBBII6s")      # 17 bytes (bytes 0..16)
_SAMPLE_PAYLOAD_STRUCT = struct.Struct("<hhhHBB")
_EVENT_PAYLOAD_STRUCT = struct.Struct("<I6s")


@dataclass(frozen=True)
class SampleFrame:
    """Decoded Type 1 telemetry frame (18-byte binary V4 format)."""

    ms: int
    x_raw: int
    y_raw: int
    z_raw: int
    pressure: int = 0
    piezo_q: int = 0
    state: int = STATE_NORMAL
    strap: bool = True
    acc_ok: bool = True
    pressure_ok: bool = False
    piezo_ok: bool = False

    @property
    def x_ms2(self) -> float:
        return round(self.x_raw * RAW_TO_MS2, 2)

    @property
    def y_ms2(self) -> float:
        return round(self.y_raw * RAW_TO_MS2, 2)

    @property
    def z_ms2(self) -> float:
        return round(self.z_raw * RAW_TO_MS2, 2)


@dataclass(frozen=True)
class EventFrame:
    """Decoded Type 2 confirmed fall event frame (18-byte binary V4 format)."""

    ms: int
    event_id: int


DecodedFrame = Union[SampleFrame, EventFrame]


def compute_xor(frame_slice: bytes | bytearray) -> int:
    """Computes the 8-bit XOR checksum across frame bytes[2..16]."""
    checksum = 0
    for byte in frame_slice:
        checksum ^= byte
    return checksum & 0xFF


def encode_sample_frame(sample: SampleFrame) -> bytes:
    """Serializes a SampleFrame into an exact 18-byte V4 wire packet."""
    flags = (
        (sample.state & 0x03)
        | (0x04 if sample.strap else 0)
        | (0x08 if sample.acc_ok else 0)
        | (0x10 if sample.pressure_ok else 0)
        | (0x20 if sample.piezo_ok else 0)
    )
    head = _SAMPLE_STRUCT.pack(
        SYNC_BYTES[0],
        SYNC_BYTES[1],
        TYPE_SAMPLE,
        sample.ms & 0xFFFFFFFF,
        sample.x_raw,
        sample.y_raw,
        sample.z_raw,
        sample.pressure & 0xFFFF,
        sample.piezo_q & 0xFF,
        flags & 0xFF,
    )
    return head + bytes((compute_xor(head[2:17]),))


def encode_event_frame(event: EventFrame) -> bytes:
    """Serializes an EventFrame into an exact 18-byte V4 wire packet."""
    head = _EVENT_STRUCT.pack(
        SYNC_BYTES[0],
        SYNC_BYTES[1],
        TYPE_EVENT,
        event.ms & 0xFFFFFFFF,
        event.event_id & 0xFFFFFFFF,
        b"\x00" * 6,
    )
    return head + bytes((compute_xor(head[2:17]),))


def decode_frame(raw: bytes | bytearray) -> DecodedFrame:
    """Decodes and validates a single 18-byte V4 binary UART frame."""
    if len(raw) != FRAME_LEN:
        raise ValueError(f"Expected {FRAME_LEN} bytes, got {len(raw)}.")
    if raw[0:2] != SYNC_BYTES:
        raise ValueError("Invalid frame sync bytes; expected 0xA5 0x5A.")
    expected_crc = compute_xor(raw[2:17])
    if raw[17] != expected_crc:
        raise ValueError(
            f"Checksum mismatch: got 0x{raw[17]:02X}, expected 0x{expected_crc:02X}."
        )

    frame_type = raw[2]
    ms = int.from_bytes(raw[3:7], "little", signed=False)

    if frame_type == TYPE_SAMPLE:
        x_raw, y_raw, z_raw, pressure, piezo_q, flags = (
            _SAMPLE_PAYLOAD_STRUCT.unpack_from(raw, 7)
        )
        return SampleFrame(
            ms=ms,
            x_raw=x_raw,
            y_raw=y_raw,
            z_raw=z_raw,
            pressure=pressure,
            piezo_q=piezo_q,
            state=flags & 0x03,
            strap=bool(flags & 0x04),
            acc_ok=bool(flags & 0x08),
            pressure_ok=bool(flags & 0x10),
            piezo_ok=bool(flags & 0x20),
        )

    if frame_type == TYPE_EVENT:
        event_id, _reserved = _EVENT_PAYLOAD_STRUCT.unpack_from(raw, 7)
        return EventFrame(ms=ms, event_id=event_id)

    raise ValueError(f"Unsupported V4 frame type: {frame_type}.")


def format_rx_advisory(is_fall: bool, probability: float) -> bytes:
    """Formats the 6-byte AI advisory packet expected by ATmega32A Comm_ReceiveTimed."""
    confidence = max(0, min(100, int(round(probability * 100))))
    tag = "F" if is_fall else "N"
    return f"A{tag}{confidence:03d}\n".encode("ascii")


class V4StreamDecoder:
    """Incremental streaming parser with sync-byte alignment and XOR recovery."""

    def __init__(self) -> None:
        self._buf = bytearray()
        self.frames_ok: int = 0
        self.bad_crc: int = 0
        self.resync_bytes: int = 0

    def feed(self, chunk: bytes) -> List[DecodedFrame]:
        """Consumes raw serial bytes and returns all valid decoded frames found."""
        if not chunk:
            return []

        self._buf.extend(chunk)
        decoded: List[DecodedFrame] = []

        while len(self._buf) >= FRAME_LEN:
            sync_index = self._buf.find(SYNC_BYTES)
            if sync_index == -1:
                # Preserve trailing 0xA5 in case 0x5A starts the next chunk.
                keep = 1 if self._buf.endswith(b"\xA5") else 0
                discard = len(self._buf) - keep
                if discard > 0:
                    del self._buf[:discard]
                    self.resync_bytes += discard
                break

            if sync_index > 0:
                del self._buf[:sync_index]
                self.resync_bytes += sync_index

            if len(self._buf) < FRAME_LEN:
                break

            candidate = bytes(self._buf[:FRAME_LEN])
            try:
                frame = decode_frame(candidate)
            except ValueError:
                self.bad_crc += 1
                # Drop ONLY 1 byte so an embedded 0xA5 0x5A inside noise is never skipped.
                del self._buf[:1]
                self.resync_bytes += 1
                continue

            del self._buf[:FRAME_LEN]
            self.frames_ok += 1
            decoded.append(frame)

        return decoded
