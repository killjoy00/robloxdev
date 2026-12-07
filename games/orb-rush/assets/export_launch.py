#!/usr/bin/env python3
"""Export committed vector brand artwork to Roblox-sized PNGs (pip install cairosvg)."""
from pathlib import Path
import cairosvg

root = Path(__file__).resolve().parent
for name, width, height in (
    ("launch-icon", 512, 512),
    ("launch-thumbnail", 1920, 1080),
):
    cairosvg.svg2png(
        url=str(root / f"{name}.svg"),
        write_to=str(root / f"{name}.png"),
        output_width=width,
        output_height=height,
    )
    print(f"{name}.png: {width}x{height}")
