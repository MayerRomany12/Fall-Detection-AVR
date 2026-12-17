#include "Fall_Detection.h"
#include "APP_config.h"
#include "Feature_Extraction.h"
void Detection_Update(Detector *d,SensorData s,Features f){ if(f.magnitude>=IMPACT)d->impact=1; if(f.magnitude<=LOW_G)d->low=1; if((f.pressure_valid&&f.pressure_delta>=PRESSURE_DELTA)||(f.piezo_valid&&f.piezo_delta>=PIEZO_DELTA))d->support=1; if(d->support&&f.magnitude>=SUPPORT_IMPACT)d->impact=1; if(f.magnitude>=GRAVITY_MIN && f.magnitude<=GRAVITY_MAX && VectorDistance(s.x,s.y,s.z,d->bx,d->by,d->bz)>=ORIENTATION_DELTA)d->orientation=1; if(d->impact && f.continuous && f.delta<=STILL_DELTA && f.magnitude>=GRAVITY_MIN && f.magnitude<=GRAVITY_MAX)d->still+=SAMPLE_MS;else d->still=0; }
