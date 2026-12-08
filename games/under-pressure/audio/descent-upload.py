"""Create one original seamless motor/water loop and one gentle sonar cue.
Only exact Deep Trouble creator/universe, expectedPrice=0, no duplicate POST retry.
No credentials or user data in generated artifacts.
"""
import json,os,math,struct,wave,hashlib,pathlib,urllib.request,urllib.error,uuid,re,time
U="10780662763";P="111700655370661";BASE="https://apis.roblox.com"
K=os.environ.get("ROBLOX_API_KEY","").strip()
out=pathlib.Path("descent-audio");out.mkdir(exist_ok=True)
ledger={"universe":U,"place":P,"expected_price":0,"assets":{}}
def save(): (out/"ledger.json").write_text(json.dumps(ledger,indent=2)+"\n")
def request(path,method="GET",body=None,ctype=None):
    assert path.startswith("/")
    h={"x-api-key":K,"Accept":"application/json","User-Agent":"DeepTroubleDescentAudio/1"}
    if ctype:h["Content-Type"]=ctype
    try:
        with urllib.request.urlopen(urllib.request.Request(BASE+path,data=body,headers=h,method=method),timeout=35) as r:return json.load(r)
    except urllib.error.HTTPError as e:raise RuntimeError("Roblox HTTP "+str(e.code)) from None
def tone(path,seconds,func):
    rate=24000;n=int(rate*seconds)
    data=bytearray()
    for i in range(n):
        t=i/rate;x=func(t,seconds)
        data.extend(struct.pack("<h",round(max(-.8,min(.8,x))*32767)))
    with wave.open(str(path),"wb") as w:w.setnchannels(1);w.setsampwidth(2);w.setframerate(rate);w.writeframes(data)
    return hashlib.sha256(path.read_bytes()).hexdigest()
def motor(t,d):
    # All components complete whole cycles at the loop boundary.
    # Low mechanical harmonics and slowly beating, band-limited water wash.
    w=2*math.pi*t
    mech=(math.sin(w*47)*.48+math.sin(w*94)*.17+math.sin(w*141)*.07)*(1+.11*math.sin(w*.5))
    wash=sum(math.sin(w*(73+i*3.25)+i*2.399)/(i+6) for i in range(20))*.055
    return .42*(mech+wash)
def sonar(t,d):
    env=min(1,t/.04)*math.exp(-t*6)*(1-t/d)**2
    return .25*env*(math.sin(2*math.pi*(440*t-22*t*t))+.18*math.sin(2*math.pi*884*t))
def upload(path,owner,sha):
    name=path.stem
    meta={"assetType":"Audio","displayName":"Deep Trouble "+name.title(),"description":"Original synthesized submarine ambience. No third-party samples.","creationContext":{"creator":owner,"expectedPrice":0}}
    boundary="DT-"+uuid.uuid4().hex
    head=f"--{boundary}\r\nContent-Disposition: form-data; name=\"request\"\r\nContent-Type: application/json\r\n\r\n"+json.dumps(meta)+f"\r\n--{boundary}\r\nContent-Disposition: form-data; name=\"fileContent\"; filename=\"{path.name}\"\r\nContent-Type: audio/wav\r\n\r\n"
    ledger["assets"][name]={"sha256":sha,"status":"post_attempted"};save()
    op=request("/assets/v1/assets","POST",head.encode()+path.read_bytes()+f"\r\n--{boundary}--\r\n".encode(),"multipart/form-data; boundary="+boundary)
    p=op.get("path") or ("operations/"+str(op.get("operationId","")))
    assert re.fullmatch(r"operations/[A-Za-z0-9_-]+",p)
    ledger["assets"][name]["operation"]=p;save()
    for _ in range(30):
        v=request("/assets/v1/"+p)
        if v.get("done"):
            if v.get("error"):raise RuntimeError(name+" asset upload failed")
            a=v.get("response",{});aid=str(a.get("assetId",""))
            if not aid.isdigit():
                m=re.search(r"assets/(\d+)",str(a.get("path","")));aid=m.group(1) if m else ""
            assert aid.isdigit()
            ledger["assets"][name].update(assetId=aid,moderation=a.get("moderationResult"),status="created");save()
            return int(aid)
        time.sleep(3)
    raise RuntimeError("Pending operation; inspect ledger, do not repeat upload")
try:
    assert K,"No existing Roblox asset credential"
    g=next(x for x in json.loads(pathlib.Path("games.json").read_text())["games"] if x["id"]=="under-pressure")
    assert str(g["universe_id"])==U and str(g["place_id"])==P
    u=request("/cloud/v2/universes/"+U)
    assert u.get("path")=="universes/"+U and u.get("rootPlace")=="universes/"+U+"/places/"+P
    assert bool(u.get("user"))!=bool(u.get("group"))
    owner={"userId":re.fullmatch(r"users/(\d+)",u["user"]).group(1)} if u.get("user") else {"groupId":re.fullmatch(r"groups/(\d+)",u["group"]).group(1)}
    save()
    files=[(out/"motor.wav",4,motor),(out/"sonar.wav",1.0,sonar)]
    ids=[upload(p,owner,tone(p,d,fn)) for p,d,fn in files]
    payload={"subjectType":"Universe","subjectId":U,"action":"Use","requests":[{"assetId":x,"grantToDependencies":False} for x in ids]}
    perm=request("/asset-permissions-api/v1/assets/permissions","PATCH",json.dumps(payload).encode(),"application/json")
    assert not perm.get("errors") and set(map(int,perm.get("successAssetIds",[])))==set(ids)
    ledger["permission_verified"]=True;save()
    print("DESCENT_AUDIO_READY "+json.dumps(ledger))
except Exception as e:
    ledger["error"]=str(e).replace(K,"[redacted]") if K else str(e);save();raise
