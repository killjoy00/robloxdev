#!/usr/bin/env python3
"""Compose exact candidate modules into a read-only ephemeral engine test.
Only require wiring changes. No place publish, DataStore or SavePlaceAsync.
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
    ("IdentityRules","src/shared/IdentityRules.luau",{}),
    ("Arcade","src/shared/Arcade.luau",{'if script then require(script.Parent.Rules) else require("./Rules")':"Rules"}),
    ("Modes","src/shared/Modes.luau",{'if script then require(script.Parent.Arcade) else require("./Arcade")':"Arcade"}),
    ("RoundScoring","src/shared/RoundScoring.luau",{}),
    ("RoundRoster","src/shared/RoundRoster.luau",{'if script then require(script.Parent.Rules) else require("./Rules")':"Rules"}),
    ("Experience","src/shared/Experience.luau",{'if script then require(script.Parent.Rules) else require("./Rules")':"Rules"}),
    ("EventFormation","src/shared/EventFormation.luau",{'if script then require(script.Parent.Arcade) else require("./Arcade")':"Arcade",'if script then require(script.Parent.Experience) else require("./Experience")':"Experience"}),
    ("ClarityPlan","src/shared/ClarityPlan.luau",{}),
    ("ArenaClarity","src/server/ArenaClarity.luau",{"require(RS.Shared.ClarityPlan)":"ClarityPlan"}),
    ("Match","src/shared/Match.luau",{'if script then require(script.Parent.Rules) else require("./Rules")':"Rules"}),
    ("PoolLedger","src/shared/PoolLedger.luau",{}),
    ("MechanicRules","src/shared/MechanicRules.luau",{}),
    ("RunnerChoreography","src/shared/RunnerChoreography.luau",{}),
    ("MotionPose","src/shared/MotionPose.luau",{'if script then require(script.Parent.RunnerChoreography) else require("./RunnerChoreography")':"RunnerChoreography"}),
    ("RoutePlan","src/shared/RoutePlan.luau",{}),
    ("ArenaLayoutPlan","src/shared/ArenaLayoutPlan.luau",{}),
    ("ArenaMotion","src/shared/ArenaMotion.luau",{}),
    ("Routes","src/server/ArenaRoutes.luau",{'require(game:GetService("ReplicatedStorage").Shared.RoutePlan)':"RoutePlan",'require(game:GetService("ReplicatedStorage").Shared.ArenaLayoutPlan)':"ArenaLayoutPlan",'require(game:GetService("ReplicatedStorage").Shared.Rules)':"Rules",'require(game:GetService("ReplicatedStorage").Shared.RushRules)':"RushRules",'require(game:GetService("ReplicatedStorage").Shared.IdentityRules)':"IdentityRules"}),
    ("ArtKit","src/server/ArtKit.luau",{}),
    ("Imported","src/server/ImportedModels.luau",{}),
    ("StageMechanics","src/server/StageMechanics.luau",{"require(RS.Shared.MechanicRules)":"MechanicRules"}),
    ("ArenaLook","src/server/ArenaLook.luau",{}),
    ("SignatureArt","src/server/SignatureArt.luau",{}),
    ("EnvironmentStory","src/server/EnvironmentStory.luau",{"require(script.Parent.ImportedModels)":"Imported"}),
    ("LobbyArt","src/server/LobbyArt.luau",{"require(script.Parent.ImportedModels)":"Imported"}),
    ("OrbJewels","src/server/OrbJewels.luau",{}),
    ("ArenaOutline","src/server/ArenaOutline.luau",{}),
    ("Arena","src/server/Arena.luau",{
        'require(script.Parent:WaitForChild("ArenaLook"))':"ArenaLook",
        'require(script.Parent:WaitForChild("SignatureArt"))':"SignatureArt",
        'require(script.Parent:WaitForChild("ArenaClarity"))':"ArenaClarity",
        'require(game:GetService("ReplicatedStorage").Shared.ClarityPlan)':"ClarityPlan",
        'require(script.Parent:WaitForChild("ArenaRoutes"))':"Routes",
        'require(game:GetService("ReplicatedStorage").Shared.ArenaLayoutPlan)':"ArenaLayoutPlan",
        'require(script.Parent:WaitForChild("StageMechanics"))':"StageMechanics",
        'require(script.Parent:WaitForChild("ImportedModels"))':"Imported",
        'require(script.Parent:WaitForChild("OrbJewels"))':"OrbJewels",
        'require(script.Parent:WaitForChild("ArenaOutline"))':"ArenaOutline",
    }),
    ("RushFeatures","src/server/RushFeatures.luau",{"require(RS.Shared.RushRules)":"RushRules","require(RS.Shared.Rules)":"Rules","require(script.Parent.ArenaClarity)":"ArenaClarity"}),
    ("ArenaKinetics","src/server/ArenaKinetics.luau",{}),
    ("ArenaIdentity","src/server/ArenaIdentity.luau",{"require(RS.Shared.IdentityRules)":"IdentityRules","require(script.Parent.ArenaClarity)":"ArenaClarity","require(script.Parent.ArenaKinetics)":"ArenaKinetics"}),
    ("FeaturePlacement","src/server/FeaturePlacement.luau",{"require(script.Parent.ArenaClarity)":"ArenaClarity","require(RS.Shared.IdentityRules)":"IdentityRules","require(RS.Shared.RoutePlan)":"RoutePlan","require(RS.Shared.Rules)":"Rules","require(RS.Shared.RushRules)":"RushRules","require(RS.Shared.MechanicRules)":"MechanicRules"}),
    ("RoundLayout","src/server/RoundLayout.luau",{"require(script.Parent.Arena)":"Arena","require(script.Parent.RushFeatures)":"RushFeatures","require(script.Parent.ArenaIdentity)":"ArenaIdentity","require(script.Parent.FeaturePlacement)":"FeaturePlacement"}),
    ("OrbPool","src/server/OrbPool.luau",{"require(script.Parent.Arena)":"Arena",'require(game:GetService("ReplicatedStorage").Shared.PoolLedger)':"PoolLedger"}),
    ("OrbField","src/server/OrbField.luau",{"require(RS.Shared.Rules)":"Rules","require(RS.Shared.Match)":"Match","require(RS.Shared.EventFormation)":"EventFormation","require(RS.Shared.RushRules)":"RushRules","require(script.Parent.OrbPool)":"OrbPool","require(script.Parent.FeaturePlacement)":"FeaturePlacement"}),
    ("BotPersonas","src/shared/BotPersonas.luau",{'if script then require(script.Parent.Rules) else require("./Rules")':"Rules"}),
    ("BotPresentation","src/server/BotPresentation.luau",{"require(RS.Shared.Match)":"Match","require(RS.Shared.BotPersonas)":"BotPersonas","require(RS.Shared.RunnerChoreography)":"RunnerChoreography","require(script.Parent.ImportedModels)":"Imported"}),
    ("BotNavigation","src/server/BotNavigation.luau",{}),
    ("BotLaunch","src/server/BotLaunch.luau",{'require(game:GetService("ReplicatedStorage").Shared.RushRules)':"RushRules",'require(game:GetService("ReplicatedStorage").Shared.RoutePlan)':"RoutePlan"}),
    ("BotRoutes","src/server/BotRoutes.luau",{"require(RS.Shared.RushRules)":"RushRules",'require(script.Parent:WaitForChild("BotLaunch"))':"BotLaunch"}),
    ("RoundEvents","src/server/RoundEvents.luau",{"require(RS.Shared.Rules)":"Rules","require(RS.Shared.Match)":"Match","require(RS.Shared.Arcade)":"Arcade","require(RS.Shared.Experience)":"Experience","require(RS.Shared.IdentityRules)":"IdentityRules","require(RS.Shared.RushRules)":"RushRules"}),
    ("BotBrain","src/server/BotBrain.luau",{"require(RS.Shared.Rules)":"Rules","require(RS.Shared.BotPersonas)":"BotPersonas"}),
    ("Bots","src/server/Bots.luau",{'require(script.Parent:WaitForChild("BotNavigation"))':"BotNavigation",'require(script.Parent:WaitForChild("BotLaunch"))':"BotLaunch",'require(script.Parent:WaitForChild("BotRoutes"))':"BotRoutes",'require(script.Parent:WaitForChild("BotBrain"))':"BotBrain",'require(script.Parent:WaitForChild("BotPresentation"))':"BotPresentation"}),
    ("LobbyPractice","src/server/LobbyPractice.luau",{"require(RS.Shared.Experience)":"Experience","require(RS.Shared.Arcade)":"Arcade","require(RS.Shared.Modes)":"Modes","require(script.Parent.Arena)":"Arena"}),
    ("RunnerDevices","src/server/RunnerDevices.luau",{"require(script.Parent.StageMechanics)":"StageMechanics","require(script.Parent.ArenaIdentity)":"ArenaIdentity","require(script.Parent.RushFeatures)":"RushFeatures","require(script.Parent.BotLaunch)":"BotLaunch"}),
    ("MatchSimulation","src/server/MatchSimulation.luau",{"require(script.Parent.BotRoutes)":"BotRoutes","require(RS.Shared.Rules)":"Rules","require(RS.Shared.Match)":"Match","require(RS.Shared.BotPersonas)":"BotPersonas","require(RS.Shared.Arcade)":"Arcade","require(RS.Shared.Experience)":"Experience","require(script.Parent.StageMechanics)":"StageMechanics","require(RS.Shared.RushRules)":"RushRules","require(script.Parent.RushFeatures)":"RushFeatures","require(script.Parent.ArenaIdentity)":"ArenaIdentity","require(script.Parent.Arena)":"Arena","require(script.Parent.Bots)":"Bots","require(script.Parent.RunnerDevices)":"RunnerDevices","require(script.Parent.LobbyPractice)":"LobbyPractice"}),
]
chunks=[]
for name,path,replacements in modules:
    s=(root/path).read_text()
    for old in (
        'if script then require(script.Parent.HotBank) else require("./HotBank")',
        'require(RS.Shared.HotBank)',
        'require(game:GetService("ReplicatedStorage").Shared.HotBank)',
    ):
        if old in s:
            assert s.count(old)==1,(path,old)
            s=s.replace(old,"__HotBank")
    for old in (
        'if script then require(script.Parent.ModeRegistry) else require("./ModeRegistry")',
        'require(RS.Shared.ModeRegistry)',
        'require(game:GetService("ReplicatedStorage").Shared.ModeRegistry)',
    ):
        if old in s:
            assert s.count(old)==1,(path,old)
            s=s.replace(old,"__ModeRegistry")
    for old in (
        'require(RS.Shared.ArenaShape)',
        'require(game:GetService("ReplicatedStorage").Shared.ArenaShape)',
    ):
        if old in s:
            assert s.count(old)==1,(path,old)
            s=s.replace(old,"__ArenaShape")
    for old,new in replacements.items():
        assert s.count(old)==1,(path,old)
        # Use a unique alias to avoid a same-name declaration shadowing the input.
        s=s.replace(old,"__"+new)
    chunks.append(f"local __{name}=(function()\n"+s+"\nend)()")
# Test file refers to injected aliases to avoid existing live place modules.
if len(sys.argv)>2:
    probe=sys.argv[2]
    arena=probe.removeprefix("matches-")
    assert arena in ("stadium","sky","temple","reactor","frost","harbor")
    filename="match-probe.luau" if probe.startswith("matches-") else "placement-probe.luau"
    chunks.append(f'local stressArena="{arena}"\n'+(root/"tests"/filename).read_text())
else:
    chunks.append((root/"tests/engine-probe.luau").read_text())
out.write_text("\n".join(chunks))
print("Combined candidate module bytes:",out.stat().st_size)
