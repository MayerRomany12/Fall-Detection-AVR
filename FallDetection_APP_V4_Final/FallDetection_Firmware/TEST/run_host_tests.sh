#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
for t in test_app test_extended test_v4_comm export_vectors; do
 gcc -std=c99 -Wall -Wextra -Werror -DAPP_SIMULATION_MODE=1 -DAPP_TEST_MODE=1 -IAPP APP/*.c TEST/$t.c -o "$work/$t"
done
"$work/test_app" > TEST/c_results.csv
python3 TEST/python_baseline.py
"$work/test_extended" > TEST/extended_results.txt
cat TEST/extended_results.txt
gcc -std=c99 -Wall -Wextra -Werror -DAPP_SIMULATION_MODE=1 -DAPP_TEST_MODE=1 -IAPP APP/*.c TEST/AVR_Test_Runner.c TEST/test_runner_host.c -o "$work/runner"
"$work/runner" > TEST/v4_avr_runner_host_results.txt
cat TEST/v4_avr_runner_host_results.txt
"$work/test_v4_comm" > TEST/v4_comm_results.txt
cat TEST/v4_comm_results.txt
"$work/export_vectors" > TEST/v4_test_vectors.csv
python3 TEST/python_baseline_v4.py
gcc -std=c99 -Wall -Wextra -Werror -DAPP_SIMULATION_MODE=0 -DAPP_TEST_MODE=0 -IAPP APP/*.c TEST/test_hw_mock.c -o "$work/hw"
"$work/hw" > TEST/v4_hardware_mock_results.txt
cat TEST/v4_hardware_mock_results.txt
gcc -std=c99 -Wall -Wextra -Werror -DAPP_SIMULATION_MODE=0 -DAPP_TEST_MODE=0 -DBOARD_ENABLE_PIEZO=1 -DBOARD_ENABLE_BLUE_LED=1 -DBOARD_ENABLE_BUZZER=1 -DBOARD_JTAG_PINS_VERIFIED=1 -DBOARD_ENABLE_BUTTON=1 -DBOARD_BUTTON_PORT=1 -DBOARD_BUTTON_PIN=0 -IAPP APP/*.c TEST/test_hw_mock.c -o "$work/hwopt"
"$work/hwopt" > TEST/v4_hardware_optional_mock_results.txt
cat TEST/v4_hardware_optional_mock_results.txt

gcc -std=c99 -Wall -Wextra -Werror -DBOARD_ENABLE_PIEZO=0 -IAPP APP/*.c TEST/test_hw_mock.c -o "$work/hwsafe"
"$work/hwsafe" > TEST/final_piezo_disabled_mock_results.txt
cat TEST/final_piezo_disabled_mock_results.txt
