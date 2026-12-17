# V3 — software verification handoff

V2 APP algorithm and all MCAL/HAL files are unchanged. New test-only entry point is enabled by APP_SIMULATION_MODE=1 and APP_TEST_MODE=1. Set APP_TEST_MODE=0 for the original timer-driven single-scenario simulator. Hardware mode still requires approved Board_Config.h. No AI implementation is included.

## Microchip Studio
Open the solution, Clean Solution, Rebuild Solution, select Simulator, Start Debugging and Break, add watches below, continue F5 then Break All. The runner executes in main context with synthetic timestamps, not wall-clock timing. It ends in an infinite idle loop. Do not use its execution time as sampling latency. Results are 0=not run, 1=pass, 2=fail; IDs are one-based, array indices zero-based. First failure line refers to TEST/AVR_Test_Runner.c.

Watch: tests_total, tests_passed, tests_failed, tests_finished, failed_test_id, failed_check_line, current_test, test_results. Expected 23,23,0,1,0,0,23, all ones. Capture Build output and expanded results. Test runner memory is not production memory; rebuild with APP_TEST_MODE=0 to measure single-scenario simulation separately.

## Test ID map
1–8: original scenarios 0–7 (final state, event, warning, LEDs, TX drops).
9: moderate impact + pressure; 10: moderate impact alone rejected; 11: invalid supporting sensors rejected; 12: moderate impact + piezo; 13: sample frame/checksum; 14: two falls and acknowledgments; 15: strap recovery; 16: sampling gap and sensor recovery; 17: debounce; 18: buzzer pattern; 19: TX backpressure and latest event retry; 20: valid RX; 21: malformed RX and recovery; 22: strong impact without supporting sensors; 23: external prediction cannot trigger a fall.

## Evidence and acceptance
Host GCC strict build and 23/23 runner checks passed; original C/Python comparison 1600/1600 sample decisions matched. Extended Python parity not yet complete. V1 user reported 8/8 AVR simulations; V2 user screenshots support scenarios 3,4,5,7 (scenario IDs cropped in 4 and 7). V2 memory report 5070 flash /191 SRAM was incremental build, not confirmed clean rebuild. V3 AVR build and run pending user verification. No AVR compiler available in authoring environment.

Plan acceptance: Embedded C modules and four states implemented; simulation evidence available; no direct register access added; local decision independent of AI. Hardware-facing build, approved HAL contract, actual sampling timing, stack high-water, real calibration, recorded sensor data and team integration remain pending. UART tests exercise application frames/parser, not physical UART, USB or ISR overflow. One pending frame and latest event only: multiple events during prolonged congestion may be lost. Hardware ADC/TWI timeout recovery and exact sampling jitter remain open with driver owner. No medical-grade claim. See V2_Integration.md for protocol and feature definitions. Do not label hardware acceptance complete.
