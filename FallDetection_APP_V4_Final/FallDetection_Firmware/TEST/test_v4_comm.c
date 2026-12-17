#include <assert.h>
#include <stdio.h>
#include "../APP/Communication_Manager.h"
#include "../APP/Sensor_Acquisition.h"
#include "../APP/APP_config.h"
static unsigned get_frame(uint8_t *f){
 unsigned i;uint8_t crc=0;
 for(i=0;i<18;i++){assert(Comm_Peek(&f[i]));Comm_Consume();}
 assert(!Comm_Peek(&crc));crc=0;
 assert(f[0]==0xA5&&f[1]==0x5A);
 for(i=2;i<17;i++)crc^=f[i];
 assert(crc==f[17]);return f[2];
}
static uint32_t get32(const uint8_t *p){return (uint32_t)p[0]|((uint32_t)p[1]<<8)|((uint32_t)p[2]<<16)|((uint32_t)p[3]<<24);}
int main(void){
 uint8_t f[18];SensorData s=Sim_Read(0,0);Event e={0};unsigned i;
 Comm_Reset();Comm_Publish(s,NORMAL,e);
 for(i=1;i<=5;i++){e.id=i;e.ms=i*100u;Comm_Publish(s,ALERT,e);}
 assert(tx_event_pending==4&&tx_event_overflow==1&&tx_dropped==5);
 assert(get_frame(f)==1);
 for(i=1;i<=4;i++){Comm_Publish(s,ALERT,e);assert(get_frame(f)==2&&get32(f+7)==i&&get32(f+3)==i*100u);}
 assert(tx_event_pending==0&&tx_event_frames==4&&tx_sample_replaced==4&&tx_event_overflow==1);
 Comm_Publish(s,NORMAL,e);assert(get_frame(f)==1);
 puts("event FIFO order, overflow accounting, no duplicate PASS");
 Comm_Reset();e=(Event){0};s.x=-123;s.y=45;s.z=-256;s.ms=0xFEDCBA98UL;
 Comm_Publish(s,NORMAL,e);assert(get_frame(f)==1&&get32(f+3)==s.ms);
 assert(f[7]==0x85&&f[8]==0xFF&&f[11]==0&&f[12]==0xFF);
 puts("signed raw data encoding PASS");
 Comm_Reset();Comm_ReceiveTimed('A',0);Comm_ReceiveTimed('F',1);
 Comm_RxService(101);Comm_ReceiveTimed('0',102);Comm_ReceiveTimed('9',103);Comm_ReceiveTimed('4',104);Comm_ReceiveTimed('\n',105);
 assert(!ai_prediction&&rx_invalid==1);
 const char *line="AN057\n";for(i=0;line[i];i++)Comm_ReceiveTimed((uint8_t)line[i],110+i);
 assert(ai_prediction==2&&ai_confidence==57);Comm_RxFault();assert(rx_link_fault&&!ai_prediction);
 for(i=0;line[i];i++)Comm_ReceiveTimed((uint8_t)line[i],120+i);
 assert(!ai_prediction);puts("partial RX timeout, resync, sticky UART fault PASS");
 return 0;
}
