#!/usr/bin/env python3
"""Generate native flag questions and bounded rectangular pixel art from the reviewed snapshot."""
import csv, io, json, pathlib, subprocess, sys
from collections import Counter
from PIL import Image
SOURCE="29fd0b9e953db0bf1ec4a52e46f53f8b6f1da7f5"
ROOT=pathlib.Path(__file__).resolve().parents[1]
def lua(v): return json.dumps(v,ensure_ascii=False)
def git_bytes(repo,path):
    return subprocess.check_output(["git","-C",str(repo),"show",f"{SOURCE}:{path}"])
def pixels(raw):
    img=Image.open(io.BytesIO(raw)).convert("RGBA")
    img.thumbnail((96,64),Image.Resampling.LANCZOS)
    bg=Image.new("RGBA",img.size,(246,248,251,255));bg.alpha_composite(img)
    rgb=bg.convert("RGB").quantize(colors=32).convert("RGB")
    w,h=rgb.size
    data=rgb.load()
    active={};rects=[]
    for y in range(h):
        new={}
        x=0
        while x<w:
            color=data[x,y];end=x+1
            while end<w and data[end,y]==color: end+=1
            key=(x,end-x,*color)
            rect=active.pop(key,None)
            if rect is None: rect=[x,y,end-x,1,*color]
            else: rect[3]+=1
            new[key]=rect;x=end
        rects.extend(active.values());active=new
    rects.extend(active.values())
    assert sum(r[2]*r[3] for r in rects)==w*h and 0<len(rects)<=6144
    return w,h,rects
def main():
    repo=pathlib.Path(sys.argv[1])
    assert subprocess.check_output(["git","-C",str(repo),"rev-parse","HEAD"],text=True).strip()==SOURCE
    rows=list(csv.DictReader(io.StringIO(git_bytes(repo,"QuestionReview.csv").decode("utf-8-sig"))))
    selected=[r for r in rows if r["category"]=="World Flags"]
    assert len(rows)==5001 and len(selected)==241
    assert Counter(r["difficulty"].lower() for r in selected)=={"easy":51,"medium":91,"hard":99}
    keys=set();ids=set();questions=[];art=[]
    for r in selected:
        key=r["visual"]
        assert len(key)==7 and key.startswith("flag-") and key[5:].isalpha() and key not in keys
        assert r["id"] not in ids
        keys.add(key);ids.add(r["id"])
        opts=[r["answer_"+a] for a in "abcd"]
        assert len(set(opts))==4 and r["correct_answer"] in opts
        w,h,rects=pixels(git_bytes(repo,f"EZTriviaApp/Assets.xcassets/Flags/{key}.imageset/{key}.png"))
        art.append(f"[{lua(key)}]={{w={w},h={h},rects={{"+",".join("{"+",".join(map(str,t))+"}" for t in rects)+"}}")
        questions.append("{"+",".join([lua(r["id"]),lua(r["difficulty"].lower()),lua(r["prompt"]),"{"+",".join(map(lua,opts))+"}",str(opts.index(r["correct_answer"])+1),lua(r["explanation"]),lua(key)])+"}")
    (ROOT/"src/server/Questions/WorldFlags.luau").write_text("-- Generated from "+SOURCE+"\nreturn {name=\"World Flags\",questions={\n"+",\n".join(questions)+"\n}}\n",encoding="utf-8")
    (ROOT/"src/server/FlagPixels.luau").write_text("-- Generated from original reviewed artwork at "+SOURCE+"\nreturn {\n"+",\n".join(art)+"\n}\n",encoding="utf-8")
    print("Verified and generated 241 flags and 241 questions from",SOURCE)
if __name__=="__main__": main()
