"""Deterministic rule-based replay only (not AI). Reads the exact C test vectors."""
import csv
import math
from pathlib import Path

P = Path(__file__).parent
NORMAL, SUSPECTED, CONFIRMED, ALERT = range(4)
SAMPLE, WINDOW, STILL, IMPACT, LOW, SUPPORT = 20, 3000, 1500, 500, 128, 400
GMIN, GMAX, DELTA, ORIENT, PSUPPORT, DEBOUNCE = 200, 320, 25, 180, 100, 50
MASK = 0xffffffff

def norm(v):
    return math.isqrt(sum(x*x for x in v))

def distance(v, w):
    return norm(tuple(x-y for x,y in zip(v,w)))

class Baseline:
    def __init__(self):
        self.prev = None
        self.peak = self.inactivity = 0
        self.state = NORMAL
        self.anchor = self.ref = None
        self.start = self.still = 0
        self.impact = self.orientation = self.support = False
        self.event = self.event_ms = 0
        self.raw = self.stable = self.changed = 0

    def reset_detector(self):
        self.state = NORMAL
        self.anchor = self.ref = None
        self.start = self.still = 0
        self.impact = self.orientation = self.support = False

    def update(self, r):
        v = tuple(r[k] for k in ("x","y","z"))
        t = r["ms"]
        valid = bool(r["acc_ok"] and all(-4096<=x<=4095 for x in v))
        usable = valid and r["strap"]
        f = dict(magnitude=0,delta=0,orientation=0,pressure_delta=0,piezo_delta=0,
                 peak=0,inactivity_ms=0,valid=int(valid),continuous=0,pressure_valid=0,piezo_valid=0)
        if usable:
            f["magnitude"]=norm(v)
            previous=self.prev
            continuous = previous is not None and ((t-previous["ms"]) & MASK)==SAMPLE
            f["continuous"]=int(continuous)
            if not continuous:
                self.peak=self.inactivity=0
            else:
                f["delta"]=distance(v,tuple(previous[k] for k in ("x","y","z")))
                f["orientation"]=f["delta"]
                for name in ("pressure","piezo"):
                    if r[name+"_ok"] and previous[name+"_ok"] and r[name]<=1023 and previous[name]<=1023:
                        f[name+"_valid"]=1
                        f[name+"_delta"]=abs(r[name]-previous[name])
            self.peak=max(self.peak,f["magnitude"])
            if continuous and f["delta"]<=DELTA and GMIN<=f["magnitude"]<=GMAX:
                if self.inactivity<=65535-SAMPLE:
                    self.inactivity+=SAMPLE
            else: self.inactivity=0
            f["peak"]=self.peak;f["inactivity_ms"]=self.inactivity
            self.prev=r
        else:
            self.prev=None;self.peak=self.inactivity=0
        if r["button"]!=self.raw:
            self.raw=r["button"];self.changed=t
        ack=False
        if self.raw!=self.stable and ((t-self.changed)&MASK)>=DEBOUNCE:
            self.stable=self.raw;ack=bool(self.stable)
        old=self.state
        mag=f["magnitude"]
        support_now=(f["pressure_valid"] and f["pressure_delta"]>=PSUPPORT) or (f["piezo_valid"] and f["piezo_delta"]>=PSUPPORT)
        gravity=GMIN<=mag<=GMAX

        def evidence():
            self.support |= bool(support_now)
            self.impact |= mag>=IMPACT or (self.support and mag>=SUPPORT)
            self.orientation |= gravity and distance(v,self.ref)>=ORIENT
            self.still=self.still+SAMPLE if self.impact and f["continuous"] and f["delta"]<=DELTA and gravity else 0

        if self.state==CONFIRMED:
            self.state=ALERT
        elif self.state==ALERT:
            if ack:self.reset_detector()
        elif not usable or not f["continuous"]:
            self.reset_detector()
            if usable:self.anchor=v
        else:
            if self.state==NORMAL:
                if self.anchor is not None and (mag>=IMPACT or mag<=LOW or (mag>=SUPPORT and support_now)):
                    self.state=SUSPECTED;self.start=t;self.ref=self.anchor
                    evidence()
            elif ack or ((t-self.start)&MASK)>=WINDOW:
                self.reset_detector()
            else:
                evidence()
                if self.impact and self.orientation and self.still>=STILL:
                    self.state=CONFIRMED
            if self.state==NORMAL and gravity:self.anchor=v
        if old!=CONFIRMED and self.state==CONFIRMED:
            self.event+=1;self.event_ms=t
        f.update(state=self.state,event_id=self.event,event_ms=self.event_ms,
                 warning=int(not usable))
        return f

def main():
    current=None
    count=0
    rows=[]
    with (P/"v4_test_vectors.csv").open() as f:
        for row in csv.DictReader(f):
            r={k:int(v) for k,v in row.items()}
            if r["scenario"]!=current:
                current=r["scenario"];baseline=Baseline()
            result=baseline.update(r)
            mismatches={key:(r[key],value) for key,value in result.items() if r[key]!=value}
            if mismatches:
                raise AssertionError((current,r["sample"],mismatches))
            count+=1
            rows.append((current,r["sample"],r["state"],result["state"],r["event_id"],result["event_id"],"PASS"))
    with (P/"v4_comparison_results.csv").open("w",newline="") as f:
        writer=csv.writer(f);writer.writerow(("scenario","sample","c_state","python_state","c_event","python_event","all_fields_match"))
        writer.writerows(rows)
    print(f"{count} rows matched across 16 simulated sequences, 15 output fields per row")

if __name__=="__main__":
    main()
