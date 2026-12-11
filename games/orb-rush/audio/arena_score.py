#!/usr/bin/env python3
"""Six original arena arrangements, all sharing the match clock and harmonic
grid with the synchronized rush stem. Different instrumentation and rhythm."""
from pathlib import Path
import json
import sys
import generate as g

CONFIG={
    "stadium":("bright","bass",1,0),
    "sky":("pad","pluck",0,12),
    "temple":("pluck","bass",0,-12),
    "reactor":("bass","bright",2,-12),
    "frost":("pad","pluck",0,12),
    "harbor":("pluck","bright",1,0),
}
def arrangement(name):
    lead,bass,drums,register=CONFIG[name]
    b=g.buffer(g.LENGTH)
    for bar in range(8):
        root,*chord=g.CHORDS[bar//2]
        t=bar*2
        for p in chord: g.note(b,t,2.12,p,.032,"pad",loop=True)
        for beat in range(4):
            offset=beat*.5
            pitch=root+([0,7,12,7] if name=="harbor" else [0,0,12,7])[beat]
            g.note(b,t+offset,.38,pitch,.11,bass,loop=True)
            if drums or beat==0: g.drum(b,t+offset,"kick",.18 if drums else .08,True)
            if beat%2: g.drum(b,t+offset,"snare",.095 if drums==2 else .052,True)
            if name!="frost": g.drum(b,t+offset+.25,"hat",.038,True)
            p=g.MELODY[bar*4+beat]+register
            delay=.08 if name=="harbor" and beat%2 else 0
            duration=.76 if name in ("sky","frost") else .32
            g.note(b,t+offset+delay,duration,p,.075,lead,loop=True)
            if name in ("stadium","reactor","temple"): g.note(b,t+offset+.25,.17,p+7,.035,"pluck",loop=True)
            if name=="frost": g.note(b,t+offset+.17,.50,p-12,.023,"pad",loop=True)
            if name=="sky" and beat%2==0: g.note(b,t+offset,.64,p+7,.035,"bright",loop=True)
    return b
def main():
    out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
    receipt={}
    for name in CONFIG: receipt[name]=g.write(out/(name+".wav"),arrangement(name),.58)
    (out/"audio-source.json").write_text(json.dumps(receipt,indent=2)+"\n")
    print(json.dumps(receipt,indent=2))
if __name__=="__main__":main()
