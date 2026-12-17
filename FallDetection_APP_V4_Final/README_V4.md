# APP Layer V4 — Fall Detection / Eta32-MINI
This ZIP is a separate V4 integration candidate. Previous V3 archive and drivers are preserved. No AI code.

## Start here in Microchip Studio
Open FallDetection_Firmware.atsln. Default config is automated simulation. Clean + Rebuild; select Simulator; Alt+F5 then F5; pause after tests_finished=1. Add watches:
- tests_total, tests_passed, tests_failed, tests_finished
- current_test, failed_test_id, failed_check_line, test_results
- tests_initial_total, tests_startup_data_ok

Expect 27 total, 27 passed, 0 failed, finished=1, current_test=27, initial_total=27, startup_data_ok=1, all 27 results=1. Test 1–23 are V3 cases; 24 FIFO ordering/overflow, 25 RX timeout/fault, 26 signed serialization, 27 APP reset. Prior V3 counter issue is addressed by explicit initialization and an independent startup diagnostic. No claim about its original cause.

## Hardware-mode compile (do not flash yet)
In APP/APP_config.h set APP_SIMULATION_MODE=0 and APP_TEST_MODE=0. Rebuild; Hardware_Adapter now compiles, real HAL/MCAL APIs link. Report memory and compilation output. Board_Config.h already exists with the conservative Eta32-MINI profile. Do not overwrite it with the old V3 example. ADC0 and PB3 configured; Piezo disabled. LCD enabled, buzzer/blue/button disabled pending verification; red/green permanently excluded under existing conflicting HAL. No motor binding. Review DOCS/Bringup_Checklist.md before actual flash.

## Host verification
In FallDetection_Firmware, run sh TEST/run_host_tests.sh with GCC and Python3. Results: shared runner 27/27 host; 3400 C/Python rows match; hardware adapter mock tests pass in two profiles. AVR V4 and physical hardware tests pending. Current hardware mode is an integration candidate, not fully operational on board until configuration and validation gates close.

Read FallDetection_Firmware/DOCS/README.md for detailed specifications and acceptance report.
