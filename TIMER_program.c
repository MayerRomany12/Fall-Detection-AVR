/*
 *  Author: Mayer_R
 */ 

#include <avr/io.h>
#include <avr/interrupt.h>
#include "TIMER_interface.h"

volatile unsigned long TIMER0_TickCount = 0;

void TIMER0_Init(void)
{
	/* Stop Timer0 */
	TCCR0 = 0;

	/* Reset Counter */
	TCNT0 = 0;

	/* Set Compare Value */
	OCR0 = 249;

	/* CTC Mode */
	TCCR0 |= (1 << WGM01);

	/* Clear Compare Match Flag */
	TIFR |= (1 << OCF0);

	/* Enable Compare Match Interrupt */
	TIMSK |= (1 << OCIE0);

	/* Prescaler = 64 */
	TCCR0 |= (1 << CS01) | (1 << CS00);

	TIMER0_TickCount = 0;
}

unsigned long TIMER0_GetTickCount(void)
{
	unsigned long TickCount;
	unsigned char SREG_Value;

	/* Save Interrupt State */
	SREG_Value = SREG;

	/* Disable Interrupts */
	cli();

	/* Read Counter */
	TickCount = TIMER0_TickCount;

	/* Restore Interrupt State */
	SREG = SREG_Value;

	return TickCount;
}

/* Timer0 Compare Match Interrupt */
ISR(TIMER0_COMP_vect)
{
	TIMER0_TickCount++;
}
