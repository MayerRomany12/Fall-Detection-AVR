/*
 *  Author: Mayer_R
 */ 

#ifndef UART_INTERFACE_H
#define UART_INTERFACE_H

/* UART Settings */
#define UART_BAUDRATE 9600UL

/* UART Functions */
void UART_Init(void);
unsigned char UART_SendByte(unsigned char DATA);
unsigned char UART_ReceiveByte(unsigned char *DATA);
unsigned char UART_GetError(void);

#endif
