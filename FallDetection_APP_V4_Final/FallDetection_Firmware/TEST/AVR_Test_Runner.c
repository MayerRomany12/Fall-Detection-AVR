#include "AVR_Test_Runner.h"
#include "../APP/APP_config.h"
#if APP_SIMULATION_MODE && APP_TEST_MODE
#include "../APP/APP_Scheduler.h"
#include "../APP/Sensor_Acquisition.h"
#include "../APP/Event_Manager.h"
#include "../APP/Communication_Manager.h"
#include "../APP/Alert_Manager.h"
#include "../APP/State_Machine.h"
volatile uint8_t tests_total=TEST_COUNT,tests_passed,tests_failed,tests_finished,failed_test_id,current_test;
volatile uint8_t test_results[TEST_COUNT];
volatile uint16_t failed_check_line;
static volatile uint8_t startup_probe[3]={0xA6,0x39,0xC5};
volatile uint8_t tests_startup_data_ok,tests_initial_total;
#define CHECK(x) do { if(!(x)){if(!failed_check_line)failed_check_line=__LINE__;return 0;} }while(0)
static void drain(void){uint8_t b;while(Comm_Peek(&b))Comm_Consume();}
static void rx(const char *p){while(*p)Comm_Receive((uint8_t)*p++);}
static uint32_t read32(const uint8_t *p){return (uint32_t)p[0]|((uint32_t)p[1]<<8)|((uint32_t)p[2]<<16)|((uint32_t)p[3]<<24);}
static uint8_t pull_frame(uint8_t *f){uint8_t j,c=0;for(j=0;j<18;j++){if(!Comm_Peek(&f[j]))return 0;Comm_Consume();}for(j=2;j<17;j++)c^=f[j];return f[0]==0xA5&&f[1]==0x5A&&f[17]==c;}
static uint8_t run(uint8_t k){Event e={0};SensorData s;uint16_t i;uint8_t b,frame[18],crc=0;APP_Reset();
 if(k<8){for(i=0;i<200;i++){APP_Step(Sim_Read(k,i));drain();}CHECK(last_event.id==(uint32_t)(k==3||k==5));CHECK(app_state==(k==3?ALERT:NORMAL));CHECK(warning==(k>=6));CHECK(led_red==(k==3));CHECK(led_blue==(k>=6));CHECK(led_green==(k!=3&&k<6));CHECK(tx_dropped==0);return 1;}
 switch(k){
 case 8: case 9: case 10: case 11:
 for(i=0;i<200;i++){s=Sim_Read(3,i);if(i==10){s.z=420;if(k==8||k==10)s.pressure=500;if(k==11)s.piezo=300;}if(k==10)s.pressure_ok=s.piezo_ok=0;APP_Step(s);drain();}CHECK(last_event.id==(uint32_t)(k==8||k==11));CHECK(app_state==((k==8||k==11)?ALERT:NORMAL));break;
 case 12: APP_Step(Sim_Read(0,0));for(i=0;i<18;i++){CHECK(Comm_Peek(&b));frame[i]=b;Comm_Consume();}CHECK(!Comm_Peek(&b));CHECK(frame[0]==0xA5&&frame[1]==0x5A&&frame[2]==1&&frame[11]==0&&frame[12]==1);for(i=2;i<17;i++)crc^=frame[i];CHECK(crc==frame[17]);break;
 case 13: for(i=0;i<400;i++){s=Sim_Read(5,i%200);s.ms=(uint32_t)i*20u;APP_Step(s);drain();}CHECK(last_event.id==2&&app_state==NORMAL);break;
 case 14: s=Sim_Read(0,0);APP_Step(s);s.ms=20;s.strap=0;APP_Step(s);CHECK(warning);s.ms=40;s.strap=1;APP_Step(s);CHECK(!app_features.continuous);s.ms=60;APP_Step(s);CHECK(app_features.continuous&&!warning);break;
 case 15: s=Sim_Read(0,0);APP_Step(s);s.ms=40;APP_Step(s);CHECK(!app_features.continuous);s.ms=60;s.acc_ok=0;APP_Step(s);CHECK(warning&&!app_features.valid);s.ms=80;s.acc_ok=1;APP_Step(s);CHECK(!app_features.continuous);s.ms=100;APP_Step(s);CHECK(app_features.continuous&&!warning);break;
 case 16: s=Sim_Read(0,0);s.button=1;CHECK(!Alert_Button(s));s.ms=20;s.button=0;CHECK(!Alert_Button(s));s.ms=40;s.button=1;CHECK(!Alert_Button(s));s.ms=100;CHECK(Alert_Button(s));s.ms=120;CHECK(!Alert_Button(s));break;
 case 17: s=Sim_Read(0,0);Alert_Update(ALERT,s);CHECK(buzzer);s.ms=250;Alert_Update(ALERT,s);CHECK(!buzzer);s.ms=500;Alert_Update(ALERT,s);CHECK(buzzer);break;
 case 18: for(i=0;i<200;i++)APP_Step(Sim_Read(3,i));CHECK(app_state==ALERT&&tx_dropped>0);drain();APP_Step(Sim_Read(3,200));CHECK(Comm_Peek(&b)&&b==0xA5);Comm_Consume();Comm_Consume();CHECK(Comm_Peek(&b)&&b==2);break;
 case 19: rx("AF094\nAN100\n");CHECK(ai_prediction==2&&ai_confidence==100&&rx_invalid==0);break;
 case 20: rx("AF094\nAN999\nAF0X4\nAF094extra\n\n");CHECK(ai_prediction==1&&ai_confidence==94&&rx_invalid==4);rx("AN000\n");CHECK(ai_prediction==2&&ai_confidence==0);break;
 case 21: for(i=0;i<200;i++){s=Sim_Read(3,i);s.pressure_ok=s.piezo_ok=0;APP_Step(s);drain();}CHECK(app_state==ALERT&&last_event.id==1);break;
 case 22: for(i=0;i<200;i++){APP_Step(Sim_Read(0,i));rx("AF100\n");drain();}CHECK(app_state==NORMAL&&last_event.id==0&&ai_prediction==1);break;
 case 23: s=Sim_Read(0,0);Comm_Publish(s,NORMAL,e);for(i=1;i<=5;i++){e.id=i;e.ms=(uint32_t)i*100u;Comm_Publish(s,ALERT,e);}CHECK(tx_event_pending==4&&tx_event_overflow==1);CHECK(pull_frame(frame)&&frame[2]==1);for(i=1;i<=4;i++){Comm_Publish(s,ALERT,e);CHECK(pull_frame(frame)&&frame[2]==2&&read32(frame+7)==i&&read32(frame+3)==(uint32_t)i*100u);}CHECK(tx_event_pending==0&&tx_event_frames==4);Comm_Publish(s,NORMAL,e);CHECK(pull_frame(frame)&&frame[2]==1);break;
 case 24: Comm_ReceiveTimed('A',0);Comm_ReceiveTimed('F',1);Comm_RxService(101);Comm_ReceiveTimed('0',102);Comm_ReceiveTimed('9',103);Comm_ReceiveTimed('4',104);Comm_ReceiveTimed('\n',105);CHECK(rx_invalid==1&&!ai_prediction);rx("AN057\n");CHECK(ai_prediction==2&&ai_confidence==57);Comm_RxFault();rx("AF100\n");CHECK(rx_link_fault&&!ai_prediction);break;
 case 25: s=Sim_Read(0,0);s.ms=0xFEDCBA98UL;s.x=-123;s.z=-256;Comm_Publish(s,NORMAL,e);CHECK(pull_frame(frame)&&frame[2]==1&&read32(frame+3)==s.ms&&frame[7]==0x85&&frame[8]==0xFF&&frame[11]==0&&frame[12]==0xFF);break;
 case 26: APP_Step(Sim_Read(3,0));APP_Reset();CHECK(app_features.peak==0&&app_features.valid==0&&last_event.id==0&&tx_event_pending==0&&app_state==NORMAL);break;
 default:return 0;}return 1;}
void Tests_Run(void){uint8_t i;tests_initial_total=tests_total;tests_startup_data_ok=(startup_probe[0]==0xA6&&startup_probe[1]==0x39&&startup_probe[2]==0xC5&&tests_initial_total==TEST_COUNT);tests_total=TEST_COUNT;current_test=0;tests_finished=tests_passed=tests_failed=failed_test_id=0;failed_check_line=0;for(i=0;i<TEST_COUNT;i++)test_results[i]=0;for(i=0;i<TEST_COUNT;i++){current_test=i+1;if(run(i)){test_results[i]=1;tests_passed++;}else{test_results[i]=2;tests_failed++;if(!failed_test_id)failed_test_id=i+1;}}tests_finished=1;}
#endif
