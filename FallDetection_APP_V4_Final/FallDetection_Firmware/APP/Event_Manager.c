#include "Event_Manager.h"
#include "APP_config.h"
Event last_event;void Event_Reset(void){last_event=(Event){0};}void Event_Update(State old,State now,uint32_t ms){if(old!=CONFIRMED&&now==CONFIRMED){last_event.id++;last_event.ms=ms;}}
