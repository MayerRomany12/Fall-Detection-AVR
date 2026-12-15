/*
 *  Author: Mayer_R
 */ 



#ifndef MOTOR_INTERFACE_H
#define MOTOR_INTERFACE_H

#define MOTOR_OFF  0
#define MOTOR_ON   1

unsigned char MOTOR_Init(unsigned char PORT, unsigned char PIN);

void MOTOR_TurnOn(void);

void MOTOR_TurnOff(void);

void MOTOR_SetState(unsigned char STATE);

#endif
