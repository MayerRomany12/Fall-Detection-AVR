/*
 *  Author: Mayer_R
 */ 


#include "LCD_interface.h"
#include "../../MCAL/DIO/DIO_interface.h"
#include "../../MCAL/TIMER/TIMER_interface.h"

#define LCD_PORT       DIO_PORTA

#define LCD_RS         DIO_PIN1
#define LCD_EN         DIO_PIN2

#define LCD_D4         DIO_PIN3
#define LCD_D5         DIO_PIN4
#define LCD_D6         DIO_PIN5
#define LCD_D7         DIO_PIN6

#define LCD_BUFFER_SIZE 32

unsigned char LCD_InitState = 0;
unsigned char LCD_Status = LCD_BUSY;

unsigned long LCD_LastTick = 0;
unsigned char LCD_WaitTime = 0;

char LCD_Buffer[LCD_BUFFER_SIZE];
unsigned char LCD_StringLength = 0;
unsigned char LCD_StringIndex = 0;

static void LCD_SendNibble(unsigned char DATA)
{
	SetPinValue(LCD_PORT, LCD_D4, DATA & 0x01);
	SetPinValue(LCD_PORT, LCD_D5, (DATA >> 1) & 0x01);
	SetPinValue(LCD_PORT, LCD_D6, (DATA >> 2) & 0x01);
	SetPinValue(LCD_PORT, LCD_D7, (DATA >> 3) & 0x01);

	SetPinValue(LCD_PORT, LCD_EN, DIO_HIGH);
	SetPinValue(LCD_PORT, LCD_EN, DIO_LOW);
}

static void LCD_WriteByte(unsigned char DATA, unsigned char RS)
{
	SetPinValue(LCD_PORT, LCD_RS, RS);

	LCD_SendNibble(DATA >> 4);
	LCD_SendNibble(DATA & 0x0F);
}

unsigned char LCD_Init(void)
{
	SetPinDirection(LCD_PORT, LCD_RS, DIO_OUTPUT);
	SetPinDirection(LCD_PORT, LCD_EN, DIO_OUTPUT);

	SetPinDirection(LCD_PORT, LCD_D4, DIO_OUTPUT);
	SetPinDirection(LCD_PORT, LCD_D5, DIO_OUTPUT);
	SetPinDirection(LCD_PORT, LCD_D6, DIO_OUTPUT);
	SetPinDirection(LCD_PORT, LCD_D7, DIO_OUTPUT);

	SetPinValue(LCD_PORT, LCD_RS, DIO_LOW);
	SetPinValue(LCD_PORT, LCD_EN, DIO_LOW);

	LCD_InitState = 0;
	LCD_Status = LCD_BUSY;

	LCD_StringLength = 0;
	LCD_StringIndex = 0;

	LCD_LastTick = TIMER0_GetTickCount();
	LCD_WaitTime = 20;

	return 1;
}

void LCD_Task(void)
{
	unsigned long CurrentTick;

	CurrentTick = TIMER0_GetTickCount();

	if((unsigned long)(CurrentTick - LCD_LastTick) < LCD_WaitTime)
	{
		return;
	}

	if(LCD_InitState < 9)
	{
		switch(LCD_InitState)
		{
			case 0:
			LCD_SendNibble(0x03);
			LCD_WaitTime = 5;
			break;

			case 1:
			LCD_SendNibble(0x03);
			LCD_WaitTime = 1;
			break;

			case 2:
			LCD_SendNibble(0x03);
			LCD_WaitTime = 1;
			break;

			case 3:
			LCD_SendNibble(0x02);
			LCD_WaitTime = 1;
			break;

			case 4:
			LCD_WriteByte(0x28, DIO_LOW);
			LCD_WaitTime = 1;
			break;

			case 5:
			LCD_WriteByte(0x0C, DIO_LOW);
			LCD_WaitTime = 1;
			break;

			case 6:
			LCD_WriteByte(0x06, DIO_LOW);
			LCD_WaitTime = 1;
			break;

			case 7:
			LCD_WriteByte(0x01, DIO_LOW);
			LCD_WaitTime = 2;
			break;

			case 8:
			LCD_Status = LCD_READY;
			LCD_InitState = 9;
			return;
		}

		LCD_InitState++;
		LCD_LastTick = CurrentTick;
	}
	else
	{
		if(LCD_StringIndex < LCD_StringLength)
		{
			LCD_WriteByte(LCD_Buffer[LCD_StringIndex], DIO_HIGH);

			LCD_StringIndex++;

			LCD_LastTick = CurrentTick;
			LCD_WaitTime = 1;
		}
		else
		{
			LCD_Status = LCD_READY;
		}
	}
}

unsigned char LCD_SendCommand(unsigned char COMMAND)
{
	if(LCD_Status != LCD_READY)
	{
		return 0;
	}

	LCD_WriteByte(COMMAND, DIO_LOW);

	LCD_Status = LCD_BUSY;
	LCD_LastTick = TIMER0_GetTickCount();

	if(COMMAND == 0x01 || COMMAND == 0x02)
	{
		LCD_WaitTime = 2;
	}
	else
	{
		LCD_WaitTime = 1;
	}

	return 1;
}

unsigned char LCD_SendData(unsigned char DATA)
{
	if(LCD_Status != LCD_READY)
	{
		return 0;
	}

	LCD_WriteByte(DATA, DIO_HIGH);

	LCD_Status = LCD_BUSY;
	LCD_LastTick = TIMER0_GetTickCount();
	LCD_WaitTime = 1;

	return 1;
}

unsigned char LCD_SendString(char *STRING)
{
	unsigned char INDEX;

	if(LCD_Status != LCD_READY || STRING == 0)
	{
		return 0;
	}

	INDEX = 0;

	while(INDEX < LCD_BUFFER_SIZE && STRING[INDEX] != '\0')
	{
		LCD_Buffer[INDEX] = STRING[INDEX];
		INDEX++;
	}

	LCD_StringLength = INDEX;
	LCD_StringIndex = 0;

	if(LCD_StringLength > 0)
	{
		LCD_Status = LCD_BUSY;
		LCD_LastTick = TIMER0_GetTickCount();
		LCD_WaitTime = 0;
	}

	return 1;
}

unsigned char LCD_SetCursor(unsigned char ROW, unsigned char COLUMN)
{
	unsigned char ADDRESS;

	if(ROW > 1 || COLUMN > 15)
	{
		return 0;
	}

	if(ROW == 0)
	{
		ADDRESS = 0x80 + COLUMN;
	}
	else
	{
		ADDRESS = 0xC0 + COLUMN;
	}

	return LCD_SendCommand(ADDRESS);
}

unsigned char LCD_GetStatus(void)
{
	return LCD_Status;
}
