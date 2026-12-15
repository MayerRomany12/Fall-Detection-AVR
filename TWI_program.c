/*
 *  Author: Mayer_R
 */ 


#include <avr/io.h>
#include <avr/interrupt.h>
#include "TWI_interface.h"

#define TWI_START_STATE          0
#define TWI_ADDRESS_W_STATE      1
#define TWI_REGISTER_STATE       2
#define TWI_WRITE_DATA_STATE     3
#define TWI_RESTART_STATE        4
#define TWI_ADDRESS_R_STATE      5

#define TWI_WRITE_OPERATION      0
#define TWI_READ_OPERATION       1
#define TWI_BYTE_OPERATION       2

volatile unsigned char TWI_Status = TWI_IDLE;
volatile unsigned char TWI_State = TWI_START_STATE;
volatile unsigned char TWI_Operation = TWI_WRITE_OPERATION;

volatile unsigned char TWI_Address;
volatile unsigned char TWI_Register;
volatile unsigned char TWI_Data;
volatile unsigned char TWI_Length;
volatile unsigned char TWI_Index;

volatile unsigned char TWI_Buffer[TWI_BUFFER_SIZE];

void TWI_Init(void)
{
	TWSR &= ~((1 << TWPS1) | (1 << TWPS0));

	TWBR = 72;

	TWCR = (1 << TWEN) | (1 << TWIE);
}

unsigned char TWI_WriteRegister(unsigned char ADDRESS,
unsigned char REGISTER,
unsigned char DATA)
{
	if(TWI_Status == TWI_BUSY)
	{
		return 0;
	}

	if(ADDRESS > 0x7F)
	{
		return 0;
	}

	TWI_Address = ADDRESS;
	TWI_Register = REGISTER;
	TWI_Data = DATA;

	TWI_Operation = TWI_WRITE_OPERATION;
	TWI_Length = 0;
	TWI_Index = 0;

	TWI_State = TWI_START_STATE;
	TWI_Status = TWI_BUSY;

	TWCR = (1 << TWINT) | (1 << TWSTA) |
	(1 << TWEN) | (1 << TWIE);

	return 1;
}

unsigned char TWI_WriteByte(unsigned char ADDRESS,
unsigned char DATA)
{
	if(TWI_Status == TWI_BUSY)
	{
		return 0;
	}

	if(ADDRESS > 0x7F)
	{
		return 0;
	}

	TWI_Address = ADDRESS;
	TWI_Data = DATA;

	TWI_Operation = TWI_BYTE_OPERATION;
	TWI_Length = 0;
	TWI_Index = 0;

	TWI_State = TWI_START_STATE;
	TWI_Status = TWI_BUSY;

	TWCR = (1 << TWINT) | (1 << TWSTA) |
	(1 << TWEN) | (1 << TWIE);

	return 1;
}

unsigned char TWI_ReadRegisters(unsigned char ADDRESS,
unsigned char REGISTER,
unsigned char LENGTH)
{
	unsigned char i;

	if(TWI_Status == TWI_BUSY)
	{
		return 0;
	}

	if(ADDRESS > 0x7F || LENGTH == 0 ||
	LENGTH > TWI_BUFFER_SIZE)
	{
		return 0;
	}

	TWI_Address = ADDRESS;
	TWI_Register = REGISTER;
	TWI_Length = LENGTH;
	TWI_Index = 0;

	TWI_Operation = TWI_READ_OPERATION;

	for(i = 0; i < TWI_BUFFER_SIZE; i++)
	{
		TWI_Buffer[i] = 0;
	}

	TWI_State = TWI_START_STATE;
	TWI_Status = TWI_BUSY;

	TWCR = (1 << TWINT) | (1 << TWSTA) |
	(1 << TWEN) | (1 << TWIE);

	return 1;
}

unsigned char TWI_GetStatus(void)
{
	return TWI_Status;
}

unsigned char TWI_GetData(unsigned char INDEX)
{
	if(TWI_Status != TWI_COMPLETE)
	{
		return 0;
	}

	if(INDEX >= TWI_Length)
	{
		return 0;
	}

	return TWI_Buffer[INDEX];
}

ISR(TWI_vect)
{
	unsigned char STATUS_CODE;

	STATUS_CODE = TWSR & 0xF8;

	switch(STATUS_CODE)
	{
		case 0x08:
		case 0x10:

		if(TWI_State == TWI_RESTART_STATE)
		{
			TWDR = (TWI_Address << 1) | 1;
			TWI_State = TWI_ADDRESS_R_STATE;
		}
		else
		{
			TWDR = (TWI_Address << 1);
			TWI_State = TWI_ADDRESS_W_STATE;
		}

		TWCR = (1 << TWINT) | (1 << TWEN) | (1 << TWIE);

		break;

		case 0x18:

		if(TWI_Operation == TWI_BYTE_OPERATION)
		{
			TWDR = TWI_Data;
			TWI_State = TWI_WRITE_DATA_STATE;
		}
		else
		{
			TWDR = TWI_Register;
			TWI_State = TWI_REGISTER_STATE;
		}

		TWCR = (1 << TWINT) | (1 << TWEN) | (1 << TWIE);

		break;

		case 0x28:

		if(TWI_State == TWI_REGISTER_STATE)
		{
			if(TWI_Operation == TWI_WRITE_OPERATION)
			{
				TWDR = TWI_Data;
				TWI_State = TWI_WRITE_DATA_STATE;

				TWCR = (1 << TWINT) |
				(1 << TWEN) | (1 << TWIE);
			}
			else
			{
				TWI_State = TWI_RESTART_STATE;

				TWCR = (1 << TWINT) | (1 << TWSTA) |
				(1 << TWEN) | (1 << TWIE);
			}
		}
		else if(TWI_State == TWI_WRITE_DATA_STATE)
		{
			TWI_Status = TWI_COMPLETE;

			TWCR = (1 << TWINT) | (1 << TWSTO) |
			(1 << TWEN) | (1 << TWIE);
		}

		break;

		case 0x40:

		TWI_State = TWI_ADDRESS_R_STATE;

		if(TWI_Length > 1)
		{
			TWCR = (1 << TWINT) | (1 << TWEA) |
			(1 << TWEN) | (1 << TWIE);
		}
		else
		{
			TWCR = (1 << TWINT) |
			(1 << TWEN) | (1 << TWIE);
		}

		break;

		case 0x50:

		TWI_Buffer[TWI_Index] = TWDR;
		TWI_Index++;

		if(TWI_Index < TWI_Length - 1)
		{
			TWCR = (1 << TWINT) | (1 << TWEA) |
			(1 << TWEN) | (1 << TWIE);
		}
		else
		{
			TWCR = (1 << TWINT) |
			(1 << TWEN) | (1 << TWIE);
		}

		break;

		case 0x58:

		TWI_Buffer[TWI_Index] = TWDR;

		TWI_Status = TWI_COMPLETE;

		TWCR = (1 << TWINT) | (1 << TWSTO) |
		(1 << TWEN) | (1 << TWIE);

		break;

		case 0x20:
		case 0x30:
		case 0x38:
		case 0x48:
		case 0x00:

		TWI_Status = TWI_ERROR;

		TWCR = (1 << TWINT) | (1 << TWSTO) |
		(1 << TWEN) | (1 << TWIE);

		break;

		default:

		TWI_Status = TWI_ERROR;

		TWCR = (1 << TWINT) | (1 << TWSTO) |
		(1 << TWEN) | (1 << TWIE);

		break;
	}
}

