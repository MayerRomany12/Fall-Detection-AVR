/*
 *  Author: Mayer_R
 */ 


#ifndef ADXL345_INTERFACE_H
#define ADXL345_INTERFACE_H

/* ADXL345 I2C Addresses */
#define ADXL345_ADDRESS_LOW    0x53
#define ADXL345_ADDRESS_HIGH   0x1D

/* ADXL345 Registers */
#define ADXL345_DEVID          0x00
#define ADXL345_POWER_CTL      0x2D
#define ADXL345_DATA_FORMAT    0x31
#define ADXL345_DATAX0         0x32

/* ADXL345 Status */
#define ADXL345_IDLE           0
#define ADXL345_BUSY           1
#define ADXL345_COMPLETE       2
#define ADXL345_ERROR          3

/* ADXL345 Initialization Status */
#define ADXL345_INIT_BUSY      1
#define ADXL345_INIT_READY     2
#define ADXL345_INIT_ERROR     3

/* ADXL345 Functions */
unsigned char ADXL345_Init(void);

unsigned char ADXL345_ReadID(void);
unsigned char ADXL345_GetID(void);

unsigned char ADXL345_WriteRegister(unsigned char REGISTER,
unsigned char DATA);

unsigned char ADXL345_ReadXYZ(void);

signed int ADXL345_GetX(void);
signed int ADXL345_GetY(void);
signed int ADXL345_GetZ(void);

unsigned char ADXL345_GetStatus(void);

#endif
