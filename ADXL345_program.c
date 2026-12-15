/*
 *  Author: Mayer_R
 */ 



#include "ADXL345_interface.h"
#include "../../MCAL/TWI/TWI_interface.h"

#define ADXL345_ADDRESS             ADXL345_ADDRESS_LOW
#define ADXL345_ID_VALUE            0xE5
#define ADXL345_DATA_FORMAT_VALUE   0x08
#define ADXL345_POWER_VALUE         0x08

unsigned char ADXL345_InitState = 0;
unsigned char ADXL345_InitStatus = ADXL345_INIT_BUSY;

unsigned char ADXL345_ReadID(void)
{
	return TWI_ReadRegisters(ADXL345_ADDRESS, ADXL345_DEVID, 1);
}

unsigned char ADXL345_GetID(void)
{
	if(TWI_GetStatus() == TWI_COMPLETE)
	{
		return TWI_GetData(0);
	}

	return 0;
}

unsigned char ADXL345_WriteRegister(unsigned char REGISTER,
unsigned char DATA)
{
	return TWI_WriteRegister(ADXL345_ADDRESS, REGISTER, DATA);
}

unsigned char ADXL345_ReadXYZ(void)
{
	return TWI_ReadRegisters(ADXL345_ADDRESS, ADXL345_DATAX0, 6);
}

unsigned char ADXL345_GetStatus(void)
{
	return TWI_GetStatus();
}

signed int ADXL345_GetX(void)
{
	unsigned int VALUE;

	VALUE = TWI_GetData(0);
	VALUE |= ((unsigned int)TWI_GetData(1) << 8);

	return (signed int)VALUE;
}

signed int ADXL345_GetY(void)
{
	unsigned int VALUE;

	VALUE = TWI_GetData(2);
	VALUE |= ((unsigned int)TWI_GetData(3) << 8);

	return (signed int)VALUE;
}

signed int ADXL345_GetZ(void)
{
	unsigned int VALUE;

	VALUE = TWI_GetData(4);
	VALUE |= ((unsigned int)TWI_GetData(5) << 8);

	return (signed int)VALUE;
}

unsigned char ADXL345_Init(void)
{
	switch(ADXL345_InitState)
	{
		case 0:
		if(TWI_ReadRegisters(ADXL345_ADDRESS, ADXL345_DEVID, 1))
		{
			ADXL345_InitState = 1;
		}
		break;

		case 1:
		if(TWI_GetStatus() == TWI_BUSY)
		{
			break;
		}

		if(TWI_GetStatus() != TWI_COMPLETE)
		{
			ADXL345_InitState = 7;
			break;
		}

		if(TWI_GetData(0) != ADXL345_ID_VALUE)
		{
			ADXL345_InitState = 7;
			break;
		}

		ADXL345_InitState = 2;
		break;

		case 2:
		if(TWI_WriteRegister(ADXL345_ADDRESS,
		ADXL345_DATA_FORMAT,
		ADXL345_DATA_FORMAT_VALUE))
		{
			ADXL345_InitState = 3;
		}
		break;

		case 3:
		if(TWI_GetStatus() == TWI_BUSY)
		{
			break;
		}

		if(TWI_GetStatus() != TWI_COMPLETE)
		{
			ADXL345_InitState = 7;
			break;
		}

		ADXL345_InitState = 4;
		break;

		case 4:
		if(TWI_WriteRegister(ADXL345_ADDRESS,
		ADXL345_POWER_CTL,
		ADXL345_POWER_VALUE))
		{
			ADXL345_InitState = 5;
		}
		break;

		case 5:
		if(TWI_GetStatus() == TWI_BUSY)
		{
			break;
		}

		if(TWI_GetStatus() != TWI_COMPLETE)
		{
			ADXL345_InitState = 7;
			break;
		}

		ADXL345_InitState = 6;
		break;

		case 6:
		ADXL345_InitStatus = ADXL345_INIT_READY;
		return ADXL345_INIT_READY;

		case 7:
		ADXL345_InitStatus = ADXL345_INIT_ERROR;
		return ADXL345_INIT_ERROR;
	}

	return ADXL345_INIT_BUSY;
}
