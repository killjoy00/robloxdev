#!/usr/bin/env python3
"""Ensure original trial art and runtime manifest match the approved receipts."""
import hashlib,json,re,struct,subprocess,sys,tempfile
from pathlib import Path
root=Path(__file__).resolve().parents[1]
mesh=root/"mesh"
receipt=json.loads((mesh/"clarity-receipt.json").read_text())
request=json.loads((mesh/"clarity-request.json").read_text())
manifest=re.search(r"M\.ClarityIDs=\{([^}]*)\}",(root/"src/server/ImportedModels.luau").read_text())
ids=dict(re.findall(r'\["([^"]+)"\]\s*=\s*(\d+)',manifest[1]))
models=receipt["models"]
assert set(ids)==set(models)==set(request["models"]) and len(ids)==3
assert len(set(ids.values()))==3
with tempfile.TemporaryDirectory() as tmp:
    path=Path(tmp)
    subprocess.run([sys.executable,str(mesh/"clarity_kit.py"),str(path)],check=True,stdout=subprocess.DEVNULL)
    records=json.loads((path/"geometry.json").read_text())
    assert set(records)==set(models)
    for name,model in models.items():
        data=(path/(name+".glb")).read_bytes()
        assert model["moderation"]=="Approved" and model["asset_id"]==ids[name]
        assert hashlib.sha256(data).hexdigest()==model["sha256"]==records[name]["sha256"]
        assert model["triangles"]==records[name]["triangles"]
        magic,version,size=struct.unpack_from("<4sII",data)
        assert (magic,version,size)==(b"glTF",2,len(data))
        jl,jt=struct.unpack_from("<I4s",data,12)
        assert jt==b"JSON"
        doc=json.loads(data[20:20+jl])
        bl,bt=struct.unpack_from("<I4s",data,20+jl)
        assert bt==b"BIN\0" and 28+jl+bl==size
        for view in doc["bufferViews"]:
            assert view.get("byteOffset",0)+view["byteLength"]<=bl
        total=0
        for p in doc["meshes"][0]["primitives"]:
            pos=doc["accessors"][p["attributes"]["POSITION"]]
            norm=doc["accessors"][p["attributes"]["NORMAL"]]
            ind=doc["accessors"][p["indices"]]
            assert pos["count"]==norm["count"] and ind["count"]%3==0
            assert ind["max"][0]<pos["count"] and ind["min"][0]>=0
            total+=ind["count"]//3
        assert total==model["triangles"]
        print("ORB_CLARITY_MODEL",name,total,ids[name])
print("ORB_CLARITY_RECEIPT_PASS",len(ids),receipt["workflow_run"])
