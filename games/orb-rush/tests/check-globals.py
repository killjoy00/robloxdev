#!/usr/bin/env python3
"""Fail on accidental free identifiers using the pinned Luau analyzer.
Ignore diagnostics about Roblox types/unknown engine properties; this gate is
specifically for undefined globals caused by extraction and typo regressions.
"""
import re
import subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[1]
engine_globals=set("game workspace script task Instance Enum Vector2 Vector3 CFrame UDim UDim2 Color3 ColorSequence ColorSequenceKeypoint NumberSequence NumberSequenceKeypoint NumberRange RaycastParams OverlapParams Random TweenInfo BrickColor Region3 DateTime Axes Faces PhysicalProperties Font Rect Content SharedTable buffer typeof warn tick time elapsedTime delay spawn wait settings UserSettings".split())
paths=sorted((root/"src").rglob("*.luau"))
bad=[]
for path in paths:
    proc=subprocess.run(["luau-analyze",str(path)],capture_output=True,text=True)
    for line in (proc.stdout+"\n"+proc.stderr).splitlines():
        m=re.search(r"Unknown global ['\"]([^'\"]+)['\"]",line,re.I)
        if m and m.group(1) not in engine_globals:
            bad.append(line)
if bad:
    print("\n".join(bad))
    raise SystemExit(1)
print("ORB_GLOBAL_REFERENCE_PASS",len(paths),"source files")
