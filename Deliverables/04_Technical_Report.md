# 4. Technical Report — Embedded Fall Detection & AI Alerting System

## 4.1 Executive Summary & System Design
This project implements a closed-loop, real-time **Smart Wearable Fall Detection System** combining an interrupt-driven **ATmega32A** edge node (`Eta32-MINI` @ `16 MHz`), a **Python Host AI Gateway** running a pretrained **Transformer Deep Learning model**, **Firebase Cloud** services (Firestore + FCM Push + Gmail SMTP), and a cross-platform **Flutter** mobile application.

### Architectural Pattern: Edge-to-Host Hybrid AI Offloading
- **Edge Node (ATmega32A):** Handles deterministic `50 Hz` (`20 ms`) acquisition of 4 sensors (`ADXL345`, `Velostat`, `Piezo`, `Microswitch`), executes a local fail-safe state machine (`NORMAL → SUSPECTED → CONFIRMED → ALERT`), streams 18-byte CRC-protected binary frames over UART (`9600 bps`), and drives the local `16x2 LCD` and `Active Buzzer`.
- **Host AI Gateway (Python):** Decodes binary V4 frames, runs sliding-window inference using a pure-NumPy Transformer (`fall_detection_ai/np_model.py`), performs multi-sensor confirmation (`ADXL345` + `Velostat`/`Piezo` + `Strap`), fuses edge and AI decisions (`OR Fusion` with deduplication), dispatches Firestore/FCM/SMTP alerts asynchronously, and sends closed-loop feedback commands (`AFxxx\n` to trigger alarm, `AN100\n` to clear) back to the ATmega32A over UART RX.
- **Bidirectional Alert Closure:** Once an alert latches (`isFallDetected = true` + buzzer active), it remains latched until cleared either by tapping **`Mark as Reviewed`** in the Flutter mobile app **or** pressing the **physical microswitch (`PB3`)** on the board—keeping hardware, Firestore, and mobile UI fully synchronized.

---

## 4.2 Component Selection & Technical Justification

| Component | Selection | Engineering Justification |
|---|---|---|
| **MCU** | **ATmega32A-PU (16 MHz)** | Meets course AVR specification (`32 KB Flash`, `2 KB SRAM`) with hardware `TWI`, `10-bit ADC`, `TIMER0`, and `USART` supporting full interrupt-driven acquisition. |
| **Accelerometer** | **ADXL345 (I2C, ±16g)** | Digital `13-bit` full-resolution output (`3.9 mg/LSB`) covers high-G fall impacts (`>3g`) without saturation unlike ±2g/±4g modes. |
| **Secondary Sensors** | **Velostat FSR + Piezo Disc** | Reduces false positives when shaking or handling the device casually; impact/pressure confirmation eliminates single-sensor motion triggers. |
| **Strap / Ack Switch** | **Microswitch (`PB3`)** | Serves dual role: verifies wearable strap closure and acts as an immediate physical "I'm OK / Clear Alert" button that syncs to the cloud app. |
| **AI Runtime** | **Pure NumPy Transformer (`np_model.py`)** | Exact numerical match (`~1e-6`) to Keras model (`fall_transformer.keras`) with zero TensorFlow runtime dependency, low CPU latency, and `8,464` parameters. |
| **Cloud & Mobile** | **Firebase + Flutter + SMTP** | Sub-second Firestore real-time streams, background FCM Android push notifications, and reliable Gmail SMTP emails without requiring paid Firebase Cloud Functions plans. |

---

## 4.3 Engineering Calculations

### 1. Timer0 1 ms System Tick (`TIMER_program.c`)
- Mode: CTC (`WGM01 = 1`), Crystal $F_{\text{CPU}} = 16{,}000{,}000\text{ Hz}$, Prescaler $N = 64$, Compare Register $\text{OCR0} = 249$:
$$f_{\text{tick}} = \frac{F_{\text{CPU}}}{N \times (\text{OCR0} + 1)} = \frac{16{,}000{,}000}{64 \times (249 + 1)} = \frac{16{,}000{,}000}{16{,}000} = 1000\text{ Hz} \implies T_{\text{tick}} = 1.000\text{ ms}$$
- Sample period: `SAMPLE_MS = 20u` $\implies f_s = \frac{1000}{20} = 50\text{ Hz}$.

### 2. ADC Clock & Conversion Time (`ADC_program.c`)
- Prescaler $N_{\text{ADC}} = 128$ (`ADPS2:0 = 111`):
$$f_{\text{ADC}} = \frac{16{,}000{,}000}{128} = 125\text{ kHz}$$
  *(Inside AVR datasheet optimal 10-bit resolution band of `50–200 kHz`.)*
- Standard 13-cycle conversion time:
$$T_{\text{conv}} = \frac{13}{125{,}000\text{ Hz}} = 104\text{ }\mu\text{s}$$
- Easily meets the `HW_ADC_TIMEOUT_MS = 5 ms` per-sensor deadline (`ADC0` Velostat + `ADC7` Piezo = `208 µs` total conversion time vs `20 ms` slot).

### 3. TWI / I2C Bit Rate (`TWI_program.c`)
- `TWSR` prescaler bits `TWPS1:0 = 00` ($\text{Prescaler} = 1$), `TWBR = 72`:
$$f_{\text{SCL}} = \frac{F_{\text{CPU}}}{16 + 2 \times \text{TWBR} \times 4^{\text{TWPS}}} = \frac{16{,}000{,}000}{16 + 2 \times 72 \times 1} = \frac{16{,}000{,}000}{160} = 100{,}000\text{ Hz} = 100\text{ kHz}$$
- A 6-byte `ADXL345` register burst (`DATAX0..DATAZ1`) transfers ~10 I2C byte frames ($\approx 900\text{ }\mu\text{s}$ at `100 kHz`), fitting comfortably inside `HW_ACC_TIMEOUT_MS = 8 ms`.

### 4. UART Baud Rate Accuracy & Bandwidth Budget (`UART_program.c`)
- Normal speed (`U2X = 0`), target `UART_BAUDRATE = 9600`:
$$\text{UBRR} = \frac{16{,}000{,}000}{16 \times 9600} - 1 = 103.167 \approx 103$$
$$\text{Actual Baud} = \frac{16{,}000{,}000}{16 \times (103 + 1)} = 9615.38\text{ bps} \quad (\text{Error} = +0.16\% \ll 2.0\% \text{ tolerance})$$
- Telemetry bandwidth utilization at `50 Hz` (`18 bytes/frame`, `10 bits/byte` 8N1):
$$\text{Throughput} = 18 \times 10 \times 50 = 9{,}000\text{ bps} \implies \text{Link Utilization} = \frac{9{,}000}{9{,}600} = 93.75\%$$

### 5. ADXL345 Sensitivity & Physical Scaling (`ADXL345_program.c`, `config.py`)
- `DATA_FORMAT = 0x0B` (`FULL_RES = 1`, `Range = ±16g`, `13-bit`):
$$\text{Scale} = 3.9\text{ mg/LSB} = \frac{9.80665}{256}\text{ m/s}^2/\text{LSB} \approx 0.03831\text{ m/s}^2/\text{LSB}$$
  (Configured in `gateway/src/config.py` as `9.80665 / 256.0`).

### 6. ATmega32A Memory Utilization (Post-Cleanup Release Build)
- **Flash Program Memory:** `10,472 (text) + 96 (data) = 10,568 bytes` out of `32,768 bytes` (**`32.25%`** used).
- **SRAM Static Memory:** `96 (data) + 384 (bss) = 480 bytes` out of `2,048 bytes` (**`23.44%`** used; leaves `1,568 bytes` free for call stack & locals).

---

## 4.4 Software Architecture & Protocol Details

### Binary V4 UART Framing (`Communication_Manager.c` & `v4_protocol.py`)
Every `20 ms`, the ATmega32A transmits an **18-byte fixed-length frame**:

- **Header:** `0xA5, 0x5A` (2 bytes)
- **Type:** `1` = `SampleFrame` (real-time telemetry), `2` = `EventFrame` (confirmed MCU fall queued in 4-slot FIFO)
- **Sample Payload:** `ms` (`uint32`), `x, y, z` (`int16` raw ADXL345), `pressure` (`uint16` ADC0), `piezo_q` (`uint8` `piezo >> 2`), `flags` (`state[1:0] | strap<<2 | acc_ok<<3 | pressure_ok<<4 | piezo_ok<<5`)
- **Integrity:** Byte 17 = XOR checksum over bytes `2..16`.
- **Host → MCU RX Commands (ASCII, newline-terminated):**
  - `AFxxx\n` (`xxx = 000..100`): Latches `ai_alert_active = 1` on ATmega32A (drives buzzer + `FALL ALERT!` LCD).
  - `AN100\n`: Clears `ai_alert_active = 0` and triggers `clear_mcu_alert = 1` when the user taps `Mark as Reviewed` in the Flutter app (emitted **only** on review events so the 16-byte UART RX ring buffer never overflows).

### Host Gateway Multi-Sensor & OR Fusion (`pipeline.py`)
1. **OR Fusion:** Emits a fall event if either the MCU state machine (`EventFrame`) **or** Host AI (`Transformer` / `Tabletop Shake` paired with `Velostat delta >= 60` or `Piezo >= 24` inside `2.5s` while `strap == True`) triggers—maximizing sensitivity (`Recall`) while deduplicating simultaneous triggers.
2. **Adaptive Velostat Hysteresis:** Updates `_velo_baseline` continuously (`alpha = 0.05`) so resting baseline drift after releasing a pressed Velostat pad never causes false re-triggers after review.
3. **1.5s Post-Clear Guard:** After pressing the physical microswitch (`PB3`) clears an alert, a `1.5s` suppression window prevents hand release vibration from falsely re-triggering a fall.

---

## 4.5 Peripheral Configuration Reference

| Peripheral | Control Registers (Exact Firmware Values) | Resulting Behavior |
|---|---|---|
| **Timer0** | `TCCR0 = (1<<WGM01)\|(1<<CS01)\|(1<<CS00)`, `OCR0 = 249`, `TIMSK \|= (1<<OCIE0)` | CTC `1 ms` tick interrupt (`1 kHz`) |
| **ADC** | `ADMUX = (1<<REFS0)\|ch`, `ADCSRA = (1<<ADEN)\|(1<<ADIE)\|(1<<ADPS2)\|(1<<ADPS1)\|(1<<ADPS0)` | `AVCC` ref, `125 kHz` clock, interrupt on conversion complete |
| **TWI (I2C)** | `TWSR &= ~0x03`, `TWBR = 72`, `TWCR = (1<<TWEN)\|(1<<TWIE)` | `100 kHz` I2C master driven asynchronously in `ISR(TWI_vect)` |
| **UART** | `UBRR = 103`, `UCSRB = (1<<RXEN)\|(1<<TXEN)\|(1<<RXCIE)`, `UCSRC = (1<<URSEL)\|(1<<UCSZ1)\|(1<<UCSZ0)` | `9600 bps 8N1`, interrupt-driven RX ring buffer (`16 bytes`) |
| **ADXL345** | `DATA_FORMAT (0x31) = 0x0B`, `POWER_CTL (0x2D) = 0x08` | Measurement mode, full-res ±16g |

---

## 4.6 Interrupt Design & Non-Blocking Verification

A codebase-wide static check across `main.c`, `APP/*.c`, `HAL/*/*.c`, and `MCAL/*/*.c` confirms:

- **Zero `_delay_ms()` / `_delay_us()` calls** anywhere in the firmware.
- **Zero blocking hardware polling loops** (`while(!(TWCR & ...))`, `while(ADCSRA & (1<<ADSC))`, `while(!(UCSRA & ...))`) anywhere in the firmware.
- **4 Hardware ISRs handle all slow I/O & timing:** `TIMER0_COMP_vect`, `TWI_vect`, `ADC_vect`, and `USART_RXC_vect`.
- **Cooperative Non-Blocking Super-Loop (`HW_Task`):** `main()` runs a bare-metal cooperative scheduler that reads the atomic `TIMER0_GetTickCount()`, checks ISR completion flags (`ADC_IsComplete()`, `TWI_GetStatus()`), drains the UART RX/TX byte-by-byte (`if (UART_SendByte(b))`), and reads the digital `PB3` GPIO once per `20 ms` slot—guaranteeing deterministic `50 Hz` execution with zero CPU stalls.

---

## 4.7 Testing & Verification Results

| Verification Suite | Scope & Method | Measured Result |
|---|---|---|
| **AVR Firmware Build** | `avr-gcc 5.4.0` (`make.exe clean all` on `Debug`) | **PASS** — `0` errors (`10,472 B` text, `96 B` data, `384 B` bss) |
| **Transformer AI Benchmark** | SisFall held-out test subjects (`SA03, SA15, SA16, SA17, SE07, SE11, SE14`, from `fall_detection_ai/config.json`) | **98.20% Accuracy**, **95.27% Precision**, **98.44% Recall**, **96.83% F1** (vs `86.23%` Acc / `79.33%` F1 threshold baseline; CM: `[[2281, 44], [14, 886]]`) |
| **Python Gateway Tests** | `python -m unittest discover -s gateway/tests -v` (V4 codec, SisFall replay, OR/support fusion, Velostat hysteresis, microswitch clear, SMTP notifier) | **17 / 17 PASS (`OK`, `5.35s`)** |
| **Flutter App Tests** | `flutter test` (serialization, auth/service offline fallbacks, responsive UI, navigation, alerts/history flows) | **31 / 31 PASS** |
| **Live End-to-End Hardware Test** | Eta32-MINI (`COM3`) + Python Gateway + Firestore + Xiaomi Android APK + Gmail SMTP | **PASS** — live `50 Hz` telemetry (`x, y, z, velostat, piezo, strap`), confirmed fall alert triggers LCD/Buzzer + FCM Push + Gmail SMTP email, and clears bidirectionally via both `Mark as Reviewed` and `PB3` microswitch |

---

## 4.8 Limitations & Future Work

1. **UART Bandwidth Headroom at `9600 bps`:** Sending 18-byte frames at `50 Hz` consumes `93.75%` of `9600 bps` capacity, leaving tight margin if additional sensors are added. *Future improvement:* upgrade UART to `38400`/`115200 bps` or migrate to wireless BLE/ESP32 transport.
2. **Sticky `UART_RxError` Overflow Recovery:** In `UART_program.c`, a 16-byte RX buffer overflow latches `UART_RxError = 1` until MCU reset (`Comm_RxFault()`). The Gateway mitigates this by emitting UART RX commands only on discrete state transitions (`AFxxx`/`AN100`). *Future improvement:* expose a `UART_ClearError()` / `UART_FlushRx()` MCAL API.
3. **Tabletop Orientation vs. Waist-Worn Deployment:** For bench demonstrations, `--axis-map x,-z,y` and `--tabletop-shake --require-support` adapt horizontal movements to the SisFall model frame; real patient deployment uses standard waist orientation (`--axis-map x,y,z`) with wearable enclosure and battery pack.
4. **Velostat Mechanical Hysteresis:** Cheap conductive Velostat sheets exhibit resting resistance drift after heavy compression; mitigated cleanly in software via adaptive baseline tracking (`alpha = 0.05`) and post-clear baseline reset.
