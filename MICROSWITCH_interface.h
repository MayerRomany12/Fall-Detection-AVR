/*
 *  Author: Mayer_R
 */ 


#ifndef MICROSWITCH_INTERFACE_H
#define MICROSWITCH_INTERFACE_H

#define MICROSWITCH_RELEASED  0
#define MICROSWITCH_PRESSED   1

unsigned char MICROSWITCH_Init(unsigned char PORT, unsigned char PIN);
unsigned char MICROSWITCH_GetState(void);

#endif
