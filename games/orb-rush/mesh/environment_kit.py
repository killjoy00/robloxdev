#!/usr/bin/env python3
"""Original environment hero assets and separately authored coarse silhouettes.
Each low variant uses fewer primitives/segments, not merely invisible detail.
UV-mapped embedded PNGs on the three new hero modules. No external images.
"""
import math, json, sys, struct, zlib, hashlib
from pathlib import Path
from generate import Mesh, TAU
from scene_kit import block, beam
import scene_kit as high

def stadium():
    m=Mesh()
    for i in range(8):
        a=i*math.pi/8; b=(i+1)*math.pi/8
        for z in (-.7,.7):
            beam(m,(8.3*math.cos(a),8.3*math.sin(a),z),(8.3*math.cos(b),8.3*math.sin(b),z),.72,1)
        beam(m,(8.3*math.cos(a),8.3*math.sin(a),-.95),(8.3*math.cos(b),8.3*math.sin(b),-.95),.19,3)
    return m
def sky():
    m=Mesh()
    m.lathe([(0,0,0),(.8,0,1),(3.8,1.8,0),(4.4,2.5,3),(4.4,2.8,1),(3.8,3.1,0),(0,3.1,0)],12)
    m.torus(3.6,.12,2.1,3,12,4)
    return m
def temple():
    m=Mesh()
    for x in (-3.6,3.6):
        m.lathe([(0,0,0),(1.65,0,1),(1.65,.35,1),(1.05,.8,1),(.82,5.9,1),(1.5,6.6,2),(0,6.6,0)],6,offset=(x,0,0))
    block(m,(0,6.8,0),(9.7,.8,2.4),1)
    for x in (-3.6,0,3.6): block(m,(x,7.35,0),(.75,.34,1.9),2)
    return m
def reactor():
    m=Mesh()
    m.lathe([(0,0,0),(2.5,.4,1),(1.85,.8,0),(1.85,5,0),(2.35,5.8,1),(1.0,6.4,3),(0,6.4,0)],12)
    for i in range(4):
        a=i*TAU/4
        beam(m,(2*math.cos(a),1,2*math.sin(a)),(2*math.cos(a),5.4,2*math.sin(a)),.36,1)
    m.torus(2.15,.12,5.1,3,12,4)
    return m
def frost():
    m=Mesh()
    for x,z,h,r in [(0,0,8,1.5),(-2.2,.5,5.7,1.0),(2.1,-.7,6.5,1.2),(1.3,1.9,4.2,.85),(-1.3,-2.0,4.7,.9)]:
        m.lathe([(0,0,0),(r,.9,1),(r*.85,h*.65,3),(0,h,3)],4,offset=(x,0,z))
    m.lathe([(0,0,0),(3.8,.18,1),(3.5,.5,3),(0,.5,0)],12)
    return m
def harbor():
    m=Mesh()
    for x in (-2.1,2.1):
        beam(m,(x,0,0),(x,10,0),.80,1)
        beam(m,(x,10,0),(x,10,-8),.65,1)
        beam(m,(x,7,0),(x,10,-4),.4,0)
    for y in (0,4,8):
        beam(m,(-2.1,y,0),(2.1,min(y+2,10),0),.35,0)
    block(m,(0,9.65,-6),(3.2,.7,1.4),2)
    beam(m,(0,9.25,-6),(0,4,-6),.18,1)
    block(m,(0,3.65,-6),(.9,.7,.9),2)
    return m
def kiosk(low=False):
    m=Mesh()
    block(m,(0,.32,0),(4.8,.64,3.3),0)
    for side in (-1,1):
        beam(m,(side*1.8,.5,.35),(side*1.35,4.1,.35),.7,1)
        beam(m,(side*1.65,1.4,-.05),(side*1.3,3.6,-.05),.16,3)
    block(m,(0,4.2,0),(4.65,1.8,1.7),1)
    block(m,(0,4.2,-.90),(4.05,1.32,.10),0)
    block(m,(0,4.3,-.99),(3.6,.72,.08),3)
    for side in (-1,1): block(m,(side*1.82,.76,0),(.70,.24,1.8),1)
    if not low:
        for i in range(7): block(m,((i-3)*.48,3.67,-.99),(.26,.14,.08),2 if i%2==0 else 3)
        for side in (-1,1):
            for y in (1.1,1.5,1.9): block(m,(side*1.8,y,-.25),(.52,.13,.10),1)
        block(m,(0,5.18,0),(4.3,.2,1.45),0)
    return m
def relic(low=False):
    m=Mesh()
    m.lathe([(0,0,0),(2.2,0,1),(2.4,.24,1),(1.75,.6,0),(1.50,1.1,1),(1.20,4.5,1),(.80,5.45,2),(0,5.9,3)],8 if low else 16)
    for side in (-1,1):
        beam(m,(side*.94,1.0,-.95),(side*.75,4.5,-.80),.18,2)
    if not low:
        for y in (1.4,2.3,3.2,4.1):
            block(m,(0,y,-1.28+(y-1)*.12),(1.05,.12,.18),2)
        m.torus(1.65,.11,.72,2,24,6)
        m.torus(.94,.075,4.62,3,16,6)
    return m
def station(low=False):
    m=Mesh()
    block(m,(0,.24,0),(5.2,.48,3.2),0)
    for side in (-1,1):
        m.lathe([(0,0,0),(.8,0,1),(.95,.3,1),(.9,2.1,1),(1.0,2.4,3),(.7,2.7,1),(0,2.7,0)],8 if low else 16,offset=(side*1.65,.48,.25))
    block(m,(0,1.4,-.1),(1.7,2.0,2.35),1)
    block(m,(0,1.9,-1.32),(1.25,.60,.10),3)
    beam(m,(-1.65,3.0,.25),(1.65,3.0,.25),.38,2)
    if not low:
        for side in (-1,1):
            for j in range(4):
                block(m,(side*1.65,.95+j*.4,-.74),(.85,.13,.10),0)
            m.lathe([(1.01,1.8,2),(1.01,1.98,3)],24,offset=(side*1.65,.48,.25))
        for x in (-.5,0,.5): block(m,(x,1.25,-1.32),(.22,.22,.12),2)
    return m

def png(kind,n=128):
    # Seamless hand-authored motifs: brushed alloy, carved stone and ribbed industrial metal.
    pixels=bytearray()
    for y in range(n):
        pixels.append(0)
        for x in range(n):
            u,v=x/n,y/n
            noise=((x*19+y*37+(x*y)%17)%13)-6
            if kind=="kiosk":
                seam=9 if x%32<2 or y%64<2 else 0
                brushed=5*math.sin(y*TAU/8)+3*math.cos(x*TAU/64)
                base=(135,158,185); shade=brushed+noise*.4-seam*3
            elif kind=="relic":
                seam=18 if x%32<2 or (y+(16 if x//32%2 else 0))%32<2 else 0
                grain=6*math.sin(TAU*(u*3+v*2))+4*math.cos(TAU*v*7)
                base=(165,149,113); shade=grain+noise*1.4-seam
            else:
                rib=15*math.cos(TAU*u*8)
                seam=18 if y%64<2 else 0
                base=(145,154,167); shade=rib+noise*.65-seam
            pixels.extend(max(0,min(255,round(c+shade))) for c in base)
    def chunk(k,b): return struct.pack(">I",len(b))+k+b+struct.pack(">I",zlib.crc32(k+b)&0xffffffff)
    return b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">2I5B",n,n,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(pixels,9))+chunk(b"IEND",b"")

def textured(path,kind):
    payload=path.read_bytes()
    jl,jt=struct.unpack_from("<I4s",payload,12); assert jt==b"JSON"
    doc=json.loads(payload[20:20+jl])
    bl,bt=struct.unpack_from("<I4s",payload,20+jl); assert bt==b"BIN\0"
    raw=bytearray(payload[28+jl:28+jl+bl])
    def append(data,target=None):
        while len(raw)%4: raw.append(0)
        start=len(raw); raw.extend(data)
        view={"buffer":0,"byteOffset":start,"byteLength":len(data)}
        if target: view["target"]=target
        doc["bufferViews"].append(view)
        return len(doc["bufferViews"])-1
    for primitive in doc["meshes"][0]["primitives"]:
        if primitive["material"]!=1: continue
        def vec(attr):
            a=doc["accessors"][primitive["attributes"][attr]]
            v=doc["bufferViews"][a["bufferView"]]
            return struct.iter_unpack("<3f",raw[v["byteOffset"]:v["byteOffset"]+v["byteLength"]])
        uv=[]
        for p,n in zip(vec("POSITION"),vec("NORMAL")):
            axis=max(range(3),key=lambda i:abs(n[i]))
            others=[i for i in range(3) if i!=axis]
            uv.append((p[others[0]]*.48,p[others[1]]*.48))
        view=append(b"".join(struct.pack("<2f",*p) for p in uv),34962)
        doc["accessors"].append({"bufferView":view,"componentType":5126,"count":len(uv),"type":"VEC2"})
        primitive["attributes"]["TEXCOORD_0"]=len(doc["accessors"])-1
    image=png(kind)
    view=append(image)
    doc.update(images=[{"bufferView":view,"mimeType":"image/png"}],textures=[{"source":0,"sampler":0}],samplers=[{"wrapS":10497,"wrapT":10497,"magFilter":9729,"minFilter":9987}])
    material=doc["materials"][1]["pbrMetallicRoughness"]
    material.update(baseColorFactor=[.85,.85,.85,1],baseColorTexture={"index":0},roughnessFactor=.68,metallicFactor=.35)
    while len(raw)%4: raw.append(0)
    doc["buffers"][0]["byteLength"]=len(raw)
    js=json.dumps(doc,separators=(",",":")).encode(); js+=b" "*(-len(js)%4)
    path.write_bytes(struct.pack("<4sII",b"glTF",2,12+8+len(js)+8+len(raw))+struct.pack("<I4s",len(js),b"JSON")+js+struct.pack("<I4s",len(raw),b"BIN\0")+raw)
    return {"texture":"embedded original 128x128 PNG","bytes":path.stat().st_size,"sha256":hashlib.sha256(path.read_bytes()).hexdigest()}

def bounds(mesh):
    points=[p for vs in mesh.groups.values() for p,_ in vs]
    return [[min(p[i] for p in points),max(p[i] for p in points)] for i in range(3)]
def count(mesh): return sum(len(v)//3 for v in mesh.groups.values())
def main():
    out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
    receipt={}
    pairs=[("stadium-arch",high.stadium,stadium),("sky-engine",high.sky,sky),("temple-portal",high.temple,temple),("reactor-core",high.reactor,reactor),("frost-crystal",high.frost,frost),("harbor-crane",high.harbor,harbor)]
    for name,full,coarse in pairs:
        original,low=full(),coarse()
        assert count(low)<count(original)*.8,(name,count(low),count(original))
        key=name+"-low"; path=out/(key+".glb")
        receipt[key]=low.glb("OrbRush_"+key,path)
        receipt[key].update(high_triangles=count(original),reduction=round(1-count(low)/count(original),4),bounds=bounds(low),high_bounds=bounds(original))
    for name,fn,kind in [("transit-kiosk",kiosk,"kiosk"),("temple-relic",relic,"relic"),("utility-station",station,"station")]:
        for suffix,mesh in [("",fn()),("-low",fn(True))]:
            key=name+suffix; path=out/(key+".glb")
            assert count(mesh)>100
            receipt[key]=mesh.glb("OrbRush_"+key,path)
            receipt[key].update(textured(path,kind),bounds=bounds(mesh))
        assert receipt[name+"-low"]["triangles"]<receipt[name]["triangles"]*.9
        receipt[name+"-low"]["high_triangles"]=receipt[name]["triangles"]
        receipt[name+"-low"]["reduction"]=round(1-receipt[name+"-low"]["triangles"]/receipt[name]["triangles"],4)
    (out/"geometry.json").write_text(json.dumps(receipt,indent=2)+"\n")
    print(json.dumps(receipt,indent=2))
if __name__=="__main__": main()
