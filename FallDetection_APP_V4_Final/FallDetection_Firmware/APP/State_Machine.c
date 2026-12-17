#include "State_Machine.h"
#include "APP_config.h"
#include "Fall_Detection.h"
Detector detector; static SensorData prior; static uint8_t ready;
void State_Reset(void){detector=(Detector){0};ready=0;}
State State_Update(SensorData s,Features f,uint8_t ack){Detector *d=&detector; if(d->state==CONFIRMED){d->state=ALERT;return d->state;} if(d->state==ALERT){if(ack){State_Reset();}return d->state;} if(!f.valid||!s.strap||!f.continuous){State_Reset(); if(f.valid&&s.strap){prior=s;ready=1;}return NORMAL;} if(d->state==NORMAL){if(ready&&(f.magnitude>=IMPACT||f.magnitude<=LOW_G||(f.magnitude>=SUPPORT_IMPACT&&((f.pressure_valid&&f.pressure_delta>=PRESSURE_DELTA)||(f.piezo_valid&&f.piezo_delta>=PIEZO_DELTA))))){d->state=SUSPECTED;d->start=s.ms;d->bx=prior.x;d->by=prior.y;d->bz=prior.z;Detection_Update(d,s,f);} }else{if(ack||s.ms-d->start>=WINDOW_MS){State_Reset();}else{Detection_Update(d,s,f);if(d->impact&&d->orientation&&d->still>=STILL_MS)d->state=CONFIRMED;}} if(d->state==NORMAL && f.magnitude>=GRAVITY_MIN&&f.magnitude<=GRAVITY_MAX){prior=s;ready=1;}return d->state;}
