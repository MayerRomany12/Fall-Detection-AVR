#ifndef ALERT_MANAGER_H
#define ALERT_MANAGER_H
#include "APP_types.h"
void Alert_Reset(void);
uint8_t Alert_Button(SensorData s);
void Alert_Update(State state,SensorData s);
extern volatile uint8_t led_green,led_blue,led_red,buzzer,warning;
#endif
