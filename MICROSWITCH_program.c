/*
 *  Author: Mayer_R
 */ 

#include "MICROSWITCH_interface.h"
#include "../../MCAL/DIO/DIO_interface.h"

unsigned char MICROSWITCH_Port = 0;
unsigned char MICROSWITCH_Pin = 0;

unsigned char MICROSWITCH_Init(unsigned char PORT, unsigned char PIN)
{
	if(PORT > DIO_PORTD || PIN > DIO_PIN7)
	{
		return 0;
	}

	MICROSWITCH_Port = PORT;
	MICROSWITCH_Pin = PIN;

	SetPinDirection(MICROSWITCH_Port, MICROSWITCH_Pin, DIO_INPUT);

	SetPullUp(MICROSWITCH_Port, MICROSWITCH_Pin, DIO_HIGH);

	return 1;
}

unsigned char MICROSWITCH_GetState(void)
{
	if(GetPinValue(MICROSWITCH_Port, MICROSWITCH_Pin) == DIO_LOW)
	{
		return MICROSWITCH_PRESSED;
	}

	return MICROSWITCH_RELEASED;
}
