"""Real-time fall detection on the laptop.

Input, one line per sample at 50 Hz:  timestamp_ms,ax,ay,az   (raw ADXL345 counts, full resolution +-16 g)

  python realtime.py --port COM5                      # live from the board (38400 baud)
  python realtime.py --replay F05_SA03_R01.txt        # replay a SisFall recording, no board needed
"""
import argparse, csv, json, os, time
from collections import deque
import numpy as np
import np_model            # the model in plain NumPy: no TensorFlow needed

HERE = os.path.dirname(os.path.abspath(__file__))
CFG = json.load(open(os.path.join(HERE, "config.json")))
SCALE = 32 / 8192 * 9.80665      # raw count -> m/s^2
MAX_GAP_MS = 200                 # a bigger hole in the stream restarts the window
REARM_S = 10                     # minimum time between two alerts


class FallDetector:
    def __init__(self):
        self.buf = deque(maxlen=CFG["window"])
        self.event_id, self.last_alert_ms = 0, None
        self._reset()

    def _reset(self):
        self.buf.clear()
        self.count, self.run, self.last_ms = 0, 0, None

    def add(self, ms, ax, ay, az):
        """Feed one raw sample. Returns (probability or None, event dict or None)."""
        if self.last_ms is not None and not 0 <= ms - self.last_ms <= MAX_GAP_MS:
            self._reset()
            self.last_alert_ms = None
        self.last_ms = ms
        self.buf.append((ax * SCALE, ay * SCALE, az * SCALE))
        if len(self.buf) < CFG["window"]:
            return None, None
        self.count += 1
        if (self.count - 1) % CFG["step"]:
            return None, None
        p = np_model.predict(np.array(self.buf))
        self.run = self.run + 1 if p > CFG["threshold"] else 0
        rearmed = self.last_alert_ms is None or ms - self.last_alert_ms >= REARM_S * 1000
        if self.run >= CFG["consecutive"] and rearmed:
            self.event_id += 1
            self.last_alert_ms = ms
            return p, {"type": "fall_event", "event_id": self.event_id, "timestamp": ms,
                       "event": "ai_detected_fall", "probability": round(p, 3)}
        return p, None


def parse(line):
    """'ms,ax,ay,az' -> tuple of ints, or None for anything else."""
    parts = line.strip().split(",")
    if len(parts) != 4:
        return None
    try:
        return tuple(int(v) for v in parts)
    except ValueError:
        return None


def replay(path, speed):
    with open(path) as f:
        rows = [l.replace(";", "").split(",") for l in f if l.strip()]
    for i, r in enumerate(rows[::4]):          # SisFall is 200 Hz, the model uses 50 Hz
        yield i * 20, int(r[0]), int(r[1]), int(r[2])
        if speed:
            time.sleep(0.02 / speed)


def from_serial(port, baud):
    import serial
    while True:
        try:
            with serial.Serial(port, baud, timeout=1) as s:
                print(f"connected to {port} @ {baud}")
                s.reset_input_buffer()
                while True:
                    sample = parse(s.readline().decode("ascii", "ignore"))
                    if sample:
                        yield sample
        except (serial.SerialException, OSError) as e:
            print("serial error, retrying in 2 s:", e)
            time.sleep(2)


def main():
    ap = argparse.ArgumentParser()
    src = ap.add_mutually_exclusive_group(required=True)
    src.add_argument("--port")
    src.add_argument("--replay")
    ap.add_argument("--baud", type=int, default=38400)
    ap.add_argument("--speed", type=float, default=0, help="replay speed, 1 = real time, 0 = as fast as possible")
    ap.add_argument("--log", help="save received samples to a CSV file")
    a = ap.parse_args()

    det = FallDetector()
    log_file = open(a.log, "a", newline="") if a.log else None
    log = csv.writer(log_file) if log_file else None
    stream = from_serial(a.port, a.baud) if a.port else replay(a.replay, a.speed)
    n, best = 0, 0.0
    try:
        for sample in stream:
            n += 1
            if log:
                log.writerow(sample)
            p, event = det.add(*sample)
            if p is not None:
                best = max(best, p)
                if a.port:
                    print(f"p(fall) = {p:.3f}", end="\r", flush=True)
            if event:
                print("\n*** FALL DETECTED ***", json.dumps(event), flush=True)
    except KeyboardInterrupt:
        pass
    finally:
        if log_file:
            log_file.close()
        print(f"\nsamples: {n} | max p(fall): {best:.3f} | alerts: {det.event_id}")


if __name__ == "__main__":
    main()
