# 3. Source Code Organization & Complete Build Instructions

**Git Repository:** `https://github.com/MayerRomany12/Fall-Detection-AVR.git` (`main` branch, latest verified commit `f511af9`)

---

## 3.1 Organized Source Tree

### A. Embedded Firmware (`FallDetection_APP_V4_Final/FallDetection_Firmware/`)

```text
FallDetection_Firmware/
├── FallDetection_Firmware.cproj        # Microchip Studio 7 AVR/GNU C project file
├── main.c                              # System entry: APP_Reset(), TIMER0_Init(), HW_Init(), sei(), HW_Task()
├── MCAL/                               # Microcontroller Abstraction Layer (Interrupt-Driven)
│   ├── ADC/
│   │   ├── ADC_interface.h             # 10-bit ADC channel & non-blocking API
│   │   └── ADC_program.c               # AVCC ref, /128 prescaler, ISR(ADC_vect)
│   ├── DIO/
│   │   ├── DIO_interface.h             # Port/Pin direction, value & pull-up API
│   │   └── DIO_program.c               # Atomic ATmega32A DDRA..DDRD / PORT / PIN access
│   ├── TIMER/
│   │   ├── TIMER_interface.h           # 1 ms system tick counter API
│   │   └── TIMER_program.c             # Timer0 CTC (OCR0=249, /64), ISR(TIMER0_COMP_vect)
│   ├── TWI/
│   │   ├── TWI_interface.h             # Async I2C master read/write status API
│   │   └── TWI_program.c               # 100 kHz I2C state machine inside ISR(TWI_vect)
│   └── UART/
│       ├── UART_interface.h            # 9600 8N1 TX/RX API + sticky overflow flag
│       └── UART_program.c              # Non-blocking UDRE TX + 16-byte RX ring buffer ISR(USART_RXC_vect)
├── HAL/                                # Hardware Abstraction Layer
│   ├── ADXL345/                        # I2C driver (0x53, DATA_FORMAT=0x0B ±16g full-res)
│   ├── BUZZER/                         # Digital output buzzer control on PC5
│   ├── LCD/                            # 4-bit HD44780 driver on PA1-PA6 (Timer0 FSM, no _delay_ms)
│   ├── MICROSWITCH/                    # PB3 strap/acknowledgement switch HAL
│   ├── PIEZO/                          # ADC7 vibration impact wrapper
│   └── VELOSTAT/                       # ADC0 pressure sensor wrapper
├── APP/                                # Real-Time Application Layer (50 Hz)
│   ├── APP_config.h                    # System constants, deadlines, thresholds & mode flags
│   ├── APP_types.h                     # SensorData, Features, State & Event types
│   ├── Board_Config.h                  # Eta32-MINI pinout, inverted strap polarity & buzzer enable
│   ├── APP_Scheduler.c/.h              # Coordinates acquisition -> features -> state -> alerts -> comm
│   ├── Hardware_Adapter.c/.h           # 20 ms slot scheduler, timeouts, latched AI alert & AN100 clear
│   ├── Sensor_Acquisition.c/.h         # Non-blocking sensor sample validation
│   ├── Feature_Extraction.c/.h         # Integer vector magnitude, delta & axis distance
│   ├── Fall_Detection.c/.h             # Impact/Low-G/Support + Orientation + Stillness checks
│   ├── State_Machine.c/.h              # NORMAL -> SUSPECTED -> CONFIRMED -> ALERT state machine
│   ├── Alert_Manager.c/.h              # Drives red LED/buzzer alert state & warning indicator
│   ├── Event_Manager.c/.h              # Deduplicated fall event ID generator
│   └── Communication_Manager.c/.h      # V4 18-byte binary TX (0xA55A + XOR CRC) & AFxxx/AN100 RX parser
├── DOCS/                               # Architecture, UART V4 spec & acceptance reports
└── TEST/                               # Host verification suites & vector comparison baselines
```

### B. Host AI Gateway, ML Model & Flutter App (`gateway/`, `fall_detection_ai/`, `lib/`)

- **`fall_detection_ai/`**: `np_model.py` (pure-NumPy Transformer), `model_weights.npz`, `config.json` (threshold `0.95`, window `200`, `8,464` params), `fall_detection.ipynb`, `confusion_matrix.png`, `examples.png`.
- **`gateway/`**:
  - `main.py` — CLI entry point & runtime configuration.
  - `src/v4_protocol.py` — 18-byte V4 binary frame stream decoder (`SampleFrame`, `EventFrame`) & `AFxxx`/`AN100` formatter.
  - `src/ml_bridge.py` — Sliding-window bridge feeding `np_model.py`.
  - `src/pipeline.py` — Axis mapping (`x,-z,y`), adaptive Velostat baseline, Piezo/Velostat support fusion, OR-fusion deduplication, and bidirectional `Mark as Reviewed` / `Microswitch` clear sync.
  - `src/publishers.py` — Non-blocking Firestore telemetry worker, `fallEvents` creator, FCM push sender, and `mark_event_reviewed` async updater.
  - `src/email_notifier.py` — Gmail SMTP HTML alert dispatcher (up to 3 contacts).
  - `src/serial_bridge.py` — Resilient pyserial loop with auto-reconnect and UART TX flush.
  - `tests/test_gateway.py` — 17 unit & integration tests (SisFall replay, V4 codec, tabletop fusion, Velostat hysteresis, microswitch clear).
- **`lib/`**: Flutter Android mobile application (`auth_service.dart`, `telemetry_service.dart`, `fall_events_service.dart`, `contacts_service.dart`, `notification_service.dart`, `live_screen_connectors.dart`, `sensor_readings_card.dart`, `acceleration_chart.dart`).

---

## 3.2 Firmware Build & Flash Instructions (ATmega32A)

### Option A: Microchip Studio 7 GUI
1. Open `FallDetection_APP_V4_Final/FallDetection_Firmware.atsln` in **Microchip Studio 7**.
2. Select target **ATmega32A**, configuration **Debug**, CPU frequency `-DF_CPU=16000000UL`.
3. Choose **Build → Rebuild Solution** (`Ctrl+Alt+F7`).
4. Output hex is written to `FallDetection_Firmware/Debug/FallDetection_Firmware.hex`.

### Option B: Command-Line Build (`make.exe` + `avr-gcc 5.4.0`)
```powershell
$env:PATH = "C:\Program Files (x86)\Atmel\Studio\7.0\toolchain\avr8\avr8-gnu-toolchain\bin;" + $env:PATH
Set-Location "c:\Users\Mayer_R\Downloads\FallDetection_APP_V4_Final\FallDetection_Firmware\Debug"
& "C:\Program Files (x86)\Atmel\Studio\7.0\shellutils\make.exe" clean all
```
**Verified Clean Build Output:**
```text
text: 10,472 bytes | data: 96 bytes | bss: 384 bytes | total: 10,952 bytes
Output: FallDetection_Firmware.hex
```

### Flashing onto Eta32-MINI via Eta-Burn
1. Connect the Eta32-MINI board via USB (stop any active COM3 Gateway process first so the port is free).
2. Open **Eta-Burn**, select **MCU: ATmega32**, load `Debug/FallDetection_Firmware.hex`, and click **Auto Program / Flash**.
3. Ensure fuses are set to **16 MHz External Crystal** with **JTAG Disabled (`JTAGEN = 1`)** so `PC5` drives the buzzer.

---

## 3.3 Host AI Gateway Setup & Execution

### Prerequisites & Dependencies
Use **Anaconda Python 3.13** (`numpy`, `pyserial>=3.5`, `firebase-admin>=6.5`):
```powershell
& "C:\Users\Mayer_R\anaconda3\python.exe" -m pip install -r gateway/requirements.txt
```

### Credentials Security Pattern
Store credentials **outside** the git repository (e.g., `C:\keys\fall-detection-admin.json` and `C:\keys\smtp-config.ps1`). Never place service account keys or SMTP app passwords inside tracked folders.

### Running Unit & Integration Tests
```powershell
Set-Location "C:\Users\Mayer_R\Downloads\Fall-Detection-AVR"
& "C:\Users\Mayer_R\anaconda3\python.exe" -m unittest discover -s gateway/tests -v
```

### Running the Live Hardware Gateway
```powershell
Set-Location "C:\Users\Mayer_R\Downloads\Fall-Detection-AVR"
.\run_live_gateway.ps1
```
Key active flags in `run_live_gateway.ps1`:
- `--port COM3 --baud 9600` — connects to Eta32-MINI CH340 USB-UART.
- `--axis-map x,-z,y` — maps flat horizontal tabletop PCB axes to the SisFall waist model frame.
- `--tabletop-shake --require-support` — requires `ADXL345` acceleration spike paired with `Velostat` (`delta >= 60`) or `Piezo` (`>= 24`) within `2.5s` while strap switch is closed.
- `--publisher firestore --send-advisory --enable-smtp-email` — syncs Firestore telemetry, FCM push, Gmail alerts, and sends `AFxxx`/`AN100` back over UART.

---

## 3.4 Flutter Android Mobile App Build & Test Instructions

```powershell
Set-Location "C:\Users\Mayer_R\Downloads\Fall-Detection-AVR"
flutter pub get
flutter test
flutter build apk --release
```
- **Verified Flutter Test Result:** `31/31` unit and widget tests passing.
- **Release APK Output:** `build/app/outputs/flutter-apk/app-release.apk`.
- Install onto Android phone via USB debugging (`flutter install` or `adb push build/app/outputs/flutter-apk/app-release.apk /sdcard/Download/FallDetection.apk`).
