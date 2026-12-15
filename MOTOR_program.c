/*
 *  Author: Mayer_R
 */ 


#include "MOTOR_interface.h"
#include "../../MCAL/DIO/DIO_interface.h"

unsigned char MOTOR_Port = 0;
unsigned char MOTOR_Pin = 0;

unsigned char MOTOR_Init(unsigned char PORT, unsigned char PIN)
{
	if(PORT > DIO_PORTD || PIN > DIO_PIN7)
	{
		return 0;
	}

	MOTOR_Port = PORT;
	MOTOR_Pin = PIN;

	SetPinDirection(MOTOR_Port, MOTOR_Pin, DIO_OUTPUT);
	SetPinValue(MOTOR_Port, MOTOR_Pin, DIO_LOW);

	return 1;
}

void MOTOR_TurnOn(void)
{
	SetPinValue(MOTOR_Port, MOTOR_Pin, DIO_HIGH);
}

void MOTOR_TurnOff(void)
{
	SetPinValue(MOTOR_Port, MOTOR_Pin, DIO_LOW);
}

void MOTOR_SetState(unsigned char STATE)
{
	if(STATE == MOTOR_ON)
	{
		MOTOR_TurnOn();
	}
	else
	{
		MOTOR_TurnOff();
	}
}
