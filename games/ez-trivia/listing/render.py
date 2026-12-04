#!/usr/bin/env python3
"""Editable original vector-style listing art. Deliberately illustrated, not screenshots."""
from PIL import Image, ImageDraw, ImageFont
import math, pathlib, sys, random
OUT=pathlib.Path(sys.argv[1]);OUT.mkdir(parents=True,exist_ok=True)
FONT="/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
NIGHT=(17,24,49); WHITE=(244,249,255); GOLD=(255,213,113); MINT=(90,234,196)
BLUE=(61,151,255); PINK=(244,94,152); TEAL=(37,204,178); ORANGE=(255,175,70)
COLORS=[BLUE,PINK,TEAL,ORANGE]
def mix(a,b,t): return tuple(round(x+(y-x)*t) for x,y in zip(a,b))
def font(n): return ImageFont.truetype(FONT,max(8,int(n)))
def canvas(w,h,tint):
    im=Image.new("RGB",(w,h));d=ImageDraw.Draw(im)
    for y in range(h):
        d.line((0,y,w,y),fill=mix(NIGHT,tint,(y/h)**1.3*.75))
    rng=random.Random(318)
    for _ in range(70):
        x=rng.randrange(w);y=rng.randrange(h);r=rng.randrange(2,max(3,int(w*.006)))
        d.ellipse((x-r,y-r,x+r,y+r),fill=mix(WHITE,tint,.65))
    return im
def label(d,xy,s,size,fill=WHITE,anchor="mm",stroke=0):
    d.text(xy,s,font=font(size),fill=fill,anchor=anchor,stroke_width=stroke,stroke_fill=NIGHT)
def rounded(d,box,r,fill,outline=None,width=1):
    d.rounded_rectangle(tuple(round(x) for x in box),radius=round(r),fill=fill,outline=outline,width=max(1,round(width)))
def star(d,x,y,r,color):
    pts=[(x+math.cos(i*math.pi/5-math.pi/2)*r*(1 if i%2==0 else .43),y+math.sin(i*math.pi/5-math.pi/2)*r*(1 if i%2==0 else .43)) for i in range(10)]
    d.polygon(pts,fill=color)
def robot(d,x,y,s,jacket=(119,74,172),host=True,pose=0):
    # y is center of face; scale is width of head.
    def box(a,b,c,e,r,col,edge=None):
        rounded(d,(x+a*s,y+b*s,x+c*s,y+e*s),r*s,col,edge,max(1,.025*s))
    # shadow, boots, jacket and expressive arms
    d.ellipse((x-.73*s,y+1.31*s,x+.73*s,y+1.47*s),fill=(12,21,40))
    box(-.42,1.07,-.05,1.35,.07,(28,40,65))
    box(.05,1.07,.42,1.35,.07,(28,40,65))
    arm_col=GOLD if host else jacket
    box(-.77,.38,-.51,1.03,.11,arm_col);box(.51,.38,.77,1.03,.11,arm_col)
    box(-.52,.34,.52,1.13,.15,jacket,WHITE)
    box(-.12,.42,.12,.57,.04,GOLD)
    if host:
        d.polygon([(x-.3*s,y+.39*s),(x,y+.49*s),(x-.3*s,y+.59*s)],fill=GOLD)
        d.polygon([(x+.3*s,y+.39*s),(x,y+.49*s),(x+.3*s,y+.59*s)],fill=GOLD)
    else:
        box(-.24,.67,.24,.93,.05,NIGHT);label(d,(x,y+.80*s),"EZ",.17*s,GOLD)
    box(-.57,-.48,.57,.42,.17,GOLD if host else mix(jacket,WHITE,.35),WHITE)
    box(-.47,-.35,.47,.28,.12,(24,36,65))
    for ex in [-.23,.23]:
        box(ex-.09,-.19,ex+.09,-.01,.05,MINT if host else WHITE)
    d.arc((x-.22*s,y-.04*s,x+.22*s,y+.24*s),0,180,fill=MINT,width=max(2,int(.035*s)))
    if host:
        box(-.025,-.72,.025,-.46,.015,WHITE)
        star(d,x,y-.79*s,.14*s,GOLD)
    else:
        box(-.14,-.58,.14,-.43,.06,jacket)
def stage(d,w,h,top,variant):
    horizon=top
    d.polygon([(w*.21,horizon),(w*.79,horizon),(w,h),(0,h)],fill=(25,39,66))
    for k in range(6):
        z=k/5; yy=horizon+(h-horizon)*z**1.5
        d.line((w*.13*(1-z),yy,w*(.87+.13*z),yy),fill=(56,74,109),width=max(1,int(w*.002)))
    for i,c in enumerate(COLORS):
        side=-1 if i%2==0 else 1
        z=.12 if i<2 else .52
        z2=z+.30
        ya=horizon+(h-horizon)*z;yb=horizon+(h-horizon)*z2
        inner=w*.055;outer=w*(.19+z*.18)
        xa=w*.5+side*inner;xb=w*.5+side*outer
        xc=w*.5+side*(outer+w*.055)
        points=[(xa,ya),(xb,ya),(xc,yb),(xa,yb)]
        d.polygon(points,fill=mix(c,NIGHT,.30));d.line(points+[points[0]],fill=c,width=max(3,int(w*.004)))
        label(d,((xa+xb)/2,(ya+yb)/2),"ABCD"[i],max(20,(yb-ya)*.48),WHITE)
def headline(d,w,h,kicker,title,subtitle):
    label(d,(w*.055,h*.09),kicker,h*.045,GOLD,"lm")
    label(d,(w*.055,h*.19),title,h*.085,WHITE,"lm",2)
    label(d,(w*.058,h*.278),subtitle,h*.035,WHITE,"lm")
def icon():
    w=h=512;im=canvas(w,h,(67,53,125));d=ImageDraw.Draw(im)
    rounded(d,(18,18,494,494),48,(29,42,79),GOLD,6)
    for x,c in zip([80,190,322,432],COLORS):
        d.rounded_rectangle((x-42,413,x+42,469),radius=13,fill=c)
        label(d,(x,441),"ABCD"[[80,190,322,432].index(x)],31,NIGHT)
    robot(d,256,159,137,host=True)
    rounded(d,(42,305,470,409),18,NIGHT,GOLD,3)
    label(d,(256,338),"EZ TRIVIA",57,WHITE)
    label(d,(256,384),"SHOWDOWN",29,GOLD)
    im.save(OUT/"icon.png",optimize=True)
def thumb(name,variant,kicker,title,subtitle,tint):
    w,h=1920,1080;im=canvas(w,h,tint);d=ImageDraw.Draw(im)
    if variant=="stage":
        for x in [w*.10,w*.90]:
            d.polygon([(x-45,0),(x+45,0),(w*.5,h*.78)],fill=mix(tint,WHITE,.26))
        stage(d,w,h,h*.56,variant)
        rounded(d,(w*.34,h*.33,w*.66,h*.56),20,NIGHT,GOLD,5)
        label(d,(w*.50,h*.39),"QUESTION  07 / 10",36,GOLD)
        label(d,(w*.50,h*.47),"Which answer?",55,WHITE)
        robot(d,w*.79,h*.40,165,host=True)
        robot(d,w*.28,h*.68,112,BLUE,False);robot(d,w*.70,h*.70,115,PINK,False)
    elif variant=="daily":
        rounded(d,(w*.065,h*.37,w*.57,h*.91),25,(31,48,79),GOLD,4)
        label(d,(w*.09,h*.42),"DAILY  •  WEEK  •  SEASON  /  EXAMPLE",33,GOLD,"lm")
        for i,(n,pts) in enumerate([("1   PLAYER 01","2,350"),("2   PLAYER 02","2,125"),("3   PLAYER 03","1,975")]):
            yy=h*(.51+i*.115)
            rounded(d,(w*.085,yy-h*.046,w*.55,yy+h*.046),14,(51,67,98))
            label(d,(w*.11,yy),n,40,WHITE,"lm");label(d,(w*.53,yy),pts,40,GOLD,"rm")
        for i,c in enumerate([GOLD,TEAL,PINK]):
            x=w*(.69+i*.095);y=h*(.68+i%2*.045)
            star(d,x,y,75,c)
        robot(d,w*.79,h*.36,190,host=True)
    else:
        stage(d,w,h,h*.60,variant)
        for i,(x,c,rank) in enumerate([(w*.50,GOLD,1),(w*.27,BLUE,2),(w*.73,PINK,3)]):
            y=h*(.78+(rank-1)*.035)
            rounded(d,(x-140,y,x+140,h*.97),18,mix(c,NIGHT,.38),c,5)
            label(d,(x,y+65),str(rank),78,WHITE)
            robot(d,x,y-1.35*148,148,c,rank==1)
        for i in range(40):
            x=(i*173)%w;y=h*.31+(i*119)%int(h*.4)
            if abs(x-w*.5)>170: star(d,x,y,8+i%12,COLORS[i%4])
    # Text stays in its own top region.
    rounded(d,(w*.025,h*.035,w*.97,h*.32),27,(17,27,52))
    headline(d,w,h,kicker,title,subtitle)
    im.save(OUT/name,optimize=True)
def pass_icon():
    im=canvas(512,512,(86,46,112));d=ImageDraw.Draw(im)
    rounded(d,(23,23,489,489),45,(41,33,75),GOLD,6)
    star(d,256,194,122,GOLD);star(d,256,194,76,(120,76,178))
    label(d,(256,195),"EZ",58,WHITE)
    label(d,(256,354),"SHOWTIME",46,WHITE)
    label(d,(256,411),"STYLE PACK",36,GOLD)
    im.save(OUT/"pass.png",optimize=True)
icon()
thumb("showdown.png","stage","EZ TRIVIA: SHOWDOWN","Pick a platform. Beat the clock.","5,121 questions  /  20 categories  /  four answer zones",(50,63,133))
thumb("daily.png","daily","ONE OFFICIAL ATTEMPT EACH DAY","Climb the global rankings.","Daily quiz  /  weekly competition  /  seasonal standings",(36,91,109))
thumb("champions.png","podium","EARN YOUR SPOT ON STAGE","Become the trivia champion.","Solo AI or multiplayer  /  unlock outfits and victory effects",(82,49,106))
pass_icon()
for path in OUT.glob("*.png"):
    im=Image.open(path);assert im.size==((512,512) if path.name in ("icon.png","pass.png") else (1920,1080))
    print(path.name,im.size,path.stat().st_size)
