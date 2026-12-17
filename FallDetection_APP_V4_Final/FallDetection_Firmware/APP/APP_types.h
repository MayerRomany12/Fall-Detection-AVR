#ifndef APP_TYPES_H
#define APP_TYPES_H
#include <stdint.h>
typedef enum { NORMAL, SUSPECTED, CONFIRMED, ALERT } State;
typedef struct { uint32_t ms; int16_t x,y,z; uint16_t pressure,piezo; uint8_t strap,button,acc_ok,pressure_ok,piezo_ok; } SensorData;
typedef struct { uint16_t magnitude,delta,orientation,pressure_delta,piezo_delta; uint16_t peak, inactivity_ms; uint8_t valid,continuous,pressure_valid,piezo_valid; } Features;
typedef struct { State state; uint32_t start,still; uint8_t impact,low,orientation,support; int16_t bx,by,bz; } Detector;
typedef struct { uint32_t id,ms; } Event;
#endif
