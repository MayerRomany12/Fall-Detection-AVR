# Fall Detection – UART V4 Protocol, ML Fusion & Firestore Schema Specification

This document is the single source of truth connecting the **ATmega32A + ADXL345 (`FallDetection_APP_V4_Final`)** firmware, the **Python Gateway + Transformer ML (`gateway/` & `fall_detection_ai/`)**, **Firebase (Cloud Firestore + Cloud Functions)**, and the **Flutter Application (`lib/`)**.

---

## 1. UART Serial Wire Protocol (ATmega32A V4 ↔ Python Gateway)

### Serial Port Parameters
- **Port & Bridge:** `CH340` USB-to-TTL on ATmega32A `PD0` (RX) and `PD1` (TX)
- **Framing:** `8N1` (8 data bits, no parity, 1 stop bit), **little-endian**
- **Baud Rate:** `9600` bps (`UART_BAUDRATE = 9600UL` in `MCAL/UART/UART_interface.h`)

### A. TX (ATmega32A → Python Gateway): Fixed 18-Byte Binary Frames

Every outgoing packet from `Communication_Manager.c` is strictly **18 bytes**:

| Offset | Size | Field | Description |
|---|---|---|---|
| `0..1` | 2 bytes | Sync Header | Fixed `0xA5`, `0x5A` |
| `2` | 1 byte | `type` | `1` = Sample Telemetry (~50 Hz), `2` = Confirmed Fall Event |
| `3..6` | 4 bytes | `ms` | `uint32` little-endian timestamp in milliseconds since AVR boot |
| `7..16` | 10 bytes | Payload | Depends on `type` (see below) |
| `17` | 1 byte | `checksum` | 8-bit XOR over `bytes[2..16]` (all 15 bytes between sync header and checksum) |

#### Frame `type == 1`: Sensor Sample (~50 Hz / 20 ms slot grid)
- `bytes[7..8]`: `int16 x_raw` — ADXL345 X-axis raw signed counts
- `bytes[9..10]`: `int16 y_raw` — ADXL345 Y-axis raw signed counts
- `bytes[11..12]`: `int16 z_raw` — ADXL345 Z-axis raw signed counts
- `bytes[13..14]`: `uint16 pressure` — Velostat ADC reading (`0..1023`)
- `byte[15]`: `uint8 piezo_q` — Quantized Piezo ADC (`piezo >> 2`)
- `byte[16]`: `flags` bitmask:
  - `bits 0..1`: MCU state (`0 = NORMAL`, `1 = SUSPECTED`, `2 = CONFIRMED`, `3 = ALERT`)
  - `bit 2` (`0x04`): `strap` closed flag (`1` = worn, `0` = open)
  - `bit 3` (`0x08`): `acc_ok` (`1` = valid ADXL345 read, `0` = invalid/timeout/out-of-range)
  - `bit 4` (`0x10`): `pressure_ok`
  - `bit 5` (`0x20`): `piezo_ok`

> **Invalid Accelerometer Guard:** When `acc_ok == 0`, the gateway MUST discard `(x_raw, y_raw, z_raw)` from ML inference and telemetry plots rather than forwarding `0, 0, 0` as live sensor values.

#### Frame `type == 2`: Confirmed MCU Fall Event
- `bytes[7..10]`: `uint32 event_id` — Per-boot monotonic counter (resets to `1` when MCU resets)
- `bytes[11..16]`: Reserved (`0x00`)

Because `type == 2` frames carry no `(x, y, z)` payload, the Python Gateway extracts the peak-magnitude `(x, y, z)` reading from its recent high-rate (`Type 1`) buffer and attaches it to the Firestore event's `sensorData`. When the MCU resets (`frame.ms < last_mcu_ms`), the gateway increments its boot session counter so per-boot `event_id` values never collide in Firestore.

### B. RX (Python Gateway → ATmega32A): Optional AI Advisory

ASCII command terminated by `\n` (6 bytes total), parsed by `Comm_ReceiveTimed` in `Communication_Manager.c`:
```text
AF<conf:03d>\n   (AI predicts Fall, confidence 000..100)
AN<conf:03d>\n   (AI predicts Normal, confidence 000..100)
```
Examples: `AF097\n`, `AN003\n`. Advisory only on ATmega32A (does not override or latch the MCU state machine).

---

## 2. Unit Conversion, ML Fusion & Hardware Calibration

### Physical Unit Conversion (`raw counts → m/s²`)
Both the AVR firmware (`APP/Algorithm.md`) and the Transformer ML pipeline (`fall_detection_ai/realtime.py`, `SCALE = 32 / 8192 * 9.80665`) use **`256 counts/g`**:

```python
GRAVITY_MS2 = 9.80665
COUNTS_PER_G = 256.0
RAW_TO_MS2 = GRAVITY_MS2 / COUNTS_PER_G  # == 32 / 8192 * 9.80665 ≈ 0.0383072 m/s²/count
value_ms2 = round(raw_count * RAW_TO_MS2, 2)
```
Resting stationary readings (`~256` counts along the vertical axis) convert to `~9.81 m/s²`, matching Flutter's `SensorReadingsCard`, `AccelerationChart`, and `AlertDetailsScreen`.

### ML Transformer Bridge (`fall_detection_ai/`)
- Uses the pretrained pure-NumPy Transformer (`fall_detection_ai/np_model.py` + `model_weights.npz` + `config.json`) without requiring TensorFlow at runtime.
- Parameters from `config.json`: `window = 200` samples (`4.0s @ 50 Hz`), `step = 10` samples (`0.2s`), `threshold = 0.95`, `consecutive = 1`.
- Supports configurable `AXIS_MAP` (default `"x,y,z"`) if physical board mounting differs from the SisFall waist orientation (`Y` pointing down, `Z` away from body).

### Fall Event Fusion Policy
- **Default (`or` mode with `10s` cooldown):** A `Fall Detected` event is emitted if **either** the ATmega32A emits a `Type 2` event frame **or** the AI Transformer triggers (`p > threshold`). Triggers occurring within `cooldown_s` (`10.0s`) of a previously emitted event are merged/suppressed to prevent duplicate Firestore events and duplicate emergency emails.
- Supported configurable modes: `or`, `ai_only`, `mcu_only`, `and`.

### Hardware Calibration Reminder (Before Physical Drop Testing)
- In `FallDetection_Firmware/HAL/ADXL345/ADXL345_program.c`, `ADXL345_DATA_FORMAT_VALUE` is currently configured as `0x08` (`±2g` range, saturates near `±511` counts). Coordinate with the embedded driver owner to switch `DATA_FORMAT` to **`0x0B` (`±16g` full-resolution, preserving `256 counts/g`)** so physical fall peaks (`> 2g`) match both the MCU `IMPACT = 500` logic and the AI Transformer's SisFall training range.

---

## 3. Cloud Firestore Schema

### Collection: `users/{uid}`
Stores authenticated caregiver/wearable owner profile and linked hardware device.

```json
{
  "id": "firebase_auth_uid",
  "fullName": "Ahmed Hassan",
  "email": "ahmed.hassan@example.com",
  "linkedDeviceId": "device_001"
}
```

### Subcollection: `users/{uid}/contacts/{contactId}`
Emergency email recipients owned by `{uid}` (no separate login required, **maximum 3 contacts per user**).

```json
{
  "id": "contact_doc_id",
  "name": "Mona Hassan",
  "email": "mona.hassan@example.com"
}
```

### Collection: `devices/{deviceId}`
Maps a physical ATmega32 wearable node to its owner account (`ownerUid`).

```json
{
  "deviceId": "device_001",
  "ownerUid": "firebase_auth_uid",
  "sensorName": "ADXL345",
  "deviceInfo": "Wearable Node • ATmega32 + ADXL345 (UART Gateway)"
}
```

### Document: `devices/{deviceId}/telemetry/latest`
Updated periodically (~`1 Hz`) by the Python Gateway from valid `Type 1` frames and on offline transitions (`isConnected = false`).

```json
{
  "sensorName": "ADXL345",
  "deviceInfo": "Wearable Node • ATmega32 + ADXL345 (UART Gateway)",
  "x": 0.14,
  "y": 0.22,
  "z": 9.79,
  "isConnected": true,
  "isFallDetected": false,
  "lastDataReceived": "<Firestore Timestamp (UTC)>",
  "recentSamples": [
    {
      "secondsAgo": 60,
      "x": 0.12,
      "y": 0.18,
      "z": 9.80
    }
  ]
}
```

> **Status Safety Rule (Enforced in `SensorModel.resolveStatus`):**  
> Flutter shows `Normal` **only** when `isConnected == true`, `lastDataReceived` is within `60` seconds of `now`, and `isFallDetected == false`. Otherwise it displays `No Recent Data` (or `Fall Detected`).

### Collection: `fallEvents/{eventId}`
Contains **exclusively** confirmed `Fall Detected` events (never device connect/disconnect logs). Uses collision-safe ID `{deviceId}_b{bootSession}_e{eventCounter}_{epochSec}`.

```json
{
  "id": "device_001_b1_e1_1797350000",
  "deviceId": "device_001",
  "ownerUid": "firebase_auth_uid",
  "eventType": "Fall Detected",
  "timestamp": "<Firestore Timestamp (UTC)>",
  "status": "needsAttention",
  "reviewedAt": null,
  "deviceInfo": "Wearable Node • ATmega32 / ADXL345",
  "sensorData": {
    "sensorName": "ADXL345",
    "x": 18.42,
    "y": -11.65,
    "z": 4.30
  },
  "triggerSource": "mcu+ai",
  "aiProbability": 0.968,
  "emailDeliveryStatus": "pending",
  "notifiedCount": 0
}
```

- Valid values for `status`: `"needsAttention"` | `"reviewed"`.
- Valid values for `triggerSource`: `"mcu"` | `"ai"` | `"mcu+ai"`.
- Valid values for `emailDeliveryStatus`: `"pending"` | `"sending"` | `"sent"` | `"partial_failed"` | `"failed"` | `"no_contacts"` (updated solely by trusted backend/Cloud Function).

---

## 4. Trusted Emergency Email Notifications (Max 3 Recipients)

Emergency email dispatch is strictly handled outside Flutter so SMTP/API credentials never ship inside the mobile app:

1. **Primary Cloud Path (`functions/src/index.ts`):**
   - Firestore `onDocumentCreated("fallEvents/{eventId}")` trigger acquires a transactional lock (`pending → sending`) to prevent duplicate emails across retries.
   - Reads up to **3** emergency contacts from `users/{ownerUid}/contacts` (`.limit(3)`), dispatches branded alerts via Nodemailer with credentials stored in Firebase Secret Manager, and updates `emailDeliveryStatus` (`sent` | `partial_failed` | `failed` | `no_contacts`), `notifiedCount`, and `emailAttemptedAt`.
2. **Zero-Cost Local/Demo Fallback (`gateway/src/email_notifier.py`):**
   - Opt-in (`--enable-smtp-email`) SMTP dispatch in the Python Gateway (stdlib `smtplib` + `EmailMessage`) for environments without Firebase Blaze Cloud Functions.
   - Enforces the same **3-recipient cap**, in-process `event_id` deduplication, and `emailDeliveryStatus` updates when using `--publisher firestore`.
