#!/usr/bin/env python3
"""Orthographic offline preview of the actual original mesh geometry.
Not a Roblox renderer or gameplay screenshot. No external images.
"""
import math
import sys
from pathlib import Path
from html import escape
from generate import MATERIALS
import signature_kit as kit
import scene_kit as scene

def dot(a,b): return sum(x*y for x,y in zip(a,b))
def cross(a,b): return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def unit(v):
    d=math.sqrt(dot(v,v))
    return tuple(x/d for x in v)
def triangles(mesh):
    for mat,vertices in mesh.groups.items():
        for i in range(0,len(vertices),3):
            yield mat,[v[0] for v in vertices[i:i+3]],vertices[i][1]
def fitted(mesh,center,width,height):
    tris=list(triangles(mesh))
    pts=[p for _,points,_ in tris for p in points]
    lo=[min(p[i] for p in pts) for i in range(3)]
    hi=[max(p[i] for p in pts) for i in range(3)]
    scale=min(width/max(hi[0]-lo[0],hi[2]-lo[2]),height/(hi[1]-lo[1]))
    mid=[(lo[i]+hi[i])/2 for i in range(3)]
    return [(mat,[tuple(center[i]+(p[i]-mid[i])*scale for i in range(3)) for p in points],normal) for mat,points,normal in tris]
def runner():
    out=fitted(scene.helmet(),(0,1.7,0),1.65,1.4)+fitted(scene.armor(),(0,.1,0),2.1,1.8)
    for side in (-1,1):
        out+=fitted(kit.shoulder(),(side*1.24,.64,0),.92,.70)
        out+=fitted(kit.upper_arm(),(side*1.24,.21,0),.70,.84)
        out+=fitted(kit.gauntlet(),(side*1.24,-.63,0),.82,.82)
        out+=fitted(kit.thigh(),(side*.54,-1.07,0),.78,.98)
        out+=fitted(kit.shin(),(side*.54,-2.08,0),.82,.96)
        out+=fitted(kit.boot(),(side*.54,-2.80,-.10),1.22,.53)
    return out
def panel(tris,title,sub,x,y,w,h,cam):
    direction=unit(cam); right=unit(cross(direction,(0,1,0))); up=unit(cross(right,direction))
    projected=[(mat,[(dot(p,right),dot(p,up),dot(p,direction)) for p in pts],normal) for mat,pts,normal in tris]
    points=[p for _,pts,_ in projected for p in pts]
    bounds=[min(p[0] for p in points),max(p[0] for p in points),min(p[1] for p in points),max(p[1] for p in points)]
    scale=min((w-42)/max(.001,bounds[1]-bounds[0]),(h-72)/max(.001,bounds[3]-bounds[2]))
    cx=x+w/2-(bounds[0]+bounds[1])/2*scale
    cy=y+(h-48)/2+(bounds[2]+bounds[3])/2*scale
    light=unit((-.6,1,-.7))
    svg=[f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="14" fill="#16283d" stroke="#375774"/>']
    for mat,pts,normal in sorted(projected,key=lambda t:sum(p[2] for p in t[1])/3):
        raw=MATERIALS[mat]["pbrMetallicRoughness"]["baseColorFactor"][:3]
        shade=.56+.44*max(0,dot(normal,light))
        color="#"+"".join(f"{max(0,min(255,round((c*shade)**.6*255))):02x}" for c in raw)
        coords=" ".join(f"{cx+px*scale:.2f},{cy-py*scale:.2f}" for px,py,_ in pts)
        svg.append(f'<polygon points="{coords}" fill="{color}" stroke="{color}" stroke-width=".32"/>')
    svg.append(f'<text x="{x+14}" y="{y+h-29}" fill="#f4f9ff" font-family="DejaVu Sans" font-size="18" font-weight="bold">{escape(title)}</text>')
    svg.append(f'<text x="{x+14}" y="{y+h-10}" fill="#a9c4d8" font-family="DejaVu Sans" font-size="12">{escape(sub)}</text>')
    return "\n".join(svg)
def main():
    items=[("Shoulder shell",kit.shoulder),("Upper arm",kit.upper_arm),("Gauntlet",kit.gauntlet),("Thigh armor",kit.thigh),("Shin armor",kit.shin),("Runner boot",kit.boot),("Vault receiver",kit.receiver),("Arcade gateway",kit.gateway)]
    W,H=1600,1120
    parts=[f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">','<rect width="1600" height="1120" fill="#0a1424"/>','<text x="32" y="46" fill="#42e6ff" font-family="DejaVu Sans" font-size="28" font-weight="bold">ORB RUSH / SIGNATURE ART</text>','<text x="32" y="73" fill="#b9cddd" font-family="DejaVu Sans" font-size="16">Offline geometry review · actual original mesh source · not a Roblox screenshot</text>']
    r=runner()
    parts.append(panel(r,"Articulated runner / front","Neutral assembled source geometry",32,98,755,410,(4,2.8,-7)))
    parts.append(panel(r,"Articulated runner / rear","Neutral assembled source geometry",813,98,755,410,(-4,2.8,7)))
    for i,(name,fn) in enumerate(items):
        tri=list(triangles(fn()))
        assert 100<len(tri)<=6000
        parts.append(panel(tri,name,f"{len(tri)} triangles · original geometry",32+(i%4)*390,530+(i//4)*278,366,258,(4,3,-7)))
    parts.append("</svg>")
    out=Path(sys.argv[1]);out.write_text("\n".join(parts))
    print("ORB_SIGNATURE_PREVIEW",len(r),"runner triangles",out.stat().st_size,"SVG bytes")
if __name__=="__main__": main()
