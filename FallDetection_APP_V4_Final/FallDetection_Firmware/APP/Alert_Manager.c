#include "Alert_Manager.h"
#include "APP_config.h"
volatile uint8_t led_green,led_blue,led_red,buzzer,warning; static uint8_t raw,stable;static uint32_t changed;
void Alert_Reset(void){raw=stable=0;changed=0;led_green=led_blue=led_red=buzzer=warning=0;}
uint8_t Alert_Button(SensorData s){if(s.button!=raw){raw=s.button;changed=s.ms;}if(raw!=stable&&s.ms-changed>=DEBOUNCE_MS){stable=raw;return stable;}return 0;}
void Alert_Update(State state,SensorData s){warning=!s.strap||!s.acc_ok||s.x < ACC_RAW_MIN||s.x>ACC_RAW_MAX||s.y < ACC_RAW_MIN||s.y>ACC_RAW_MAX||s.z < ACC_RAW_MIN||s.z>ACC_RAW_MAX;led_red=state>=CONFIRMED;led_blue=!led_red&&(state==SUSPECTED||warning);led_green=!led_red&&!led_blue;buzzer=led_red&&((s.ms/BEEP_MS)%2u==0);}
