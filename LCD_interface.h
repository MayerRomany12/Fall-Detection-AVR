/*
 *  Author: Mayer_R
 */ 


#ifndef LCD_INTERFACE_H
#define LCD_INTERFACE_H

#define LCD_BUSY       0
#define LCD_READY      1

unsigned char LCD_Init(void);
void LCD_Task(void);

unsigned char LCD_SendCommand(unsigned char COMMAND);
unsigned char LCD_SendData(unsigned char DATA);
unsigned char LCD_SendString(char *STRING);

unsigned char LCD_SetCursor(unsigned char ROW, unsigned char COLUMN);
unsigned char LCD_GetStatus(void);

#endif


