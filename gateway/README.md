# Fall Detection Python Gateway (`gateway/`)

Bridges the **ATmega32A V4 Binary UART** stream (`9600 8N1`, 18-byte `0xA5 0x5A` frames), the pretrained pure-NumPy **Transformer ML model** (`fall_detection_ai/`), and **Firebase Cloud Firestore** (plus optional zero-cost local SMTP emergency email dispatch capped at **3** contacts).

## Installation

```bash
pip install -r gateway/requirements.txt
```

*(Note: offline simulations and unit tests run with `numpy` alone; `pyserial` and `firebase-admin` are imported lazily when using `--port` or `--publisher firestore`.)*

## Usage

### 1. Replay Real SisFall Recordings (No Hardware Needed)
```bash
python gateway/main.py --replay-sisfall fall_detection_ai/samples/F05_SA03_R01.txt
python gateway/main.py --replay-sisfall fall_detection_ai/samples/D01_SA03_R01.txt
```

### 2. Synthetic AVR V4 Binary Stream (Tests `Type 1` + `Type 2` Fusion)
```bash
python gateway/main.py --simulate-v4 --verbose
```

### 3. Live Hardware + Firebase Firestore
1. Set `GOOGLE_APPLICATION_CREDENTIALS` to your Firebase Admin service-account JSON path (kept strictly outside this repository).
2. Run:
```bash
python gateway/main.py --port COM5 --baud 9600 --publisher firestore --device-id device_001 --owner-uid <UID> --send-advisory
```

### 4. Optional No-Blaze Local SMTP Email Fallback (Max 3 Recipients)
If Firebase Cloud Functions (`functions/`) are not deployed (e.g., Spark free plan), configure `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASSWORD`, and `SMTP_FROM_EMAIL` in your shell environment, then add `--enable-smtp-email`:
```bash
python gateway/main.py --port COM5 --publisher firestore --device-id device_001 --owner-uid <UID> --enable-smtp-email
```

## Run Tests
```bash
python -m unittest discover -s gateway/tests -v
```
