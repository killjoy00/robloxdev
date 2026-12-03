#!/usr/bin/env python3
"""Original quiet quiz-show sound cues. No third-party samples or music."""
import math, pathlib, struct, sys, wave
RATE=22050
out=pathlib.Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
def hz(m): return 440*2**((m-69)/12)
def make(name,duration,notes):
    n=int(duration*RATE);data=[0.0]*n
    for when,midi,length,amp,kind in notes:
        freq=hz(midi)
        start=int(when*RATE);count=min(n-start,int(length*RATE))
        for i in range(max(0,count)):
            t=i/RATE
            env=min(1,t/.012)*min(1,(length-t)/.045)*math.exp(-t*(4.2 if kind=="pluck" else 2))
            tone=math.sin(2*math.pi*freq*t)+.23*math.sin(4*math.pi*freq*t)*math.exp(-t*7)+.07*math.sin(6*math.pi*freq*t)*math.exp(-t*12)
            data[start+i]+=amp*env*tone
    peak=max(.001,max(map(abs,data)))
    scale=min(1,.76/peak)
    with wave.open(str(out/(name+".wav")),"wb") as w:
        w.setnchannels(1);w.setsampwidth(2);w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h",int(max(-1,min(1,v*scale))*32767)) for v in data))
def cue(name,midis,step=.13,amp=.30):
    make(name,len(midis)*step+.45,[(i*step,m,.38,amp,"pluck") for i,m in enumerate(midis)])
# A lightly syncopated marimba-like original progression, with deliberate space.
chords=[(48,60,64,67),(45,57,60,64),(41,53,57,60),(43,55,59,62)]
notes=[]
for bar in range(8):
    bass,a,b,c=chords[bar%4]
    start=bar*2
    notes.extend([(start,bass,.55,.19,"warm"),(start+1,bass+12,.4,.13,"warm")])
    for t,m in [(0.25,a),(0.75,c),(1.25,b),(1.75,c+12)]:
        notes.append((start+t,m,.30,.12,"pluck"))
make("theme",16,notes)
cue("intro",[67,72,76],.12,.26)
cue("tick",[74],.10,.19)
cue("correct",[72,76,79],.11,.28)
cue("wrong",[62,57],.16,.19)
cue("victory",[60,64,67,72,76,79,84],.14,.24)
cue("choose",[69],.10,.14)
# A restrained synthetic clap cluster, no sampled voices or outside audio.
import random
rng=random.Random(4318)
duration=1.35;data=[0.0]*int(duration*RATE)
for i in range(21):
    start=int((i*.045+rng.random()*.06)*RATE)
    amp=.11+rng.random()*.08
    prev=0
    for j in range(min(int(.10*RATE),len(data)-start)):
        t=j/RATE
        white=rng.uniform(-1,1)
        prev=.72*prev+.28*white
        data[start+j]+=amp*(white*.36+prev*.64)*math.exp(-t*37)*min(1,t/.005)
with wave.open(str(out/"crowd.wav"),"wb") as w:
    w.setnchannels(1);w.setsampwidth(2);w.setframerate(RATE)
    w.writeframes(b"".join(struct.pack("<h",int(max(-1,min(1,v))*32767)) for v in data))
print("Generated eight original WAV assets")
