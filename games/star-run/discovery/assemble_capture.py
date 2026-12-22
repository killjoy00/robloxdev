"""Prepare local review copies from preselected, real Roblox gameplay clips."""
import argparse
import json
import math
from pathlib import Path
import subprocess
import tempfile

SHOTS = (("starport", 4), ("combat", 7), ("draft", 5), ("boss", 7),
         ("convoy", 8), ("recovery", 6))
GALLERY = ("combat", "boss", "starport", "draft", "convoy")


def inspect(path, duration):
    streams = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-show_streams", "-of", "json", str(path)
    ]))["streams"]
    for kind in ("video", "audio"):
        stream = next((s for s in streams if s["codec_type"] == kind), None)
        if not stream or not math.isfinite(float(stream.get("duration", 0))) or float(stream["duration"]) < duration - .001:
            raise ValueError(f"{path.name} requires {duration} seconds of {kind}")
        if kind == "video" and (stream["width"], stream["height"]) != (1920, 1080):
            raise ValueError(f"{path.name} requires 1920x1080 footage")


def encode(*args):
    subprocess.run(["ffmpeg", "-nostdin", "-loglevel", "error", "-n", *args], check=True)


def assemble(source, output, solo):
    if output.exists():
        raise ValueError("Choose a new output directory")
    shots = [("solo" if solo and name == "convoy" else name, duration) for name, duration in SHOTS]
    inputs, filters, pairs = [], [], []
    for i, (name, seconds) in enumerate(shots):
        clip = source / (name + ".mp4")
        inspect(clip, seconds)
        inputs.extend(["-threads", "2", "-i", str(clip)])
        filters += [
            f"[{i}:v:0]trim=duration={seconds},setpts=PTS-STARTPTS,fps=30,setsar=1,format=yuv420p[v{i}]",
            f"[{i}:a:0]atrim=duration={seconds},asetpts=PTS-STARTPTS,aresample=48000,aformat=channel_layouts=stereo[a{i}]"
        ]
        pairs.append(f"[v{i}][a{i}]")
    filters.append("".join(pairs) + f"concat=n={len(shots)}:v=1:a=1[v][a]")
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
        review = Path(tmp) / "review"
        review.mkdir()
        trailer = review / "star-run-review.mp4"
        encode(*inputs, "-filter_complex_threads", "2", "-filter_complex", ";".join(filters),
               "-map", "[v]", "-map", "[a]", "-map_metadata", "-1", "-c:v", "libx264",
               "-threads", "4", "-preset", "fast", "-crf", "17", "-c:a", "aac",
               "-b:a", "192k", "-movflags", "+faststart", str(trailer))
        inspect(trailer, sum(length for _, length in shots) - .05)
        for i, name in enumerate(GALLERY, 1):
            if solo and name == "convoy":
                continue
            target = review / f"{i:02}-{name}.jpg"
            for quality in (2, 4, 6):
                encode("-ss", str(dict(shots)[name] / 2), "-i", str(source / (name + ".mp4")),
                       "-frames:v", "1", "-map_metadata", "-1", "-q:v", str(quality), str(target))
                if 0 < target.stat().st_size < 3_000_000:
                    break
                target.unlink()
            else:
                raise ValueError(f"Could not fit {name} still under 3 MB")
        review.rename(output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("clips", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--solo", action="store_true", help="Use solo.mp4 and omit the Convoy still")
    args = parser.parse_args()
    try:
        assemble(args.clips.resolve(), args.output.resolve(), args.solo)
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        parser.error(str(error))
