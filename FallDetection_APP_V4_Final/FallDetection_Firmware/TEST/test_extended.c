#include <assert.h>
#include <stdio.h>
#include "APP_Scheduler.h"
#include "Sensor_Acquisition.h"
#include "Event_Manager.h"
#include "Communication_Manager.h"
#include "Alert_Manager.h"
#include "Feature_Extraction.h"
static void drain(void){uint8_t b;while(Comm_Peek(&b))Comm_Consume();}
int main(void){SensorData s;unsigned i;uint8_t b,frame[18],crc=0;
 APP_Reset();for(i=0;i<200;i++){s=Sim_Read(3,i);if(i==10){s.z=420;s.pressure=500;}APP_Step(s);drain();}assert(app_state==ALERT&&last_event.id==1);puts("support fusion PASS");
 APP_Reset();for(i=0;i<200;i++){s=Sim_Read(3,i);if(i==10){s.z=420;s.pressure=500;}s.pressure_ok=s.piezo_ok=0;APP_Step(s);drain();}assert(last_event.id==0);puts("missing support PASS");
 APP_Reset();s=Sim_Read(0,0);APP_Step(s);for(i=0;i<18;i++){assert(Comm_Peek(&b));frame[i]=b;Comm_Consume();}assert(!Comm_Peek(&b)&&frame[0]==0xA5&&frame[2]==1);for(i=2;i<17;i++)crc^=frame[i];assert(crc==frame[17]);puts("TX frame PASS");
 APP_Reset();for(i=0;i<400;i++){s=Sim_Read(5,i%200);s.ms=i*20UL;APP_Step(s);drain();}assert(last_event.id==2&&app_state==NORMAL);puts("multiple events PASS");
 APP_Reset();s=Sim_Read(0,0);APP_Step(s);s.ms=20;s.strap=0;APP_Step(s);s.ms=40;s.strap=1;APP_Step(s);assert(!app_features.continuous);s.ms=60;APP_Step(s);assert(app_features.continuous&&app_state==NORMAL);puts("strap recovery PASS");
 s.ms=100;APP_Step(s);assert(!app_features.continuous);s.ms=120;s.acc_ok=0;APP_Step(s);assert(warning&&!app_features.valid);s.ms=140;s.acc_ok=1;APP_Step(s);assert(!app_features.continuous);s.ms=160;APP_Step(s);assert(app_features.continuous&&!warning);puts("gap and sensor recovery PASS");
 Alert_Reset();s.button=1;s.ms=0;assert(!Alert_Button(s));s.ms=20;s.button=0;assert(!Alert_Button(s));s.ms=40;s.button=1;assert(!Alert_Button(s));s.ms=100;assert(Alert_Button(s));s.ms=120;assert(!Alert_Button(s));puts("debounce PASS");
 s.ms=0;Alert_Update(ALERT,s);assert(buzzer);s.ms=250;Alert_Update(ALERT,s);assert(!buzzer);s.ms=500;Alert_Update(ALERT,s);assert(buzzer);puts("buzzer timing PASS");
 APP_Reset();for(i=0;i<200;i++)APP_Step(Sim_Read(3,i));assert(app_state==ALERT&&tx_dropped>0);puts("TX backpressure PASS");
 return 0;}
