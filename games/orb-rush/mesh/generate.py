#!/usr/bin/env python3
"""Deterministic original Orb Rush GLB meshes: no external assets or libraries.
Coordinates are meters/studs in Y-up glTF. Indexed triangles, explicit normals,
PBR material groups. Separate collision remains in the Roblox place.
"""
import math
import json
import struct
import hashlib
from pathlib import Path

TAU = math.tau
MATERIALS = [
    {"name": "Midnight ceramic", "pbrMetallicRoughness": {"baseColorFactor":[.045,.075,.13,1],"metallicFactor":.65,"roughnessFactor":.3}},
    {"name": "Brushed titanium", "pbrMetallicRoughness": {"baseColorFactor":[.32,.42,.55,1],"metallicFactor":.85,"roughnessFactor":.26}},
    {"name": "Gold energy", "pbrMetallicRoughness": {"baseColorFactor":[1,.58,.11,1],"metallicFactor":.25,"roughnessFactor":.2},"emissiveFactor":[1,.33,.035]},
    {"name": "Cyan energy", "pbrMetallicRoughness": {"baseColorFactor":[.045,.76,1,1],"metallicFactor":.15,"roughnessFactor":.22},"emissiveFactor":[.02,.65,1]},
    {"name": "Violet crystal", "pbrMetallicRoughness": {"baseColorFactor":[.55,.16,.92,1],"metallicFactor":.2,"roughnessFactor":.19},"emissiveFactor":[.22,.04,.5]},
]
class Mesh:
    def __init__(self): self.groups = {}
    def tri(self, mat, a, b, c):
        u=[b[i]-a[i] for i in range(3)]; v=[c[i]-a[i] for i in range(3)]
        n=(u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0])
        length=math.sqrt(sum(x*x for x in n))
        if length<1e-8: return
        g=self.groups.setdefault(mat,[])
        for p in (a,b,c): g.append((p,tuple(x/length for x in n)))
    def quad(self,mat,a,b,c,d):
        self.tri(mat,a,b,c); self.tri(mat,a,c,d)
    def lathe(self,rings,segments=32,offset=(0,0,0),start=0,sweep=TAU):
        # Each row: radius, height, material for next band. Lower-to-upper
        # gives outward winding. Rows may reverse for inner rim surfaces.
        def p(r,y,a): return (offset[0]+r*math.cos(a),offset[1]+y,offset[2]+r*math.sin(a))
        for (r,y,mat),(r2,y2,_) in zip(rings,rings[1:]):
            for i in range(segments):
                a=start+i*sweep/segments; b=start+(i+1)*sweep/segments
                self.quad(mat,p(r,y,a),p(r2,y2,a),p(r2,y2,b),p(r,y,b))
    def torus(self,R,r,y,mat,segments=48,sides=8):
        def p(a,b): return ((R+r*math.cos(b))*math.cos(a),y+r*math.sin(b),(R+r*math.cos(b))*math.sin(a))
        for i in range(segments):
            a=i*TAU/segments; aa=(i+1)*TAU/segments
            for j in range(sides):
                b=j*TAU/sides; bb=(j+1)*TAU/sides
                self.quad(mat,p(a,b),p(a,bb),p(aa,bb),p(aa,b))
    def glb(self,name,path):
        raw=bytearray(); views=[]; access=[]; primitives=[]
        def put(data,target,typ,count,mins=None,maxs=None):
            while len(raw)%4: raw.append(0)
            at=len(raw); raw.extend(data)
            vi=len(views); views.append({"buffer":0,"byteOffset":at,"byteLength":len(data),"target":target})
            item={"bufferView":vi,"componentType":5125 if typ=="SCALAR" else 5126,"count":count,"type":typ}
            if mins is not None: item.update(min=mins,max=maxs)
            ai=len(access); access.append(item); return ai
        triangles=0
        for mat, verts in sorted(self.groups.items()):
            unique=[]; lookup={}; indices=[]
            for pos,norm in verts:
                key=tuple(round(x,6) for x in (*pos,*norm))
                if key not in lookup: lookup[key]=len(unique); unique.append(key)
                indices.append(lookup[key])
            pos=[v[:3] for v in unique]; norms=[v[3:] for v in unique]
            assert all(math.isfinite(x) for v in unique for x in v)
            a=put(b"".join(struct.pack("<3f",*v) for v in pos),34962,"VEC3",len(pos),[min(v[i] for v in pos) for i in range(3)],[max(v[i] for v in pos) for i in range(3)])
            b=put(b"".join(struct.pack("<3f",*v) for v in norms),34962,"VEC3",len(norms))
            c=put(struct.pack("<"+"I"*len(indices),*indices),34963,"SCALAR",len(indices),[min(indices)],[max(indices)])
            primitives.append({"attributes":{"POSITION":a,"NORMAL":b},"indices":c,"material":mat})
            triangles+=len(indices)//3
        assert 100<triangles<=6000,triangles
        while len(raw)%4: raw.append(0)
        data={"asset":{"version":"2.0","generator":"Orb Rush original mesh kit"},"scene":0,"scenes":[{"nodes":[0]}],"nodes":[{"name":name,"mesh":0}],"meshes":[{"name":name,"primitives":primitives}],"materials":MATERIALS,"buffers":[{"byteLength":len(raw)}],"bufferViews":views,"accessors":access}
        js=json.dumps(data,separators=(",",":")).encode(); js+=b" "*(-len(js)%4)
        payload=struct.pack("<4sII",b"glTF",2,12+8+len(js)+8+len(raw))+struct.pack("<I4s",len(js),b"JSON")+js+struct.pack("<I4s",len(raw),b"BIN\0")+raw
        path.write_bytes(payload)
        return {"triangles":triangles,"bytes":len(payload),"sha256":hashlib.sha256(payload).hexdigest()}
def vault():
    m=Mesh()
    # Sculpted low-profile ring, raised beveled outer rail, recessed inner well.
    m.lathe([(8.9,0,0),(10.8,0,0),(11.15,.17,1),(11.15,.48,1),(10.85,.7,0),(10.2,.7,2),(9.97,.52,2),(9.85,.42,0),(9.15,.18,1),(8.9,0,0)],64)
    m.torus(10.62,.10,.73,2,64,8)
    for i in range(12):
        a=i*TAU/12+.06
        m.lathe([(9.6,.65,0),(10.1,.65,1),(10.3,.86,2),(10.7,.86,1),(10.9,.65,0)],6,start=a,sweep=.27)
    return m
def pylon():
    m=Mesh()
    m.lathe([(0,0,0),(2.25,0,0),(2.5,.28,1),(2.5,.65,1),(1.65,.86,0),(1.5,1.2,0),(1.55,2.2,1),(1.25,2.5,0),(1.15,7.1,0),(1.48,7.5,1),(1.58,8.1,3),(1.58,8.45,1),(1.22,8.72,0),(0,8.72,0)],12)
    for i in range(6):
        a=i*TAU/6+.08
        m.lathe([(1.42,2.5,1),(1.56,2.7,3),(1.42,6.9,1),(1.29,7.1,0)],6,start=a,sweep=.30)
    m.torus(1.57,.10,8.28,3,36,8)
    return m
def orb():
    m=Mesh()
    # Faceted geodesic-like lathe and detached gyroscopic rings.
    rings=[(0,-1.0,4),(.48,-.86,4),(.87,-.50,4),(1.0,0,4),(.87,.5,4),(.48,.86,4),(0,1.0,4)]
    m.lathe(rings,12)
    m.torus(1.13,.065,0,1,36,6)
    m.torus(1.05,.065,.42,3,36,6)
    return m
def main():
    import sys
    out=Path(sys.argv[1] if len(sys.argv)>1 else "orb-mesh-output"); out.mkdir(parents=True,exist_ok=True)
    receipt={}
    for name,fn in [("vault",vault),("pylon",pylon),("rare-orb",orb)]:
        receipt[name]=fn().glb("OrbRush_"+name,out/(name+".glb"))
    (out/"geometry.json").write_text(json.dumps(receipt,indent=2)+"\n")
    print(json.dumps(receipt,indent=2))
if __name__=="__main__": main()
