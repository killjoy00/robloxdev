"""Upload the ten known sounds to the registered Under Pressure creator only.
Zero expected Robux price. Never log credentials or retry a non-idempotent POST.
A ledger is written before polling and after every operation; recover that ledger
before any retry, so a partial upload cannot silently create duplicate assets.
"""
import hashlib, json, os, pathlib, re, time, urllib.request, urllib.error, uuid
ROOT=pathlib.Path(__file__).resolve().parent
LEDGER=pathlib.Path("audio-upload-results.json")
UNIVERSE="10780662763"
PLACE="111700655370661"
BASE="https://apis.roblox.com"
key=os.getenv("ROBLOX_API_KEY","").strip()
result={"revision":"acoustic-v2","universeId":UNIVERSE,"assets":{},"permissions":None,"error":None}
def save():
    LEDGER.write_text(json.dumps(result,indent=2)+"\n")
def fail(msg):
    result["error"]=msg; save(); raise RuntimeError(msg)
save()
if not key: fail("No Roblox API key available to the protected workflow.")
def request(url,method="GET",data=None,content_type=None,auth=True):
    headers={"Accept":"application/json","User-Agent":"UnderPressureAudio/1.0"}
    if auth: headers["x-api-key"]=key
    if content_type: headers["Content-Type"]=content_type
    req=urllib.request.Request(url,data=data,headers=headers,method=method)
    try:
        with urllib.request.urlopen(req,timeout=35) as r:
            return json.load(r)
    except urllib.error.HTTPError as exc:
        raw=exc.read(4096)
        try:
            parsed=json.loads(raw)
            detail=parsed.get("message") or parsed.get("error") or parsed.get("errors") or ""
            detail=str(detail)[:500].replace(key,"[redacted]")
        except Exception:
            detail="Non-JSON error response"
        raise RuntimeError(f"Roblox HTTP {exc.code}: {detail}") from None
def creator():
    registry=json.loads(pathlib.Path("games.json").read_text())
    g=next(x for x in registry["games"] if x["id"]=="under-pressure")
    if str(g["universe_id"])!=UNIVERSE or str(g["place_id"])!=PLACE:
        fail("Registry target changed; refusing upload.")
    # The experience is private/unlisted, so the public games listing can omit it.
    # Resolve the creator and root place from authenticated Open Cloud metadata instead.
    u=request(BASE+"/cloud/v2/universes/"+UNIVERSE)
    if u.get("path")!="universes/"+UNIVERSE or u.get("rootPlace")!="universes/"+UNIVERSE+"/places/"+PLACE:
        fail("Open Cloud universe metadata did not match the exact registered root place.")
    if u.get("user") and not u.get("group"):
        match=re.fullmatch(r"users/(\d+)",str(u["user"]))
        if match: return {"userId":match.group(1)}
    if u.get("group") and not u.get("user"):
        match=re.fullmatch(r"groups/(\d+)",str(u["group"]))
        if match: return {"groupId":match.group(1)}
    fail("Open Cloud returned no unambiguous creator resource path.")
def upload(file,owner):
    name=file.stem
    meta={"assetType":"Audio","displayName":"Deep Trouble Acoustic "+name.replace("-"," ").title(),
          "description":"Under Pressure: Deep Trouble. "+("CC0 Meta Open Sound instrument recording." if file.suffix==".mp3" else "Original short foley."),
          "creationContext":{"creator":owner,"expectedPrice":0}}
    boundary="UP-"+uuid.uuid4().hex
    content="audio/mpeg" if file.suffix==".mp3" else "audio/wav"
    head=f"--{boundary}\r\nContent-Disposition: form-data; name=\"request\"\r\nContent-Type: application/json\r\n\r\n"+json.dumps(meta)+f"\r\n--{boundary}\r\nContent-Disposition: form-data; name=\"fileContent\"; filename=\"{file.name}\"\r\nContent-Type: {content}\r\n\r\n"
    body=head.encode()+file.read_bytes()+f"\r\n--{boundary}--\r\n".encode()
    op=request(BASE+"/assets/v1/assets","POST",body,"multipart/form-data; boundary="+boundary)
    path=op.get("path") or ("operations/"+str(op["operationId"]) if op.get("operationId") else "")
    if not re.fullmatch(r"operations/[A-Za-z0-9_-]+",path):
        fail("Upload returned unexpected operation path.")
    result["assets"][name]={"operation":path};save()
    print("ACOUSTIC_OPERATION",name,path,flush=True)
    for _ in range(24):
        operation=request(BASE+"/assets/v1/"+path)
        if operation.get("done"):
            if operation.get("error"): fail(name+" operation failed: "+str(operation["error"])[:500])
            asset=operation.get("response",{})
            asset_id=str(asset.get("assetId",""))
            if not asset_id.isdigit():
                match=re.search(r"assets/(\d+)",asset.get("path",""))
                asset_id=match.group(1) if match else ""
            if not asset_id.isdigit(): fail(name+" missing asset ID")
            result["assets"][name].update(assetId=asset_id,moderation=asset.get("moderationResult"))
            save(); print("ACOUSTIC_ASSET",name,asset_id,flush=True); return int(asset_id)
        time.sleep(3)
    fail("Operation still pending for "+name+"; inspect the ledger before retry.")
try:
    owner=creator()
    manifest=json.loads((ROOT/"manifest.json").read_text())
    # Independently verify the copied source bytes before any write.
    for item in manifest["assets"]:
        path=ROOT/item["file"]; data=path.read_bytes()
        digest=hashlib.sha1(("blob "+str(len(data))+"\0").encode()+data).hexdigest()
        if digest!=item["sha"]: fail("Source hash mismatch: "+path.name)
    ids=[]
    for item in manifest["assets"]:
        ids.append(upload(ROOT/item["file"],owner))
    payload={"subjectType":"Universe","subjectId":UNIVERSE,"action":"Use","requests":[{"assetId":i,"grantToDependencies":False} for i in ids]}
    perms=request(BASE+"/asset-permissions-api/v1/assets/permissions","PATCH",json.dumps(payload).encode(),"application/json")
    result["permissions"]=perms;save()
    if perms.get("errors"): fail("One or more asset grants were rejected; review ledger before publishing.")
    if set(map(int,perms.get("successAssetIds") or []))!=set(ids): fail("Roblox did not confirm every asset grant.")
    print("ACOUSTIC_COMPLETE",json.dumps({k:v["assetId"] for k,v in result["assets"].items()},separators=(",",":")),flush=True)
except Exception as exc:
    result["error"]=str(exc).replace(key,"[redacted]")[:800];save()
    raise RuntimeError(result["error"]) from None
