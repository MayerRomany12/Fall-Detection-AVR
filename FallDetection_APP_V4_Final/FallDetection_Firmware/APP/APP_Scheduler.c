#include "APP_Scheduler.h"
#include "APP_config.h"
#include "Feature_Extraction.h"
#include "State_Machine.h"
#include "Alert_Manager.h"
#include "Event_Manager.h"
#include "Communication_Manager.h"
volatile State app_state;volatile Features app_features;
void APP_Reset(void){Feature_Reset();State_Reset();Alert_Reset();Event_Reset();Comm_Reset();app_state=NORMAL;app_features=(Features){0};}
State APP_Step(SensorData s){State old=app_state;Features f=Feature_Update(s);app_features=f;app_state=State_Update(s,f,Alert_Button(s));Event_Update(old,app_state,s.ms);Alert_Update(app_state,s);Comm_Publish(s,app_state,last_event);return app_state;}
