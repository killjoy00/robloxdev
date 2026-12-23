"""Star/Run sound redesign: every sound is synthesized here, no samples. 48 kHz stereo."""
import numpy as np, wave
SR=48000
rng=np.random.default_rng(7)
def T(d): return np.arange(int(d*SR))/SR
def noise(d): return rng.standard_normal(int(d*SR))
def saw(f,n=None,ph=0.):
    f=np.full(n,float(f)) if np.isscalar(f) else f
    dt=f/SR;p=(np.cumsum(dt)+ph)%1.;y=2*p-1
    a=p<dt;t=p[a]/dt[a];y[a]-=t+t-t*t-1
    b=p>1-dt;t=(p[b]-1)/dt[b];y[b]-=t*t+t+t+1
    return y
def sine(f,n=None,ph=0.):
    f=np.full(n,float(f)) if np.isscalar(f) else f
    return np.sin(2*np.pi*np.cumsum(f)/SR+ph)
def filt(x,lo=None,hi=None,res=0.,slope=4):
    """Time-varying low/high-pass; lo = high-pass corner, hi = low-pass corner (scalars or curves)."""
    N=1024;H=256;n=len(x);pad=np.r_[np.zeros(N),x,np.zeros(N*2)];w=np.hanning(N+1)[:N];k=(len(pad)-N)//H
    idx=np.arange(N)[None]+H*np.arange(k)[:,None];X=np.fft.rfft(pad[idx]*w,axis=1);F=np.fft.rfftfreq(N,1/SR)[None]+1e-3
    c=np.clip(np.arange(k)*H+N//2-N,0,n-1);G=np.ones((k,F.shape[1]))
    if hi is not None:
        h=(np.full(k,hi) if np.isscalar(hi) else hi[c])[:,None];G/=np.sqrt(1+(F/h)**(2*slope));G*=1+res*np.exp(-(np.log2(F/h)*3)**2)
    if lo is not None:
        l=(np.full(k,lo) if np.isscalar(lo) else lo[c])[:,None];G/=np.sqrt(1+(l/F)**(2*slope))
    y=np.fft.irfft(X*G,N,axis=1);out=np.zeros(len(pad))
    for j in range(4): # 4x overlap, vectorised by phase
        s=y[j::4];a=j*H;out[a:a+s.size]+=s.reshape(-1)
    return out[N:N+n]/2.
def env(d,a=.002,k=6.): t=T(d);return np.minimum(t/a,1)*np.exp(-t*k)*np.minimum((d-t)/.01,1)
def drive(x,g=2.): return np.tanh(x*g)/np.tanh(g)
def norm(x,p=.9): return x*p/(abs(x).max()+1e-9)
def pan(x,p=0.): return np.stack([x*np.sqrt((1-p)/2),x*np.sqrt((1+p)/2)],1)*1.414
def fit(x,n): return x[:n] if len(x)>=n else np.r_[x,np.zeros((n-len(x),)+x.shape[1:])]
def conv(x,h):
    n=len(x)+len(h)-1;m=1<<int(np.ceil(np.log2(n)));return np.fft.irfft(np.fft.rfft(x,m)*np.fft.rfft(h,m),m)[:n]
_ir={}
def verb(x,d=1.2,mix=.25,lo=250,hi=6500):
    """Stereo room; returns longer stereo signal."""
    if x.ndim==1:x=pan(x)
    if d not in _ir:
        r=np.random.default_rng(int(d*100));t=T(d);_ir[d]=[filt(r.standard_normal(len(t))*np.exp(-t*6.5/d),lo=lo,hi=hi) for _ in (0,1)]
        _ir[d]=[h/np.sqrt((h**2).sum()) for h in _ir[d]]
    out=np.zeros((len(x)+int(d*SR)+0,2));out[:len(x)]=x
    for c in (0,1): w=conv(x[:,c],_ir[d][c]);out[:min(len(w),len(out)),c]+=mix*w[:len(out)]
    return out
def lay(d,*parts):
    out=np.zeros(int(d*SR))
    for at,g,x in parts:
        i=int(at*SR);x=x[:max(0,len(out)-i)];out[i:i+len(x)]+=g*x
    return out
def crackle(d,rate,lo=300,hi=5000):
    x=np.zeros(int(d*SR));t=0
    while True:
        t+=rng.exponential(1/rate)
        if t>=d-.03:break
        L=int(rng.uniform(.004,.02)*SR);i=int(t*SR);x[i:i+L]+=rng.standard_normal(L)*np.exp(-np.arange(L)/L*4)*rng.uniform(.3,1)*np.exp(-t/d*2.2)
    return filt(x,lo=lo,hi=hi)
def eq(x,pts):
    """Smooth EQ: pts = [(Hz, dB), ...]"""
    one=x.ndim==1;x=x[:,None] if one else x;n=len(x);m=1<<int(np.ceil(np.log2(n+4096)));F=np.fft.rfftfreq(m,1/SR)+1
    g=10**(np.interp(np.log2(F),[np.log2(a) for a,_ in pts],[b for _,b in pts])/20)
    y=np.stack([np.fft.irfft(np.fft.rfft(x[:,c],m)*g,m)[:n] for c in range(x.shape[1])],1);return y[:,0] if one else y
# Phones play almost nothing under 150 Hz, so weight has to live in the 150-2500 Hz range.
PHONE=[(30,-9),(70,-4),(130,0),(220,4),(500,7),(1200,8),(3000,6),(7000,3),(14000,1)]
def phone(x,p=.95,g=1.6):
    y=eq(x,PHONE);n=min(len(y),int(.5*SR));return norm(np.tanh(y/np.percentile(abs(y[:n]),92)*g*.7),p)
# ------------------------------------------------------------------ effects
def pulse(v=0):
    d=.17;t=T(d);f=(170+1500*np.exp(-t*(42+4*v)))*(1+.05*v)
    a=saw(f)*env(d,.001,20)+.5*saw(f*1.012)*env(d,.001,24)
    a=filt(a,hi=900+7000*np.exp(-t*26),res=1.2)
    return norm(drive(a+.5*sine(95+150*np.exp(-t*50))*env(d,.001,24)+.22*filt(noise(d),lo=2500,hi=9000)*env(d,.0005,90),1.8),.8)
def arc(v=0):
    d=.3;t=T(d);gate=(np.repeat(rng.random(int(d*90)+2),SR//90)[:len(t)]>.35)*1.
    z=saw(150+60*np.repeat(rng.random(int(d*60)+2),SR//60)[:len(t)])*gate+.8*noise(d)*gate
    return norm(drive(filt(z,lo=350,hi=5200*np.exp(-t*4)+600,res=.8)*env(d,.001,11),2.2),.8)
def seeker():
    d=.55;t=T(d);c=350+2300*(t/d)**.6
    return norm(drive(1.2*filt(noise(d),lo=c*.45,hi=c,res=1.5)*np.minimum(t/.02,1)*np.exp(-t*6)+.9*sine(70+130*np.exp(-t*30))*env(d,.001,16)+.35*saw(110+90*t/d)*env(d,.01,9),1.6),.85)
def explosion(v=0):
    d=.95;t=T(d);n=noise(d)
    body=filt(n,lo=70,hi=260+5200*np.exp(-t*13),res=.6)*env(d,.001,5.5)
    boom=drive(sine(46+(165+18*v)*np.exp(-t*17))*env(d,.001,6),3.5)
    return phone(drive(1.5*body+.95*boom+.5*filt(noise(d),lo=1500,hi=7000)*env(d,.0005,55)+.55*crackle(d,45),1.9))
def bossexplosion():
    d=3.2;t=T(d)
    def blast(L,f,q): u=T(L);return filt(noise(L),lo=55,hi=220+6000*np.exp(-u*q),res=.7)*env(L,.001,q*.32)*1.5+drive(sine(34+f*np.exp(-u*9))*env(L,.001,2.6),4)
    x=lay(d,(0,.75,blast(1.2,150,11)),(.13,.6,blast(1.,190,13)),(.30,1.25,blast(2.9,140,5)),(.3,.5,crackle(2.6,40,200,3800)),(.3,.45,filt(saw(np.linspace(92,30,int(1.6*SR)))*env(1.6,.005,2.2),hi=700)))
    return phone(verb(drive(x,2.2),2.2,.35),.97,2.)
def hit():
    d=.3;m=sum(a*sine(f,int(d*SR))*env(d,.0005,k) for f,a,k in((310,1,16),(487,.7,20),(811,.55,26),(1290,.4,34),(2110,.25,45)))
    return norm(drive(m*.6+1.1*filt(noise(d),lo=250,hi=4200)*env(d,.0005,32)+.8*sine(75+140*np.exp(-T(d)*45))*env(d,.001,20),2.4),.9)
def shield():
    d=.8;t=T(d);m=sine(np.full(len(t),660.)*(1+.012*np.sin(2*np.pi*7*t)))
    g=np.sin(2*np.pi*440*t+2.6*np.exp(-t*5)*m)*env(d,.004,5)+.5*np.sin(2*np.pi*659.3*t+1.4*np.exp(-t*7)*np.sin(2*np.pi*1318*t))*env(d,.004,6)
    return verb(norm(g*.75+.9*sine(90+190*np.exp(-t*20))*env(d,.002,11)+.4*filt(noise(d),lo=700,hi=600+6000*np.exp(-t*9),res=1)*env(d,.002,9),.85),.9,.3)
def shieldbreak():
    d=.9;x=np.zeros(int(d*SR))
    for _ in range(34):
        s=rng.exponential(.09)
        if s<d-.15: f=rng.uniform(900,4200);L=.14;i=int(s*SR);x[i:i+int(L*SR)]+=sine(f,int(L*SR))*env(L,.0005,30)*rng.uniform(.2,1)*np.exp(-s*3)
    return verb(norm(drive(.8*x+1.3*filt(noise(d),lo=200,hi=5200)*env(d,.0005,16)+1.1*sine(55+210*np.exp(-T(d)*24))*env(d,.001,9),2),.92),.8,.25)
def nova():
    d=1.7;p=.16;a=T(p);suck=filt(noise(p),lo=300,hi=600+5000*(a/p)**2)*(a/p)**2.5
    L=d-p;t=T(L);b=1.3*filt(noise(L),lo=60,hi=300+7000*np.exp(-t*6),res=.8)*env(L,.001,3.6)+drive(sine(40+170*np.exp(-t*11))*env(L,.001,3.8),3)+.35*saw(np.geomspace(620,70,len(t)))*env(L,.003,5)
    return phone(verb(drive(lay(d,(0,.5,suck),(p,1,b)),2),1.5,.32))
def charge(d=1.8):
    t=T(d);u=t/d;f=58*2**(u*2.2);x=saw(f)+saw(f*1.009,ph=.3)+.8*saw(f*2.003,ph=.6);trem=.55+.45*np.sign(np.sin(2*np.pi*np.cumsum(5+20*u**2)/SR))
    trem=filt(trem,hi=260)
    y=filt(x,hi=300+4200*u**2,res=2.2)*trem*(.25+.75*u**1.3)+.5*filt(noise(d),lo=500+1500*u,hi=1200+6500*u)*u**2+.35*sine(440*2**(u*1.6))*u**2*trem
    return norm(drive(y,1.8)*np.minimum((d-t)/.01,1),.85)
def beamfire(d=1.1):
    t=T(d);w=1+.02*np.sin(2*np.pi*31*t);x=sum(saw(f*w,ph=i*.21) for i,f in enumerate((55,55.6,110.4,164.6,221)))
    y=filt(x,hi=500+6500*np.exp(-t*3.2),res=1)*env(d,.001,2.8)+1.6*filt(noise(d),lo=120,hi=400+7500*np.exp(-t*7))*env(d,.001,4.5)+2*drive(sine(38+170*np.exp(-t*13))*env(d,.001,3),3)
    return phone(verb(drive(y*.55,2.6),1.2,.25),.97,2.)
def chord(notes,d=.9,k=5,hi=5000,a=.003):
    t=T(d);x=sum(saw(440*2**((m-69)/12)*q,len(t),ph=rng.random()) for m in notes for q in(.996,1,1.004))/len(notes)
    return filt(x,lo=140,hi=350+hi*np.exp(-t*k*1.2),res=.8)*env(d,a,k)
def card(): return verb(norm(lay(.9,(0,.8,chord((64,71),.5,8)),(.075,1,chord((71,76,83),.8,6))),.7),.9,.3)
def ready(): return verb(norm(lay(.45,(0,.8,chord((76,),.2,16)),(.06,1,chord((83,),.35,12))),.6),.6,.2)
def lowhull(): return norm(lay(.6,(0,1,filt(saw(233,int(.17*SR)),hi=2200)*env(.17,.004,7)),(.25,1,filt(saw(185,int(.25*SR)),hi=1900)*env(.25,.004,8))),.75)
def start(): return verb(norm(lay(1.4,(0,.8,chord((40,52,59),1.3,2.6)),(.1,.8,chord((64,67,71,76),1.2,3)),(0,.7,sine(40+120*np.exp(-T(.6)*14))*env(.6,.001,6))),.85),1.6,.35)
def victory(): return verb(norm(lay(2.2,*[(i*.13,.8,chord(c,1.6,3)) for i,c in enumerate(((52,59),(55,64),(59,67),(64,71,76,79)))]),.85),1.8,.35)
def defeat(): return verb(norm(lay(2.2,(0,1,chord((52,55,59),.8,3.5)),(.32,1,chord((50,53,57),.9,3.2)),(.68,1.1,chord((40,47,52,55),1.5,2.1,2600))),.85),1.8,.35)
def barrage(): return norm(lay(1.2,*[(i*.085,1-.06*i,seeker()) for i in range(6)]),.92)
def overdrive(): t=T(.9);return norm(drive(filt(saw(70*2**(2.4*(t/.9)))+saw(70.7*2**(2.4*(t/.9)))+.5*noise(.9),hi=400+6000*(t/.9)**1.5,res=1.8)*np.minimum(t/.03,1)*np.minimum((.9-t)/.12,1),2),.85)
def chrono(): t=T(1.);return verb(norm(filt(saw(330*2**(-2.2*t))+saw(333*2**(-2.2*t)),hi=3500*np.exp(-t*2.5)+200,res=1.5)*env(1.,.01,2.4)),1.2,.35)
def mend(): return verb(norm(lay(1.,*[(i*.09,.8,chord((n,),.6,7,3500,.01)) for i,n in enumerate((64,69,73,76))]),.7),1.1,.4)
SFX=dict(pulse=pulse,arc=arc,seeker=seeker,explosion=explosion,bossexplosion=bossexplosion,hit=hit,shield=shield,impact=shieldbreak,nova=nova,warning=charge,beamfire=beamfire,card=card,ready=ready,lowhull=lowhull,start=start,victory=victory,defeat=defeat,barrage=barrage,overdrive=overdrive,chrono=chrono,mend=mend)
# ------------------------------------------------------------------ music
def kick(): t=T(.36);return drive(sine(44+230*np.exp(-t*38))*env(.36,.0008,8.5)+.3*filt(noise(.36),lo=1500,hi=8000)*env(.36,.0003,160),2.4)
def snare(): d=.32;t=T(d);return drive(.8*sine(178+90*np.exp(-t*40))*env(d,.0008,18)+1.1*filt(noise(d),lo=700,hi=8500)*env(d,.0008,14),2)
def hat(o=False): d=.22 if o else .06;return filt(noise(d),lo=6000,hi=15000)*env(d,.0005,16 if o else 75)
def tom(f): t=T(.4);return drive(sine(f+f*1.2*np.exp(-t*24))*env(.4,.001,9)+.2*filt(noise(.4),lo=400,hi=3000)*env(.4,.001,30),2)
def song(bpm,plan,key=40,seed=1):
    """plan: list of bars; each bar a string of layer letters: k kick, h half-time kick, s snare, c hats, b bass, B heavy bass, p pads, a arp, l lead, r riser, f fill, x crash, - silence."""
    r=np.random.default_rng(seed);beat=60/bpm;bar=4*beat;N=int((len(plan)*bar+3)*SR);dry=np.zeros((N,2));dr=np.zeros((N,2));wet=np.zeros((N,2));duck=np.ones(N)
    def put(buf,at,x,g=1.,p=0.):
        i=int(at*SR);x=pan(x,p) if x.ndim==1 else x;x=x[:max(0,N-i)];buf[i:i+len(x)]+=g*x
    K,S,H,O=kick(),snare(),hat(),hat(True);prog=[0,0,-4,-2];st=beat/4
    mtof=lambda m:440*2**((m-69)/12)
    cache={}
    def bass(m,heavy,acc):
        q=(m,heavy,acc)
        if q not in cache:
            d=st*.95;t=T(d);f=mtof(m);x=saw(f,len(t))+saw(f*1.007,len(t),.4)+.9*np.sign(sine(f/2,len(t)))*.6
            cache[q]=drive(filt(x,hi=(260 if not heavy else 420)+(1500+1800*acc+(2200 if heavy else 0))*np.exp(-t*24),res=2.4)*env(d,.002,5.5)+.7*sine(f if f>50 else f*2,len(t))*env(d,.002,4),2.6 if heavy else 1.7)
        return cache[q]
    def lead(m,d):
        t=T(d);f=mtof(m)*(1+.006*np.sin(2*np.pi*5.5*t)*np.minimum(t/.25,1));x=sum(saw(f*q,ph=r.random()) for q in(.99,.996,1,1.005,1.011))
        return filt(x,lo=250,hi=1200+4200*np.exp(-t*3),res=.7)*env(d,.006,1.8)*np.minimum((d-t)/.04,1)
    motif=[(0,12),(3,15),(6,19),(8,17),(11,15),(14,14)]
    for b,L in enumerate(plan):
        t0=b*bar;root=key+prog[b%4];minor=prog[b%4]==0;ch=(0,7,12,15 if minor else 16,19)
        for q in range(4):
            at=t0+q*beat
            if ('k' in L) or ('h' in L and q in(0,)) or ('h' in L and q==2 and b%2):
                put(dr,at,K,.95);i=int(at*SR);e=np.arange(int(.26*SR))/SR;n=min(len(e),N-i);duck[i:i+n]=np.minimum(duck[i:i+n],.22+.78*(e[:n]/.26)**1.3)
            if 's' in L and q in(1,3): put(dr,at,S,.72);put(wet,at,S,.16)
            if 'c' in L:
                for z in range(4): put(dr,at+z*st,O if z==2 else H,(.16 if z==2 else .10+.05*(z==0)),.25*(1 if z%2 else -1))
        if 'b' in L or 'B' in L:
            pat=[1,0,.6,.6,1,0,.6,.8,1,0,.6,.6,1,.6,.8,1]
            for z,v in enumerate(pat):
                if v: put(dry,t0+z*st,bass(root-12+(12 if z in(7,15) else 0) if root-12>=26 else root+(12 if z in(7,15) else 0),'B' in L,v),.30*v+.12)
        if 'p' in L:
            d=bar*1.04;t=T(d)
            for i,n in enumerate(ch[1:]):
                f=mtof(root+12+n);x=sum(saw(f*q,len(t),r.random()) for q in(.994,1,1.006));put(wet,t0,filt(x,lo=200,hi=900+1600*(t/d))*np.minimum(t/.08,1)*np.minimum((d-t)/.12,1),.045,(-.7,.7,-.35,.35)[i])
        if 'a' in L:
            for z in range(16):
                n=ch[(z*3)%5]+(12 if (z//4)%2 else 0);d=st*1.4;t=T(d);f=mtof(root+24+n);x=filt(saw(f,len(t))+.6*saw(f*1.008,len(t),.5),lo=300,hi=700+5200*np.exp(-t*26),res=1.4)*env(d,.001,12)
                put(dry,t0+z*st,x,.105,.55*(1 if z%2 else -1));put(wet,t0+z*st,x,.07,-.55*(1 if z%2 else -1))
        if 'l' in L:
            for j,(z,n) in enumerate(motif):
                n2=n if (minor or n not in(15,)) else 16;e=(motif[j+1][0] if j+1<len(motif) else 16)-z;x=lead(root+12+n2,e*st*1.1);put(dry,t0+z*st,x,.12);put(wet,t0+z*st,x,.09)
        if 'r' in L:
            t=T(bar);u=t/bar;put(wet,t0,filt(noise(bar),lo=300+2500*u,hi=900+9000*u**1.5,res=1)*u**2,.5);put(dry,t0,filt(saw(mtof(root)*2**(u*2)),hi=500+4000*u,res=1.5)*u**2,.22)
        if 'f' in L:
            for z in range(8): put(dr,t0+2*beat+z*st,tom((150,150,130,130,105,105,80,80)[z]),.55,(-.5+z/7))
        if 'x' in L: d=1.8;x=filt(noise(d),lo=2500,hi=12000)*env(d,.001,2.6);put(wet,t0,x,.30);put(dr,t0,drive(sine(36+120*np.exp(-T(1.)*9))*env(1.,.001,3.5),2),.6)
        if 'w' in L: put(wet,t0,chord((root,root+7,root+12,root+15),bar,2.2,3500),.5)
    W=np.zeros((N,2));ir=verb(np.r_[1.,np.zeros(10)],1.8,1.)[:]
    for c in(0,1): W[:,c]=conv(wet[:,c],_ir[1.8][c])[:N]*.55+wet[:,c]*.75
    m=eq((dry*1.25+W*1.35)*duck[:,None],[(40,-3),(120,-3),(250,0),(600,5),(1500,7),(4000,7),(9000,4)])+eq(dr,[(40,-5),(90,-3),(200,2),(800,5),(3000,5),(9000,3)])
    m/=np.percentile(abs(m),99.7)
    return np.tanh(m*1.5)*.88
# ------------------------------------------------------------------ output
def save(path,x):
    if x.ndim==1:x=pan(x,0)/1.0
    x=np.clip(x,-1,1);w=wave.open(path,'wb');w.setnchannels(2);w.setsampwidth(2);w.setframerate(SR);w.writeframes((x*32767).astype('<i2').tobytes());w.close()
def rate(x,p): # playback speed
    n=int(len(x)/p);i=np.linspace(0,len(x)-1.001,n);k=i.astype(int);f=(i-k)[:,None] if x.ndim==2 else i-k;return x[k]*(1-f)+x[k+1]*f
def bands(x):
    m=x.mean(1) if x.ndim==2 else x;S=abs(np.fft.rfft(m*1.))**2;F=np.fft.rfftfreq(len(m),1/SR);tot=S.sum()+1e-12
    return [round(100*S[(F>=a)&(F<b)].sum()/tot) for a,b in((0,120),(120,500),(500,2000),(2000,6000),(6000,24000))]
if __name__=="__main__":
    import sys,os,time
    o=sys.argv[1];os.makedirs(o,exist_ok=True);t=time.time()
    for k,f in SFX.items():
        x=f();x=x/max(1,abs(x).max());save(f"{o}/{k}.wav",x);print("%-14s %.2fs peak %.2f rms %.3f bands %s"%(k,len(x)/SR,abs(x).max(),np.sqrt((x**2).mean()),bands(x)))
    s=song(150,["kcbx","kscb","kscba","kscbarf","kscBalpx","kscBalp","kscBalp","kscBalpf"]);save(f"{o}/combat.wav",s)
    print("song",len(s)/SR,"rms %.3f"%np.sqrt((s[:int(12.8*SR)]**2).mean()),bands(s),"%.1fs"%(time.time()-t))
