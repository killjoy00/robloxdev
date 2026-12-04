#!/usr/bin/env python3
"""A separate original 24-second lounge arrangement, no sampled material."""
import math, pathlib, struct, sys, wave
rate=22050;duration=24
out=pathlib.Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
data=[0.0]*int(rate*duration)
def note(start,midi,length,amp,soft=False):
    f=440*2**((midi-69)/12)
    for i in range(min(int(length*rate),len(data)-int(start*rate))):
        t=i/rate
        env=min(1,t/.025)*min(1,(length-t)/.10)*math.exp(-t*(1.5 if soft else 3.1))
        tone=math.sin(2*math.pi*f*t)+.17*math.sin(4*math.pi*f*t)+.04*math.sin(6*math.pi*f*t)
        data[int(start*rate)+i]+=amp*env*tone
# Original gentle bossa-inspired progression in six bars, with soft brush-like pulses.
chords=[(48,55,62,64),(45,52,59,60),(41,48,55,57),(43,50,57,59),(50,57,60,65),(43,50,57,62)]
melody=[[76,79,74],[72,76,71],[69,72,67],[71,74,69],[74,77,72],[74,71,67]]
for b,(root,a,c,d) in enumerate(chords):
    t=b*4
    for beat,pitch in [(0,root),(1.5,root+12),(2.5,root)]: note(t+beat,pitch,.58,.16,True)
    for beat in [.5,1.75,3.0]:
        for pitch in [a,c,d]: note(t+beat,pitch,.63,.075,True)
    for beat,pitch in zip([.75,2.0,3.35],melody[b]): note(t+beat,pitch,.46,.13)
for i in range(int(.04*rate)):
    data[i]*=i/(.04*rate);data[-i-1]*=i/(.04*rate)
peak=max(.001,max(map(abs,data)));scale=min(1,.74/peak)
with wave.open(str(out/"lounge.wav"),"wb") as w:
    w.setnchannels(1);w.setsampwidth(2);w.setframerate(rate)
    w.writeframes(b"".join(struct.pack("<h",int(v*scale*32767)) for v in data))
print("Generated original lobby lounge music")
