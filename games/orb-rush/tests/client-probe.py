#!/usr/bin/env python3
"""Run candidate client UI code in Roblox's ephemeral server execution context.
Real Instances, real layout/career/guidance/effects modules. The three services
that require a live LocalScript camera/render loop are replaced by explicit stubs.
No deployed client, input simulation, persistence or publication.
"""
from pathlib import Path
import sys
root=Path(__file__).resolve().parents[1]
out=Path(sys.argv[1])
modules=[
    ("Rules","src/shared/Rules.luau",{}),
    ("RushRules","src/shared/RushRules.luau",{}),
    ("ArenaMotion","src/shared/ArenaMotion.luau",{}),
    ("ArenaKinetics","src/server/ArenaKinetics.luau",{}),
    ("SceneDetail","src/client/SceneDetail.luau",{'require(game:GetService("ReplicatedStorage").Shared.ArenaMotion)':"ArenaMotion"}),
    ("ClarityPlan","src/shared/ClarityPlan.luau",{}),
    ("Layout","src/shared/Layout.luau",{}),
    ("Arcade","src/shared/Arcade.luau",{'if script then require(script.Parent.Rules) else require("./Rules")':"Rules"}),
    ("Experience","src/shared/Experience.luau",{'if script then require(script.Parent.Rules) else require("./Rules")':"Rules"}),
    ("Career","src/shared/Career.luau",{}),
    ("ScreenComposition","src/shared/ScreenComposition.luau",{'if script then require(script.Parent.Career) else require("./Career")':"Career"}),
    ("Profile","src/shared/Profile.luau",{'if script then require(script.Parent.Career) else require("./Career")':"Career",'if script then require(script.Parent.Experience) else require("./Experience")':"Experience"}),
    ("UI","src/client/UI.luau",{}),
    ("TrialBallot","src/shared/TrialBallot.luau",{}),
    ("QuickPlay","src/client/QuickPlay.luau",{"require(RS.Shared.Rules)":"Rules","require(RS.Shared.Arcade)":"Arcade","require(RS.Shared.TrialBallot)":"TrialBallot","require(script.Parent.UI)":"UI"}),
    ("CosmeticPreview","src/client/CosmeticPreview.luau",{"require(script.Parent.UI)":"UI"}),
    ("CareerPanel","src/client/CareerPanel.luau",{"require(RS.Shared.Career)":"Career","require(RS.Shared.Experience)":"Experience","require(RS.Shared.ScreenComposition)":"ScreenComposition","require(script.Parent.CosmeticPreview)":"CosmeticPreview","require(script.Parent.UI)":"UI"}),
    ("MiniMap","src/client/MiniMap.luau",{"require(script.Parent.UI)":"UI"}),
    ("HudView","src/client/HudView.luau",{"require(RS.Shared.Rules)":"Rules","require(RS.Shared.Arcade)":"Arcade","require(script.Parent.CareerPanel)":"CareerPanel","require(script.Parent.MiniMap)":"MiniMap","require(script.Parent.Presentation)":"Presentation","require(script.Parent.PlayerCamera)":"PlayerCamera","require(script.Parent.CharacterMotion)":"CharacterMotion","require(script.Parent.UI)":"UI","require(script.Parent.QuickPlay)":"QuickPlay"}),
    ("HudLayout","src/client/HudLayout.luau",{'require(game:GetService("ReplicatedStorage").Shared.Layout)':"Layout",'require(game:GetService("ReplicatedStorage").Shared.TrialBallot)':"TrialBallot"}),
    ("PoolLedger","src/shared/PoolLedger.luau",{}),
    ("EffectPool","src/client/EffectPool.luau",{'require(game:GetService("ReplicatedStorage").Shared.PoolLedger)':"PoolLedger"}),
    ("SignatureFX","src/client/SignatureFX.luau",{"require(script.Parent.EffectPool)":"EffectPool"}),
    ("OrbJewels","src/server/OrbJewels.luau",{}),
    ("OrbArt","src/client/OrbArt.luau",{}),
    ("CameraClarity","src/client/CameraClarity.luau",{"require(RS.Shared.ClarityPlan)":"ClarityPlan"}),
    ("PresentationRules","src/shared/PresentationRules.luau",{}),
    ("VisualInterpolation","src/client/VisualInterpolation.luau",{'require(game:GetService("ReplicatedStorage").Shared.PresentationRules)':"PresentationRules"}),
    ("EventFormation","src/shared/EventFormation.luau",{'if script then require(script.Parent.Experience) else require("./Experience")':"Experience",'if script then require(script.Parent.Arcade) else require("./Arcade")':"Arcade"}),
    ("TutorialDemo","src/shared/TutorialDemo.luau",{}),
    ("TrainingDemonstration","src/client/TrainingDemonstration.luau",{'require(game:GetService("ReplicatedStorage").Shared.TutorialDemo)':"TutorialDemo"}),
    ("WorldHolograms","src/client/WorldHolograms.luau",{"require(RS.Shared.EventFormation)":"EventFormation","require(script.Parent.EffectPool)":"EffectPool","require(script.Parent.TrainingDemonstration)":"TrainingDemonstration"}),
    ("Guidance","src/client/Guidance.luau",{"require(RS.Shared.Rules)":"Rules","require(RS.Shared.Experience)":"Experience"}),
    ("WorldVisuals","src/client/WorldVisuals.luau",{"require(RS.Shared.Rules)":"Rules","require(RS.Shared.RushRules)":"RushRules","require(RS.Shared.ClarityPlan)":"ClarityPlan","require(RS.Shared.Career)":"Career","require(script.Parent.EffectPool)":"EffectPool","require(script.Parent.OrbArt)":"OrbArt","require(script.Parent.WorldHolograms)":"WorldHolograms","require(script.Parent.SignatureFX)":"SignatureFX"}),
]
chunks=['''local __Presentation={create=function() return {enabled=true} end}
local __PlayerCamera={create=function() return {watching=false,dashUntil=0} end}
local __CharacterMotion={start=function() return {setEnabled=function() end,setDistance=function() end} end}''']
for name,path,replacements in modules:
    code=(root/path).read_text()
    for old,new in replacements.items():
        assert code.count(old)==1,(path,old)
        code=code.replace(old,"__"+new)
    chunks.append(f"local __{name}=(function()\n"+code+"\nend)()")
chunks.append((root/"tests/client-probe.luau").read_text())
out.write_text("\n".join(chunks))
print("Combined candidate client module bytes:",out.stat().st_size)
