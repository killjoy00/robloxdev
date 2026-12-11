#!/usr/bin/env python3
"""Export original store illustration SVGs to validated PNG dimensions."""
from pathlib import Path
import struct
import sys
import cairosvg

root = Path(__file__).resolve().parent
out = Path(sys.argv[1]) if len(sys.argv)>1 else root
out.mkdir(parents=True,exist_ok=True)
for name,width,height in (
    ("launch-icon",512,512),
    ("launch-thumbnail",1920,1080),
    ("arena-showcase",1920,1080),
    ("mode-showcase",1920,1080),
):
    target=out/f"{name}.png"
    cairosvg.svg2png(url=str(root/f"{name}.svg"),write_to=str(target),output_width=width,output_height=height)
    data=target.read_bytes()
    assert data[:8]==b"\x89PNG\r\n\x1a\n" and struct.unpack(">II",data[16:24])==(width,height),target
    print(f"ORB_STORE_ART {target.name} {width}x{height} {len(data)} bytes")
