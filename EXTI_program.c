/*
 *  Author: Mayer_R
 */ 


#include <avr/io.h>
#include <avr/interrupt.h>

#include "EXTI_interface.h"

volatile unsigned char EXTI_INT0_Flag = 0;
volatile unsigned char EXTI_INT1_Flag = 0;
volatile unsigned char EXTI_INT2_Flag = 0;

void EXTI_Init(unsigned char INT, unsigned char MODE)
{
	if(INT == EXTI_INT0)
	{
		MCUCR &= 0xFC;

		if(MODE == EXTI_ANY_CHANGE)
		{
			MCUCR |= (1 << ISC00);
		}
		else if(MODE == EXTI_FALLING)
		{
			MCUCR |= (1 << ISC01);
		}
		else if(MODE == EXTI_RISING)
		{
			MCUCR |= (1 << ISC01) | (1 << ISC00);
		}
		else if(MODE != EXTI_LOW_LEVEL)
		{
			return;
		}

		GIFR |= (1 << INTF0);
		EXTI_INT0_Flag = 0;
	}
	else if(INT == EXTI_INT1)
	{
		MCUCR &= 0xF3;

		if(MODE == EXTI_ANY_CHANGE)
		{
			MCUCR |= (1 << ISC10);
		}
		else if(MODE == EXTI_FALLING)
		{
			MCUCR |= (1 << ISC11);
		}
		else if(MODE == EXTI_RISING)
		{
			MCUCR |= (1 << ISC11) | (1 << ISC10);
		}
		else if(MODE != EXTI_LOW_LEVEL)
		{
			return;
		}

		GIFR |= (1 << INTF1);
		EXTI_INT1_Flag = 0;
	}
	else if(INT == EXTI_INT2)
	{
		if(MODE == EXTI_FALLING)
		{
			MCUCSR &= ~(1 << ISC2);
		}
		else if(MODE == EXTI_RISING)
		{
			MCUCSR |= (1 << ISC2);
		}
		else
		{
			return;
		}

		GIFR |= (1 << INTF2);
		EXTI_INT2_Flag = 0;
	}
}

void EXTI_Enable(unsigned char INT)
{
	if(INT == EXTI_INT0)
	{
		GICR |= (1 << INT0);
	}
	else if(INT == EXTI_INT1)
	{
		GICR |= (1 << INT1);
	}
	else if(INT == EXTI_INT2)
	{
		GICR |= (1 << INT2);
	}
}

void EXTI_Disable(unsigned char INT)
{
	if(INT == EXTI_INT0)
	{
		GICR &= ~(1 << INT0);
	}
	else if(INT == EXTI_INT1)
	{
		GICR &= ~(1 << INT1);
	}
	else if(INT == EXTI_INT2)
	{
		GICR &= ~(1 << INT2);
	}
}

unsigned char EXTI_GetFlag(unsigned char INT)
{
	if(INT == EXTI_INT0)
	{
		return EXTI_INT0_Flag;
	}
	else if(INT == EXTI_INT1)
	{
		return EXTI_INT1_Flag;
	}
	else if(INT == EXTI_INT2)
	{
		return EXTI_INT2_Flag;
	}

	return 0;
}

void EXTI_ClearFlag(unsigned char INT)
{
	if(INT == EXTI_INT0)
	{
		EXTI_INT0_Flag = 0;
	}
	else if(INT == EXTI_INT1)
	{
		EXTI_INT1_Flag = 0;
	}
	else if(INT == EXTI_INT2)
	{
		EXTI_INT2_Flag = 0;
	}
}

ISR(INT0_vect)
{
	EXTI_INT0_Flag = 1;
}

ISR(INT1_vect)
{
	EXTI_INT1_Flag = 1;
}

ISR(INT2_vect)
{
	EXTI_INT2_Flag = 1;
}
