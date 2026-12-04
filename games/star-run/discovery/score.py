"""Original loopable electronic score; deterministic additive synthesis, no third-party samples."""
from pathlib import Path
import numpy as np, math, subprocess, wave
out=Path("discovery-output");out.mkdir(exist_ok=True)
rate=32000
def synth(name,bpm,roots,mode,palette,seed):
    rng=np.random.default_rng(seed)
    beat=60/bpm;bar=4*beat;duration=16*bar
    n=round(duration*rate);time=np.arange(n)/rate
    mix=np.zeros((n,2),dtype=np.float32)
    def add(start,dur,midi,amp,pan,kind):
        length=max(2,round(dur*rate));t=np.arange(length)/rate;freq=440*2**((midi-69)/12)
        phase=2*np.pi*freq*t
        if kind=="pad":
            tone=(np.sin(phase+.16*np.sin(2*np.pi*.35*t))+.31*np.sin(phase*2+.3)+.12*np.sin(phase*3))/1.43
            env=np.minimum(t/.4,1)*np.minimum((dur-t)/.6,1)
        elif kind=="bass":
            tone=np.sin(phase)+.22*np.sin(2*phase)
            env=np.minimum(t/.015,1)*np.exp(-t/(dur*.45))
        elif kind=="pluck":
            tone=np.sin(phase)+.32*np.sin(phase*2)+.13*np.sin(phase*3)
            env=np.minimum(t/.012,1)*np.exp(-t/(dur*.28))*np.minimum((dur-t)/.06,1)
        elif kind=="kick":
            tone=np.sin(2*np.pi*(48*t+48*(1-np.exp(-t*24))/24))
            env=np.minimum(t/.008,1)*np.exp(-t*13)
        else:
            noise=rng.normal(0,1,length)
            tone=np.r_[0,np.diff(noise)]*.36;env=np.minimum(t/.004,1)*np.exp(-t*35)
        mono=(tone*np.maximum(0,env)*amp).astype(np.float32)
        idx=(round(start*rate)+np.arange(length))%n
        mix[idx,0]+=mono*math.sqrt((1-pan)*.5);mix[idx,1]+=mono*math.sqrt((1+pan)*.5)
    for j in range(16):
        root=roots[j%len(roots)]
        for i,interval in enumerate((0,mode,7,12)):
            add(j*bar,bar+.22,root+12+interval,.027+palette[0]*.006,(-.55,-.15,.2,.5)[i],"pad")
        for k in range(8):
            if k%2==0 or palette[1]:
                add(j*bar+k*beat*.5,beat*.43,root+(0,0,7,0,12,7,0,7)[k],.13,.02,"bass")
            notes=(0,7,12,mode,7,mode+12,12,7)
            if (k+j)%3 or palette[1]:
                add(j*bar+k*beat*.5,beat*.62,root+24+notes[(k+(j//4))%8],.045+.01*palette[1],(-1 if k%2 else 1)*.32,"pluck")
        if palette[2]:
            for k in range(4):
                add(j*bar+k*beat,.25,30,.14 if k%2==0 else .08,0,"kick")
                add(j*bar+k*beat+beat*.5,.10,48,.032,.25*(-1 if k%2 else 1),"hat")
    # Circular echoes preserve a seamless loop.
    mix+=np.roll(mix,round(beat*.75*rate),axis=0)*.095
    mix=np.tanh(mix*1.45)
    peak=np.max(np.abs(mix));mix*=.76/max(peak,.01)
    wav=out/f"{name}.wav"
    with wave.open(str(wav),"wb") as w:
        w.setnchannels(2);w.setsampwidth(2);w.setframerate(rate);w.writeframes((mix*32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg","-loglevel","error","-y","-i",str(wav),"-c:a","libvorbis","-q:a","4",str(out/f"{name}.ogg")],check=True)
    wav.unlink()
synth("starport",78,[45,41,48,43],4,(2,0,0),17)
synth("ion",112,[45,48,41,43],3,(1,1,1),33)
synth("foundry",124,[38,38,41,36],3,(0,1,1),55)
synth("citadel",96,[40,36,43,38],3,(2,1,1),89)
synth("archive",70,[45,42,38,40],3,(3,0,0),144)
