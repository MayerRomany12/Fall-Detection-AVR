/*
 *  Author: Mayer_R
 */ 



#ifndef BUZZER_INTERFACE_H
#define BUZZER_INTERFACE_H

#define BUZZER_OFF    0
#define BUZZER_ON     1

unsigned char BUZZER_Init(unsigned char PORT, unsigned char PIN);
void BUZZER_TurnOn(void);
void BUZZER_TurnOff(void);
void BUZZER_SetState(unsigned char STATE);

#endif
