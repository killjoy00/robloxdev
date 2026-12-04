#!/usr/bin/env python3
"""Make an authentic gameplay-only Roblox launch reel and thumbnail candidates.

Requires locally captured 16:9 gameplay clips, ffmpeg and ffprobe. No fake
gameplay, network requests, uploads, visibility changes or spending.
"""
import argparse
import json
from pathlib import Path
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
SPEC = json.loads((HERE / "launch-v2.json").read_text())
def run(*args):
    subprocess.run([str(a) for a in args], check=True)
def probe(path):
    return json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-show_streams", "-show_format",
        "-of", "json", str(path)
    ]))
def video(path):
    info = probe(path)
    stream = next((x for x in info["streams"] if x["codec_type"] == "video"), None)
    if stream is None:
        raise ValueError(f"No video stream in {path}")
    return stream, float(info["format"]["duration"])
def validate_source(path, seconds):
    stream, duration = video(path)
    w, h = stream["width"], stream["height"]
    if w < 1280 or h < 720 or w * 9 != h * 16:
        raise ValueError(f"{path.name}: capture at 16:9, at least 1280x720, ideally 1920x1080; found {w}x{h}")
    if duration < seconds + 0.15:
        raise ValueError(f"{path.name}: need at least {seconds + 0.15:.2f} seconds; found {duration:.2f}")
def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("captures", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--original-music", action="store_true",
                        help="Use the original generated EZ Trivia theme; no source audio or voice.")
    args = parser.parse_args()
    src, out = args.captures.resolve(), args.output.resolve()
    shots = SPEC["capture"]["shots"]
    for shot in shots:
        path = src / shot["file"]
        if not path.is_file():
            raise ValueError(f"Missing authentic gameplay capture: {path}")
        validate_source(path, shot["seconds"])
    out.mkdir(parents=True, exist_ok=True)
    duration = sum(s["seconds"] for s in shots)
    with tempfile.TemporaryDirectory(prefix="ez-trivia-media-") as tmp:
        work = Path(tmp)
        for i, shot in enumerate(shots):
            path = src / shot["file"]
            part = work / f"clip-{i:02d}.mp4"
            run("ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", path,
                "-t", shot["seconds"], "-map", "0:v:0", "-an", "-vf",
                "scale=1920:1080:flags=lanczos,fps=30,setsar=1",
                "-c:v", "libx264", "-preset", "medium", "-crf", "19",
                "-pix_fmt", "yuv420p", part)
            if shot["thumbnail"]:
                dest = out / shot["thumbnail"]
                for quality in (2, 3, 4, 5, 6, 8, 10):
                    run("ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
                        "-ss", str(min(2, shot["seconds"] / 2)), "-i", part,
                        "-frames:v", "1", "-q:v", str(quality), dest)
                    if dest.stat().st_size < 3_000_000:
                        break
                if dest.stat().st_size >= 3_000_000:
                    raise ValueError(f"Thumbnail exceeds 3 MB: {dest.name}")
        concat = work / "concat.txt"
        concat.write_text("".join(f"file clip-{i:02d}.mp4\n" for i in range(len(shots))))
        silent = work / "silent.mp4"
        run("ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "concat",
            "-safe", "1", "-i", concat, "-c", "copy", silent)
        trailer = out / "ez-trivia-gameplay-preview.mp4"
        if args.original_music:
            run(sys.executable, HERE.parent / "audio" / "generate.py", work / "audio")
            run("ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
                "-i", silent, "-stream_loop", "-1", "-i", work / "audio" / "theme.wav",
                "-map", "0:v:0", "-map", "1:a:0", "-c:v", "copy",
                "-c:a", "aac", "-b:a", "128k", "-af",
                f"volume=0.42,afade=t=out:st={duration - 1}:d=1",
                "-t", duration, "-movflags", "+faststart", trailer)
        else:
            run("ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
                "-i", silent, "-map", "0:v:0", "-c", "copy", "-movflags", "+faststart", trailer)
    stream, actual = video(trailer)
    if (stream["width"], stream["height"]) != (1920, 1080) or abs(actual-duration)>0.25:
        raise ValueError("Trailer output geometry or duration failed")
    report = {
        "universe_id": SPEC["universe_id"], "place_id": SPEC["place_id"],
        "trailer": trailer.name, "duration_seconds": actual,
        "thumbnail_candidates": [dict(file=s["thumbnail"], altText=s["alt"]) for s in shots if s["thumbnail"]],
        "review_required": True, "uploads_performed": False,
        "note": "Confirm each frame and clip is authentic, legible, current, and free of unintended content before upload."
    }
    (out / "review-manifest.json").write_text(json.dumps(report, indent=2) + "\n")
    print(f"Prepared {trailer.name} ({actual:.2f}s) and {len(report['thumbnail_candidates'])} thumbnail candidates. Review before uploading.")

if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, subprocess.CalledProcessError, StopIteration) as error:
        print(f"Launch media not produced: {error}", file=sys.stderr)
        sys.exit(1)
