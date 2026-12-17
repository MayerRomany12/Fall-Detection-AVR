#include <stdio.h>
#include <assert.h>
#include "APP_Scheduler.h"
#include "Sensor_Acquisition.h"
#include "Event_Manager.h"
#include "Communication_Manager.h"
int main(void){unsigned k,i;for(k=0;k<8;k++){APP_Reset();for(i=0;i<200;i++){SensorData s=Sim_Read(k,i);State st=APP_Step(s);printf("%u,%u,%u,%lu\n",k,i,(unsigned)st,(unsigned long)last_event.id);}assert(last_event.id==(k==3||k==5));assert(app_state==(k==3?ALERT:NORMAL));}Comm_Reset();{const char *s="AF094\nAN999\n";while(*s)Comm_Receive(*s++);}assert(ai_prediction==1&&ai_confidence==94&&rx_invalid==1);return 0;}
