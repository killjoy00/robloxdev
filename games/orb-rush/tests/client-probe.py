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
    ("HotBank","src/shared/HotBank.luau",{}),
    ("ArenaShape","src/shared/ArenaShape.luau",{}),
    ("ModeBase","src/shared/ModeBase.luau",{'if script then require(script.Parent.Rules) else require("./Rules")':"Rules"}),
    ("ModeSolo","src/shared/ModeSolo.luau",{'if script then require(script.Parent.ModeBase) else require("./ModeBase")':"ModeBase"}),
    ("ModeTeams","src/shared/ModeTeams.luau",{'if script then require(script.Parent.ModeBase) else require("./ModeBase")':"ModeBase",'if script then require(script.Parent.Rules) else require("./Rules")':"Rules"}),
    ("ModeVault","src/shared/ModeVault.luau",{'if script then require(script.Parent.ModeBase) else require("./ModeBase")':"ModeBase"}),
    ("ModeHaul","src/shared/ModeHaul.luau",{'if script then require(script.Parent.ModeBase) else require("./ModeBase")':"ModeBase",'if script then require(script.Parent.Rules) else require("./Rules")':"Rules"}),
    ("ModeCoop","src/shared/ModeCoop.luau",{'if script then require(script.Parent.ModeBase) else require("./ModeBase")':"ModeBase",'if script then require(script.Parent.Rules) else require("./Rules")':"Rules"}),
    ("ModePower","src/shared/ModePower.luau",{'if script then require(script.Parent.ModeBase) else require("./ModeBase")':"ModeBase"}),
    ("ModeRegistry","src/shared/ModeRegistry.luau",{'if script then require(script.Parent.ModeBase) else require("./ModeBase")':"ModeBase",'if script then require(script.Parent.ModeSolo) else require("./ModeSolo")':"ModeSolo",'if script then require(script.Parent.ModeTeams) else require("./ModeTeams")':"ModeTeams",'if script then require(script.Parent.ModeVault) else require("./ModeVault")':"ModeVault",'if script then require(script.Parent.ModeHaul) else require("./ModeHaul")':"ModeHaul",'if script then require(script.Parent.ModeCoop) else require("./ModeCoop")':"ModeCoop",'if script then require(script.Parent.ModePower) else require("./ModePower")':"ModePower"}),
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
    ("Profile","src/shared/Profile.luau",{'if script then require(script.Parent.Career) else require("./Career")':"Career",'if script then require(script.Parent.Experience) else require("./Experience")':"Experience",'if script then require(script.Parent.Rules) else require("./Rules")':"Rules"}),
    ("UI","src/client/UI.luau",{}),
    ("TrialBallot","src/shared/TrialBallot.luau",{}),
    ("InvitePrompt","src/client/InvitePrompt.luau",{}),
    ("QuickPlay","src/client/QuickPlay.luau",{"require(RS.Shared.Rules)":"Rules","require(RS.Shared.Arcade)":"Arcade","require(RS.Shared.TrialBallot)":"TrialBallot","require(script.Parent.UI)":"UI","require(script.Parent.InvitePrompt)":"InvitePrompt"}),
    ("CelebrationPreview","src/shared/CelebrationPreview.luau",{}),
    ("CosmeticPreview","src/client/CosmeticPreview.luau",{"require(script.Parent.UI)":"UI",'require(game:GetService("ReplicatedStorage").Shared.CelebrationPreview)':"CelebrationPreview"}),
    ("CareerPanel","src/client/CareerPanel.luau",{"require(RS.Shared.Career)":"Career","require(RS.Shared.Experience)":"Experience","require(RS.Shared.ScreenComposition)":"ScreenComposition","require(script.Parent.CosmeticPreview)":"CosmeticPreview","require(script.Parent.UI)":"UI"}),
    ("MiniMap","src/client/MiniMap.luau",{"require(script.Parent.UI)":"UI"}),
    ("HudView","src/client/HudView.luau",{"require(RS.Shared.Rules)":"Rules","require(RS.Shared.Arcade)":"Arcade","require(script.Parent.CareerPanel)":"CareerPanel","require(script.Parent.MiniMap)":"MiniMap","require(script.Parent.Presentation)":"Presentation","require(script.Parent.PlayerCamera)":"PlayerCamera","require(script.Parent.CharacterMotion)":"CharacterMotion","require(script.Parent.UI)":"UI","require(script.Parent.QuickPlay)":"QuickPlay"}),
    ("HudLayout","src/client/HudLayout.luau",{'require(game:GetService("ReplicatedStorage").Shared.Layout)':"Layout",'require(game:GetService("ReplicatedStorage").Shared.TrialBallot)':"TrialBallot"}),
    ("PoolLedger","src/shared/PoolLedger.luau",{}),
    ("EffectPool","src/client/EffectPool.luau",{'require(game:GetService("ReplicatedStorage").Shared.PoolLedger)':"PoolLedger"}),
    ("SignatureFX","src/client/SignatureFX.luau",{"require(script.Parent.EffectPool)":"EffectPool"}),
    ("OrbJewels","src/server/OrbJewels.luau",{}),
    ("OrbArt","src/client/OrbArt.luau",{'require(game:GetService("ReplicatedStorage").Shared.Rules)':"Rules"}),
    ("GroundShadows","src/client/GroundShadows.luau",{}),
    ("CameraClarity","src/client/CameraClarity.luau",{"require(RS.Shared.ClarityPlan)":"ClarityPlan"}),
    ("PresentationRules","src/shared/PresentationRules.luau",{}),
    ("VisualInterpolation","src/client/VisualInterpolation.luau",{'require(game:GetService("ReplicatedStorage").Shared.PresentationRules)':"PresentationRules"}),
    ("EventFormation","src/shared/EventFormation.luau",{'if script then require(script.Parent.Experience) else require("./Experience")':"Experience",'if script then require(script.Parent.Arcade) else require("./Arcade")':"Arcade"}),
    ("TutorialDemo","src/shared/TutorialDemo.luau",{}),
    ("TrainingDemonstration","src/client/TrainingDemonstration.luau",{'require(game:GetService("ReplicatedStorage").Shared.TutorialDemo)':"TutorialDemo"}),
    ("WorldHolograms","src/client/WorldHolograms.luau",{"require(RS.Shared.EventFormation)":"EventFormation","require(script.Parent.EffectPool)":"EffectPool","require(script.Parent.TrainingDemonstration)":"TrainingDemonstration"}),
    ("Guidance","src/client/Guidance.luau",{"require(RS.Shared.Rules)":"Rules","require(RS.Shared.Experience)":"Experience"}),
    ("WorldVisuals","src/client/WorldVisuals.luau",{"require(RS.Shared.Rules)":"Rules","require(RS.Shared.RushRules)":"RushRules","require(RS.Shared.ClarityPlan)":"ClarityPlan","require(RS.Shared.Career)":"Career","require(script.Parent.EffectPool)":"EffectPool","require(script.Parent.OrbArt)":"OrbArt","require(script.Parent.GroundShadows)":"GroundShadows","require(script.Parent.WorldHolograms)":"WorldHolograms","require(script.Parent.SignatureFX)":"SignatureFX"}),
]
chunks=['''local __Presentation={create=function() return {enabled=true} end}
local __PlayerCamera={create=function() return {watching=false,dashUntil=0} end}
local __CharacterMotion={start=function() return {setEnabled=function() end,setDistance=function() end} end}''']
for name,path,replacements in modules:
    code=(root/path).read_text()
    for old in (
        'if script then require(script.Parent.HotBank) else require("./HotBank")',
        'require(RS.Shared.HotBank)',
        'require(game:GetService("ReplicatedStorage").Shared.HotBank)',
    ):
        if old in code:
            assert code.count(old)==1,(path,old)
            code=code.replace(old,"__HotBank")
    for old in (
        'if script then require(script.Parent.ModeRegistry) else require("./ModeRegistry")',
        'require(RS.Shared.ModeRegistry)',
        'require(game:GetService("ReplicatedStorage").Shared.ModeRegistry)',
    ):
        if old in code:
            assert code.count(old)==1,(path,old)
            code=code.replace(old,"__ModeRegistry")
    for old in (
        'require(RS.Shared.ArenaShape)',
        'require(game:GetService("ReplicatedStorage").Shared.ArenaShape)',
    ):
        if old in code:
            assert code.count(old)==1,(path,old)
            code=code.replace(old,"__ArenaShape")
    for old,new in replacements.items():
        assert code.count(old)==1,(path,old)
        code=code.replace(old,"__"+new)
    chunks.append(f"local __{name}=(function()\n"+code+"\nend)()")
chunks.append((root/"tests/client-probe.luau").read_text())
out.write_text("\n".join(chunks))
print("Combined candidate client module bytes:",out.stat().st_size)
