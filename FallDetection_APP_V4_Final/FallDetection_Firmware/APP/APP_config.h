#ifndef APP_CONFIG_H
#define APP_CONFIG_H
#define SAMPLE_MS 20u
#define WINDOW_MS 3000u
#define STILL_MS 1500u
#define IMPACT 500u
#define LOW_G 128u
#define STILL_DELTA 25u
#define GRAVITY_MIN 160u
#define GRAVITY_MAX 320u
/* Broad software validation limits, not a claim about configured sensor range. */
#define ACC_RAW_MIN (-4096)
#define ACC_RAW_MAX 4095
#define ADC_RAW_MAX 1023u
#define ORIENTATION_DELTA 180u
#define PRESSURE_DELTA 100u
#define PIEZO_DELTA 100u
#define DEBOUNCE_MS 50u
#ifndef APP_SIMULATION_MODE
#define APP_SIMULATION_MODE 0
#endif
#ifndef APP_TEST_MODE
#define APP_TEST_MODE 0
#endif
#define APP_SAMPLE_COUNT 200u
#define SUPPORT_IMPACT 400u
#define BEEP_MS 250u
/* Hardware acquisition deadlines and communication limits. */
#define HW_INIT_TIMEOUT_MS 250UL
#define HW_ACC_TIMEOUT_MS 8UL
#define HW_ADC_TIMEOUT_MS 5UL
#define HW_SAMPLE_JITTER_MS 2UL
#define EVENT_QUEUE_CAPACITY 4u
#define RX_TIMEOUT_MS 100UL
/* Hardware configuration is a conservative bring-up profile. */
#if !APP_SIMULATION_MODE
#include "Board_Config.h"
#endif
#endif
