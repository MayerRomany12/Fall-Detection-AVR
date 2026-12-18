# 2. Complete Circuit Documentation — ATmega32A (Eta32-MINI) Fall Detection Node

**Target Hardware:** Eta32-MINI Development Board (ATmega32A-PU @ 16 MHz External Crystal)  
**Firmware Hardware Contract:** [Board_Config.h](../FallDetection_APP_V4_Final/FallDetection_Firmware/APP/Board_Config.h) & [Hardware_Contract.md](../FallDetection_APP_V4_Final/FallDetection_Firmware/DOCS/Hardware_Contract.md)

---

## 2.1 Complete Circuit Schematic

![Complete Circuit Schematic](./circuit_schematic.svg)

---

## 2.2 Complete ATmega32A Pin Mapping Table

| ATmega32A Pin (40-DIP) | Port / Alt Function | Direction / Type | Connected Peripheral | Active Signal / Electrical Notes |
|---|---|---|---|---|
| **Pin 40** | `PA0 (ADC0)` | Analog Input | **Velostat Pressure Sensor** | Voltage divider (`5V → Velostat → PA0 → 10 kΩ → GND`); `AVCC = 5.0V` reference |
| **Pin 39** | `PA1` | Digital Output | **16x2 LCD `RS`** | Register Select (`0` = command, `1` = data) |
| **Pin 38** | `PA2` | Digital Output | **16x2 LCD `EN`** | Enable strobe pulse (non-blocking Timer0 FSM) |
| **Pin 37** | `PA3` | Digital Output | **16x2 LCD `D4`** | 4-bit data bus bit 0 |
| **Pin 36** | `PA4` | Digital Output | **16x2 LCD `D5`** | 4-bit data bus bit 1 |
| **Pin 35** | `PA5` | Digital Output | **16x2 LCD `D6`** | 4-bit data bus bit 2 |
| **Pin 34** | `PA6` | Digital Output | **16x2 LCD `D7`** | 4-bit data bus bit 3 |
| **Pin 33** | `PA7 (ADC7)` | Analog Input | **Piezo Vibration Disc** | Parallel `1 MΩ` bleeder resistor + `5.1V` Zener clamp to `GND` |
| **Pin 4** | `PB3` | Digital Input (Pull-Up) | **Strap / Ack Microswitch** | `BOARD_STRAP_CLOSED_STATE = 0u` (inverted: released = worn/closed; pressed = open/clear alert) |
| **Pin 22** | `PC0 (SCL)` | Open-Drain I2C Clock | **ADXL345 `SCL`** | `100 kHz` TWI clock; `4.7 kΩ` pull-up to `3.3V`; onboard LED DIP isolated |
| **Pin 23** | `PC1 (SDA)` | Open-Drain I2C Data | **ADXL345 `SDA`** | I2C bidirectional data; `4.7 kΩ` pull-up to `3.3V`; onboard LED DIP isolated |
| **Pin 27** | `PC5` | Digital Output | **Active Buzzer** | `BOARD_ENABLE_BUZZER = 1` (250 ms beep pattern; requires `JTAGEN` disabled) |
| **Pin 14** | `PD0 (RXD)` | UART RX Input | **CH340 USB-UART `TXD`** | `9600 bps, 8N1` — receives `AFxxx\n` (AI alert) & `AN100\n` (review clear) |
| **Pin 15** | `PD1 (TXD)` | UART TX Output | **CH340 USB-UART `RXD`** | `9600 bps, 8N1` — transmits 18-byte V4 binary telemetry & event frames |
| **Pins 12, 13** | `XTAL2, XTAL1` | Clock | **16 MHz Quartz Crystal** | Two `22 pF` load capacitors to `GND` |
| **Pin 9** | `RESET#` | Active-Low Reset | **Reset Pull-Up & Button** | `10 kΩ` resistor to `+5V` |
| **Pins 10, 30, 32** | `VCC, AVCC, AREF` | Power / Analog Ref | **`+5.0V` Rail & `100 nF`** | `VCC` & `AVCC` connected to `+5V` with `100 nF` decoupling; `AREF` decoupled to `GND` via `100 nF` |
| **Pins 11, 31** | `GND` | Ground | **Common Ground** | Shared reference between ATmega32A, USB-UART, sensors, LCD, and `3.3V` LDO |

---

## 2.3 Power Requirements & Current Budget

The Eta32-MINI board is powered over USB (`+5.0 V`, `500 mA` max USB 2.0 host rating) with an onboard `3.3V` LDO regulator feeding the `ADXL345` accelerometer and I2C pull-ups.

| Subsystem | Supply Rail | Typical Idle Draw | Peak Alert Draw | Notes |
|---|---|---|---|---|
| **ATmega32A-PU (16 MHz Active)** | `+5.0 V` | `~12.0 mA` | `~15.0 mA` | Active CPU + Timer0/ADC/TWI/UART clocked |
| **16x2 Character LCD + Backlight** | `+5.0 V` | `~22.0 mA` | `~25.0 mA` | HD44780 controller (`~2 mA`) + LED backlight (`~20 mA`) |
| **CH340 USB-to-UART Bridge** | `+5.0 V` | `~10.0 mA` | `~12.0 mA` | Continuous `9600` baud telemetry transfer |
| **ADXL345 Accelerometer + I2C Pull-Ups** | `+3.3 V` | `~0.2 mA` | `~1.5 mA` | Sensor `~140 µA` + `4.7 kΩ` I2C bus transitions |
| **Velostat Voltage Divider (`10 kΩ`)** | `+5.0 V` | `~0.5 mA` | `~2.5 mA` | Depends on pressed Velostat resistance |
| **Piezo Disc + `1 MΩ` Bleeder** | Passive (`PA7`) | `< 0.01 mA` | `< 0.1 mA` | Self-generating charge clamped at `5.1 V` |
| **Active Alert Buzzer (`PC5`)** | `+5.0 V` | `0.0 mA` | `~25.0 mA` | Driven at 50% duty cycle (`250 ms` ON / `250 ms` OFF) |
| **Total System Budget** | **`+5.0 V` Input** | **`~44.7 mA` (`224 mW`)** | **`~81.1 mA` (`406 mW`)** | **16.2% of standard `500 mA` USB port capacity** |

---

## 2.4 Interface Connections & Hardware Bring-Up Precautions

1. **I2C Bus (`PC0` / `PC1`) & ADXL345 (`0x53`):**
   - `ADXL345` is a **`3.3V` device** (`CS` tied to `3.3V` to select I2C mode; `SDO/ALT ADDRESS` tied to `GND` for `7-bit` address `0x53`).
   - On Eta32-MINI, `PC0` and `PC1` share traces with onboard red/green LEDs. **The onboard LED DIP switches for `PC0`/`PC1` must be set to OFF** so LED forward voltage does not load the `100 kHz` I2C pull-ups. Firmware never initializes or drives the red/green LED drivers.
2. **JTAG Fuse & Active Buzzer (`PC5`):**
   - On ATmega32A, Port C pins `PC2–PC5` default to JTAG (`JTAGEN = 0` programmed) from the factory. **The `JTAGEN` fuse must be unprogrammed (disabled)** so `PC5` operates as standard GPIO driving the buzzer (`BOARD_JTAG_PINS_VERIFIED = 1`).
3. **16x2 LCD (`PA1–PA6`) & ADC Isolation:**
   - The LCD uses `PA1` through `PA6` in 4-bit mode (`RW` tied hard to `GND`). Analog sensors are strictly assigned to `PA0 (ADC0)` and `PA7 (ADC7)` so no LCD digital transition shares a pin with an analog channel.
4. **Piezo Electrical Protection (`PA7`):**
   - Piezoelectric discs generate high-voltage narrow spikes under hard taps. A **`1 MΩ` parallel bleeder resistor** discharges DC bias while a **`5.1V` Zener clamp diode** prevents negative excursions or over-voltage spikes from damaging the `PA7` ESD protection diodes.
5. **Microswitch Polarity (`PB3`):**
   - Wired active-low to `GND` with internal pull-up configured in `MICROSWITCH_Init()`. In `Board_Config.h`, `BOARD_STRAP_CLOSED_STATE` is set to `0u` (inverted), so the unpressed resting switch counts as **Strap Closed** (`strap = 1`), and pressing the switch opens `strap = 0` to silence local hardware alerts and mark the active cloud event as `reviewed`.
6. **USB-UART Serial Link (`PD0`/`PD1`):**
   - Connected through the onboard CH340 bridge at **`9600 bps, 8N1`**, enumerated as `COM3` on the Windows Host Gateway.
