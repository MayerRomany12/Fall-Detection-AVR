#include "Sensor_Acquisition.h"
#include "APP_config.h"
SensorData Sim_Read(uint8_t scenario,uint16_t i){SensorData s={0};s.ms=(uint32_t)i*SAMPLE_MS;s.z=256;s.strap=s.acc_ok=s.pressure_ok=s.piezo_ok=1;s.pressure=300;s.piezo=10; if(scenario==1){s.x=(i%2)?50:-50;} if(scenario>=2&&scenario<=5){if(i==10)s.z=600; if(i>10&&scenario!=2){s.x=256;s.z=0;} if(scenario==4&&i>10)s.y=(i%2)?100:-100; if(scenario==5&&i>=110&&i<120)s.button=1;} if(scenario==6)s.strap=0;if(scenario==7)s.acc_ok=0;return s;}
