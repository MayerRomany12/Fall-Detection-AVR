/* Shared timestamped simulated inputs and actual outputs for independent Python replay. */
#include <stdio.h>
#include "../APP/APP_Scheduler.h"
#include "../APP/Sensor_Acquisition.h"
#include "../APP/Event_Manager.h"
#include "../APP/Communication_Manager.h"
#include "../APP/Alert_Manager.h"
int main(void){
 unsigned k,i,n;
 puts("scenario,sample,ms,x,y,z,pressure,piezo,strap,button,acc_ok,pressure_ok,piezo_ok,state,event_id,event_ms,magnitude,delta,orientation,pressure_delta,piezo_delta,peak,inactivity_ms,valid,continuous,pressure_valid,piezo_valid,warning");
 for(k=0;k<16;k++){
  APP_Reset();n=k==13?400:200;
  for(i=0;i<n;i++){
   SensorData s=Sim_Read(k<8?k:3,i);
   uint8_t b;
   if(k>=8&&k<=11){if(i==10){s.z=420;if(k==8||k==10)s.pressure=500;if(k==11)s.piezo=300;}if(k==10)s.pressure_ok=s.piezo_ok=0;}
   if(k==12)s.pressure_ok=s.piezo_ok=0;
   if(k==13){s=Sim_Read(5,i%200);s.ms=(uint32_t)i*20u;}
   if(k==14){s=Sim_Read(0,i);if(i>=30&&i<40)s.strap=0;if(i>=50&&i<60)s.acc_ok=0;if(i>=100)s.ms+=20;}
   if(k==15){s=Sim_Read(3,i);if(i==5)s.z=70; if(i==10){s.x=400;s.z=400;}if(i>=100)s.acc_ok=0;}
   APP_Step(s);while(Comm_Peek(&b))Comm_Consume();
   printf("%u,%u,%lu,%d,%d,%d,%u,%u,%u,%u,%u,%u,%u,%u,%lu,%lu,%u,%u,%u,%u,%u,%u,%u,%u,%u,%u,%u,%u\n",
    k,i,(unsigned long)s.ms,s.x,s.y,s.z,s.pressure,s.piezo,s.strap,s.button,s.acc_ok,s.pressure_ok,s.piezo_ok,
    (unsigned)app_state,(unsigned long)last_event.id,(unsigned long)last_event.ms,
    app_features.magnitude,app_features.delta,app_features.orientation,app_features.pressure_delta,app_features.piezo_delta,
    app_features.peak,app_features.inactivity_ms,app_features.valid,app_features.continuous,app_features.pressure_valid,app_features.piezo_valid,warning);
  }
 }
 return 0;
}
