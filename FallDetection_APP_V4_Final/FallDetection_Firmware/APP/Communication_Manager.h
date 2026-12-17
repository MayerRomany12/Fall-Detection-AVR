#ifndef COMMUNICATION_MANAGER_H
#define COMMUNICATION_MANAGER_H
#include "APP_types.h"
void Comm_Reset(void);
void Comm_Receive(uint8_t byte);
void Comm_ReceiveTimed(uint8_t byte,uint32_t now);
void Comm_RxService(uint32_t now);
void Comm_RxFault(void);
extern volatile uint8_t ai_prediction,ai_confidence,rx_link_fault;
extern volatile uint16_t rx_invalid;
void Comm_Publish(SensorData s, State state, Event event);
uint8_t Comm_Peek(uint8_t *byte);
void Comm_Consume(void);
extern volatile uint16_t tx_dropped,tx_event_overflow,tx_event_frames,tx_sample_replaced;
extern volatile uint8_t tx_event_pending;
#endif
