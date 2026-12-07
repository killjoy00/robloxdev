#!/usr/bin/env python3
"""Validate actual authored environment GLBs and the approved runtime manifest.
No network calls, asset creation or Roblox runtime execution.
"""
import hashlib
import json
import re
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

root=Path(__file__).resolve().parents[1]
mesh=root/"mesh"
request=json.loads((mesh/"environment-request.json").read_text())
names=request["models"]
assert len(names)==12 and len(set(names))==12
def inspect(path,record):
    data=path.read_bytes()
    assert hashlib.sha256(data).hexdigest()==record["sha256"],path
    magic,version,length=struct.unpack_from("<4sII",data)
    assert magic==b"glTF" and version==2 and length==len(data),path
    jl,jt=struct.unpack_from("<I4s",data,12)
    assert jt==b"JSON"
    doc=json.loads(data[20:20+jl])
    bl,bt=struct.unpack_from("<I4s",data,20+jl)
    assert bt==b"BIN\0" and 28+jl+bl==length
    raw=data[28+jl:]
    assert doc["buffers"][0]["byteLength"]==bl
    for view in doc["bufferViews"]:
        assert view.get("byteOffset",0)+view["byteLength"]<=bl
    def accessor(i,fmt):
        a=doc["accessors"][i]; v=doc["bufferViews"][a["bufferView"]]
        start=v.get("byteOffset",0)+a.get("byteOffset",0)
        size=struct.calcsize(fmt)*a["count"]
        assert start+size<=v.get("byteOffset",0)+v["byteLength"]
        return a,list(struct.iter_unpack(fmt,raw[start:start+size]))
    triangles=0
    for p in doc["meshes"][0]["primitives"]:
        pos,vertices=accessor(p["attributes"]["POSITION"],"<3f")
        norm,_=accessor(p["attributes"]["NORMAL"],"<3f")
        index,indices=accessor(p["indices"],"<I")
        assert pos["count"]==norm["count"] and index["count"]%3==0
        assert all(0<=i[0]<len(vertices) for i in indices)
        triangles+=index["count"]//3
        mat=doc["materials"][p["material"]]["pbrMetallicRoughness"]
        if "baseColorTexture" in mat:
            uv,_=accessor(p["attributes"]["TEXCOORD_0"],"<2f")
            assert uv["count"]==pos["count"]
    assert triangles==record["triangles"] and 100<triangles<=6000
    if record.get("texture"):
        assert len(doc["images"])==1 and doc["images"][0]["mimeType"]=="image/png"
        view=doc["bufferViews"][doc["images"][0]["bufferView"]]
        png=raw[view["byteOffset"]:view["byteOffset"]+view["byteLength"]]
        assert png[:8]==b"\x89PNG\r\n\x1a\n"
        assert struct.unpack_from(">II",png,16)==(128,128)
    return triangles

with tempfile.TemporaryDirectory() as tmp:
    path=Path(tmp)
    subprocess.run([sys.executable,str(mesh/"environment_kit.py"),str(path)],check=True,stdout=subprocess.DEVNULL)
    records=json.loads((path/"geometry.json").read_text())
    assert set(records)==set(names)
    for name in names:
        triangles=inspect(path/(name+".glb"),records[name])
        print("ORB_ENVIRONMENT_GEOMETRY",name,triangles,records[name].get("reduction","high"),records[name]["sha256"])
    source=(root/"src/server/ImportedModels.luau").read_text()
    runtime=re.search(r"M\.EnvironmentIDs=\{([^}]*)\}",source)
    assert runtime,"missing explicit environment manifest"
    ids=dict(re.findall(r'\["([^"]+)"\]\s*=\s*(\d+)',runtime[1]))
    receipt_path=mesh/"environment-receipt.json"
    if not receipt_path.exists():
        assert not ids,"unverified runtime asset IDs"
        print("ORB_ENVIRONMENT_RECEIPT_PENDING: geometry validated, runtime IDs intentionally disabled")
    else:
        receipt=json.loads(receipt_path.read_text())
        models=receipt["models"]
        assert set(models)==set(names)==set(ids)
        assert len(set(ids.values()))==len(names)
        for name,asset in models.items():
            assert asset["moderation"]=="Approved",name
            assert str(asset["asset_id"])==ids[name],name
            assert asset["triangles"]==records[name]["triangles"],name
            assert asset["sha256"]==records[name]["sha256"],name
        print("ORB_ENVIRONMENT_RECEIPT_PASS",len(ids),receipt["workflow_run"])
print("ORB_ENVIRONMENT_GLB_VALIDATION_PASS",len(names))
