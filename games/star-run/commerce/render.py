from PIL import Image, ImageDraw
from pathlib import Path
from math import sin, cos, pi
p=Path("commerce-results");p.mkdir(exist_ok=True)
im=Image.new("RGB",(512,512));d=ImageDraw.Draw(im)
for y in range(512):
    t=y/512
    d.line((0,y,512,y),fill=(int(14+20*t),int(22+10*t),int(46+30*t)))
for i in range(72):
    x=(i*107+31)%512;y=(i*191+11)%512
    d.ellipse((x,y,x+2,y+2),fill=(95,117,163))
for cx,cy,color,trim in [(156,244,(113,80,184),(255,206,103)),(355,244,(25,72,102),(66,255,218))]:
    for k in range(12,0,-1):
        c=tuple(int(v*(.12+.035*(12-k))) for v in trim)
        d.polygon([(cx-20-k,cy+45),(cx+20+k,cy+45),(cx+8,cy+145+k),(cx-8,cy+145+k)],fill=c)
    d.polygon([(cx,cy-111),(cx+36,cy-12),(cx+80,cy+58),(cx+29,cy+43),(cx,cy+71),(cx-29,cy+43),(cx-80,cy+58),(cx-36,cy-12)],fill=color,outline=trim,width=5)
    d.polygon([(cx,cy-70),(cx+15,cy-18),(cx,cy+7),(cx-15,cy-18)],fill=trim)
    d.line((cx-32,cy+21,cx-58,cy+44),fill=trim,width=4)
    d.line((cx+32,cy+21,cx+58,cy+44),fill=trim,width=4)
d.rounded_rectangle((12,12,499,499),radius=44,outline=(137,151,193),width=5)
d.rounded_rectangle((54,41,458,89),radius=16,fill=(12,19,35),outline=(110,137,180),width=2)
d.text((256,65),"STARPORT PAINT COLLECTION",anchor="mm",font_size=23,fill=(228,236,255))
d.text((256,448),"ROYAL  /  NEON",anchor="mm",font_size=30,fill=(228,236,255))
im.save(p/"pass.png")
