#ifndef FEATURE_EXTRACTION_H
#define FEATURE_EXTRACTION_H
#include "APP_types.h"
void Feature_Reset(void);
Features Feature_Update(SensorData s);
uint16_t VectorDistance(int16_t x,int16_t y,int16_t z,int16_t a,int16_t b,int16_t c);
#endif
