# Feature specification and rule-based algorithm (V4)
The APP consumes SensorData values, no MCU register access in the core. Raw ADXL counts, nominal 256 counts/g assumption to be calibrated; Xavier/Y/Z signed int16, ADC unsigned 10-bit 0..1023 stored in uint16, timestamp uint32 milliseconds, strap/button/valid flags uint8. SensorData is not serialized as a native struct. V3 numerical rules are preserved; gravity band and validation limits now named in APP_config.h.

| Feature | Calculation / units |
|---|---|
| magnitude | floor(sqrt(x²+y²+z²)) in counts |
| delta | floor(norm(current XYZ - previous XYZ)), counts |
| orientation | same adjacent vector-change proxy as delta, not a physical angle |
| detector.orientation | latched distance from pre-event reference >=180 counts while magnitude in gravity band |
| pressure_delta | absolute change in ADC counts when both adjacent inputs valid |
| piezo_delta | absolute change in ADC counts when both adjacent inputs valid; optional |
| peak | max magnitude since last continuity reset |
| inactivity_ms | contiguous stable samples in gravity band; increments 20 ms, uint16 saturation at last representable 20-ms multiple |
| valid/continuous | acceleration read valid with broad software range check; continuity requires exactly 20 ms timestamp increment and usable strap |
| warning | strap open or invalid primary acceleration; optional sensor flags reported separately |

Candidate sequence:
1. NORMAL: from a usable reference, suspect low magnitude <=128 or high magnitude >=500, or moderate magnitude >=400 plus pressure/piezo delta >=100.
2. SUSPECTED: latch impact, supporting evidence and orientation evidence. Impact criterion can also be met by moderate acceleration after latched supporting evidence. Confirm only after impact + orientation + 1500 ms stable gravity-band motion (delta <=25), before 3000 ms timeout. Reject on timeout, acknowledged cancellation or invalid/gapped/unworn sample.
3. CONFIRMED: record event once and set red/buzzer requests.
4. ALERT: next sample after confirmation; remain latched despite sensor loss or external predictions until locally acknowledged. Acknowledgement clears alert, not last event.

The 200–320 gravity band represents roughly 0.78–1.25g at assumed scale. Synthetic impacts include some axis values outside the nominal ±2g range configured by Mayer's DATA_FORMAT=0x08; those vectors are algorithm exercises, not ADC/ADXL physical measurements. Real range, ODR, scale, board orientation, piezo sampling and thresholds require controlled calibration. Moving falls or gentle falls can be missed; no real-world accuracy or medical-grade claim. Do not deliberately cause a person to fall for testing.

Thresholds are provisional in APP_config.h. Python replay uses same units/rules and shared test vectors; comparison checks software agreement, not a learned model or sensitivity/specificity in actual use.
