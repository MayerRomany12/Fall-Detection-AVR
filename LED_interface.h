/*
 *  Author: Mayer_R
 */ 


#ifndef LED_INTERFACE_H
#define LED_INTERFACE_H

#define LED_RED       0
#define LED_GREEN     1
#define LED_BLUE      2

#define LED_OFF       0
#define LED_ON        1

unsigned char LED_Init(unsigned char LED);
void LED_TurnOn(unsigned char LED);
void LED_TurnOff(unsigned char LED);
void LED_SetState(unsigned char LED, unsigned char STATE);

#endif
