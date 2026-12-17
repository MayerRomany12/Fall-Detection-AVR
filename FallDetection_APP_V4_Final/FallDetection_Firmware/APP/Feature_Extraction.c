#include "Feature_Extraction.h"
#include "APP_config.h"
static SensorData prev; static uint8_t have; static uint16_t peak,still;
static uint16_t norm(int32_t x,int32_t y,int32_t z){ uint32_t n=(uint32_t)(x*x+y*y+z*z), r=0, bit=1UL<<30; while(bit>n) bit>>=2; while(bit){if(n>=r+bit){n-=r+bit;r=(r>>1)+bit;}else r>>=1;bit>>=2;} return (uint16_t)r; }
uint16_t VectorDistance(int16_t x,int16_t y,int16_t z,int16_t a,int16_t b,int16_t c){return norm((int32_t)x-a,(int32_t)y-b,(int32_t)z-c);}
void Feature_Reset(void){have=0;peak=still=0;}
static uint16_t diff(uint16_t a,uint16_t b){return a>b?a-b:b-a;}
Features Feature_Update(SensorData s){Features f={0}; f.valid=s.acc_ok && s.x>=ACC_RAW_MIN && s.x<=ACC_RAW_MAX && s.y>=ACC_RAW_MIN && s.y<=ACC_RAW_MAX && s.z>=ACC_RAW_MIN && s.z<=ACC_RAW_MAX; if(!f.valid || !s.strap){Feature_Reset();return f;} f.magnitude=norm(s.x,s.y,s.z); f.continuous=have && s.ms-prev.ms==SAMPLE_MS; if(!f.continuous){peak=still=0;} if(f.continuous){f.delta=VectorDistance(s.x,s.y,s.z,prev.x,prev.y,prev.z); f.orientation=f.delta; if(s.pressure_ok&&prev.pressure_ok&&s.pressure<=ADC_RAW_MAX&&prev.pressure<=ADC_RAW_MAX){f.pressure_valid=1;f.pressure_delta=diff(s.pressure,prev.pressure);} if(s.piezo_ok&&prev.piezo_ok&&s.piezo<=ADC_RAW_MAX&&prev.piezo<=ADC_RAW_MAX){f.piezo_valid=1;f.piezo_delta=diff(s.piezo,prev.piezo);}} if(f.magnitude>peak)peak=f.magnitude; if(f.continuous && f.delta<=STILL_DELTA && f.magnitude>=GRAVITY_MIN && f.magnitude<=GRAVITY_MAX){if(still<=65535u-SAMPLE_MS)still+=SAMPLE_MS;}else still=0; f.peak=peak;f.inactivity_ms=still;prev=s;have=1;return f;}
