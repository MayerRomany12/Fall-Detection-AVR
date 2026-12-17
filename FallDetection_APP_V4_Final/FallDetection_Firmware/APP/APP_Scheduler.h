#ifndef APP_SCHEDULER_H
#define APP_SCHEDULER_H
#include "APP_types.h"
void APP_Reset(void);
State APP_Step(SensorData s);
extern volatile State app_state;
extern volatile Features app_features;
#endif
