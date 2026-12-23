"""Star/Run music: one seamless loop per place, synthesized here with synth.py. No samples."""
import numpy as np, sys, os
from synth import *
import synth
SCALE=(0,2,3,5,7,8,10)
def inkey(n,tonic):
    """Nearest note at or below n in the natural minor of tonic."""
    while (n-tonic)%12 not in SCALE: n-=1
    return n
mtof=lambda m:440*2**((m-69)/12)
def clank(f=1): # struck metal
    d=.42;t=T(d);m=sum(a*sine(f*q,len(t))*np.exp(-t*k) for q,a,k in((317,1,14),(523,.8,18),(911,.6,24),(1487,.45,30),(2333,.3,40)))
    return drive(m*.7+.7*filt(noise(d),lo=900,hi=6000)*env(d,.0005,45),2.2)*np.minimum((d-t)/.02,1)
def bell(m,d=1.4):
    t=T(d);f=mtof(m);return (np.sin(2*np.pi*f*t+1.7*np.exp(-t*6)*np.sin(2*np.pi*f*3.01*t))*np.exp(-t*3.2)+.35*np.sin(2*np.pi*f*2*t)*np.exp(-t*5))*np.minimum(t/.003,1)*np.minimum((d-t)/.05,1)
def loop(bpm,key,plan,prog=(0,0,-4,-2),pat=None,A=None,B=None,seed=1,push=1.5,bright=0,duckdepth=.78,arp=(0,3,1,4,2),swing=0.):
    """Layers per bar: k four-on-floor, h half-time, z heartbeat kick, d double kick, s backbeat, S half-time snare,
    c hats, t tom groove, m metal, b/B bass, p pad, g low choir, a arpeggio, o bells, l/L lead A/B, r riser, f fill, x crash."""
    r=np.random.default_rng(seed);beat=60/bpm;bar=4*beat;st=beat/4;n0=int(round(len(plan)*bar*SR));N=n0+int(3.5*SR)
    dry=np.zeros((N,2));dr=np.zeros((N,2));wet=np.zeros((N,2));duck=np.ones(N)
    pat=pat or [1,0,.6,.6,1,0,.6,.8,1,0,.6,.6,1,.6,.8,1]
    A=A or [(0,12),(3,15),(6,19),(8,17),(11,15),(14,14)];B=B or A
    def put(buf,at,x,g=1.,p=0.):
        i=int(at*SR);x=pan(x,p) if x.ndim==1 else x;x=x[:max(0,N-i)];buf[i:i+len(x)]+=g*x
    K,S_,H,O,M1,M2=kick(),snare(),hat(),hat(True),clank(1),clank(1.33);cache={}
    def bass(m,heavy,acc):
        q=(m,heavy,acc)
        if q not in cache:
            d=st*.95;t=T(d);f=mtof(m);x=saw(f,len(t))+saw(f*1.007,len(t),.4)+.55*np.sign(sine(f/2,len(t)))
            cache[q]=drive(filt(x,hi=(420 if heavy else 260)+(1500+1800*acc+(2200 if heavy else 0))*np.exp(-t*24),res=2.4)*env(d,.002,5.5)+.7*sine(f if f>50 else f*2,len(t))*env(d,.002,4),2.6 if heavy else 1.7)
        return cache[q]
    def lead(m,d):
        t=T(d);f=mtof(m)*(1+.006*np.sin(2*np.pi*5.5*t)*np.minimum(t/.25,1));x=sum(saw(f*q,ph=r.random()) for q in(.99,.996,1,1.005,1.011))
        return filt(x,lo=250,hi=1200+4200*np.exp(-t*3),res=.7)*env(d,.006,1.8)*np.minimum((d-t)/.04,1)
    def hitk(at,g=.95,dep=duckdepth):
        put(dr,at,K,g);i=int(at*SR);e=np.arange(int(.26*SR))/SR;n=min(len(e),N-i);duck[i:i+n]=np.minimum(duck[i:i+n],1-dep+dep*(e[:n]/.26)**1.3)
    for b,L in enumerate(plan):
        t0=b*bar;deg=prog[b%len(prog)];root=key+deg;at=lambda z:t0+z*st+(swing*st if z%2 else 0)
        third=15 if inkey(root+15,key)==root+15 else 16;ch=(0,7,12,third,19)
        for z in range(16):
            if ('k' in L and z%4==0) or ('h' in L and z in(0,10)) or ('d' in L and z in(0,3,4,8,11,12,14)): hitk(at(z),.95 if z%4==0 else .7)
            if 'z' in L and z in(0,3): hitk(at(z),.6 if z==0 else .4,.35)
            if ('s' in L and z in(4,12)) or ('S' in L and z==8): put(dr,at(z),S_,.72);put(wet,at(z),S_,.16)
            if 'c' in L: put(dr,at(z),O if z%4==2 else H,(.16 if z%4==2 else .10+.05*(z%4==0)),.25*(1 if z%2 else -1))
            if 't' in L and z in(0,3,6,8,11,14): put(dr,at(z),tom((92,110,138,82,110,150)[(0,3,6,8,11,14).index(z)]),.55,(-.5,-.2,.4,-.4,.1,.5)[(0,3,6,8,11,14).index(z)])
            if 'm' in L and z in(2,7,10,15): put(dr,at(z),M1 if z in(2,10) else M2,.34,.5 if z in(2,10) else -.5);put(wet,at(z),M1,.12)
        if 'b' in L or 'B' in L:
            low=root-12 if root-12>=26 else root
            for z,v in enumerate(pat):
                if v: put(dry,at(z),bass(low+(12 if z in(7,15) else 0),'B' in L,v),.30*v+.12)
        if 'p' in L or 'g' in L:
            d=bar*1.04;t=T(d)
            for i,n in enumerate(ch[1:]):
                f=mtof(root+(12 if 'p' in L else 0)+n);x=sum(saw(f*q,len(t),r.random()) for q in(.994,1,1.006))
                top=900+(1600+900*bright)*(t/d) if 'p' in L else 520+180*np.sin(2*np.pi*t/d)
                put(wet,t0,filt(x,lo=170,hi=top)*np.minimum(t/.08,1)*np.minimum((d-t)/.12,1),.045 if 'p' in L else .06,(-.7,.7,-.35,.35)[i])
        if 'a' in L:
            for z in range(16):
                n=ch[arp[z%len(arp)]]+(12 if (z//4)%2 else 0);d=st*1.4;t=T(d);f=mtof(root+24+n if root+24+n<92 else root+12+n)
                x=filt(saw(f,len(t))+.6*saw(f*1.008,len(t),.5),lo=300,hi=700+5200*np.exp(-t*26),res=1.4)*env(d,.001,12)
                put(dry,at(z),x,.105,.55*(1 if z%2 else -1));put(wet,at(z),x,.07,-.55*(1 if z%2 else -1))
        if 'o' in L:
            for z,i in((0,4),(3,2),(6,3),(10,1),(12,4)) if b%2 else ((0,2),(4,3),(7,4),(12,3)): x=bell(root+24+ch[i]);put(dry,at(z),x,.13,.5-z/16);put(wet,at(z),x,.12,z/16-.5)
        for tag,motif in(('l',A),('L',B)):
            if tag in L:
                for j,(z,n) in enumerate(motif):
                    e=(motif[j+1][0] if j+1<len(motif) else 16)-z;x=lead(inkey(root+12+n,key),e*st*1.1);put(dry,t0+z*st,x,.12);put(wet,t0+z*st,x,.09)
        if 'r' in L:
            t=T(bar);u=t/bar;put(wet,t0,filt(noise(bar),lo=300+2500*u,hi=900+9000*u**1.5,res=1)*u**2,.5);put(dry,t0,filt(saw(mtof(root)*2**(u*2)),hi=500+4000*u,res=1.5)*u**2,.22)
        if 'f' in L:
            for z in range(8): put(dr,t0+2*beat+z*st,tom((150,150,130,130,105,105,80,80)[z]),.55,(-.5+z/7))
        if 'x' in L: d=1.8;x=filt(noise(d),lo=2500,hi=12000)*env(d,.001,2.6);put(wet,t0,x,.30);put(dr,t0,drive(sine(36+120*np.exp(-T(1.)*9))*env(1.,.001,3.5),2),.6)
    verb(np.r_[1.,np.zeros(10)],1.8,1.);W=np.zeros((N,2))
    for c in(0,1): W[:,c]=conv(wet[:,c],synth._ir[1.8][c])[:N]*.55+wet[:,c]*.75
    mix=(dry*1.25+W*1.35)*duck[:,None]
    def wrap(x): y=x[:n0].copy();y[:N-n0]+=x[n0:];return np.r_[y[-SR:],y,y[:SR]] # tails ring over the start, so the loop has no seam
    m=eq(wrap(mix),[(40,-3),(120,-3),(250,0),(600,5),(1500,7),(4000,7),(9000,4)])+eq(wrap(dr),[(40,-5),(90,-3),(200,2),(800,5),(3000,5),(9000,3)])
    m=m[SR:-SR];m/=np.percentile(abs(m),99.7);m=np.tanh(m*push)
    return m*.25/np.sqrt((m**2).mean())*min(1,.93/(abs(m).max()*.25/np.sqrt((m**2).mean())))
def rep(*s): return [x for part in s for x in part]
TRACKS=dict(
 # Debris Belt: bright, fast, the first thing a player hears in battle.
 cruise=dict(bpm=140,key=40,prog=(0,-4,3,-2),seed=2,bright=1,plan=rep(["kcbpx","kcbp","kcbpa","kcbpaf"],["kscbpa"]*3+["kscbpaf"],["kscbpalx","kscbpal","kscbpaL","kscbpaLf"],["cpax","cpa","hcbpa","hcbparf"],["kscbpalx","kscbpal","kscbpaL","kscbpaLf"],["kscBpalx","kscBpaL","kscBpal","kscBpaLf"],["hSpox","hSpo","hSbpo","hSbporf"],["kscBpalx","kscBpaL","kscBpal","kscbparf"]),
   A=[(0,12),(3,15),(6,19),(8,17),(11,15),(14,14)],B=[(0,19),(4,17),(6,15),(8,14),(12,12)]),
 # Boss: same tempo and length as cruise so the switch lands on the beat. Relentless low end.
 boss=dict(bpm=140,key=40,prog=(0,0,1,0),seed=3,push=1.9,plan=rep(["dBgx","dBg","dcBg","dcBgf"],["dscBgx","dscBg","dscBg","dscBgf"],["dscBglx","dscBgl","dscBgL","dscBgLf"],["hStgx","hStg","hStBg","hStBgrf"],["dscBglx","dscBgl","dscBgL","dscBgLf"],["dscBpalx","dscBpaL","dscBpal","dscBpaLf"],["tgx","tgm","tgBm","tgBmrf"],["dscBpalx","dscBpaL","dscBpal","dscBgrf"]),
   pat=[1,.7,.7,1,.7,.7,1,.7,1,.7,.7,1,.7,.7,1,1],A=[(0,12),(2,12),(4,15),(8,18),(10,17),(12,15)],B=[(0,24),(6,22),(8,19),(12,18)]),
 # Ion Storm: broken beat, restless arpeggios, no steady kick.
 ion=dict(bpm=128,key=43,prog=(0,3,-2,-4),seed=4,arp=(0,2,3,4,3,2,4),plan=rep(["hcapx","hcap","hScap","hScapf"],["hScabpx","hScabp","hScabp","hScabpf"],["hScabplx","hScabpl","hScabpL","hScabpLf"],["zapox","zapo","zabpo","zabporf"],["hScabplx","hScabpl","hScabpL","hScabpLf"],["kscabplx","kscabpL","kscabpl","kscabpLrf"],["zapox","hcapo","hScabpo","hScabprf"]),
   pat=[1,0,0,.7,0,0,.8,0,0,0,1,0,.7,0,.6,0],A=[(0,19),(6,17),(8,15),(14,17)],B=[(0,24),(3,22),(6,19),(10,17),(12,15)]),
 # Solar Foundry: slow, heavy, hammered metal.
 foundry=dict(bpm=112,key=38,prog=(0,0,-2,1),seed=5,push=1.8,plan=rep(["kmgx","kmg","kmBg","kmBgf"],["ksmBgx","ksmBg","ksmBg","ksmBgf"],["ksmcBglx","ksmcBgl","ksmcBgL","ksmcBgLf"],["tmgx","tmg","tmBg","tmBgrf"],["ksmcBglx","ksmcBgL","ksmcBgl","ksmcBgLf"],["dsmcBpx","dsmcBp","dsmcBpl","dsmcBplrf"]),
   pat=[1,0,1,0,0,.7,1,0,1,0,1,0,0,.8,1,.7],A=[(0,12),(4,13),(6,12),(8,8),(12,10)],B=[(0,15),(4,13),(8,12),(14,10)]),
 # Citadel: the last push. Fastest, most melody.
 citadel=dict(bpm=152,key=41,prog=(0,-4,-2,7-12,0,3,-2,-4),seed=6,push=1.7,bright=1,plan=rep(["ktgx","ktg","ktbg","ktbgf"],["kscBpx","kscBp","kscBp","kscBpf"],["kscBplx","kscBpl","kscBpL","kscBpLf"],["kscBpalx","kscBpal","kscBpaL","kscBpaLf"],["hSpox","hSpo","hSbpo","hSbporf"],["dscBpalx","dscBpaL","dscBpal","dscBpaLf"],["tgx","tgb","tgBm","tgBmrf"],["dscBpalx","dscBpal","dscBpaL","dscBpaLrf"]),
   A=[(0,12),(2,12),(3,12),(4,15),(8,19),(12,17),(14,15)],B=[(0,24),(4,22),(6,20),(8,19),(12,15),(14,17)]),
 # Silent Archive: mostly space. Heartbeat, bells, low choir.
 archive=dict(bpm=92,key=45-12,prog=(0,1,0,-2),seed=7,push=1.25,duckdepth=.5,plan=rep(["zgox","zgo","zgo","zgo"],["zgbox","zgbo","zcgbo","zcgbo"],["zcgbpox","zcgbpo","hcgbpo","hcgbpor"],["zgo","go","zgo","zgor"],["hScgbpox","hScgbpo","hScgbpol","hScgbpof"]),
   pat=[1,0,0,0,0,0,.6,0,0,0,.7,0,0,0,0,0],A=[(0,19),(8,20),(12,15)]),
 # Starport: relaxed, warm, somewhere to stand around and shop.
 starport=dict(bpm=98,key=45,prog=(0,-4,3,-2,5,-4,3,7-12),seed=8,push=1.2,bright=1,duckdepth=.35,swing=.16,plan=rep(["po"]*4,["zcpo"]*4,["zcbpo"]*4,["zcbpao"]*4,["zScbpa"]*4,["cbpo","cbpo","cpo","po"]),
   pat=[1,0,0,.6,0,0,.7,0,1,0,0,0,.6,0,.7,0]),
)
def go(a):
    k,o=a;q=dict(TRACKS[k]);x=loop(q.pop('bpm'),q.pop('key'),q.pop('plan'),**q);save(f"{o}/{k}.wav",x)
    j=np.r_[x[-240:],x[:240]].mean(1);step=abs(np.diff(j));typ=np.percentile(abs(np.diff(x.mean(1))),99.9)
    return "%-9s %.1fs %.1fMB peak %.2f rms %.3f bands %s seam %.3f vs normal %.3f"%(k,len(x)/SR,os.path.getsize(f"{o}/{k}.wav")/1e6,abs(x).max(),np.sqrt((x**2).mean()),bands(x),step[239],typ)
if __name__=="__main__":
    from multiprocessing import Pool
    o=sys.argv[1];os.makedirs(o,exist_ok=True);ks=sys.argv[2:] or list(TRACKS)
    with Pool(min(7,len(ks))) as p:
        for l in p.imap(go,[(k,o) for k in ks]): print(l,flush=True)
