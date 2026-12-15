/*
 *  Author: Mayer_R
 */ 

#ifndef DIO_INTERFACE_H
#define DIO_INTERFACE_H

/* Ports */
#define DIO_PORTA  0
#define DIO_PORTB  1
#define DIO_PORTC  2
#define DIO_PORTD  3

/* Pins */
#define DIO_PIN0   0
#define DIO_PIN1   1
#define DIO_PIN2   2
#define DIO_PIN3   3
#define DIO_PIN4   4
#define DIO_PIN5   5
#define DIO_PIN6   6
#define DIO_PIN7   7

/* Direction */
#define DIO_INPUT  0
#define DIO_OUTPUT 1

/* Values */
#define DIO_LOW    0
#define DIO_HIGH   1

/* Functions */
void SetPinDirection(unsigned char PORT, unsigned char PIN, unsigned char DIR);
void SetPullUp(unsigned char PORT, unsigned char PIN, unsigned char VALUE);
void SetPinValue(unsigned char PORT, unsigned char PIN, unsigned char VALUE);
unsigned char GetPinValue(unsigned char PORT, unsigned char PIN);
void SetPinToggle(unsigned char PORT, unsigned char PIN);

#endif
