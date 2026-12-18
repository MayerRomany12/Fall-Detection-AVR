#ifndef BOARD_CONFIG_H
#define BOARD_CONFIG_H
#include "../MCAL/DIO/DIO_interface.h"
/* Eta32-MINI / ATmega32A / 16 MHz external crystal.
 * Safe bring-up profile: no drive on PC0/PC1 (TWI), no unconfirmed outputs.
 * Verify physical DIP isolation, electrical levels and actual clock before flashing.
 */
#ifndef BOARD_ENABLE_VELOSTAT
#define BOARD_ENABLE_VELOSTAT 1
#endif
#define BOARD_PRESSURE_CHANNEL 0u
#ifndef BOARD_ENABLE_PIEZO
#define BOARD_ENABLE_PIEZO 1
#endif
#define BOARD_PIEZO_CHANNEL 7u /* PA7 wiring confirmed by user; electrical protection must be verified before flashing */
#define BOARD_STRAP_PORT DIO_PORTB
#define BOARD_STRAP_PIN DIO_PIN3
#define BOARD_STRAP_CLOSED_STATE 0u /* Inverted: unpressed (RELEASED) = strap closed/worn; pressing opens strap */
#ifndef BOARD_ENABLE_LCD
#define BOARD_ENABLE_LCD 1
#endif
/* PC2 and PC5 are JTAG pins; enable only after confirming JTAG disabled,
 * actual board connections/active polarity and appropriate DIP settings. */
#ifndef BOARD_JTAG_PINS_VERIFIED
#define BOARD_JTAG_PINS_VERIFIED 1
#endif
#ifndef BOARD_ENABLE_BLUE_LED
#define BOARD_ENABLE_BLUE_LED 0
#endif
#ifndef BOARD_ENABLE_BUZZER
#define BOARD_ENABLE_BUZZER 1
#endif
#define BOARD_BUZZER_PORT DIO_PORTC
#define BOARD_BUZZER_PIN DIO_PIN5
/* No driver calls are made for red/green onboard LEDs: PC0/PC1 reserved for TWI. */
/* Optional external active-low acknowledgement via existing DIO API.
 * No assumed button pin; enable only after confirmation with Mayer.
 */
#ifndef BOARD_ENABLE_BUTTON
#define BOARD_ENABLE_BUTTON 0
#endif
#if BOARD_ENABLE_BUTTON
#if !defined(BOARD_BUTTON_PORT) || !defined(BOARD_BUTTON_PIN)
#error "Confirm external button PORT and PIN before enabling"
#endif
#ifndef BOARD_BUTTON_ACTIVE_LOW
#define BOARD_BUTTON_ACTIVE_LOW 1
#endif
#if BOARD_BUTTON_PORT > DIO_PORTD || BOARD_BUTTON_PIN > DIO_PIN7
#error "Invalid button pin"
#endif
#if (BOARD_BUTTON_PORT == DIO_PORTB && BOARD_BUTTON_PIN == DIO_PIN3) || BOARD_BUTTON_PORT == DIO_PORTA || BOARD_BUTTON_PORT == DIO_PORTC || (BOARD_BUTTON_PORT == DIO_PORTD && BOARD_BUTTON_PIN < 2)
#error "Button conflicts with sensors, onboard circuits, TWI, or UART; select a verified free pin"
#endif
#endif
#if (BOARD_ENABLE_BLUE_LED || BOARD_ENABLE_BUZZER) && !BOARD_JTAG_PINS_VERIFIED
#error "Confirm JTAG and output wiring before enabling PC2 or PC5"
#endif
#if BOARD_ENABLE_PIEZO && (BOARD_PIEZO_CHANNEL == BOARD_PRESSURE_CHANNEL || (BOARD_PIEZO_CHANNEL >= 1 && BOARD_PIEZO_CHANNEL <= 6) || BOARD_PIEZO_CHANNEL > 7)
#error "Piezo ADC conflicts with LCD or Velostat"
#endif
#endif
