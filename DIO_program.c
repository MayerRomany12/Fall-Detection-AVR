/*
 *  Author: Mayer_R
 */ 

#include <avr/io.h>
#include "DIO_interface.h"

void SetPinDirection(unsigned char PORT, unsigned char PIN, unsigned char DIR)
{
	if (PORT > DIO_PORTD || PIN > 7 || DIR > DIO_OUTPUT)
	return;

	switch(PORT)
	{
		case DIO_PORTA:
		if(DIR == DIO_OUTPUT)
		DDRA |= (1 << PIN);
		else
		DDRA &= ~(1 << PIN);
		break;

		case DIO_PORTB:
		if(DIR == DIO_OUTPUT)
		DDRB |= (1 << PIN);
		else
		DDRB &= ~(1 << PIN);
		break;

		case DIO_PORTC:
		if(DIR == DIO_OUTPUT)
		DDRC |= (1 << PIN);
		else
		DDRC &= ~(1 << PIN);
		break;

		case DIO_PORTD:
		if(DIR == DIO_OUTPUT)
		DDRD |= (1 << PIN);
		else
		DDRD &= ~(1 << PIN);
		break;
	}
}

void SetPullUp(unsigned char PORT, unsigned char PIN, unsigned char VALUE)
{
	if (PORT > DIO_PORTD || PIN > 7 || VALUE > DIO_HIGH)
	return;

	switch(PORT)
	{
		case DIO_PORTA:
		if(VALUE == DIO_HIGH)
		PORTA |= (1 << PIN);
		else
		PORTA &= ~(1 << PIN);
		break;

		case DIO_PORTB:
		if(VALUE == DIO_HIGH)
		PORTB |= (1 << PIN);
		else
		PORTB &= ~(1 << PIN);
		break;

		case DIO_PORTC:
		if(VALUE == DIO_HIGH)
		PORTC |= (1 << PIN);
		else
		PORTC &= ~(1 << PIN);
		break;

		case DIO_PORTD:
		if(VALUE == DIO_HIGH)
		PORTD |= (1 << PIN);
		else
		PORTD &= ~(1 << PIN);
		break;
	}
}

void SetPinValue(unsigned char PORT, unsigned char PIN, unsigned char VALUE)
{
	if (PORT > DIO_PORTD || PIN > 7 || VALUE > DIO_HIGH)
	return;

	switch(PORT)
	{
		case DIO_PORTA:
		if(VALUE == DIO_HIGH)
		PORTA |= (1 << PIN);
		else
		PORTA &= ~(1 << PIN);
		break;

		case DIO_PORTB:
		if(VALUE == DIO_HIGH)
		PORTB |= (1 << PIN);
		else
		PORTB &= ~(1 << PIN);
		break;

		case DIO_PORTC:
		if(VALUE == DIO_HIGH)
		PORTC |= (1 << PIN);
		else
		PORTC &= ~(1 << PIN);
		break;

		case DIO_PORTD:
		if(VALUE == DIO_HIGH)
		PORTD |= (1 << PIN);
		else
		PORTD &= ~(1 << PIN);
		break;
	}
}

unsigned char GetPinValue(unsigned char PORT, unsigned char PIN)
{
	if (PORT > DIO_PORTD || PIN > 7)
	return DIO_LOW;

	switch(PORT)
	{
		case DIO_PORTA:
		return (PINA & (1 << PIN)) ? DIO_HIGH : DIO_LOW;

		case DIO_PORTB:
		return (PINB & (1 << PIN)) ? DIO_HIGH : DIO_LOW;

		case DIO_PORTC:
		return (PINC & (1 << PIN)) ? DIO_HIGH : DIO_LOW;

		case DIO_PORTD:
		return (PIND & (1 << PIN)) ? DIO_HIGH : DIO_LOW;
	}

	return DIO_LOW;
}

void SetPinToggle(unsigned char PORT, unsigned char PIN)
{
	if (PORT > DIO_PORTD || PIN > 7)
	return;

	switch(PORT)
	{
		case DIO_PORTA:
		PORTA ^= (1 << PIN);
		break;

		case DIO_PORTB:
		PORTB ^= (1 << PIN);
		break;

		case DIO_PORTC:
		PORTC ^= (1 << PIN);
		break;

		case DIO_PORTD:
		PORTD ^= (1 << PIN);
		break;
	}
}
