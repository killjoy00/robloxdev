#!/usr/bin/env python3
"""Original illustrated EZ Trivia launch art. Never represented as client captures."""
import runpy,sys,json,math,pathlib,random
from PIL import Image,ImageDraw
HERE=pathlib.Path(__file__).resolve().parent
OUT=pathlib.Path(sys.argv[1]);OUT.mkdir(parents=True,exist_ok=True)
# Reuse the established brand's drawing primitives. Original v1 outputs are not uploaded.
old=sys.argv[:];sys.argv=[str(HERE/"render.py"),str(OUT/"archive")]
g=runpy.run_path(str(HERE/"render.py"));sys.argv=old
canvas,rounded,label,robot,stage,star=[g[k] for k in ("canvas","rounded","label","robot","stage","star")]
NIGHT,WHITE,GOLD,MINT,BLUE,PINK,TEAL,ORANGE=[g[k] for k in ("NIGHT","WHITE","GOLD","MINT","BLUE","PINK","TEAL","ORANGE")]
m=json.loads((HERE/"launch-release-v3.json").read_text())
def plate(d,w,h,kicker,title):
    rounded(d,(w*.035,h*.035,w*.965,h*.245),24,NIGHT,GOLD,3)
    label(d,(w*.065,h*.092),kicker,h*.037,GOLD,"lm")
    label(d,(w*.065,h*.174),title,h*.071,WHITE,"lm",2)
def heart(d,x,y,r,c):
    d.ellipse((x-r,y-r,x,y),fill=c);d.ellipse((x,y-r,x+r,y),fill=c)
    d.polygon([(x-r,y-r*.5),(x+r,y-r*.5),(x,y+r*.85)],fill=c)
def thumb(key):
    w,h=1920,1080
    im=canvas(w,h,(54,52,122) if key!="studio" else (86,48,118));d=ImageDraw.Draw(im)
    if key=="studio":
        d.polygon([(w*.25,h*.41),(w*.75,h*.41),(w,h),(0,h)],fill=(42,37,79))
        d.polygon([(w*.45,h*.48),(w*.55,h*.48),(w*.67,h),(w*.33,h)],fill=(110,57,130))
        rounded(d,(w*.34,h*.29,w*.66,h*.41),22,NIGHT,GOLD,6)
        label(d,(w*.50,h*.35),"SHOWTIME STUDIO",52,GOLD)
        for x,col,title in [(w*.18,MINT,"ARCADE"),(w*.82,GOLD,"PRIZES")]:
            rounded(d,(x-132,h*.38,x+132,h*.76),18,(32,44,80),col,7)
            label(d,(x,h*.43),title,37,col)
            rounded(d,(x-104,h*.49,x+104,h*.61),14,NIGHT,col,4)
            label(d,(x,h*.55),"?" if title=="ARCADE" else "★",76,col)
        robot(d,w*.5,h*.59,175)
        for i,x in enumerate([.18,.82]):robot(d,w*x,h*.76,90,[BLUE,PINK][i],False)
        plate(d,w,h,"EXPLORE  •  ARCADE  •  COLLECT","Welcome to Showtime Studio")
    else:
        stage(d,w,h,h*.50,key)
        if key=="team":
            robot(d,w*.20,h*.45,135,PINK,False);robot(d,w*.36,h*.64,125,PINK,False)
            robot(d,w*.80,h*.45,135,BLUE,False);robot(d,w*.64,h*.64,125,BLUE,False)
            rounded(d,(w*.414,h*.32,w*.586,h*.47),22,NIGHT,GOLD,4);label(d,(w*.5,h*.396),"VS",90,GOLD)
            plate(d,w,h,"RED  /  BLUE","Team Showdown")
        elif key=="survival":
            robot(d,w*.50,h*.49,187,host=False,jacket=TEAL)
            for x,col in [(w*.33,PINK),(w*.5,PINK),(w*.67,(79,75,110))]:heart(d,x,h*.32,48,col)
            robot(d,w*.23,h*.67,93,BLUE,False);robot(d,w*.77,h*.67,93,ORANGE,False)
            plate(d,w,h,"THREE LIVES  •  SURVIVE THE QUIZ","Last contestant standing")
        elif key=="rapid":
            d.ellipse((w*.40,h*.27,w*.60,h*.62),fill=NIGHT,outline=GOLD,width=10)
            label(d,(w*.5,h*.445),"09",145,GOLD)
            robot(d,w*.22,h*.52,135,BLUE,False);robot(d,w*.78,h*.55,135,TEAL,False)
            plate(d,w,h,"FIVE QUESTIONS  •  NINE SECONDS EACH","Rapid Fire")
        else:
            robot(d,w*.5,h*.41,158)
            robot(d,w*.22,h*.63,122,BLUE,False);robot(d,w*.77,h*.63,122,PINK,False)
            plate(d,w,h,"EZ TRIVIA  •  SHOWDOWN","Pick a platform. Beat the clock.")
    im.save(OUT/(key+".png"),optimize=True)
for a in m["previews"]:thumb(a["key"])
im=canvas(512,512,(65,50,125));d=ImageDraw.Draw(im)
rounded(d,(14,14,498,498),58,(27,37,70),GOLD,8)
robot(d,256,148,151)
for i,col in enumerate([BLUE,PINK,TEAL,ORANGE]):
    x=66+i*126
    rounded(d,(x-46,434,x+46,482),12,col)
    label(d,(x,458),"ABCD"[i],30,NIGHT)
rounded(d,(27,304,485,426),21,NIGHT,GOLD,4)
label(d,(256,350),"EZ TRIVIA",60,WHITE);label(d,(256,400),"SHOWTIME",27,GOLD)
im.save(OUT/"icon.png",optimize=True)
def token(item,i):
    col=[MINT,PINK,BLUE,GOLD,ORANGE][i%5]
    im=canvas(512,512,(66,42,107));d=ImageDraw.Draw(im)
    d.ellipse((26,26,486,486),fill=NIGHT,outline=col,width=10)
    if item["key"] in ("pets","first"):robot(d,256,167,97,host=item["key"]=="first",jacket=col)
    else:
        star(d,256,205,120,col);star(d,256,205,62,NIGHT)
        label(d,(256,205),"EZ",42,WHITE)
    label(d,(256,375),item["glyph"],44,WHITE)
    im.save(OUT/(("badge-" if item in m["badges"] else "")+item["key"]+".png"),optimize=True)
for i,item in enumerate(m["passes"]+[m["product"]]+m["badges"]):token(item,i)
for name in ["icon"]+[x["key"] for x in m["previews"]]+[x["key"] for x in m["passes"]+[m["product"]]]+["badge-"+x["key"] for x in m["badges"]]:
    im=Image.open(OUT/(name+".png"));assert im.size==((1920,1080) if name in [x["key"] for x in m["previews"]] else (512,512));assert (OUT/(name+".png")).stat().st_size<3_000_000
print("Launch icon, five distinct illustrated thumbnails, five purchase icons and five badge icons validated.")
