# Fall Detection - AI part

## Run on the laptop (no board needed)
    pip install numpy pyserial          # TensorFlow is NOT needed to run
    python realtime.py --replay samples/F05_SA03_R01.txt --speed 1     # should alert once
    python realtime.py --replay samples/D01_SA03_R01.txt               # walking, no alert

## Run with the board
    python realtime.py --port COM5 --log session.csv
(Find the port name in Device Manager. Close any serial monitor first.)

## Retrain (Google Colab)
Upload fall_detection.ipynb and choose Runtime > Run all. It downloads SisFall itself.
Files are written to results/. A retrained model can give slightly different numbers.
To use it on the laptop: copy config.json next to realtime.py, then export the weights
(the np_model.py layers match the notebook model; model_weights.npz is saved from layer.get_weights() plus the
Normalization mean and variance).

realtime.py runs the model with NumPy (np_model.py + model_weights.npz). Its output matched the Keras model
to about 1e-6 on 300 windows. fall_transformer.keras is kept for retraining and evaluation only.

## Contract with the embedded side
- UART 38400 baud, one ASCII line every 20 ms (50 Hz): `timestamp_ms,ax,ay,az\n`
- ax, ay, az: raw signed ADXL345 counts, not converted
- DATA_FORMAT (0x31) = 0x0B : full resolution, +-16 g
- BW_RATE (0x2C) = 0x0B : 200 Hz output data rate (SisFall sampled at 200 Hz)
- Wear on the waist, Y axis pointing down, Z axis pointing away from the body
- Lines that do not have 4 integers are ignored, so other debug or event messages are safe
