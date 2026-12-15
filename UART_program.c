/*
 *  Author: Mayer_R
 */ 

#include <avr/io.h>
#include <avr/interrupt.h>
#include "UART_interface.h"

#define UART_BUFFER_SIZE 16

volatile unsigned char UART_RxBuffer[UART_BUFFER_SIZE];
volatile unsigned char UART_RxHead = 0;
volatile unsigned char UART_RxTail = 0;
volatile unsigned char UART_RxError = 0;

void UART_Init(void)
{
	unsigned int UBRR_VALUE;

	/* Calculate Baud Rate */
	UBRR_VALUE = (16000000UL / (16UL * UART_BAUDRATE)) - 1;

	/* Set Baud Rate */
	UBRRH = (unsigned char)(UBRR_VALUE >> 8);
	UBRRL = (unsigned char)UBRR_VALUE;

	/* Enable Receiver, Transmitter and RX Interrupt */
	UCSRB = (1 << RXEN) | (1 << TXEN) | (1 << RXCIE);

	/* Set 8-bit Data, No Parity, 1 Stop Bit */
	UCSRC = (1 << URSEL) | (1 << UCSZ1) | (1 << UCSZ0);

	UART_RxHead = 0;
	UART_RxTail = 0;
	UART_RxError = 0;
}

unsigned char UART_SendByte(unsigned char DATA)
{
	/* Check if Transmitter is Ready */
	if(UCSRA & (1 << UDRE))
	{
		UDR = DATA;
		return 1;
	}

	return 0;
}

unsigned char UART_ReceiveByte(unsigned char *DATA)
{
	if(DATA == 0)
	return 0;

	if(UART_RxHead == UART_RxTail)
	return 0;

	*DATA = UART_RxBuffer[UART_RxTail];

	UART_RxTail++;

	if(UART_RxTail >= UART_BUFFER_SIZE)
	UART_RxTail = 0;

	return 1;
}

unsigned char UART_GetError(void)
{
	return UART_RxError;
}

/* UART Receive Complete Interrupt */
ISR(USART_RXC_vect)
{
	unsigned char DATA;
	unsigned char NEXT_HEAD;

	DATA = UDR;

	NEXT_HEAD = UART_RxHead + 1;

	if(NEXT_HEAD >= UART_BUFFER_SIZE)
	NEXT_HEAD = 0;

	if(NEXT_HEAD != UART_RxTail)
	{
		UART_RxBuffer[UART_RxHead] = DATA;
		UART_RxHead = NEXT_HEAD;
	}
	else
	{
		UART_RxError = 1;
	}
}

