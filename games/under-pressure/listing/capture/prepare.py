#!/usr/bin/env python3
"""Prepare local-only real Roblox Studio playtest places from revision 24.
No fake frames, changed scores, scripted results, or live data-store calls.
"""
import argparse, pathlib, shutil, hashlib, json, subprocess

REVISION="24"
SOURCE="45d1c603ebfaaba770b3d021120df49f5374e985"
def replace_one(text, old, new):
    if text.count(old)!=1: raise ValueError("Published source anchor changed: "+old[:90])
    return text.replace(old,new,1)

def prepare(src,dst,mode):
    if dst.exists(): raise FileExistsError(dst)
    shutil.copytree(src,dst,ignore=shutil.ignore_patterns("listing","audio","tests","*.rbxl","*.rbxlx"))
    main=dst/"src/server/Main.server.luau"
    profiles=dst/"src/server/Profiles.luau"
    original=main.read_text()
    guard='assert(game:GetService("RunService"):IsStudio() and game.PlaceId==0,"Local capture only; never publish this place")\n'
    patched=guard+original
    if mode=="expedition":
        patched=replace_one(patched,"local expedition,ticketStatus=Harbor.ticket()",'local expedition,ticketStatus={mode="practice",ids={},ship="classic"},"studio-capture"')
        patched=replace_one(patched," if expedition and not table.find(expedition.ids,id)", " if expedition and #expedition.ids==0 then table.insert(expedition.ids,id) end\n if expedition and not table.find(expedition.ids,id)")
    main.write_text(patched)
    p=profiles.read_text()
    p=replace_one(p,'local DS=game:GetService("DataStoreService")\nlocal store=DS:GetDataStore("UnderPressureProfiles_v1")',guard+'local memory={}')
    p=replace_one(p,' local ok,data=pcall(function()return store:GetAsync("player:"..id)end)\n return unlock(Ledger.normalize(ok and data or nil)),ok',' return unlock(Ledger.normalize(memory[id])),true')
    p=replace_one(p,' local ok,data=pcall(function()return store:UpdateAsync("player:"..id,function(old)return P.apply(old,record,look,at)end)end)\n return ok and unlock(Ledger.normalize(data)) or nil,ok',' memory[id]=P.apply(memory[id],record,look,at)\n return unlock(Ledger.normalize(memory[id])),true')
    profiles.write_text(p)
    # All gameplay, client rendering, art, audio, scoring, timing and hazard
    # modules are byte-for-byte identical to the reviewed published revision.
    differences=[]
    for source in sorted((src/"src").rglob("*.luau")):
        rel=source.relative_to(src)
        if source.read_bytes()!=(dst/rel).read_bytes(): differences.append(str(rel))
    if sorted(differences)!=["src/server/Main.server.luau","src/server/Profiles.luau"]:
        raise AssertionError(differences)
    return {"mode":mode,"changed_files":differences,"live_data":False,"publish_allowed":False}

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("repo",type=pathlib.Path)
    parser.add_argument("output",type=pathlib.Path)
    parser.add_argument("--rojo",default="rojo")
    args=parser.parse_args()
    repo=args.repo.resolve();out=args.output.resolve()
    if subprocess.check_output(["git","-C",str(repo),"rev-parse","HEAD"],text=True).strip()!=SOURCE:
        raise SystemExit("Use exact published source commit "+SOURCE)
    src=repo/"games/under-pressure";out.mkdir(parents=True,exist_ok=True)
    result={"revision":REVISION,"source_sha":SOURCE,"places":[],"capture_status":"NOT_RECORDED","provenance":"Real engine playtest only. Isolated bootstrap and ephemeral profile storage."}
    import tempfile
    with tempfile.TemporaryDirectory() as temp:
        for mode in ("harbor","expedition"):
            dst=pathlib.Path(temp)/mode
            entry=prepare(src,dst,mode)
            for script in sorted((dst/"src").rglob("*.luau")):
                subprocess.run(["luau-compile",str(script)],stdout=subprocess.DEVNULL,check=True)
            target=out/("deep-trouble-"+mode+"-LOCAL-ONLY.rbxl")
            subprocess.run([args.rojo,"build",str(dst/"default.project.json"),"--output",str(target)],check=True)
            entry["file"]=target.name
            entry["sha256"]=hashlib.sha256(target.read_bytes()).hexdigest()
            result["places"].append(entry)
    (out/"capture-provenance.json").write_text(json.dumps(result,indent=2)+"\n")
    print("DT_CAPTURE_KIT_READY",REVISION,SOURCE)
if __name__=="__main__":main()
