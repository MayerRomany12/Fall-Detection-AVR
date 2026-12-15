/*
 *  Author: Mayer_R
 */ 


#ifndef TWI_INTERFACE_H
#define TWI_INTERFACE_H

#define TWI_FREQUENCY       100000UL
#define TWI_BUFFER_SIZE     16

#define TWI_IDLE            0
#define TWI_BUSY            1
#define TWI_COMPLETE        2
#define TWI_ERROR           3

void TWI_Init(void);

unsigned char TWI_WriteRegister(unsigned char ADDRESS,
unsigned char REGISTER,
unsigned char DATA);

unsigned char TWI_WriteByte(unsigned char ADDRESS,
unsigned char DATA);

unsigned char TWI_ReadRegisters(unsigned char ADDRESS,
unsigned char REGISTER,
unsigned char LENGTH);

unsigned char TWI_GetStatus(void);

unsigned char TWI_GetData(unsigned char INDEX);

#endif

