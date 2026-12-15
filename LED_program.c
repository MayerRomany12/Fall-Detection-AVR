/*
 *  Author: Mayer_R
 */ 


#include "LED_interface.h"
#include "../../MCAL/DIO/DIO_interface.h"

unsigned char LED_Init(unsigned char LED)
{
	if(LED == LED_RED)
	{
		SetPinDirection(DIO_PORTC, DIO_PIN0, DIO_OUTPUT);
		SetPinValue(DIO_PORTC, DIO_PIN0, DIO_LOW);
	}
	else if(LED == LED_GREEN)
	{
		SetPinDirection(DIO_PORTC, DIO_PIN1, DIO_OUTPUT);
		SetPinValue(DIO_PORTC, DIO_PIN1, DIO_LOW);
	}
	else if(LED == LED_BLUE)
	{
		SetPinDirection(DIO_PORTC, DIO_PIN2, DIO_OUTPUT);
		SetPinValue(DIO_PORTC, DIO_PIN2, DIO_LOW);
	}
	else
	{
		return 0;
	}

	return 1;
}

void LED_TurnOn(unsigned char LED)
{
	if(LED == LED_RED)
	{
		SetPinValue(DIO_PORTC, DIO_PIN0, DIO_HIGH);
	}
	else if(LED == LED_GREEN)
	{
		SetPinValue(DIO_PORTC, DIO_PIN1, DIO_HIGH);
	}
	else if(LED == LED_BLUE)
	{
		SetPinValue(DIO_PORTC, DIO_PIN2, DIO_HIGH);
	}
}

void LED_TurnOff(unsigned char LED)
{
	if(LED == LED_RED)
	{
		SetPinValue(DIO_PORTC, DIO_PIN0, DIO_LOW);
	}
	else if(LED == LED_GREEN)
	{
		SetPinValue(DIO_PORTC, DIO_PIN1, DIO_LOW);
	}
	else if(LED == LED_BLUE)
	{
		SetPinValue(DIO_PORTC, DIO_PIN2, DIO_LOW);
	}
}

void LED_SetState(unsigned char LED, unsigned char STATE)
{
	if(STATE == LED_ON)
	{
		LED_TurnOn(LED);
	}
	else
	{
		LED_TurnOff(LED);
	}
}
