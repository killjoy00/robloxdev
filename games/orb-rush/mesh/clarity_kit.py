#!/usr/bin/env python3
"""A consistent, smooth companion limb family, with recessed silver trim.
Builds on the approved companion shell material palette. No external assets.
"""
import json,sys
from pathlib import Path
from generate import Mesh
from trial_kit import ellipsoid, band

def arm():
    m=Mesh()
    ellipsoid(m,(0,.42,0),(.31,.42,.32),5,20,12)
    ellipsoid(m,(0,.14,.035),(.24,.14,.24),0,16,8)
    ellipsoid(m,(0,.61,-.15),(.23,.16,.17),10,16,8)
    return m
def thigh():
    m=Mesh()
    ellipsoid(m,(0,.51,.01),(.37,.48,.38),5,24,12)
    ellipsoid(m,(0,.16,.025),(.27,.15,.27),0,16,8)
    ellipsoid(m,(0,.62,-.21),(.23,.21,.18),10,16,8)
    return m
def shin():
    m=Mesh()
    ellipsoid(m,(0,.47,-.035),(.36,.47,.39),5,24,12)
    ellipsoid(m,(0,.12,.025),(.26,.12,.27),0,16,8)
    ellipsoid(m,(0,.59,-.23),(.24,.23,.18),10,16,8)
    return m
def main():
    out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
    receipt={}
    for name,fn in [("companion-arm",arm),("companion-thigh",thigh),("companion-shin",shin)]:
        receipt[name]=fn().glb("OrbRush_"+name,out/(name+".glb"))
    (out/"geometry.json").write_text(json.dumps(receipt,indent=2)+"\n")
    print(json.dumps(receipt,indent=2))
if __name__=="__main__":main()
