# Final configuration addendum — 17 December 2026
User-provided V4 AVR simulator evidence: 27/27, zero failures, startup probe 1, initial total 27. Earlier hardware build (Piezo disabled): 10354 bytes Flash, 478 bytes static SRAM. Final profile enables ADC7 Piezo and defaults to hardware mode. Host suite rerun: 27/27, 3400 rows matched, three communication checks and eight mock groups in each of final, optional and Piezo-disabled profiles. Final AVR rebuild and physical verification pending. Earlier statements below are historical V4 evidence, not current gate status. No physical test or final AVR build performed by author.

# Verification report — 17 December 2026
V1 and V2 were verified on user Microchip Studio as described in conversation; V3 user reported clean AVR rebuild and 23/23 test runner pass after explicit counter initialization. V3 build report 9830 flash bytes / 279 static SRAM bytes predates V4. Not V4 production memory.

## V4 executed evidence
- GCC C99 -Wall -Wextra -Werror: 27/27 shared AVR_Test_Runner checks pass on host; 23 V3 groups + FIFO, RX timeout, signed wire encoding, reset. Host startup probe passes.
- Original 1600 sample C/Python states/events match. New independent baseline replays 3400 rows (16 sequences), all 15 compared output fields match. Separate actual inputs and outputs in TEST/v4_test_vectors.csv; comparison results in TEST/v4_comparison_results.csv.
- 8 hardware-adapter mock integration groups pass in conservative profile, and same 8 with optional peripheral profile (test pin PB0 is mock-only, not approved wiring). Tests check schedule, sequential ADC, missing Piezo, timeout quarantine, late recovery, init failure, read error, gaps, strap, UART fault and local event under blocked TX. Mock output/ADC/UART is not actual electronics or AVR timing.
- Three dedicated communication host tests pass. Host undefined-behavior sanitizer passed shared runner and conservative Hardware Adapter test.
- All 52 compile entries exist in cproj. MCAL/HAL directories identical to V3.
- Host logs in TEST/V4_Host_Verification.txt. Run sh TEST/run_host_tests.sh from POSIX shell with gcc and python3. No AVR compiler installed in authoring environment; actual V4 AVR clean builds and measured timing/RAM must be supplied by user.

## Original individual execution plan checklist
| Criterion | V4 status |
|---|---|
| APP Embedded C modules and API usage | Implemented; hardware branch built with mock HAL; AVR Hardware Mode build pending |
| Sensor acquisition, features, detection, state machine, alert, event and coordination | Implemented, host tested |
| No direct register access or duplicate low-level drivers | MCAL/HAL untouched; existing ISR enable in main and existing MCAL/HAL interfaces |
| Four states / representative sequences documented and tested | Host tests pass; V4 AVR runner pending |
| Primary decision independent of AI/backend | Verified by host tests; historical V3 simulator evidence |
| Python/C agreement | 3400 synthetic rows, 15 fields |
| Thresholds / real performance claims provisional | Documented; real labeled readings/calibration pending |
| Confirmed APP-to-HAL contract | Draft in Hardware_Contract.md; team confirmation pending |

## Open gates
V4 AVR simulator 27/27 + startup integrity; production-profile AVR clean build; memory static sections and runtime stack; hardware wiring approval and peripheral output coverage; hardware timing, sensor data acquisition, physical serial reliability, real-range calibration. Full physical alerts and user acknowledgement require enabled verified outputs and button. Hardware API limitations require Mayer support (per contract). No real-world accuracy claimed.
