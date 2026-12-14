"""Owner-authorized one-time Orb Rush discovery media release. No place publish."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import time
from urllib.parse import quote

ROOT = Path(__file__).resolve().parent
REPO = ROOT.parents[3]
MANIFEST = json.loads((ROOT / "manifest.json").read_text())
REQUEST = json.loads((ROOT / "release-request.json").read_text())
U, P = "10780662936", "130425295935465"
BRANCH = "refs/heads/orb-rush/discovery-media-20261214"
OUT = Path("orb-discovery-receipts")
API = "https://apis.roblox.com"
HOME = "/thumbnail-personalization-api/v1/universes/" + U
ASSET = "/assets/v1/assets/"
NUM = re.compile(r"[1-9][0-9]*\Z")
TOKEN = re.compile(r"[A-Za-z0-9_.-]{1,2048}\Z")
OP = re.compile(r"operations/[A-Za-z0-9_.-]+\Z")

def require(ok, message):
    if not ok:
        raise RuntimeError(message)

def save(name, value):
    OUT.mkdir(exist_ok=True)
    (OUT / (name + ".json")).write_text(json.dumps(value, indent=2) + "\n")

def validate():
    from PIL import Image
    require((MANIFEST["universe_id"], MANIFEST["place_id"]) == (U, P), "manifest target")
    require(REQUEST == {
        "release_id": "orb-rush-discovery-20261214", "universe_id": U, "place_id": P,
        "mode": "media-only", "authorized": True, "allow_spending": False,
        "change_visibility": False, "publish_place": False, "allow_replace_existing": False
    }, "unexpected release request")
    registry = json.loads((REPO / "games.json").read_text())
    games = [g for g in registry["games"] if g["id"] == "orb-rush"]
    require(len(games) == 1 and (games[0]["universe_id"], games[0]["place_id"]) == (U,P), "registry target")
    items = MANIFEST["assets"]
    require([a["file"] for a in items] == ["icon.png", "neon-stadium.jpg", "sky-circuit.jpg",
        "lost-temple.jpg", "reactor-core.jpg", "frost-station.jpg", "sunset-harbor.jpg",
        "primary-a.jpg", "primary-b.jpg", "primary-c.jpg"], "wrong files/order")
    require([a["role"] for a in items] == ["icon"] + ["gallery"]*6 + ["home"]*3, "wrong placements")
    for a in items:
        data = (ROOT / a["file"]).read_bytes()
        require(len(data) == a["bytes"] and len(data) < 3_000_000, "bad file size " + a["file"])
        require(hashlib.sha256(data).hexdigest() == a["sha256"], "sha256 mismatch " + a["file"])
        require(hashlib.sha1(("blob %d\0" % len(data)).encode() + data).hexdigest() == a["git_blob"], "git blob mismatch")
        with Image.open(ROOT / a["file"]) as im:
            require(im.format == ("PNG" if a["role"] == "icon" else "JPEG"), "bad format")
            require(im.size == (a["width"], a["height"]) == ((512,512) if a["role"] == "icon" else (1920,1080)), "bad dimensions")
            im.verify()
    print("ORB_DISCOVERY_EXACT_BYTES_VALIDATED 10/10", flush=True)

def api(method, path, tag, **kw):
    import requests
    require(path.startswith("/") and not path.startswith("//"), "invalid API path")
    response = requests.request(method, API + path, headers={"x-api-key": os.environ["ROBLOX_API_KEY"]},
                                timeout=(12, 45), allow_redirects=False, **kw)
    try:
        value = response.json()
    except ValueError:
        value = {"status": response.status_code, "non_json_response": response.text[:300]}
    save(tag, value)
    require(200 <= response.status_code < 300, f"{tag}: Roblox HTTP {response.status_code}: {str(value)[:400]}")
    return value

def identifier(v):
    value = str(v)
    require(NUM.fullmatch(value) is not None, "invalid asset ID")
    return value

def finish(op, tag):
    require(isinstance(op, str) and OP.fullmatch(op) is not None, "invalid asset operation")
    for _ in range(35):
        value = api("GET", "/assets/v1/" + op, tag)
        if value.get("done") is True:
            require(not value.get("error"), tag + ": asset operation error " + str(value.get("error")))
            return value.get("response", {})
        time.sleep(2)
    raise RuntimeError(tag + ": asset operation timed out; use receipt to recover, do not re-upload")

def listing(creator):
    before = api("GET", ASSET + P + "?readMask=icon,previews", "listing-before")
    require(not before.get("icon") and before.get("previews") == [], "existing listing media; no destructive replacement")
    operations = {}
    for a in MANIFEST["assets"]:
        if a["role"] == "home":
            continue
        file = a["file"]
        request = {"assetType":"Image","displayName":"Orb Rush Discovery " + Path(file).stem,
                   "description":"Original illustrated promotional artwork, not a gameplay screenshot.",
                   "creationContext":{"creator":creator,"assetPrivacy":"OpenUse","expectedPrice":0}}
        with (ROOT / file).open("rb") as content:
            v = api("POST", "/assets/v1/assets", file+"-upload", files={
                "request": (None, json.dumps(request), "application/json"),
                "fileContent": (file, content, "image/png" if file.endswith(".png") else "image/jpeg")
            })
        op = v.get("path")
        require(isinstance(op, str) and OP.fullmatch(op) is not None, "unexpected upload response")
        operations[file] = op
        save("listing-operations", operations)
    ids = {}
    for file, op in operations.items():
        value = finish(op, file+"-operation")
        ids[file] = {"id": identifier(value.get("assetId")), "moderation": value.get("moderationResult",{}).get("moderationState","unknown")}
        save("listing-images", ids)
        print("ORB_DISCOVERY_IMAGE", file, ids[file]["id"], ids[file]["moderation"], flush=True)
    require(len(ids) == 7 and len({v["id"] for v in ids.values()}) == 7, "unexpected asset IDs")
    for _ in range(15):
        for file, row in ids.items():
            if row["moderation"] == "Approved":
                continue
            v = api("GET", ASSET + row["id"], file+"-readback")
            row["moderation"] = v.get("moderationResult", {}).get("moderationState", "unknown")
        save("listing-images", ids)
        if all(v["moderation"] == "Approved" for v in ids.values()):
            break
        time.sleep(5)
    approved = [f for f,v in ids.items() if v["moderation"] == "Approved"]
    print("ORB_DISCOVERY_APPROVED", len(approved), "of 7", flush=True)
    # Preserve an earlier state if a different agent has changed it in the interim.
    current = api("GET", ASSET + P + "?readMask=icon,previews", "listing-before-write")
    require(current.get("icon") == before.get("icon") and current.get("previews") == before.get("previews"), "concurrent listing modification")
    patch = {"assetId":P}
    fields = []
    if "icon.png" in approved:
        patch["icon"] = "assets/" + ids["icon.png"]["id"]
        fields.append("icon")
    gallery = [a for a in MANIFEST["assets"] if a["role"] == "gallery" and a["file"] in approved]
    if gallery:
        patch["previews"] = [{"asset":"assets/"+ids[a["file"]]["id"],"altText":a["alt"]} for a in gallery]
        fields.append("previews")
    if fields:
        value = api("PATCH", ASSET + P + "?updateMask=" + ",".join(fields), "listing-patch",
                    files={"request":(None,json.dumps(patch),"application/json")})
        if isinstance(value.get("path"), str) and OP.fullmatch(value["path"]):
            finish(value["path"], "listing-patch-operation")
        after = api("GET", ASSET+P+"?readMask=icon,previews", "listing-after")
        require(all(after.get(f)==patch[f] for f in fields), "listing assignment readback mismatch")
    save("listing-result", {"assigned":fields, "approved":approved, "images":ids, "requested":patch})
    print("ORB_DISCOVERY_LISTING_READBACK", json.dumps({"assigned":fields,"approved":approved}), flush=True)
    require(len(approved) == 7, "moderation incomplete; retain uploaded IDs for readback-only recovery")

def homepage():
    before = api("GET", HOME+"/thumbnails", "home-before")
    active_before = api("GET", HOME+"/personalization?status=Active", "home-active-before")
    require(before.get("homepageThumbnails") == [] and not before.get("nextCursor") and active_before.get("personalizedConfigs") == [], "existing homepage media/config; preserve it")
    ids = {}
    for a in MANIFEST["assets"]:
        if a["role"] != "home":
            continue
        file = a["file"]
        with (ROOT/file).open("rb") as content:
            v = api("POST", HOME+"/thumbnails/uploads", file+"-upload",
                    files={"files":(file,content,"image/jpeg")})
        op = v.get("fileToOperationIdDict",{}).get(file)
        require(isinstance(op,str) and TOKEN.fullmatch(op) is not None, "unexpected homepage upload token")
        found = None
        for _ in range(35):
            v = api("GET", HOME+"/thumbnails/uploads/status", file+"-status", params={"operationIds":op})
            values = v.get("uploadThumbnailStatusDict",{})
            item = values.get(op)
            if item is None and len(values)==1:
                item = next(iter(values.values()))
            if v.get("uploadStatus") in ("Finished",2) and item and item.get("homepageThumbnailId"):
                found = item
                break
            time.sleep(2)
        require(found is not None, file+" homepage operation not finished; retain operation receipt")
        hid = str(found["homepageThumbnailId"])
        require(TOKEN.fullmatch(hid) is not None, "unexpected homepage ID")
        ids[file] = hid
        save("home-ids", ids)
        print("ORB_DISCOVERY_HOME_UPLOADED", file, hid, flush=True)
    require(len(ids)==3 and len(set(ids.values()))==3, "homepage distinct IDs")
    desired = set(ids.values())
    for _ in range(15):
        actual = api("GET", HOME+"/thumbnails", "home-after")
        rows = actual.get("homepageThumbnails",[])
        uploaded = {str(x.get("homepageThumbnailId")):x for x in rows}
        require(not set(uploaded)-desired and not actual.get("nextCursor"), "concurrent homepage change")
        if all(uploaded.get(h,{}).get("moderationStatus")=="Approved" for h in desired):
            break
        time.sleep(5)
    require(all(uploaded.get(h,{}).get("moderationStatus")=="Approved" for h in desired), "homepage moderation pending; preserve uploaded IDs")
    current = api("GET", HOME+"/personalization?status=Active", "home-active-before-write")
    require(current.get("personalizedConfigs")==[], "existing active configuration; no stat reset")
    api("POST", HOME+"/personalization/create", "home-config-create", json={"homepageThumbnailIds":list(ids.values())})
    active = api("GET", HOME+"/personalization?status=Active", "home-active-after")
    after = api("GET", HOME+"/thumbnails", "home-final")
    configs = active.get("personalizedConfigs",[])
    require(len(configs)==1, "expected one active config")
    config = configs[0]
    nested = {str(v.get("homepageThumbnailId")) for v in config.get("thumbnails",[]) if v.get("personalizedThumbnailStatus")=="Active" and v.get("homepageThumbnailStatus")=="Active"}
    simple = set(map(str,config.get("homepageThumbnailIds",[])))
    flags = {str(v.get("homepageThumbnailId")) for v in after.get("homepageThumbnails",[]) if v.get("personalizedConfigStatus")=="Active" and v.get("moderationStatus")=="Approved"}
    require((nested==desired or simple==desired) and flags==desired, "homepage active set readback mismatch")
    save("home-result",{"ids":ids,"configuration":config.get("id"),"active":sorted(flags)})
    print("ORB_DISCOVERY_HOME_ACTIVE_VERIFIED", json.dumps(ids), flush=True)

def release(mode):
    require(os.environ.get("GITHUB_REPOSITORY")=="killjoy00/robloxdev", "unexpected repository")
    require(os.environ.get("GITHUB_REF")==BRANCH and os.environ.get("GITHUB_EVENT_NAME")=="push" and os.environ.get("GITHUB_RUN_ATTEMPT")=="1", "release is one-time owner-authorized branch push, not PR or retry")
    require(bool(os.environ.get("ROBLOX_API_KEY")), "existing repository publishing credential unavailable")
    target=api("GET","/cloud/v2/universes/"+U,"target")
    require(target.get("path")=="universes/"+U and target.get("rootPlace")=="universes/"+U+"/places/"+P, "incorrect destination")
    user=target.get("user","")
    group=target.get("group","")
    if re.fullmatch(r"users/[1-9][0-9]*",user):
        creator={"userId":user.split("/")[1]}
    elif re.fullmatch(r"groups/[1-9][0-9]*",group):
        creator={"groupId":group.split("/")[1]}
    else:
        raise RuntimeError("unverified owner")
    require(creator=={"userId":"12104911066"}, "owner differs from preflight")
    if mode=="listing":
        listing(creator)
    else:
        homepage()
    final=api("GET","/cloud/v2/universes/"+U,"target-after")
    require(final.get("visibility")==target.get("visibility") and final.get("rootPlace")==target.get("rootPlace"), "unexpected visibility or root place change")

if __name__ == "__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("mode",choices=["validate","listing","home"])
    args=parser.parse_args()
    validate()
    if args.mode!="validate":
        release(args.mode)
