"""Original illustrated key art, not screenshots or simulated video footage."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from pathlib import Path
import random, math
out=Path("discovery-output");out.mkdir(exist_ok=True)
fontpath="/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
def font(s):return ImageFont.truetype(fontpath,s)
def color(c,f):return tuple(max(0,min(255,int(x*f))) for x in c)
def field(w,h,seed,palette):
    rng=random.Random(seed)
    im=Image.new("RGB",(w,h))
    d=ImageDraw.Draw(im)
    for y in range(h):
        t=y/h
        d.line((0,y,w,y),fill=tuple(round(a+(b-a)*t) for a,b in zip((7,13,33),palette)))
    for i in range(240 if w>800 else 100):
        x,y=rng.randrange(w),rng.randrange(h)
        c=rng.choice(((92,127,178),(136,173,208),(205,228,250)))
        r=rng.choice((1,1,1,2,3))*w/1920
        d.ellipse((x-r,y-r,x+r,y+r),fill=c)
    return im
def planet(d,cx,cy,r,c,ring=True):
    for i in range(70,0,-1):
        z=i/70
        rr=r*z
        off=(1-z)*r*.23
        d.ellipse((cx-rr-off,cy-rr-off,cx+rr-off,cy+rr-off),fill=color(c,1.12-.52*z))
    if ring:
        d.arc((cx-r*1.65,cy-r*.39,cx+r*1.65,cy+r*.39),7,174,fill=color(c,1.65),width=max(2,int(r*.04)))
        d.arc((cx-r*1.84,cy-r*.46,cx+r*1.84,cy+r*.46),5,177,fill=color(c,1.13),width=max(1,int(r*.012)))
def ship(d,cx,cy,scale,body,trim,style="balanced",angle=0):
    # Faceted top-down hulls match the silhouette language of Star/Run.
    width,length={"heavy":(1.25,.92),"arc":(1.38,1.03),"lance":(.75,1.33),"carrier":(1.30,1.02),"balanced":(1.,1.)}[style]
    ca,sa=math.cos(angle),math.sin(angle)
    def p(x,y):
        x*=scale*width;y*=scale*length
        return (cx+x*ca-y*sa,cy+x*sa+y*ca)
    def poly(pts,fill,edge=None,n=2):
        d.polygon([p(*v) for v in pts],fill=fill)
        if edge:d.line([p(*v) for v in pts+[pts[0]]],fill=edge,width=max(1,int(n*scale/100)),joint="curve")
    for side in (-1,1):
        for k in range(8,0,-1):
            f=k*.035
            poly([(side*.25-f,.55),(side*.25+f,.55),(side*.25+.06,1.35+f),(side*.25-.06,1.35+f)],color(trim,.16+.045*(8-k)))
        poly([(side*.22,-.46),(side*.95,.29),(side*.83,.65),(side*.42,.48),(side*.28,.62)],color(body,.62),trim,2)
        poly([(side*.29,-.25),(side*.75,.28),(side*.6,.36),(side*.3,.16)],color(body,1.2))
        poly([(side*.17,.44),(side*.4,.36),(side*.4,.65),(side*.17,.70)],(25,37,58),trim,2)
        poly([(side*.20,.62),(side*.37,.62),(side*.33,.78),(side*.23,.78)],trim)
        poly([(side*.56,.34),(side*.79,.39),(side*.76,.43),(side*.54,.38)],trim)
    poly([(0,-1.0),(.30,-.48),(.38,.42),(.19,.73),(-.19,.73),(-.38,.42),(-.30,-.48)],body,trim,3)
    poly([(0,-.72),(.17,-.35),(.14,.12),(0,.25),(-.14,.12),(-.17,-.35)],(26,43,68),trim,2)
    poly([(0,-.59),(.08,-.34),(0,-.22),(-.08,-.34)],(210,238,255))
    for y in (.31,.41):
        d.line([p(-.13,y),p(.13,y)],fill=trim,width=max(1,int(scale*.028)))
def title(d,x,y,name,sub,w):
    d.text((x,y),name,font=font(round(w*.062)),fill=(237,246,255),stroke_width=max(1,w//950),stroke_fill=(12,21,39))
    d.text((x,y+round(w*.077)),sub,font=font(round(w*.023)),fill=(115,233,242),stroke_width=1,stroke_fill=(13,28,46))
def card(name,seed,base,theme):
    w,h=1920,1080
    im=field(w,h,seed,base);d=ImageDraw.Draw(im)
    if theme=="convoy":
        planet(d,1520,480,360,(46,85,125));ship(d,1040,640,220,(93,126,175),(83,232,255))
        ship(d,695,750,155,(76,135,124),(112,245,188),"heavy",-.14)
        ship(d,1390,760,155,(126,91,164),(189,149,255),"arc",.14)
        ship(d,1040,920,108,(89,136,158),(255,207,102),"carrier")
        ship(d,1200,235,160,(103,69,98),(254,132,123),"heavy",math.pi)
        for x in (820,1010,1320):
            d.line((x,390,x-70,530),fill=(255,180,104),width=5)
        title(d,90,78,"FLY TOGETHER","2-4 PILOTS  /  RESCUE YOUR WING",w)
    elif theme=="boss":
        planet(d,1500,270,280,(115,68,69),False)
        ship(d,1360,440,335,(109,73,85),(255,166,91),"heavy",math.pi)
        ship(d,590,740,220,(99,135,177),(107,228,255),"lance",-.25)
        for i in range(5):
            d.line((1300-i*70,640,640+i*35,790),fill=(244,144,82),width=4)
        d.arc((1130,200,1580,650),0,360,fill=(248,179,100),width=8)
        title(d,90,78,"BUILD. SURVIVE.","FOUR WORLDS  /  EPIC BOSS FIGHTS",w)
    else:
        planet(d,1550,480,305,(60,96,145))
        # Hangar floor and lit gantries, inspired by the actual station.
        d.polygon([(0,890),(1920,890),(1660,450),(270,450)],fill=(41,60,85))
        for i in range(5):
            x=270+i*340
            d.line((x,455,x,850),fill=(76,134,165),width=7)
            d.line((x,455,x+260,455),fill=(120,219,240),width=8)
        for x in (320,740,1160,1580):
            d.polygon([(x-155,830),(x+155,830),(x+120,590),(x-120,590)],outline=(91,204,230),width=7)
        for x,body,trim,style in [(320,(105,145,184),(88,223,249),"balanced"),(740,(91,117,150),(119,249,186),"heavy"),(1160,(122,97,174),(190,153,254),"arc"),(1580,(130,121,163),(253,199,108),"carrier")]:
            ship(d,x,665,150,body,trim,style)
        title(d,90,78,"YOUR STARPORT","CHOOSE A SHIP  /  PREPARE YOUR NEXT RUN",w)
    d.rounded_rectangle((45,42,w-45,h-40),radius=30,outline=(77,128,168),width=3)
    d.text((92,h-125),"STAR / RUN",font=font(43),fill=(225,240,255))
    im.save(out/f"{name}.png",optimize=True)
def icon():
    im=field(512,512,84,(40,64,110));d=ImageDraw.Draw(im)
    planet(d,384,185,116,(53,100,145))
    d.arc((85,52,431,398),210,28,fill=(86,215,246),width=7)
    ship(d,247,239,139,(112,153,197),(89,235,255),"balanced",-.24)
    d.rounded_rectangle((16,16,495,495),radius=46,outline=(108,184,222),width=6)
    d.rounded_rectangle((29,398,483,471),radius=18,fill=(10,21,40),outline=(74,170,202),width=2)
    d.text((256,434),"STAR / RUN",font=font(45),anchor="mm",fill=(237,248,255))
    im.save(out/"icon.png",optimize=True)
icon()
card("convoy",37,(29,57,78),"convoy")
card("boss",91,(80,38,52),"boss")
card("starport",12,(34,56,90),"starport")
