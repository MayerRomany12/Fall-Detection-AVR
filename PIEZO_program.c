/*
 *  Author: Mayer_R
 */ 


#include "PIEZO_interface.h"
#include "../../MCAL/ADC/ADC_interface.h"

unsigned char PIEZO_Channel = 0;
unsigned char PIEZO_Status = PIEZO_IDLE;

unsigned char PIEZO_Init(unsigned char CHANNEL)
{
	if(CHANNEL > ADC_CHANNEL7)
	{
		PIEZO_Status = PIEZO_ERROR;
		return 0;
	}

	PIEZO_Channel = CHANNEL;
	PIEZO_Status = PIEZO_IDLE;

	return 1;
}

unsigned char PIEZO_StartRead(void)
{
	if(PIEZO_Status == PIEZO_BUSY)
	{
		return 0;
	}

	ADC_StartConversion(PIEZO_Channel);

	PIEZO_Status = PIEZO_BUSY;

	return 1;
}

unsigned char PIEZO_GetStatus(void)
{
	if(PIEZO_Status == PIEZO_BUSY)
	{
		if(ADC_IsComplete())
		{
			PIEZO_Status = PIEZO_COMPLETE;
		}
	}

	return PIEZO_Status;
}

unsigned int PIEZO_GetValue(void)
{
	if(PIEZO_GetStatus() == PIEZO_COMPLETE)
	{
		return ADC_GetResult();
	}

	return 0;
}
