/*
 *  Author: Mayer_R
 */ 

#include <avr/io.h>
#include <avr/interrupt.h>
#include "ADC_interface.h"

volatile unsigned int ADC_Result = 0;
volatile unsigned char ADC_CompleteFlag = 0;

void ADC_Init(void)
{
	/* AVCC as Reference Voltage */
	ADMUX = (1 << REFS0);

	/* Enable ADC and ADC Interrupt */
	ADCSRA = (1 << ADEN) | (1 << ADIE);

	/* ADC Prescaler = 128 */
	ADCSRA |= (1 << ADPS2) | (1 << ADPS1) | (1 << ADPS0);
}

void ADC_StartConversion(unsigned char CHANNEL)
{
	if(CHANNEL > ADC_CHANNEL7)
	return;

	/* Select ADC Channel */
	ADMUX &= 0xE0;
	ADMUX |= CHANNEL;

	/* Clear Previous Result Flag */
	ADC_CompleteFlag = 0;

	/* Start Conversion */
	ADCSRA |= (1 << ADSC);
}

unsigned int ADC_GetResult(void)
{
	return ADC_Result;
}

unsigned char ADC_IsComplete(void)
{
	return ADC_CompleteFlag;
}

void ADC_ClearFlag(void)
{
	ADC_CompleteFlag = 0;
}

/* ADC Conversion Complete Interrupt */
ISR(ADC_vect)
{
	ADC_Result = ADC;
	ADC_CompleteFlag = 1;
}
