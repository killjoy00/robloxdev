#!/usr/bin/env python3
"""Original Orb Rush synthesized score and effects. Standard library, deterministic.
No samples, external songs, or copyrighted source material. Output mono PCM WAV.
"""
import array
import hashlib
import json
import math
import random
import sys
import wave
from pathlib import Path

RATE=24000
TAU=math.tau
BEAT=.5
LENGTH=16.0
rng=random.Random(72609)
def freq(note): return 440*2**((note-69)/12)
def buffer(seconds): return [0.0]*round(seconds*RATE)
def env(t,d,a=.008,r=.09): return min(1,t/a,max(0,(d-t)/r))
def note(buf,start,duration,pitch,amp,kind="lead",end_pitch=None,loop=False):
    n=len(buf); first=round(start*RATE)
    f=freq(pitch); f2=freq(end_pitch) if end_pitch is not None else f
    for i in range(round(duration*RATE)):
        t=i/RATE; x=t/duration
        phase=TAU*(f*t+(f2-f)*t*x/2)
        if kind=="bass":
            v=.68*math.sin(phase)+.22*math.sin(phase*2)+.10*math.sin(phase*3)
        elif kind=="pad":
            v=.55*math.sin(phase)+.23*math.sin(phase*1.003)+.22*math.sin(phase*2)
        elif kind=="pluck":
            v=(.7*math.sin(phase)+.23*math.sin(phase*2)+.07*math.sin(phase*4))*math.exp(-5*x)
        elif kind=="bright":
            v=.52*math.sin(phase)+.30*math.sin(phase*2)+.12*math.sin(phase*3)+.06*math.sin(phase*5)
        else:
            v=.75*math.sin(phase)+.18*math.sin(phase*2)+.07*math.sin(phase*3)
        j=first+i
        if loop: j%=n
        if 0<=j<n: buf[j]+=amp*v*env(t,duration,.018 if kind=="pad" else .004,.22 if kind=="pad" else .07)
def drum(buf,start,kind,amp,loop=False):
    d={"kick":.24,"snare":.16,"hat":.06,"sweep":.32}[kind]
    last=0.0
    for i in range(round(d*RATE)):
        t=i/RATE; x=t/d; noise=rng.uniform(-1,1); high=noise-last; last=noise
        if kind=="kick": v=math.sin(TAU*(55*t+85*.032*(1-math.exp(-t/.032))))*math.exp(-13*t)
        elif kind=="snare": v=(.55*noise+.35*math.sin(TAU*175*t))*math.exp(-22*t)
        elif kind=="hat": v=high*math.exp(-55*t)*.55
        else: v=high*math.sin(math.pi*x)**2*.35
        j=round(start*RATE)+i
        if loop: j%=len(buf)
        if 0<=j<len(buf): buf[j]+=amp*v*env(t,d,.002,.025)
CHORDS=[(45,57,60,64),(41,53,57,60),(48,60,64,67),(43,55,59,62)]
MELODY=[69,72,76,74,72,69,67,64,65,69,72,76,74,72,69,67,67,72,76,79,76,74,72,67,71,74,79,76,74,71,67,69]
def score(kind):
    b=buffer(LENGTH)
    for bar in range(8):
        root,*chord=CHORDS[(bar//2)%4]
        start=bar*4*BEAT
        if kind in ("lobby","match"):
            for p in chord: note(b,start,2.15,p,.042 if kind=="lobby" else .032,"pad",loop=True)
            for beat in range(4):
                pitch=root+([0,0,12,7][beat] if kind=="match" else [0,7,12,7][beat])
                note(b,start+beat*BEAT,.39,pitch,.12 if kind=="match" else .078,"bass",loop=True)
                if kind=="match": drum(b,start+beat*BEAT,"kick",.20,True)
                if beat%2==1: drum(b,start+beat*BEAT,"snare",.075 if kind=="match" else .025,True)
                drum(b,start+beat*BEAT+.25,"hat",.05 if kind=="match" else .025,True)
            for step in range(4):
                p=MELODY[bar*4+step]
                note(b,start+step*BEAT+.06,.36,p,.086 if kind=="match" else .074,"pluck",loop=True)
                note(b,start+step*BEAT+.23,.25,p,.017,"pluck",loop=True)
        else:
            # Synchronized intensity stem: designed to sit over the match loop.
            for step in range(8):
                t=start+step*BEAT/2
                p=MELODY[bar*4+step//2]+(12 if step%2==0 else 0)
                note(b,t,.18,p,.065,"bright",loop=True)
                drum(b,t,"hat",.045,True)
            for beat in (1,3): drum(b,start+beat*BEAT,"snare",.07,True)
            note(b,start+.75,.22,root+12,.08,"bass",loop=True)
            note(b,start+1.75,.22,root+12,.08,"bass",loop=True)
    return b
def effect(name):
    durations={"pickup":.26,"rare":.48,"bank":.66,"dash":.38,"countdown":.22,"event":.70,"finish":1.25}
    b=buffer(durations[name])
    if name=="pickup":
        note(b,0,.20,76,.27,"pluck",83); note(b,.045,.18,88,.13,"bright")
    elif name=="rare":
        for i,p in enumerate((72,79,84,88)): note(b,i*.065,.24,p,.18,"bright")
    elif name=="bank":
        for i,p in enumerate((60,67,72,76,84)): note(b,i*.055,.34,p,.13,"bright")
        note(b,0,.35,36,.18,"bass")
    elif name=="dash":
        drum(b,0,"sweep",.55); note(b,0,.31,43,.20,"bass",76)
    elif name=="countdown": note(b,0,.16,81,.24,"bright")
    elif name=="event":
        for i,p in enumerate((60,72,75,79)): note(b,i*.10,.27,p,.15,"bright")
        drum(b,0,"kick",.18)
    elif name=="finish":
        for i,p in enumerate((60,64,67,72,76,79,84)): note(b,i*.075,.60,p,.095,"bright")
        for p in (48,60,64,67): note(b,.32,.85,p,.065,"pad")
    return b
def write(path,data,peak_target):
    peak=max(map(abs,data)); assert peak>0
    # Keep the intensity stem quieter; no sample clips.
    gain=peak_target/peak
    pcm=array.array("h",(round(max(-1,min(1,x*gain))*32767) for x in data))
    if sys.byteorder!="little": pcm.byteswap()
    with wave.open(str(path),"wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE); f.writeframes(pcm.tobytes())
    with wave.open(str(path),"rb") as f:
        assert f.getnchannels()==1 and f.getframerate()==RATE and f.getnframes()==len(data)
    return {"seconds":len(data)/RATE,"bytes":path.stat().st_size,"sha256":hashlib.sha256(path.read_bytes()).hexdigest(),"peak":peak_target}
def main():
    out=Path(sys.argv[1] if len(sys.argv)>1 else "orb-audio-output"); out.mkdir(parents=True,exist_ok=True)
    receipt={}
    for name in ("lobby","match","rush"):
        receipt[name]=write(out/(name+".wav"),score(name),.30 if name=="rush" else .58)
    for name in ("pickup","rare","bank","dash","countdown","event","finish"):
        receipt[name]=write(out/(name+".wav"),effect(name),.7)
    (out/"audio-source.json").write_text(json.dumps(receipt,indent=2)+"\n")
    print(json.dumps(receipt,indent=2))
if __name__=="__main__": main()
