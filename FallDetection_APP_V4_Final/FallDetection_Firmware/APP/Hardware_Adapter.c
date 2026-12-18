#include "APP_config.h"
#include "Hardware_Adapter.h"
#if !APP_SIMULATION_MODE
#include "APP_Scheduler.h"
#include "Alert_Manager.h"
#include "Communication_Manager.h"
#include "../MCAL/ADC/ADC_interface.h"
#include "../MCAL/TWI/TWI_interface.h"
#include "../MCAL/UART/UART_interface.h"
#include "../HAL/ADXL345/ADXL345_interface.h"
#include "../HAL/VELOSTAT/VELOSTAT_interface.h"
#include "../HAL/PIEZO/PIEZO_interface.h"
#include "../HAL/MICROSWITCH/MICROSWITCH_interface.h"
#include "../HAL/LCD/LCD_interface.h"
#include "../HAL/LED/LED_interface.h"
#include "../HAL/BUZZER/BUZZER_interface.h"

volatile uint32_t hw_samples_processed,hw_missed_slots,hw_late_slots;
volatile uint16_t hw_acc_timeouts,hw_adc_timeouts,hw_acc_errors,hw_adc_errors;
volatile uint8_t hw_acc_init_status,hw_init_timeout,hw_adc_blocked,hw_acc_blocked;
volatile SensorData hw_last_sample;
static SensorData sample;
static uint32_t slot,init_start,acc_start,adc_start,init_last_service;
static uint8_t started,active,acc_pending,adc_phase,init_service_seen,ai_alert_active,clear_mcu_alert;
static uint8_t acc_stale,adc_stale,pressure_ready,piezo_ready,strap_ready;
#if BOARD_ENABLE_LCD
static uint8_t lcd_phase,shown,lcd_ready;
static char *const labels[]={
    "NORMAL          ","SUSPECTED       ","FALL CONFIRMED  ",
    "FALL ALERT      ","CHECK SENSOR    "
};
#endif
#if BOARD_ENABLE_BLUE_LED
static uint8_t blue_ready;
#endif
#if BOARD_ENABLE_BUZZER
static uint8_t buzzer_ready;
#endif
static void bump(volatile uint16_t *p){if(*p!=UINT16_MAX)++*p;}
void HW_Init(void)
{
    sample=(SensorData){0};hw_last_sample=sample;
    started=active=acc_pending=adc_phase=acc_stale=adc_stale=init_service_seen=0;
    ai_alert_active=0;clear_mcu_alert=0;
    pressure_ready=piezo_ready=0;
    hw_samples_processed=hw_missed_slots=hw_late_slots=0;
    hw_acc_timeouts=hw_adc_timeouts=hw_acc_errors=hw_adc_errors=0;
    hw_acc_init_status=ADXL345_INIT_BUSY;hw_init_timeout=hw_adc_blocked=hw_acc_blocked=0;
    ADC_Init();TWI_Init();UART_Init();
#if BOARD_ENABLE_VELOSTAT
    pressure_ready=VELOSTAT_Init(BOARD_PRESSURE_CHANNEL);
#endif
#if BOARD_ENABLE_PIEZO
    piezo_ready=PIEZO_Init(BOARD_PIEZO_CHANNEL);
#endif
    strap_ready=MICROSWITCH_Init(BOARD_STRAP_PORT,BOARD_STRAP_PIN);
#if BOARD_ENABLE_BUTTON
    SetPinDirection(BOARD_BUTTON_PORT,BOARD_BUTTON_PIN,DIO_INPUT);
    SetPullUp(BOARD_BUTTON_PORT,BOARD_BUTTON_PIN,
             BOARD_BUTTON_ACTIVE_LOW?DIO_HIGH:DIO_LOW);
#endif
#if BOARD_ENABLE_LCD
    lcd_phase=0;shown=255;lcd_ready=LCD_Init();
#endif
    /* Do not call LED_Init/SetState for PC0/PC1. They belong to TWI! */
#if BOARD_ENABLE_BLUE_LED
    blue_ready=LED_Init(LED_BLUE);
#endif
#if BOARD_ENABLE_BUZZER
    buzzer_ready=BUZZER_Init(BOARD_BUZZER_PORT,BOARD_BUZZER_PIN);
#endif
    warning=1;led_blue=1;led_green=led_red=buzzer=0;
}

static void service_init(uint32_t now)
{
    if(hw_acc_init_status==ADXL345_INIT_READY ||
       hw_acc_init_status==ADXL345_INIT_ERROR) return;
    if(init_service_seen && now==init_last_service) return;
    init_service_seen=1; init_last_service=now;
    if(now-init_start>=HW_INIT_TIMEOUT_MS) {
        hw_init_timeout=1;
        /* A stuck transfer cannot be aborted via the supplied public API. */
        if(TWI_GetStatus()==TWI_BUSY){hw_acc_blocked=1;return;}
    }
    hw_acc_init_status=ADXL345_Init();
    if(hw_acc_init_status==ADXL345_INIT_ERROR) bump(&hw_acc_errors);
    hw_acc_blocked=(hw_acc_init_status==ADXL345_INIT_ERROR) ||
                   (hw_init_timeout && TWI_GetStatus()==TWI_BUSY);
}

static void service_acc(uint32_t now)
{
    uint8_t status;
    if(!acc_pending) return;
    if(!acc_stale && now-acc_start>=HW_ACC_TIMEOUT_MS) {
        acc_stale=1;hw_acc_blocked=1;bump(&hw_acc_timeouts);
    }
    status=ADXL345_GetStatus();
    if(status==ADXL345_BUSY) return;
    acc_pending=0;hw_acc_blocked=0;
    if(status==ADXL345_COMPLETE && active && !acc_stale) {
        sample.x=ADXL345_GetX();sample.y=ADXL345_GetY();sample.z=ADXL345_GetZ();
        sample.acc_ok=1;
    } else if(status!=ADXL345_COMPLETE) bump(&hw_acc_errors);
    /* A timed-out result is never reused for another sample. */
}
static void start_piezo(uint32_t now)
{
    if(piezo_ready) {
        if(PIEZO_StartRead()){adc_phase=2;adc_start=now;}
        else bump(&hw_adc_errors);
    }
}
static void service_adc(uint32_t now)
{
    uint8_t status;
    if(!adc_phase) return;
    if(!adc_stale && now-adc_start>=HW_ADC_TIMEOUT_MS) {
        adc_stale=1;hw_adc_blocked=1;bump(&hw_adc_timeouts);
    }
    if(adc_phase==1) {
        status=VELOSTAT_GetStatus();
        if(status==VELOSTAT_BUSY) return;
        adc_phase=0;hw_adc_blocked=0;
        if(status==VELOSTAT_COMPLETE && active && !adc_stale) {
            sample.pressure=VELOSTAT_GetValue();
            sample.pressure_ok=(sample.pressure<=ADC_RAW_MAX);
            start_piezo(now); /* ADC result copied before the next channel starts */
        } else if(status!=VELOSTAT_COMPLETE) bump(&hw_adc_errors);
    } else {
        status=PIEZO_GetStatus();
        if(status==PIEZO_BUSY) return;
        adc_phase=0;hw_adc_blocked=0;
        if(status==PIEZO_COMPLETE && active && !adc_stale) {
            sample.piezo=PIEZO_GetValue();
            sample.piezo_ok=(sample.piezo<=ADC_RAW_MAX);
        } else if(status!=PIEZO_COMPLETE) bump(&hw_adc_errors);
    }
}

static void new_sample(uint32_t now,uint32_t timestamp,uint8_t valid_slot)
{
    sample=(SensorData){0};sample.ms=timestamp;active=1;
    if(!valid_slot) return; /* report invalid sample, not invented data */
    if(!acc_pending && hw_acc_init_status==ADXL345_INIT_READY) {
        acc_stale=0;
        if(ADXL345_ReadXYZ()){acc_pending=1;acc_start=now;}
        else bump(&hw_acc_errors);
    }
    if(!adc_phase) {
        adc_stale=0;
        if(pressure_ready) {
            if(VELOSTAT_StartRead()){adc_phase=1;adc_start=now;}
            else bump(&hw_adc_errors);
        } else start_piezo(now);
    }
}

static void publish_sample(uint8_t late)
{
    if(late){sample.acc_ok=sample.pressure_ok=sample.piezo_ok=0;}
    sample.strap=strap_ready &&
        (MICROSWITCH_GetState()==BOARD_STRAP_CLOSED_STATE);
#if BOARD_ENABLE_BUTTON
    sample.button=(GetPinValue(BOARD_BUTTON_PORT,BOARD_BUTTON_PIN)==
                    (BOARD_BUTTON_ACTIVE_LOW?DIO_LOW:DIO_HIGH));
#endif
    /* Ensure serial valid flags reflect the same limits as feature extraction. */
    if(sample.x < ACC_RAW_MIN || sample.x>ACC_RAW_MAX || sample.y < ACC_RAW_MIN ||
       sample.y>ACC_RAW_MAX || sample.z < ACC_RAW_MIN || sample.z>ACC_RAW_MAX) sample.acc_ok=0;
    if(!sample.strap) ai_alert_active=0u;
    if(app_state==ALERT) {
        if(clear_mcu_alert || !sample.strap) sample.button=1u;
    } else {
        clear_mcu_alert=0u;
    }
    hw_last_sample=sample;
    APP_Step(sample);
    ++hw_samples_processed;
}

static void service_outputs(uint32_t now)
{
    uint8_t alert_on;
    if(ai_prediction==1u) {
        ai_alert_active=1u;
        ai_prediction=0u;
    } else if(ai_prediction==2u && ai_confidence==100u) {
        ai_alert_active=0u;
        clear_mcu_alert=1u;
        ai_prediction=0u;
        ai_confidence=0u;
    }
    alert_on=led_red || ai_alert_active;
    /* Use live timer for the physical beep pattern, not synthetic time. */
    buzzer=alert_on && ((now/BEEP_MS)%2u==0);
#if BOARD_ENABLE_BLUE_LED
    if(blue_ready) LED_SetState(LED_BLUE,led_blue);
#endif
#if BOARD_ENABLE_BUZZER
    if(buzzer_ready) BUZZER_SetState(buzzer);
#endif
#if BOARD_ENABLE_LCD
    if(lcd_ready) {
        uint8_t display=(warning && app_state==NORMAL)?4u:(uint8_t)app_state;
        if(ai_alert_active && app_state<CONFIRMED) display=3u;
        LCD_Task();
        if(LCD_GetStatus()==LCD_READY) {
            if(!lcd_phase && shown!=display) {
                if(LCD_SetCursor(0,0)) lcd_phase=1;
            } else if(lcd_phase && LCD_SendString(labels[display])) {
                shown=display;lcd_phase=0;
            }
        }
    }
#endif
}
void HW_Task(uint32_t now)
{
    uint32_t elapsed,steps,lateness;
    uint8_t b,i;
    if(!started){started=1;slot=init_start=now;new_sample(now,now,1);}
    service_init(now);service_acc(now);service_adc(now);
    elapsed=now-slot;
    if(elapsed>=SAMPLE_MS) {
        steps=elapsed/SAMPLE_MS;lateness=elapsed%SAMPLE_MS;
        if(steps>1u) hw_missed_slots+=steps-1u;
        if(lateness>HW_SAMPLE_JITTER_MS) ++hw_late_slots;
        /* Do not relabel late completions or backfill fabricated frames.
         * In-flight operations retain ownership until terminal status. */
        if(acc_pending) acc_stale=1;
        if(adc_phase) adc_stale=1;
        if(active) publish_sample(steps>1u || lateness>HW_SAMPLE_JITTER_MS);
        slot+=steps*SAMPLE_MS;
        new_sample(now,slot,lateness<=HW_SAMPLE_JITTER_MS);
    }
    service_outputs(now);
    if(UART_GetError()) Comm_RxFault();
    Comm_RxService(now);
    /* Fixed work budget. ISR owns RX buffer; APP never edits it. */
    for(i=0;i<8u && UART_ReceiveByte(&b);++i) Comm_ReceiveTimed(b,now);
    if(Comm_Peek(&b)&&UART_SendByte(b)) Comm_Consume();
}
#endif
