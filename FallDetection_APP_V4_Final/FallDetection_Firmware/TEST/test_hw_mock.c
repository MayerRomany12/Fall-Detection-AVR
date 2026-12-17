/* Host integration test of the real Hardware_Adapter with fake peripheral APIs.
 * This is not a model of electrical hardware or ISR/baud timing. */
#include <assert.h>
#include <stdio.h>
#include <string.h>
#include "../APP/Hardware_Adapter.h"
#include "../APP/APP_Scheduler.h"
#include "../APP/Communication_Manager.h"
#include "../APP/Event_Manager.h"
#include "../APP/APP_config.h"
#include "../APP/Alert_Manager.h"
#include "../HAL/ADXL345/ADXL345_interface.h"
#include "../HAL/VELOSTAT/VELOSTAT_interface.h"
#include "../HAL/PIEZO/PIEZO_interface.h"
#include "../HAL/MICROSWITCH/MICROSWITCH_interface.h"
#include "../HAL/LCD/LCD_interface.h"
#include "../HAL/LED/LED_interface.h"
#include "../HAL/BUZZER/BUZZER_interface.h"
#include "../MCAL/ADC/ADC_interface.h"
#include "../MCAL/TWI/TWI_interface.h"
#include "../MCAL/UART/UART_interface.h"

static uint32_t now,started_acc,started_adc;
static unsigned acc_starts,pressure_starts,piezo_starts,led_calls,buzzer_calls;
static uint8_t acc_busy,adc_busy,hang_acc,hang_adc,strap=1,uart_error,send_block;
static uint8_t fail_init,init_wait,fail_acc,adc_owner;
static char lcd[17],rxbuf[32];
static unsigned rx_pos;
static uint8_t txframe[18],txpos;
static unsigned txframes,event_frames;
static unsigned button_pressed;
static unsigned init_calls;
void ADC_Init(void){adc_busy=0;adc_owner=0;}
void TWI_Init(void){acc_busy=0;}
void UART_Init(void){txpos=rx_pos=0;txframes=event_frames=0;rxbuf[0]=0;}
unsigned char TWI_GetStatus(void){return (acc_busy||init_wait)?TWI_BUSY:TWI_COMPLETE;}
unsigned char ADXL345_Init(void){++init_calls;if(fail_init)return ADXL345_INIT_ERROR;return init_wait?ADXL345_INIT_BUSY:ADXL345_INIT_READY;}
unsigned char ADXL345_ReadXYZ(void){assert(!acc_busy);acc_busy=1;started_acc=now;++acc_starts;return 1;}
unsigned char ADXL345_GetStatus(void){if(hang_acc)return ADXL345_BUSY;if(now-started_acc<1u)return ADXL345_BUSY;acc_busy=0;return fail_acc?ADXL345_ERROR:ADXL345_COMPLETE;}
/* At 200 ms deliver a 565-count impact with each axis under 512. */
signed int ADXL345_GetX(void){return started_acc==200?400:started_acc>200?256:0;}
signed int ADXL345_GetY(void){return 0;}
signed int ADXL345_GetZ(void){return started_acc==200?400:started_acc>200?0:256;}
unsigned char VELOSTAT_Init(unsigned char c){assert(c==0);return 1;}
unsigned char VELOSTAT_StartRead(void){assert(!adc_busy);adc_busy=1;adc_owner=1;started_adc=now;++pressure_starts;return 1;}
unsigned char VELOSTAT_GetStatus(void){assert(adc_owner==1);if(hang_adc||now-started_adc<1u)return VELOSTAT_BUSY;adc_busy=0;return VELOSTAT_COMPLETE;}
unsigned int VELOSTAT_GetValue(void){assert(!adc_busy&&adc_owner==1);return 300;}
unsigned char PIEZO_Init(unsigned char c){assert(c==7);return 1;}
unsigned char PIEZO_StartRead(void){assert(!adc_busy);adc_busy=1;adc_owner=2;started_adc=now;++piezo_starts;return 1;}
unsigned char PIEZO_GetStatus(void){assert(adc_owner==2);if(hang_adc||now-started_adc<1u)return PIEZO_BUSY;adc_busy=0;return PIEZO_COMPLETE;}
unsigned int PIEZO_GetValue(void){assert(!adc_busy&&adc_owner==2);return 10;}
unsigned char MICROSWITCH_Init(unsigned char port,unsigned char pin){assert(port==DIO_PORTB&&pin==DIO_PIN3);return 1;}
unsigned char MICROSWITCH_GetState(void){return strap;}
unsigned char LCD_Init(void){lcd[0]=0;return 1;}
void LCD_Task(void){}
unsigned char LCD_GetStatus(void){return LCD_READY;}
unsigned char LCD_SetCursor(unsigned char r,unsigned char c){assert(!r&&!c);return 1;}
unsigned char LCD_SendString(char *s){assert(strlen(s)==16);memcpy(lcd,s,17);return 1;}
unsigned char LED_Init(unsigned char led){assert(led==LED_BLUE);++led_calls;return 1;}
void LED_SetState(unsigned char led,unsigned char v){assert(led==LED_BLUE&&v<=1);++led_calls;}
unsigned char BUZZER_Init(unsigned char p,unsigned char pin){assert(p==DIO_PORTC&&pin==DIO_PIN5);++buzzer_calls;return 1;}
void BUZZER_SetState(unsigned char v){assert(v<=1);++buzzer_calls;}
void SetPinDirection(unsigned char p,unsigned char pin,unsigned char d){(void)p;(void)pin;(void)d;}
void SetPullUp(unsigned char p,unsigned char pin,unsigned char v){(void)p;(void)pin;(void)v;}
unsigned char GetPinValue(unsigned char p,unsigned char pin){(void)p;(void)pin;return button_pressed?0:1;}
unsigned char UART_GetError(void){return uart_error;}
unsigned char UART_ReceiveByte(unsigned char *b){if(!rxbuf[rx_pos])return 0;*b=(uint8_t)rxbuf[rx_pos++];return 1;}
unsigned char UART_SendByte(unsigned char b){
 uint8_t i,crc=0;
 if(send_block)return 0;
 txframe[txpos++]=b;
 if(txpos==18){assert(txframe[0]==0xA5&&txframe[1]==0x5A);for(i=2;i<17;i++)crc^=txframe[i];assert(crc==txframe[17]);++txframes;if(txframe[2]==2)++event_frames;txpos=0;}
 return 1;
}
static void tick(uint32_t t){now=t;HW_Task(t);}
static void advance(uint32_t from,uint32_t to){for(uint32_t t=from;t<=to;t++)tick(t);}
static void reset(void){
 APP_Reset();hang_acc=hang_adc=fail_init=init_wait=fail_acc=uart_error=send_block=0;
 strap=1;button_pressed=0;now=0;acc_starts=pressure_starts=piezo_starts=led_calls=buzzer_calls=init_calls=0;
 HW_Init();
}
int main(void){
 reset();advance(0,2000);
 assert(hw_samples_processed==100 && hw_missed_slots==0 && hw_late_slots==0);
 assert(last_event.id==1&&app_state==ALERT&&event_frames==1);
 assert(hw_last_sample.acc_ok&&hw_last_sample.pressure_ok);
 assert(txframes>90&&tx_event_overflow==0);
 #if BOARD_ENABLE_PIEZO
 assert(piezo_starts>0&&hw_last_sample.piezo_ok);
 #else
 assert(piezo_starts==0&&!hw_last_sample.piezo_ok);
 #endif
 #if BOARD_ENABLE_BLUE_LED
 assert(led_calls>0);
 #else
 assert(!led_calls);
 #endif
 #if BOARD_ENABLE_BUZZER
 assert(buzzer_calls>0);
 #else
 assert(!buzzer_calls);
 #endif
 #if BOARD_ENABLE_LCD
 assert(!memcmp(lcd,"FALL ALERT",10));
 #endif
 #if BOARD_ENABLE_BUTTON
 button_pressed=1;advance(2001,2120);assert(app_state==NORMAL&&last_event.id==1);
 #endif
 puts("hardware adapter nominal / optional peripherals PASS");

 reset();advance(0,80);hang_acc=hang_adc=1;advance(81,180);
 assert(hw_acc_timeouts==1&&hw_adc_timeouts==1&&hw_acc_blocked&&hw_adc_blocked);
 assert(!hw_last_sample.acc_ok&&!hw_last_sample.pressure_ok&&warning);
 unsigned a=acc_starts,p=pressure_starts;
 advance(181,220);assert(acc_starts==a&&pressure_starts==p);
 hang_acc=hang_adc=0;advance(221,300);
 assert(hw_last_sample.acc_ok&&hw_last_sample.pressure_ok&&!hw_acc_blocked&&!hw_adc_blocked);
 puts("late sensor completion / quarantine / resume PASS");

 reset();init_wait=1;advance(0,300);
 assert(hw_init_timeout&&hw_acc_blocked&&!hw_last_sample.acc_ok&&warning);
 init_wait=0;advance(301,380);assert(hw_last_sample.acc_ok&&!hw_acc_blocked);
 puts("ADXL initialization timeout and late recovery PASS");

 reset();fail_init=1;advance(0,100);assert(hw_acc_init_status==ADXL345_INIT_ERROR&&!hw_last_sample.acc_ok&&warning);
 assert(init_calls==1);puts("ADXL terminal init error fail-closed PASS");

 reset();advance(0,80);fail_acc=1;advance(81,120);assert(!hw_last_sample.acc_ok&&hw_acc_errors>0);
 fail_acc=0;advance(121,180);assert(hw_last_sample.acc_ok);puts("ADXL read error and retry PASS");

 reset();advance(0,60);tick(105);assert(hw_missed_slots==1&&hw_late_slots==1&&!hw_last_sample.acc_ok);
 advance(106,180);assert(hw_last_sample.acc_ok&&app_features.continuous);
 puts("missed schedule slots are not fabricated PASS");

 reset();advance(0,100);strap=0;advance(101,140);assert(warning&&!hw_last_sample.strap);
 strap=1;advance(141,200);assert(!warning&&hw_last_sample.strap);puts("strap recovery PASS");

 reset();strcpy(rxbuf,"AF094\n");advance(0,100);assert(ai_prediction==1);
 uart_error=1;advance(101,120);assert(rx_link_fault&&ai_prediction==0);
 send_block=1;advance(121,1900);assert(last_event.id==1&&app_state==ALERT&&tx_event_pending==1&&tx_dropped);
 send_block=0;advance(1901,2000);assert(event_frames==1&&tx_event_pending==0);
 puts("UART RX quarantine / TX blocked / event drained PASS");
 return 0;
}
