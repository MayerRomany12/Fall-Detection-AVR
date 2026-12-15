/*
 *  Author: Mayer_R
 */ 


#include "VELOSTAT_interface.h"
#include "../../MCAL/ADC/ADC_interface.h"

unsigned char VELOSTAT_Channel = 0;
unsigned char VELOSTAT_Status = VELOSTAT_IDLE;

unsigned char VELOSTAT_Init(unsigned char CHANNEL)
{
	if(CHANNEL > ADC_CHANNEL7)
	{
		VELOSTAT_Status = VELOSTAT_ERROR;
		return 0;
	}

	VELOSTAT_Channel = CHANNEL;
	VELOSTAT_Status = VELOSTAT_IDLE;

	return 1;
}

unsigned char VELOSTAT_StartRead(void)
{
	if(VELOSTAT_Status == VELOSTAT_BUSY)
	{
		return 0;
	}

	ADC_StartConversion(VELOSTAT_Channel);

	VELOSTAT_Status = VELOSTAT_BUSY;

	return 1;
}

unsigned char VELOSTAT_GetStatus(void)
{
	if(VELOSTAT_Status == VELOSTAT_BUSY)
	{
		if(ADC_IsComplete())
		{
			VELOSTAT_Status = VELOSTAT_COMPLETE;
		}
	}

	return VELOSTAT_Status;
}

unsigned int VELOSTAT_GetValue(void)
{
	if(VELOSTAT_GetStatus() == VELOSTAT_COMPLETE)
	{
		return ADC_GetResult();
	}

	return 0;
}
