/*
 *  Author: Mayer_R
 */ 

#ifndef ADC_INTERFACE_H
#define ADC_INTERFACE_H

/* ADC Channels */
#define ADC_CHANNEL0  0
#define ADC_CHANNEL1  1
#define ADC_CHANNEL2  2
#define ADC_CHANNEL3  3
#define ADC_CHANNEL4  4
#define ADC_CHANNEL5  5
#define ADC_CHANNEL6  6
#define ADC_CHANNEL7  7

/* ADC Functions */
void ADC_Init(void);
void ADC_StartConversion(unsigned char CHANNEL);
unsigned int ADC_GetResult(void);
unsigned char ADC_IsComplete(void);
void ADC_ClearFlag(void);

/* ADC Interrupt Variables */
extern volatile unsigned int ADC_Result;
extern volatile unsigned char ADC_CompleteFlag;

#endif
