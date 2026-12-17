# APP-to-HAL contract — V4 (provisional where indicated)

Target ATmega32A, Eta32-MINI, external 16 MHz crystal per team report; actual fuse/clock and board DIP configuration require verification. Timer0 is CTC, OCR0=249, prescale 64 -> 1 ms at 16 MHz. ADC uses AVCC and /128. UART is 9600 8N1, CH340, PD0 RX and PD1 TX. The app uses the existing interrupt-backed interfaces; all application work is in main context.

| Function | Configuration / source | Enabled in final configured profile |
|---|---|---|
| Acceleration | ADXL345 0x53, TWI PC0 SCL / PC1 SDA; Mayer driver | Yes |
| Velostat | PA0/ADC0, team wiring report | Yes |
| Piezo | PA7/ADC7 wiring confirmed by user; protection verification pending | Yes |
| Strap | PB3, user confirms; active-low HAL; verify pressed=closed | Yes |
| LCD | PA1–PA6 per Mayer source; physical DIP/wiring verify | Yes |
| Onboard red/green | PC0/PC1 share TWI; never initialized or driven by V4 | No |
| Blue LED | PC2 per driver/board; JTAG/output DIP verify | No |
| Buzzer | PC5 per board photo; JTAG/output DIP and polarity verify | No |
| Acknowledgment | External input using existing DIO API, no pin assumed | No |
| Motor | No agreed wiring/role; not in APP acceptance checklist | No |

PC0/PC1 **must be physically isolated from onboard LED loads before using TWI**; determine DIP positions from board documentation or actual verified wiring. Do not assume changing software disconnects board circuitry. PC2/PC5 also have JTAG functions; ask Mayer to confirm before changing any fuse/driver. No code changes fuses. Red/green require separately wired, conflict-free outputs and an approved HAL mapping; do not re-enable current red/green driver. LCD remains the default local alert output; until a buzzer/blue LED profile is verified and enabled, no physical audible alert and no physical LED signaling occur. Until acknowledgement is configured, confirmed alerts remain latched until reset (not a production user acknowledgement solution). The optional button path uses existing DIO API only, not new registers/HAL. If keypad selected, request its HAL API from Mayer; this package does not scan keypad.

## API behavior and deadlines
- Init ADC/TWI/UART and sensor/board HALs once. ADXL345_Init() is serviced at most once per millisecond, using existing states. Application checks 250 ms init timeout. If terminal INIT_ERROR occurs, report fault; driver has no public reset, so cannot promise automatic re-init. A BUSY transfer stays quarantined until a terminal state, with late data discarded.
- ReadXYZ() starts async transaction; GetStatus() checked before GetX/Y/Z. Deadline 8 ms. Never overlap transfers; subsequent slots resume after terminal completion/error. If BUSY is permanent, APP keeps generating invalid samples and warning, does not manipulate internal driver state.
- VELOSTAT_StartRead/GetStatus/GetValue then optional PIEZO_*; ADC read deadline 5 ms per sensor; copy result before next channel starts. Do not start second channel after a stale pressure read. If conversion never completes, quarantine ADC until terminal status; no ADC abort API. ADC code does not expose a true error/abort function.
- Strap sampled once per published sample; optional button sampled at same interval, existing 50 ms debounce. LCD_Task serviced in main; cursor and padded 16-character message only when ready. Buzzer request follows live 250 ms phase in hardware mode.
- Fixed 20 ms slot grid; actual starts can be up to 2 ms late; late/missed slots counted, no artificial catch-up samples; invalid samples reset unconfirmed evidence. Sensor sample timestamp is nominal slot start, publish near next slot. Measured throughput and actual timing remain pending.
- UART_GetError is sticky, no clear API. On overflow, quarantine incoming advisory messages until reboot; TX and local detection continue. A full recovery/clear API is a driver-owner dependency.

## Requests to Mayer (do not edit his drivers inside APP)
1. Confirm DIP isolation, sensor voltage/level shifting, physical LCD wiring and output polarity. Confirm clock/fuses and JTAG setup, button/keypad API and approved clean LED pins.
2. Provide nonblocking TWI abort/recovery/reset plus ADXL re-init/reset API; handle STOP completion before next start. Current init terminal failure cannot be reset through public HAL. Confirm ADXL measurement range/rate and driver initialization behavior.
3. Provide ADC abort/reset/busy status, and safe mux settling policy if needed. Confirm Piezo protection and final channel.
4. Provide UART RX error clear/flush API and consider higher agreed baud if loss-free telemetry required; current 9600 is near its limit. No transport ACK or persistence.
