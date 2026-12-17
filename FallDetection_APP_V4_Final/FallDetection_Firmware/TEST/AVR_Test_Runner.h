#ifndef AVR_TEST_RUNNER_H
#define AVR_TEST_RUNNER_H
#include <stdint.h>
#define TEST_COUNT 27u
extern volatile uint8_t tests_total,tests_passed,tests_failed,tests_finished,failed_test_id,current_test;
extern volatile uint8_t test_results[TEST_COUNT];
extern volatile uint16_t failed_check_line;
extern volatile uint8_t tests_startup_data_ok, tests_initial_total;
void Tests_Run(void);
#endif
