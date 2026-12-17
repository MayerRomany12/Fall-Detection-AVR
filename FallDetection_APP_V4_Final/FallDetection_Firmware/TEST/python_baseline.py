import csv, math
from pathlib import Path
P=Path(__file__).parent
rows=[]
for k in range(8):
 state=event=still=0; prev=None; anchor=None; impact=orientation=False; raw=stable=0; changed=0
 for i in range(200):
  x,y,z=0,0,256; strap=k!=6; valid=k!=7; button=k==5 and 110<=i<120
  if k==1:x=50 if i%2 else -50
  if 2<=k<=5:
   if i==10:z=600
   if i>10 and k!=2:x,z=256,0
   if k==4 and i>10:y=100 if i%2 else -100
  v=(x,y,z); mag=math.isqrt(sum(q*q for q in v)); delta=math.isqrt(sum((a-b)**2 for a,b in zip(v,prev))) if prev else 0
  if button!=raw:raw=button;changed=i
  ack=False
  if raw!=stable and (i-changed)*20>=50:stable=raw;ack=stable
  old=state
  if state==2:state=3
  elif state==3:
   if ack:state=0;anchor=None
  elif not valid or not strap or prev is None:
   state=0;anchor=v if valid and strap else None
  elif state==0:
   if anchor is not None and (mag>=500 or mag<=128):state=1;start=i;impact=mag>=500;orientation=False;still=0
   elif 200<=mag<=320:anchor=v
  else:
   if ack or (i-start)*20>=3000:state=0;anchor=v if 200<=mag<=320 else None
   else:
    impact |= mag>=500
    orientation |= 200<=mag<=320 and math.isqrt(sum((a-b)**2 for a,b in zip(v,anchor)))>=180
    still=still+20 if impact and delta<=25 and 200<=mag<=320 else 0
    if impact and orientation and still>=1500:state=2
  if old!=2 and state==2:event+=1
  prev=v if valid and strap else None
  rows.append((k,i,state,event))
with (P/'c_results.csv').open() as f: actual=[tuple(map(int,r)) for r in csv.reader(f)]
assert actual==rows, next((a,b) for a,b in zip(actual,rows) if a!=b)
with (P/'comparison_results.csv').open('w',newline='') as f:
 w=csv.writer(f);w.writerow(['scenario','sample','python_state','c_state','event_id']);w.writerows((k,i,s,a[2],e) for (k,i,s,e),a in zip(rows,actual))
print(f'{len(rows)} sample decisions matched')
