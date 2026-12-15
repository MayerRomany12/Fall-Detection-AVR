/*
 *  Author: Mayer_R
 */ 

#ifndef VELOSTAT_INTERFACE_H
#define VELOSTAT_INTERFACE_H

/* VELOSTAT Status */
#define VELOSTAT_IDLE       0
#define VELOSTAT_BUSY       1
#define VELOSTAT_COMPLETE   2
#define VELOSTAT_ERROR      3

/* VELOSTAT Functions */
unsigned char VELOSTAT_Init(unsigned char CHANNEL);

unsigned char VELOSTAT_StartRead(void);

unsigned char VELOSTAT_GetStatus(void);

unsigned int VELOSTAT_GetValue(void);

#endif
