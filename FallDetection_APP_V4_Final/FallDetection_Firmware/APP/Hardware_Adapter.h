#ifndef HARDWARE_ADAPTER_H
#define HARDWARE_ADAPTER_H
#include "APP_types.h"
void HW_Init(void);
void HW_Task(uint32_t now);
extern volatile uint32_t hw_samples_processed, hw_missed_slots, hw_late_slots;
extern volatile uint16_t hw_acc_timeouts,hw_adc_timeouts,hw_acc_errors,hw_adc_errors;
extern volatile uint8_t hw_acc_init_status,hw_init_timeout,hw_adc_blocked,hw_acc_blocked;
extern volatile SensorData hw_last_sample;
#endif
