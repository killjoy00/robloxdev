#!/usr/bin/env python3
"""Original scene-specific low-poly architectural meshes and runner armor.
Uses the same deterministic GLB writer as the first import. All decorative.
"""
import math
import json
import sys
from pathlib import Path
from generate import Mesh, TAU

def block(m,center,size,mat):
    x,y,z=center; a,b,c=(v/2 for v in size)
    v=[(x+i*a,y+j*b,z+k*c) for i,j,k in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]]
    for ids in [(0,3,2,1),(4,5,6,7),(0,4,7,3),(1,2,6,5),(0,1,5,4),(3,7,6,2)]:
        m.quad(mat,*(v[i] for i in ids))
def beam(m,a,b,width,mat):
    dx,dy,dz=(b[i]-a[i] for i in range(3))
    length=math.sqrt(dx*dx+dy*dy+dz*dz)
    u=(dx/length,dy/length,dz/length)
    axis=(0,0,1) if abs(u[2])<.9 else (1,0,0)
    v=(u[1]*axis[2]-u[2]*axis[1],u[2]*axis[0]-u[0]*axis[2],u[0]*axis[1]-u[1]*axis[0])
    n=math.sqrt(sum(t*t for t in v)); v=tuple(t/n*width/2 for t in v)
    w=(u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0])
    rings=[[(p[0]+i*v[0]+j*w[0],p[1]+i*v[1]+j*w[1],p[2]+i*v[2]+j*w[2]) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]] for p in (a,b)]
    for i in range(4):
        j=(i+1)%4; m.quad(mat,rings[0][i],rings[0][j],rings[1][j],rings[1][i])
    m.quad(mat,*reversed(rings[0])); m.quad(mat,*rings[1])
def stadium():
    m=Mesh()
    # Swept illuminated stadium arch with lattice bracing.
    for i in range(18):
        a=i*math.pi/18; b=(i+1)*math.pi/18
        for r in (7.8,8.8):
            beam(m,(r*math.cos(a),r*math.sin(a),-.7),(r*math.cos(b),r*math.sin(b),-.7),.45,1)
            beam(m,(r*math.cos(a),r*math.sin(a),.7),(r*math.cos(b),r*math.sin(b),.7),.45,1)
        beam(m,(7.8*math.cos(a),7.8*math.sin(a),-.7),(8.8*math.cos(b),8.8*math.sin(b),.7),.28,0)
        beam(m,(8.3*math.cos(a),8.3*math.sin(a),-.95),(8.3*math.cos(b),8.3*math.sin(b),-.95),.19,3)
    return m
def sky():
    m=Mesh()
    m.lathe([(0,0,0),(.8,0,1),(2.2,.8,1),(3.8,1.8,0),(4.2,2.3,3),(4.4,2.5,1),(4.4,2.8,1),(3.8,3.1,0),(0,3.1,0)],24)
    for i in range(6):
        a=i*TAU/6
        beam(m,(math.cos(a)*1.5,1.0,math.sin(a)*1.5),(math.cos(a)*4.3,2.7,math.sin(a)*4.3),.48,1)
    m.torus(3.6,.12,2.1,3,36,6)
    return m
def temple():
    m=Mesh()
    for x in (-3.6,3.6):
        m.lathe([(0,0,0),(1.65,0,1),(1.65,.35,1),(1.24,.55,2),(1.05,.8,1),(.82,5.9,1),(1.28,6.2,2),(1.5,6.6,1),(0,6.6,0)],8,offset=(x,0,0))
        for y in (1.35,3.15,4.95): m.lathe([(1.09,y,2),(1.09,y+.18,2)],8,offset=(x,0,0))
    block(m,(0,6.8,0),(9.7,.8,2.4),1)
    for i in range(9): block(m,((i-4)*.93,7.35,0),(.48,.34,1.9),2)
    m.torus(1.0,.11,6.1,3,24,6)
    return m
def reactor():
    m=Mesh()
    m.lathe([(0,0,0),(2.4,0,1),(2.5,.4,1),(1.85,.8,0),(1.85,5,0),(2.35,5.4,1),(2.35,5.8,1),(1.0,6.4,3),(0,6.4,0)],24)
    for i in range(8):
        a=i*TAU/8
        beam(m,(2*math.cos(a),1,2*math.sin(a)),(2*math.cos(a),5.4,2*math.sin(a)),.36,1)
        beam(m,(1.98*math.cos(a+.09),1.2,1.98*math.sin(a+.09)),(1.98*math.cos(a+.09),4.8,1.98*math.sin(a+.09)),.15,2)
    m.torus(2.15,.12,5.1,3,36,6)
    return m
def frost():
    m=Mesh()
    for x,z,h,r in [(0,0,8,1.5),(-2.2,.5,5.7,1.0),(2.1,-.7,6.5,1.2),(1.3,1.9,4.2,.85),(-1.3,-2.0,4.7,.9)]:
        m.lathe([(0,0,0),(r*.7,.12,1),(r,.9,1),(r*.85,h*.65,3),(r*.32,h*.88,3),(0,h,3)],6,offset=(x,0,z))
    m.lathe([(0,0,0),(3.6,0,0),(3.8,.18,1),(3.8,.38,1),(3.5,.5,3),(0,.5,0)],24)
    return m
def harbor():
    m=Mesh()
    for x in (-2.1,2.1):
        beam(m,(x,0,0),(x,10,0),.64,1)
        beam(m,(x,10,0),(x,10,-8),.54,1)
        beam(m,(x,7,0),(x,10,-4),.35,0)
    for y in range(0,10,2):
        beam(m,(-2.1,y,0),(2.1,y+2,0),.25,0); beam(m,(2.1,y,0),(-2.1,y+2,0),.25,0)
    for z in range(-8,0,2): beam(m,(-2.1,10,z),(2.1,10,z+2),.25,1)
    block(m,(0,9.65,-6),(3.2,.7,1.4),2)
    for x in (-.4,.4): beam(m,(x,9.25,-6),(x,4,-6),.12,1)
    m.lathe([(0,3.3,0),(.55,3.3,1),(.65,3.5,2),(.45,4,1),(0,4,0)],12,offset=(0,0,-6))
    return m
def helmet():
    m=Mesh()
    m.lathe([(0,0,0),(.54,0,0),(.75,.18,1),(.84,.55,1),(.79,1.0,1),(.56,1.34,0),(0,1.42,0)],24)
    # Curved front visor shell and luminous inset.
    m.lathe([(.84,.43,0),(.89,.47,0),(.89,.80,3),(.83,.86,0)],16,start=math.pi*1.19,sweep=math.pi*.62)
    m.lathe([(.58,1.28,3),(.50,1.35,3)],24)
    return m
def armor():
    m=Mesh()
    m.lathe([(0,0,0),(.54,0,0),(.86,.16,1),(.98,.5,1),(.90,1.25,1),(.63,1.60,0),(0,1.60,0)],12)
    for a in (math.pi*1.3,math.pi*1.7):
        beam(m,(.88*math.cos(a),.38,.88*math.sin(a)),(.93*math.cos(a),1.24,.93*math.sin(a)),.18,3)
    m.torus(.75,.065,1.38,3,24,6)
    return m
def main():
    out=Path(sys.argv[1]); out.mkdir(parents=True,exist_ok=True)
    receipt={}
    for name,fn in [("stadium-arch",stadium),("sky-engine",sky),("temple-portal",temple),("reactor-core",reactor),("frost-crystal",frost),("harbor-crane",harbor),("runner-helmet",helmet),("runner-armor",armor)]:
        receipt[name]=fn().glb("OrbRush_"+name,out/(name+".glb"))
    (out/"geometry.json").write_text(json.dumps(receipt,indent=2)+"\n")
    print(json.dumps(receipt,indent=2))
if __name__=="__main__": main()
