/*
 *  Author: Mayer_R
 */ 


#ifndef EXTI_INTERFACE_H
#define EXTI_INTERFACE_H

#define EXTI_INT0       0
#define EXTI_INT1       1
#define EXTI_INT2       2

#define EXTI_LOW_LEVEL  0
#define EXTI_ANY_CHANGE 1
#define EXTI_FALLING    2
#define EXTI_RISING     3

void EXTI_Init(unsigned char INT, unsigned char MODE);
void EXTI_Enable(unsigned char INT);
void EXTI_Disable(unsigned char INT);

unsigned char EXTI_GetFlag(unsigned char INT);
void EXTI_ClearFlag(unsigned char INT);

extern volatile unsigned char EXTI_INT0_Flag;
extern volatile unsigned char EXTI_INT1_Flag;
extern volatile unsigned char EXTI_INT2_Flag;

#endif
