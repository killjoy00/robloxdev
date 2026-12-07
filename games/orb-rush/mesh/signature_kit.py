#!/usr/bin/env python3
"""Orb Rush's original articulated runner kit and architectural focal assets.
All dimensions are Y-up, front is -Z. Limb origins are bottom-center.
No third-party meshes or generated executable asset content.
"""
import math
import json
import sys
from pathlib import Path
from generate import Mesh, TAU
from scene_kit import block, beam

def oval(m, rows, segments=12):
    # rows: height, width-radius, depth-radius, z offset, material
    def point(row,a):
        y,rx,rz,z,_=row
        return rx*math.cos(a),y,z+rz*math.sin(a)
    for lo,hi in zip(rows,rows[1:]):
        for i in range(segments):
            a,b=i*TAU/segments,(i+1)*TAU/segments
            m.quad(lo[4],point(lo,a),point(hi,a),point(hi,b),point(lo,b))

def shoulder():
    m=Mesh()
    oval(m,[(0,0,0,0,0),(0,.30,.31,0,0),(.12,.46,.36,0,1),(.35,.49,.40,0,1),(.57,.37,.34,0,0),(.66,.22,.24,0,3),(.70,0,0,0,0)],16)
    oval(m,[(.27,.495,.405,0,3),(.33,.495,.405,0,1)],16)
    return m
def upper_arm():
    m=Mesh()
    oval(m,[(0,0,0,0,0),(0,.22,.23,0,0),(.16,.27,.26,0,1),(.30,.35,.31,-.025,1),(.66,.34,.34,0,0),(.83,.23,.24,0,0),(.84,0,0,0,0)])
    oval(m,[(.31,.355,.315,-.025,3),(.40,.355,.315,-.025,1)])
    for x in (-.20,.20): beam(m,(x,.35,-.27),(x,.65,-.29),.065,3)
    return m
def gauntlet():
    m=Mesh()
    oval(m,[(0,0,0,-.04,0),(0,.19,.22,-.04,0),(.12,.24,.26,-.04,1),(.24,.25,.29,-.05,0),(.29,.35,.37,-.04,1),(.64,.37,.32,0,1),(.79,.25,.23,0,0),(.82,0,0,0,0)])
    # Tapered finger guards and a luminous charge rail.
    for x in (-.135,0,.135): block(m,(x,.105,-.23),(.105,.22,.14),0)
    block(m,(-.20,.22,-.12),(.12,.25,.20),1)
    beam(m,(0,.31,-.41),(0,.65,-.32),.075,3)
    return m
def thigh():
    m=Mesh()
    oval(m,[(0,0,0,0,0),(0,.24,.24,0,0),(.17,.31,.34,-.02,1),(.42,.39,.37,-.025,1),(.79,.37,.35,0,0),(.94,.25,.25,0,0),(.95,0,0,0,0)])
    oval(m,[(.41,.395,.375,-.025,3),(.47,.396,.375,-.025,1)])
    beam(m,(-.16,.25,-.34),(-.21,.72,-.31),.075,3)
    beam(m,(.16,.25,-.34),(.21,.72,-.31),.075,3)
    return m
def shin():
    m=Mesh()
    oval(m,[(0,0,0,0,0),(0,.25,.27,0,0),(.14,.34,.35,-.02,1),(.61,.31,.40,-.08,1),(.82,.27,.35,-.10,0),(.91,.25,.25,0,0),(.92,0,0,0,0)])
    oval(m,[(.17,.345,.355,-.02,3),(.24,.345,.36,-.03,1)])
    beam(m,(0,.30,-.43),(0,.71,-.48),.10,3)
    return m
def boot():
    m=Mesh()
    oval(m,[(0,0,0,-.16,0),(0,.35,.53,-.16,0),(.10,.39,.60,-.18,1),(.23,.39,.59,-.18,1),(.39,.32,.40,-.09,0),(.53,.25,.27,0,0),(.55,0,0,0,0)],16)
    oval(m,[(.105,.393,.603,-.18,3),(.16,.393,.603,-.18,1)],16)
    for x in (-.18,.18): block(m,(x,.025,-.35),(.19,.05,.65),0)
    return m
def receiver():
    m=Mesh()
    # Low sculpted radial energy receiver, with gold channels.
    m.lathe([(0,0,0),(1.9,0,0),(2.15,.12,1),(2.25,.30,1),(2.05,.46,0),(1.7,.46,2),(1.62,.34,0),(1.3,.30,0),(0,.30,0)],32)
    for i in range(8):
        a=i*TAU/8
        m.lathe([(1.75,.44,1),(1.98,.44,1),(2.08,.70,2),(2.24,.52,0)],5,start=a,sweep=.25)
        beam(m,(math.cos(a)*.9,.31,math.sin(a)*.9),(math.cos(a)*1.68,.46,math.sin(a)*1.68),.09,2)
    m.torus(1.4,.065,.35,2,32,6)
    return m
def gateway():
    m=Mesh()
    # Angled portal columns, a segmented crown and illuminated inner rim.
    for side in (-1,1):
        pts=[(side*7.5,0,0),(side*7.5,8,0),(side*5.6,11.5,0),(side*2.8,13.2,0)]
        for a,b in zip(pts,pts[1:]):
            beam(m,a,b,1.55,1)
            beam(m,(a[0]-side*.60,a[1],-.73),(b[0]-side*.60,b[1],-.73),.16,3)
        block(m,(side*7.5,.40,0),(3,.80,3.3),0)
        for y in (2.0,4.2,6.4): block(m,(side*7.5,y,-.82),(.75,.22,.14),3)
    beam(m,(-2.8,13.2,0),(2.8,13.2,0),1.55,1)
    beam(m,(-2.8,12.6,-.73),(2.8,12.6,-.73),.16,3)
    block(m,(0,13.3,-.35),(3.8,1.2,.65),0)
    return m
def main():
    out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
    receipt={}
    for name,fn in [("runner-shoulder",shoulder),("runner-upper-arm",upper_arm),("runner-gauntlet",gauntlet),("runner-thigh",thigh),("runner-shin",shin),("runner-boot",boot),("vault-receiver",receiver),("arcade-gateway",gateway)]:
        receipt[name]=fn().glb("OrbRush_"+name,out/(name+".glb"))
    (out/"geometry.json").write_text(json.dumps(receipt,indent=2)+"\n")
    print(json.dumps(receipt,indent=2))
if __name__=="__main__":main()
