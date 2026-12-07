#!/usr/bin/env python3
"""Trial art refresh: original smooth ceramic robots and readable jewel collectibles.
The GLBs have explicit smooth normals on rounded surfaces and separate jewel facets.
No external textures or marketplace models.
"""
import json, math, sys
from pathlib import Path
from generate import Mesh, TAU, MATERIALS
from scene_kit import block, beam
MATERIALS.extend([
    {"name":"Porcelain shell","pbrMetallicRoughness":{"baseColorFactor":[.82,.91,1,1],"metallicFactor":.22,"roughnessFactor":.29}},
    {"name":"Obsidian face glass","pbrMetallicRoughness":{"baseColorFactor":[.018,.045,.075,1],"metallicFactor":.35,"roughnessFactor":.18}},
    {"name":"Spark core","pbrMetallicRoughness":{"baseColorFactor":[.38,.95,1,1],"metallicFactor":.18,"roughnessFactor":.16},"emissiveFactor":[.13,.8,1]},
    {"name":"Sunstone facets","pbrMetallicRoughness":{"baseColorFactor":[1,.68,.18,1],"metallicFactor":.30,"roughnessFactor":.16},"emissiveFactor":[.75,.23,.025]},
    {"name":"Nova facets","pbrMetallicRoughness":{"baseColorFactor":[.76,.34,1,1],"metallicFactor":.20,"roughnessFactor":.18},"emissiveFactor":[.42,.08,.85]},
    {"name":"Silver trim","pbrMetallicRoughness":{"baseColorFactor":[.67,.79,.91,1],"metallicFactor":.78,"roughnessFactor":.22}},
])
# Ellipsoid with analytical outward normals (smooth shading, indexed vertices).
def ellipsoid(m,c,r,mat,segments=32,rows=16):
    def vert(i,j):
        a=i*TAU/segments; t=-math.pi/2+j*math.pi/rows
        u=(math.cos(t)*math.cos(a),math.sin(t),math.cos(t)*math.sin(a))
        p=tuple(c[k]+r[k]*u[k] for k in range(3))
        normal=tuple(u[k]/r[k] for k in range(3)); d=math.sqrt(sum(x*x for x in normal))
        return p,tuple(x/d for x in normal)
    g=m.groups.setdefault(mat,[])
    for j in range(rows):
        for i in range(segments):
            a,b,c0,d=vert(i,j),vert(i,j+1),vert(i+1,j+1),vert(i+1,j)
            if j<rows-1: g.extend((a,b,c0))
            if j>0: g.extend((a,c0,d))
def band(m,R,r,y,mat,segments=32,sides=6,start=0,sweep=TAU,tilt=0):
    def p(a,b):
        x=(R+r*math.cos(b))*math.cos(a); z=(R+r*math.cos(b))*math.sin(a); yy=y+r*math.sin(b)
        return x,yy*math.cos(tilt)-z*math.sin(tilt),yy*math.sin(tilt)+z*math.cos(tilt)
    for i in range(segments):
        a=start+i*sweep/segments; aa=start+(i+1)*sweep/segments
        for j in range(sides):
            b=j*TAU/sides; bb=(j+1)*TAU/sides
            m.quad(mat,p(a,b),p(a,bb),p(aa,bb),p(aa,b))
def spark():
    m=Mesh()
    ellipsoid(m,(0,0,0),(.80,.80,.80),7,24,12)
    for j in range(3):
        a=j*TAU/3+.13
        band(m,.94,.075,0,10,10,6,a,1.65)
        band(m,.94,.028,.105,3,10,4,a,1.65)
    return m
def sun():
    m=Mesh()
    # A cut sunstone with broad facets, dark socket and gold orbit.
    m.lathe([(0,-1.0,8),(.52,-.78,8),(.92,-.24,8),(1,.22,8),(.65,.68,8),(.34,.90,8),(0,.90,8)],8)
    for j in range(4):
        band(m,1.08,.08,0,10,8,6,j*TAU/4+.08,1.18,.36)
    band(m,.74,.055,-.62,2,24,6)
    return m
def nova():
    m=Mesh()
    # Central crystal plus six angular prismatic facets and a broken cage.
    m.lathe([(0,-1.15,9),(.48,-.82,9),(.82,-.26,9),(.90,.12,9),(.64,.72,9),(0,1.15,9)],6)
    for i in range(3):
        a=i*TAU/3+.14
        band(m,1.06,.08,0,10,12,6,a,1.62,.60)
        x,z=1.06*math.cos(a),1.06*math.sin(a)
        # Secondary crystalline spikes, arranged around the core.
        m.lathe([(0,-.35,9),(.19,-.10,9),(.20,.18,9),(0,.47,9)],5,offset=(x,0,z))
    band(m,.72,.050,.72,4,24,6)
    return m
def head():
    m=Mesh()
    # Large rounded shell, black glass face and softly contrasting ear cups.
    ellipsoid(m,(0,.76,.05),(1.00,.76,.83),5,32,16)
    ellipsoid(m,(0,.74,-.55),(.84,.51,.37),6,32,16)
    for sign in (-1,1):
        ellipsoid(m,(sign*.91,.76,.02),(.20,.38,.38),0,20,10)
        ellipsoid(m,(sign*1.045,.76,.02),(.10,.25,.25),10,16,8)
    ellipsoid(m,(0,1.32,.22),(.39,.18,.40),10,20,10)
    return m
def torso():
    m=Mesh()
    ellipsoid(m,(0,.94,0),(.91,.83,.62),5,32,16)
    ellipsoid(m,(0,.53,.09),(.70,.40,.53),0,24,12)
    ellipsoid(m,(0,1.08,-.43),(.64,.47,.25),6,24,12)
    ellipsoid(m,(0,1.08,-.62),(.31,.29,.11),10,20,10)
    ellipsoid(m,(0,1.08,.46),(.53,.49,.22),0,24,12)
    for sign in (-1,1):
        ellipsoid(m,(sign*.52,1.13,.57),(.20,.34,.14),10,16,8)
    return m
def shoulder():
    m=Mesh()
    ellipsoid(m,(0,.36,0),(.47,.36,.43),5,24,12)
    ellipsoid(m,(0,.30,-.27),(.35,.20,.18),10,20,10)
    return m
def hand():
    m=Mesh()
    ellipsoid(m,(0,.50,0),(.33,.37,.31),5,24,12)
    ellipsoid(m,(0,.16,-.03),(.26,.22,.29),0,20,10)
    ellipsoid(m,(0,.48,-.24),(.25,.23,.13),10,20,10)
    return m
def boot():
    m=Mesh()
    ellipsoid(m,(0,.24,-.18),(.39,.24,.61),5,24,12)
    ellipsoid(m,(0,.41,.06),(.32,.25,.35),5,24,12)
    ellipsoid(m,(0,.075,-.19),(.40,.075,.62),0,24,8)
    ellipsoid(m,(0,.22,.37),(.26,.16,.09),10,20,8)
    return m
def main():
    out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
    funcs=[("spark-orb",spark),("sun-orb",sun),("nova-orb",nova),("companion-head",head),("companion-torso",torso),("companion-shoulder",shoulder),("companion-hand",hand),("companion-boot",boot)]
    receipt={}
    for name,fn in funcs:
        receipt[name]=fn().glb("OrbRush_"+name,out/(name+".glb"))
    (out/"geometry.json").write_text(json.dumps(receipt,indent=2)+"\n")
    print(json.dumps(receipt,indent=2))
if __name__=="__main__":main()
