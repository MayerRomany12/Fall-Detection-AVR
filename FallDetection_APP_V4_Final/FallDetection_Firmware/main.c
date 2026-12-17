#include "APP/APP_config.h"
#include "APP/Hardware_Adapter.h"
#include "APP/APP_Scheduler.h"
#include "APP/Sensor_Acquisition.h"
#include "APP/Communication_Manager.h"
#include "MCAL/TIMER/TIMER_interface.h"
#include <avr/interrupt.h>

#if APP_SIMULATION_MODE && APP_TEST_MODE
#include "TEST/AVR_Test_Runner.h"
int main(void)
{
    Tests_Run();
    for(;;){} /* Set breakpoint here or pause after tests_finished == 1. */
}
#elif APP_SIMULATION_MODE
volatile uint8_t scenario=3;
volatile uint16_t sample_index;
volatile uint8_t finished;
int main(void)
{
    uint32_t last;
    APP_Reset();
    TIMER0_Init();
    sei();
    last=TIMER0_GetTickCount();
    for(;;) {
        uint32_t now=TIMER0_GetTickCount();
        if(!finished && now-last>=SAMPLE_MS) {
            uint8_t b;
            last=now;
            APP_Step(Sim_Read(scenario,sample_index++));
            while(Comm_Peek(&b)) Comm_Consume();
            if(sample_index>=APP_SAMPLE_COUNT) finished=1;
        }
    }
}
#else
int main(void)
{
    APP_Reset();
    TIMER0_Init();
    HW_Init();
    sei();
    for(;;) HW_Task(TIMER0_GetTickCount());
}
#endif
