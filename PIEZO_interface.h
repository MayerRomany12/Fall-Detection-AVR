/*
 *  Author: Mayer_R
 */ 



#ifndef PIEZO_INTERFACE_H
#define PIEZO_INTERFACE_H

/* PIEZO Status */
#define PIEZO_IDLE       0
#define PIEZO_BUSY       1
#define PIEZO_COMPLETE   2
#define PIEZO_ERROR      3

/* PIEZO Functions */
unsigned char PIEZO_Init(unsigned char CHANNEL);

unsigned char PIEZO_StartRead(void);

unsigned char PIEZO_GetStatus(void);

unsigned int PIEZO_GetValue(void);

#endif
