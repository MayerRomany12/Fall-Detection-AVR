#ifndef STATE_MACHINE_H
#define STATE_MACHINE_H
#include "APP_types.h"
void State_Reset(void);
State State_Update(SensorData s,Features f,uint8_t ack);
extern Detector detector;
#endif
