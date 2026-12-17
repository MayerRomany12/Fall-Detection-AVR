#include "Communication_Manager.h"
#include "APP_config.h"

/* Existing V2 wire format retained. All routines run in main context.
 * A bounded event FIFO protects event order when the UART is busy.
 * No receiver ACK is provided: consumed bytes are not proof of delivery. */
volatile uint8_t ai_prediction, ai_confidence;
volatile uint16_t rx_invalid, tx_dropped, tx_event_overflow, tx_event_frames, tx_sample_replaced;
volatile uint8_t tx_event_pending, rx_link_fault;
static uint8_t pos, buf[5], bad, rx_active;
static uint32_t rx_last;
static uint8_t frame[18], length, offset, frame_event;
static Event queue[EVENT_QUEUE_CAPACITY];
static uint8_t q_head, q_tail;
static uint32_t observed_event;

static void bump(volatile uint16_t *v)
{
    if (*v != UINT16_MAX) ++*v;
}

void Comm_Reset(void)
{
    length=offset=frame_event=0;
    observed_event=0;
    q_head=q_tail=tx_event_pending=0;
    tx_dropped=tx_event_overflow=tx_event_frames=tx_sample_replaced=0;
    pos=bad=rx_active=ai_prediction=ai_confidence=rx_link_fault=0;
    rx_invalid=0; rx_last=0;
}

/* AF094 or AN094 + LF. Advisory only; no state-machine input. */
void Comm_Receive(uint8_t b)
{
    uint16_t v;
    if (rx_link_fault) return;
    if (b=='\n') {
        if (!bad && pos==5 && buf[0]=='A' &&
            (buf[1]=='F'||buf[1]=='N') &&
            buf[2]>='0'&&buf[2]<='9' &&
            buf[3]>='0'&&buf[3]<='9' &&
            buf[4]>='0'&&buf[4]<='9') {
            v=(uint16_t)((buf[2]-'0')*100+(buf[3]-'0')*10+buf[4]-'0');
            if(v<=100) {
                ai_prediction=buf[1]=='F'?1:2;
                ai_confidence=(uint8_t)v;
            } else bump(&rx_invalid);
        } else bump(&rx_invalid);
        pos=bad=rx_active=0;
    } else if(pos<5) buf[pos++]=b;
    else bad=1;
}
void Comm_ReceiveTimed(uint8_t b,uint32_t now)
{
    if (rx_link_fault) return;
    Comm_RxService(now);
    Comm_Receive(b);
    if (b!='\n') { rx_active=1; rx_last=now; }
}
void Comm_RxService(uint32_t now)
{
    if(rx_active && now-rx_last>=RX_TIMEOUT_MS) {
        /* Discard rest of broken line until newline. */
        pos=0; bad=1; rx_active=0;
    }
}
void Comm_RxFault(void)
{
    /* Mayer's UART error flag is sticky and has no clear API. Quarantine RX
     * until system reset; TX and local alerts continue. */
    rx_link_fault=1; pos=bad=rx_active=0;
    ai_prediction=ai_confidence=0;
}
static void put16(uint8_t at,uint16_t v)
{
    frame[at]=(uint8_t)v;frame[at+1]=(uint8_t)(v>>8);
}
static void put32(uint8_t at,uint32_t v)
{
    put16(at,(uint16_t)v);put16(at+2,(uint16_t)(v>>16));
}
static void finish_frame(void)
{
    uint8_t i,crc=0;
    for(i=2;i<17;i++) crc^=frame[i];
    frame[17]=crc;offset=0;length=18;
}
void Comm_Publish(SensorData s,State state,Event event)
{
    uint8_t i;
    if(event.id && event.id!=observed_event) {
        observed_event=event.id;
        if(tx_event_pending<EVENT_QUEUE_CAPACITY) {
            queue[q_head]=event;
            q_head=(uint8_t)((q_head+1u)%EVENT_QUEUE_CAPACITY);
            tx_event_pending++;
        } else bump(&tx_event_overflow); /* drop newest, expose overflow */
    }
    if(offset<length) {bump(&tx_dropped);return;}
    frame[0]=0xA5;frame[1]=0x5A;
    if(tx_event_pending) {
        Event e=queue[q_tail];
        frame[2]=2;put32(3,e.ms);put32(7,e.id);
        for(i=11;i<17;i++) frame[i]=0;
        frame_event=1;
        bump(&tx_sample_replaced);
    } else {
        frame[2]=1;put32(3,s.ms);
        put16(7,(uint16_t)s.x);put16(9,(uint16_t)s.y);put16(11,(uint16_t)s.z);
        put16(13,s.pressure);frame[15]=(uint8_t)(s.piezo>>2);
        frame[16]=(uint8_t)(state|(s.strap?4:0)|(s.acc_ok?8:0)|
            (s.pressure_ok?16:0)|(s.piezo_ok?32:0));
        frame_event=0;
    }
    finish_frame();
}
uint8_t Comm_Peek(uint8_t *b)
{
    if(!b || offset>=length) return 0;
    *b=frame[offset];return 1;
}
void Comm_Consume(void)
{
    if(offset>=length) return;
    ++offset;
    if(offset==length && frame_event) {
        q_tail=(uint8_t)((q_tail+1u)%EVENT_QUEUE_CAPACITY);
        --tx_event_pending; frame_event=0;
        bump(&tx_event_frames);
    }
}
