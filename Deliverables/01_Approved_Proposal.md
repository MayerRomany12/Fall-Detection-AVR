# 1. Approved Project Proposal — Smart Multi-Sensor & AI Wearable Fall Detection System

**Target Platform:** ATmega32A (Eta32-MINI Development Board @ 16 MHz) + Host AI Gateway + Firebase Cloud + Flutter Mobile App  
**Firmware Profile:** V4 Hybrid Interrupt-Driven Architecture (`50 Hz` Real-Time Acquisition)

---

## 1.1 Problem Statement
Unintentional falls among elderly individuals and patients with mobility impairments are a leading cause of severe injury and loss of independence. When a person falls while alone, delayed medical intervention drastically worsens clinical outcomes. Existing consumer or basic embedded fall detectors face three key technical challenges:
1. **High False-Positive Rate:** Simple single-threshold accelerometer systems frequently confuse everyday activities (sitting down abruptly, shaking, dropping the device) with genuine falls.
2. **Resource Limits on 8-Bit Microcontrollers:** Deep learning sequence models (such as Transformers) provide far superior discrimination over fixed thresholds, yet an 8-bit ATmega32A (`2 KB SRAM`, `32 KB Flash`) cannot host multi-head attention tensor inference locally.
3. **Fragmented Alerting & Lack of Two-Way Closure:** Standalone buzzers are useless if caregivers are in another room or away from home, and alerts that reset automatically risk masking unacknowledged emergencies.

---

## 1.2 Project Objectives
1. **Non-Blocking 50 Hz Multi-Sensor Acquisition:** Sample a 3-axis accelerometer (`ADXL345`), pressure sensor (`Velostat`), vibration impact sensor (`Piezo`), and strap closure switch (`Microswitch`) every `20 ms` using hardware interrupts (`TIMER0`, `TWI`, `ADC`, `UART`) with zero blocking `_delay_ms()` calls.
2. **Hybrid Dual-Layer Detection (Edge + AI Offloading):** Run a deterministic local fail-safe state machine on the ATmega32A (`NORMAL → SUSPECTED → CONFIRMED → ALERT`) while streaming binary 18-byte CRC-protected frames over UART to a Python Host Gateway running a pure-NumPy Transformer model (`8,464` parameters, trained on SisFall) fused with Velostat/Piezo support verification.
3. **Real-Time Cloud, Push & Email Alerting:** Deliver confirmed fall events immediately via Firebase Cloud Firestore, high-priority Firebase Cloud Messaging (FCM) push notifications to the Flutter mobile app, and automated Gmail SMTP emergency emails to up to 3 registered contacts.
4. **Latched Alerts with Bidirectional Acknowledgement:** Keep visual (`16x2 LCD`), audible (`Active Buzzer`), and mobile alerts latched until explicitly acknowledged either from the Flutter app (`Mark as Reviewed` → sends `AN100\n` over UART) or directly on the wearable via the physical microswitch (`PB3` → syncs `reviewed` state back to Firestore and the app).

---

## 1.3 System Block Diagram

![System Block Diagram](./system_block_diagram.svg)

```mermaid
flowchart LR
    subgraph HW["Sensors & Actuators"]
        ADXL["ADXL345 Accel (I2C 0x53)"]
        VELO["Velostat FSR (ADC0 / PA0)"]
        PIEZO["Piezo Disc (ADC7 / PA7)"]
        SW["Strap Microswitch (PB3)"]
        LCD["16x2 LCD (PA1-PA6)"]
        BUZ["Active Buzzer (PC5)"]
    end

    subgraph MCU["ATmega32A @ 16 MHz (MCAL -> HAL -> APP)"]
        MCAL["Interrupt MCAL: TIMER0, TWI, ADC, UART, DIO"]
        HAL["HAL Drivers"]
        APP["50 Hz Scheduler + Fail-Safe FSM + V4 Framing"]
        MCAL --> HAL --> APP
    end

    subgraph HOST["Host AI Gateway (Python)"]
        DEC["V4 Frame Decoder (0xA55A + XOR CRC)"]
        AI["Transformer AI (np_model.py, 8,464 params)"]
        FUS["OR + Multi-Sensor Support Fusion"]
        DEC --> AI --> FUS
    end

    subgraph CLOUD["Firebase & Flutter Mobile App"]
        FS["Cloud Firestore + FCM + Gmail SMTP"]
        FL["Flutter App (Live Telemetry + Mark as Reviewed)"]
        FS <--> FL
    end

    ADXL & VELO & PIEZO & SW --> MCAL
    APP --> LCD & BUZ
    APP -- "UART TX 18B @ 9600" --> DEC
    FUS -- "UART RX AFxxx / AN100" --> APP
    FUS <--> FS
```

---

## 1.4 Component List (Bill of Materials)

| # | Component | Model / Specification | Qty | Role in System |
|---|---|---|---|---|
| 1 | Microcontroller Board | Eta32-MINI (ATmega32A, 16 MHz XTAL, CH340 USB-UART) | 1 | Real-time 50 Hz acquisition, local FSM, actuator control |
| 2 | 3-Axis Accelerometer | ADXL345 Breakout (I2C `0x53`, ±16g full-res, 3.3V) | 1 | Primary motion & impact acceleration sensing (`X, Y, Z`) |
| 3 | Pressure Sensor | Velostat FSR + `10 kΩ` pull-down resistor | 1 | Body contact / surface load confirmation (`ADC0`) |
| 4 | Vibration Sensor | Piezoelectric Disc + `1 MΩ` bleeder + `5.1V` clamp | 1 | Sharp impact / shock confirmation (`ADC7`) |
| 5 | Tactile Microswitch | Momentary push/limit switch (Active-Low `PB3`) | 1 | Strap integrity sensing & local alert review button |
| 6 | Character Display | 16x2 Alphanumeric LCD (HD44780-compatible, 4-bit) | 1 | Local system status (`NORMAL` / `SUSPECTED` / `FALL ALERT!`) |
| 7 | Audible Alarm | Active 5V Buzzer (`PC5`, 250 ms cadence) | 1 | Local emergency audio alarm |
| 8 | Passives & Wiring | `4.7 kΩ` I2C pull-ups, `100 nF` decoupling caps, jumpers | Set | Signal integrity, noise filtering, power stabilization |
| 9 | Host & Cloud Stack | Laptop (Python Gateway + NumPy AI), Android Phone, Firebase | 1 set | Deep learning inference, Firestore sync, FCM & SMTP alerts |

---

## 1.5 Software Layer Plan

| Layer | Directory / Module | Included Files | Responsibility |
|---|---|---|---|
| **MCAL** | `MCAL/` | `ADC`, `DIO`, `TIMER`, `TWI`, `UART` | Direct ATmega32A register & ISR control (`ADC_vect`, `TWI_vect`, `TIMER0_COMP_vect`, `USART_RXC_vect`) |
| **HAL** | `HAL/` | `ADXL345`, `BUZZER`, `LCD`, `MICROSWITCH`, `PIEZO`, `VELOSTAT` | Hardware abstraction over sensors & actuators (non-blocking FSMs) |
| **APP** | `APP/` | `APP_Scheduler`, `Hardware_Adapter`, `Sensor_Acquisition`, `Feature_Extraction`, `Fall_Detection`, `State_Machine`, `Alert_Manager`, `Event_Manager`, `Communication_Manager` | 50 Hz deterministic slot scheduler, vector norm & orientation logic, latched alerts, V4 binary UART codec |
| **Host Gateway & AI** | `gateway/` & `fall_detection_ai/` | `serial_bridge.py`, `v4_protocol.py`, `ml_bridge.py`, `np_model.py`, `pipeline.py`, `publishers.py`, `email_notifier.py` | UART RX/TX framing, Transformer inference, multi-sensor fusion, non-blocking Firestore/FCM/SMTP dispatch |
| **Mobile App** | `lib/` | `models/`, `services/`, `features/`, `widgets/` | Firebase Auth, live sensor dashboard + chart, push notifications, contacts management, review acknowledgement |

---

## 1.6 Interrupt Plan

The ATmega32A firmware is designed around **4 hardware interrupts** with `sei()` enabled globally in `main()`, completely avoiding blocking peripheral waits:

| Vector | Peripheral | Configuration | ISR Behavior | Eliminated Blocking Operation |
|---|---|---|---|---|
| `TIMER0_COMP_vect` | Timer0 (CTC) | Prescaler `64`, `OCR0 = 249` → `1 kHz` (`1 ms`) | Increments `TIMER0_TickCount` | Eliminates all `_delay_ms()` calls for 50 Hz pacing, LCD timing, buzzer cadence, and timeouts |
| `TWI_vect` | Two-Wire I2C | `TWBR = 72`, `TWPS = 0` → `100 kHz`, `TWIE = 1` | State-driven I2C master FSM writes/reads ADXL345 registers | Eliminates `while (!(TWCR & (1<<TWINT)))` busy-wait loops |
| `ADC_vect` | 10-bit ADC | `AVCC` ref, Prescaler `128` (`125 kHz`), `ADIE = 1` | Captures 10-bit `ADC` result and sets `ADC_CompleteFlag = 1` | Eliminates `while (ADCSRA & (1<<ADSC))` busy-wait loops for Velostat & Piezo |
| `USART_RXC_vect` | UART Receiver | `9600` bps `8N1`, `UBRR = 103`, `RXCIE = 1` | Pushes received bytes (`AFxxx`/`AN100`) into 16-byte RX ring buffer | Eliminates `while (!(UCSRA & (1<<RXC)))` blocking waits |

---

## 1.7 Team Roles

| Member | Primary Ownership | Key Deliverables |
|---|---|---|
| **Mayer Romany** | System Architecture, MCAL/HAL Embedded Drivers, Hardware Bring-Up & End-to-End Integration | `MCAL/*`, `HAL/*`, `Board_Config.h`, `Hardware_Adapter.c`, `gateway/*`, Firebase & UART closed-loop sync |
| **Basmalla Aboelhamed** | Embedded APP Layer & Verification | `APP_Scheduler`, `State_Machine`, `Fall_Detection`, `Feature_Extraction`, `Communication_Manager`, host test vectors (`TEST/`) |
| **Menna Mohamed** | AI / Machine Learning Pipeline | SisFall dataset preprocessing, Transformer training (`fall_detection.ipynb`), `np_model.py`, `model_weights.npz`, evaluation benchmarks |
| **Mostafa Ayman** | Flutter Mobile App & Cloud Services | `lib/features/*`, Firestore live streams, FCM push notifications, emergency contacts & `Mark as Reviewed` flow |
| **Mahmoud Mohamed** | Hardware Interfacing, Testing & Technical Documentation | Circuit schematic, pin mapping, power budget, Piezo/Velostat electrical conditioning, HIL testing & technical deliverables |
