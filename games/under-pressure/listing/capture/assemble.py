#!/usr/bin/env python3
"""Cut and concatenate authentic captured gameplay clips; never synthesize frames."""
import argparse, hashlib, json, pathlib, subprocess, tempfile
def probe(path):
    return json.loads(subprocess.check_output(["ffprobe","-v","error","-show_streams","-show_format","-of","json",str(path)],text=True))
def run(args):
    subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-nostdin","-y",*args],check=True)
def main():
    p=argparse.ArgumentParser()
    p.add_argument("manifest",type=pathlib.Path);p.add_argument("output",type=pathlib.Path)
    a=p.parse_args();m=json.loads(a.manifest.read_text());out=a.output.resolve()
    if m.get("capture_source")!="Roblox Studio actual playtest" or m.get("revision")!=24 or m.get("source_sha")!="45d1c603ebfaaba770b3d021120df49f5374e985":
        raise SystemExit("Missing exact authentic recording provenance")
    root=a.manifest.resolve().parent
    segments=m["segments"];total=sum(float(s["duration"]) for s in segments)
    if not (20<=total<=28):raise SystemExit("Select 20–28 seconds of actual gameplay")
    if out.exists():raise SystemExit("Refusing to overwrite existing trailer")
    records=[]
    with tempfile.TemporaryDirectory() as td:
        temp=pathlib.Path(td);parts=[]
        for i,s in enumerate(segments):
            src=(root/s["file"]).resolve()
            if not src.is_file() or not src.is_relative_to(root):raise SystemExit("Source clip not in capture folder")
            info=probe(src);videos=[v for v in info["streams"] if v["codec_type"]=="video"]
            if len(videos)!=1:raise SystemExit("Need one real video stream")
            v=videos[0];w,h=int(v["width"]),int(v["height"])
            if w<1280 or h<720 or abs(w/h-16/9)>.02:raise SystemExit("Capture landscape 16:9 at 720p or better")
            start=float(s["start"]);dur=float(s["duration"])
            if start<0 or dur<1 or start+dur>float(info["format"]["duration"])+.05:raise SystemExit("Invalid segment range")
            has_audio=any(x["codec_type"]=="audio" for x in info["streams"])
            part=temp/f"{i:03}.mp4";cmd=["-ss",str(start),"-i",str(src)]
            if not has_audio:cmd+=["-f","lavfi","-i","anullsrc=r=48000:cl=stereo"]
            cmd+=["-t",str(dur),"-map","0:v:0","-map","0:a:0" if has_audio else "1:a:0","-vf","scale=1920:1080:flags=lanczos,setsar=1,fps=30","-c:v","libx264","-preset","fast","-crf","19","-pix_fmt","yuv420p","-c:a","aac","-b:a","160k","-ar","48000","-ac","2","-movflags","+faststart",str(part)]
            run(cmd);parts.append(part)
            records.append({"file":s["file"],"sha256":hashlib.sha256(src.read_bytes()).hexdigest(),"start":start,"duration":dur,"capture_note":s.get("note","")})
        concat=temp/"concat.txt"
        concat.write_text("".join("file '"+part.as_posix()+"'\n" for part in parts))
        out.parent.mkdir(parents=True,exist_ok=True)
        run(["-f","concat","-safe","0","-i",str(concat),"-c","copy","-movflags","+faststart",str(out)])
    final=probe(out)
    if abs(float(final["format"]["duration"])-total)>.6:raise SystemExit("Unexpected final duration")
    receipt={"source":m["capture_source"],"revision":24,"source_sha":m["source_sha"],"segments":records,"duration":float(final["format"]["duration"]),"sha256":hashlib.sha256(out.read_bytes()).hexdigest(),"requires_visual_review":True}
    out.with_suffix(".receipt.json").write_text(json.dumps(receipt,indent=2)+"\n")
    print("Actual clip edit complete; visually review before upload:",out)
if __name__=="__main__":main()
