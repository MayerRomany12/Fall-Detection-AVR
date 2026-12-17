#ifndef EVENT_MANAGER_H
#define EVENT_MANAGER_H
#include "APP_types.h"
extern Event last_event;
void Event_Reset(void);
void Event_Update(State old,State now,uint32_t ms);
#endif
