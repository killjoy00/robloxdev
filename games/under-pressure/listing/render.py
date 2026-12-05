#!/usr/bin/env python3
"""Original Deep Trouble illustrated discovery art (not gameplay captures)."""
import sys,pathlib,math,random
from PIL import Image,ImageDraw,ImageFont
OUT=pathlib.Path(sys.argv[1]);OUT.mkdir(parents=True,exist_ok=True)
NAVY=(18,49,69);CREAM=(255,240,200);GOLD=(255,193,76);TEAL=(57,171,162);CORAL=(236,114,106);BLUE=(37,115,160);MINT=(157,233,209)
FONT="/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
def txt(d,x,y,s,size,fill=CREAM,anchor="mm",stroke=0):
 d.text((int(x),int(y)),s,font=ImageFont.truetype(FONT,int(size)),fill=fill,anchor=anchor,stroke_width=stroke,stroke_fill=NAVY)
def ell(d,x,y,rx,ry,c,outline=None,width=1):
 d.ellipse((int(x-rx),int(y-ry),int(x+rx),int(y+ry)),fill=c,outline=outline,width=width)
def rr(d,box,r,c,outline=None,width=1):
 d.rounded_rectangle(tuple(int(x) for x in box),int(r),fill=c,outline=outline,width=width)
def canvas(w,h,sky=False):
 im=Image.new("RGB",(w,h));d=ImageDraw.Draw(im);top=(92,203,221) if sky else (28,137,181);bottom=(30,117,159) if sky else (13,49,83)
 for y in range(h):
  t=y/max(1,h-1);d.line((0,y,w,y),fill=tuple(round(a+(b-a)*t) for a,b in zip(top,bottom)))
 rng=random.Random(77)
 for i in range(30):
  x=rng.uniform(0,w);y=rng.uniform(.18*h,h);r=rng.uniform(.005*w,.019*w);ell(d,x,y,r,r,None,(84,172,191),max(1,int(w/700)))
 return im,d
def animal(d,x,y,s,kind="otter",suit=TEAL):
 fur={"otter":(173,121,80),"axolotl":(243,151,178),"turtle":(112,173,115),"shark":(111,159,192)}[kind];light={"otter":(241,202,151),"axolotl":(255,202,216),"turtle":(214,228,157),"shark":(218,232,237)}[kind]
 if kind=="otter":
  ell(d,x-s*.62,y-s*.68,s*.30,s*.31,fur,NAVY,max(2,int(s*.035)));ell(d,x+s*.62,y-s*.68,s*.30,s*.31,fur,NAVY,max(2,int(s*.035)))
 if kind=="axolotl":
  for side in [-1,1]:
   for i in range(3):
    d.line((x+side*s*.6,y-s*.36+i*s*.28,x+side*s*(.96+i*.05),y-s*.66+i*s*.40),fill=(218,91,145),width=max(4,int(s*.12)))
 if kind=="shark":d.polygon([(x-s*.36,y-s*.68),(x+s*.1,y-s*1.15),(x+s*.54,y-s*.55)],fill=fur,outline=NAVY)
 rr(d,(x-s*.60,y+s*.52,x+s*.60,y+s*1.12),s*.24,suit,NAVY,max(2,int(s*.04)))
 ell(d,x,y,s*.87,s*.82,fur,NAVY,max(2,int(s*.045)));ell(d,x,y+s*.30,s*.54,s*.36,light)
 for side in [-1,1]:
  ell(d,x+side*s*.34,y-s*.05,s*.11,s*.14,NAVY);ell(d,x+side*s*.34-s*.025,y-s*.09,s*.035,s*.04,CREAM)
  ell(d,x+side*s*.53,y+s*.20,s*.12,s*.065,(229,144,130))
 ell(d,x,y+s*.20,s*.12,s*.083,NAVY);d.arc((x-s*.22,y+s*.18,x+s*.22,y+s*.48),0,180,fill=NAVY,width=max(2,int(s*.035)))
def submarine(d,x,y,s,col=GOLD,crew=True):
 # Single toy-like vessel silhouette with glass portholes.
 ell(d,x-s*.99,y+s*.16,s*.25,s*.25,(215,142,67),NAVY,max(2,int(s*.02)))
 d.polygon([(x+s*.89,y-s*.22),(x+s*1.23,y-s*.49),(x+s*1.23,y+s*.47),(x+s*.89,y+s*.21)],fill=CORAL,outline=NAVY)
 rr(d,(x-s*.41,y-s*.92,x+s*.20,y-s*.27),s*.20,col,NAVY,max(2,int(s*.025)))
 rr(d,(x-s*.22,y-s*1.16,x-s*.05,y-s*.73),s*.07,NAVY)
 rr(d,(x-s*.22,y-s*1.19,x+s*.17,y-s*1.04),s*.07,CREAM,NAVY,max(2,int(s*.015)))
 ell(d,x,y,s,s*.54,col,NAVY,max(3,int(s*.027)));ell(d,x,y+s*.21,s*.93,s*.25,(236,160,67))
 rr(d,(x-s*.86,y+s*.10,x+s*.86,y+s*.22),s*.05,CREAM)
 for i,kind in enumerate(["otter","axolotl","turtle"]):
  px=x+(i-1)*s*.54;py=y-s*.13;ell(d,px,py,s*.255,s*.255,NAVY);ell(d,px,py,s*.218,s*.218,(100,198,216),CREAM,max(2,int(s*.015)))
  if crew:animal(d,px,py+s*.006,s*.17,kind,[TEAL,CORAL,BLUE][i])
  else:ell(d,px-s*.055,py-s*.07,s*.075,s*.10,(193,238,237))
def pod(d,x,y,s,kind,color):
 ell(d,x,y+s*.45,s*.88,s*.40,NAVY)
 ell(d,x,y+s*.17,s*.77,s*.68,color,NAVY,max(3,int(s*.035)));ell(d,x,y-s*.09,s*.60,s*.55,(113,209,219),CREAM,max(2,int(s*.03)))
 animal(d,x,y-s*.02,s*.46,kind,color);rr(d,(x-s*.56,y+s*.30,x+s*.56,y+s*.52),s*.11,CREAM)
def panel(d,w,h,kicker,title,sub):
 rr(d,(w*.035,h*.035,w*.965,h*.235),30,NAVY,GOLD,4);txt(d,w*.065,h*.079,kicker,h*.030,GOLD,"lm");txt(d,w*.065,h*.145,title,h*.066,CREAM,"lm");txt(d,w*.065,h*.203,sub,h*.026,MINT,"lm")
def thumb(key):
 w,h=1920,1080;im,d=canvas(w,h,key=="harbor")
 if key=="choice":
  for i in range(7):
   d.polygon([(w*.5,h*.22),(w*(i/6),h),(w*(i/6+.035),h)],fill=(36,122,160))
  submarine(d,w*.49,h*.62,w*.33)
  for x,caption,color in [(w*.18,"ESCAPE",TEAL),(w*.82,"STAY",CORAL)]:
   rr(d,(x-w*.13,h*.825,x+w*.13,h*.932),29,color,NAVY,7);txt(d,x,h*.875,caption,h*.048,NAVY)
  panel(d,w,h,"DEEP TROUBLE • SIX DIVES","How deep will you dare?","Bank your points — or risk the next checkpoint.")
 elif key=="harbor":
  d.rectangle((0,h*.48,w,h*.66),fill=(55,165,188));d.polygon([(0,h*.60),(w,h*.60),(w,h),(0,h)],fill=(226,192,143))
  d.polygon([(w*.08,h*.59),(w*.32,h*.59),(w*.37,h*.89),(w*.03,h*.89)],fill=(165,119,84))
  rr(d,(w*.085,h*.30,w*.15,h*.57),22,CREAM,NAVY,5);d.polygon([(w*.065,h*.30),(w*.17,h*.30),(w*.118,h*.235)],fill=CORAL,outline=NAVY)
  for i,col in enumerate([TEAL,CORAL,GOLD]):submarine(d,w*(.28+i*.31),h*.55,w*.12,col,False)
  for i,k in enumerate(["otter","axolotl","shark"]):animal(d,w*(.25+i*.25),h*.83,h*.092,k,[TEAL,CORAL,BLUE][i])
  panel(d,w,h,"DIVE CLUB HARBOR","Find your crew","Explore the harbor • Board a sub • Invite friends")
 else:
  for i,(k,col) in enumerate([("otter",GOLD),("axolotl",CORAL),("turtle",TEAL)]):pod(d,w*(.22+.28*i),h*.68,h*.24,k,col)
  for i in range(20):
   x=(i*173)%w;y=h*.27+(i*83)%int(h*.24);ell(d,x,y,11,11,[GOLD,CORAL,MINT][i%3])
  panel(d,w,h,"RESCUE POD PARTY","Safe and sound!","Cheer for your crew while the others keep diving.")
 im.save(OUT/(key+".png"),optimize=True)
for k in ["choice","harbor","rescue"]:thumb(k)
im,d=canvas(512,512);rr(d,(12,12,500,500),57,NAVY,GOLD,8);submarine(d,246,232,185);txt(d,256,384,"DEEP",72,CREAM,stroke=2);txt(d,256,455,"TROUBLE",64,GOLD,stroke=2);im.save(OUT/"icon.png",optimize=True)
im,d=canvas(512,512);ell(d,256,240,224,224,NAVY,GOLD,9);submarine(d,246,250,176,(218,158,205),False);txt(d,256,413,"HARBOR",43,CREAM);txt(d,256,458,"PATRON",43,GOLD);im.save(OUT/"patron.png",optimize=True)
for k in ["icon","choice","harbor","rescue","patron"]:
 p=OUT/(k+".png");assert Image.open(p).size==((1920,1080) if k in ["choice","harbor","rescue"] else (512,512));assert p.stat().st_size<3_000_000
print("Deep Trouble original icon, three illustrated thumbnails and patron artwork verified")
