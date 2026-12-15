/*
 *  Author: Mayer_R
 */ 


#include "BUZZER_interface.h"
#include "../../MCAL/DIO/DIO_interface.h"

unsigned char BUZZER_Port = 0;
unsigned char BUZZER_Pin = 0;

unsigned char BUZZER_Init(unsigned char PORT, unsigned char PIN)
{
	if(PORT > DIO_PORTD || PIN > DIO_PIN7)
	{
		return 0;
	}

	BUZZER_Port = PORT;
	BUZZER_Pin = PIN;

	SetPinDirection(BUZZER_Port, BUZZER_Pin, DIO_OUTPUT);
	SetPinValue(BUZZER_Port, BUZZER_Pin, DIO_LOW);

	return 1;
}

void BUZZER_TurnOn(void)
{
	SetPinValue(BUZZER_Port, BUZZER_Pin, DIO_HIGH);
}

void BUZZER_TurnOff(void)
{
	SetPinValue(BUZZER_Port, BUZZER_Pin, DIO_LOW);
}

void BUZZER_SetState(unsigned char STATE)
{
	if(STATE == BUZZER_ON)
	{
		BUZZER_TurnOn();
	}
	else
	{
		BUZZER_TurnOff();
	}
}
