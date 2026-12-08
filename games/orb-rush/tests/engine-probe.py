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
    ("RushRules","src/shared/RushRules.luau",{}),
    ("IdentityRules","src/shared/IdentityRules.luau",{}),
    ("Arcade","src/shared/Arcade.luau",{'if script then require(script.Parent.Rules) else require("./Rules")':"Rules"}),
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
    ("Routes","src/server/ArenaRoutes.luau",{'require(game:GetService("ReplicatedStorage").Shared.RoutePlan)':"RoutePlan"}),
    ("ArtKit","src/server/ArtKit.luau",{}),
    ("Imported","src/server/ImportedModels.luau",{}),
    ("StageMechanics","src/server/StageMechanics.luau",{"require(RS.Shared.MechanicRules)":"MechanicRules"}),
    ("ArenaLook","src/server/ArenaLook.luau",{}),
    ("SignatureArt","src/server/SignatureArt.luau",{}),
    ("EnvironmentStory","src/server/EnvironmentStory.luau",{"require(script.Parent.ImportedModels)":"Imported"}),
    ("LobbyArt","src/server/LobbyArt.luau",{"require(script.Parent.ImportedModels)":"Imported"}),
    ("Arena","src/server/Arena.luau",{
        'require(script.Parent:WaitForChild("ArenaLook"))':"ArenaLook",
        'require(script.Parent:WaitForChild("SignatureArt"))':"SignatureArt",
        'require(script.Parent:WaitForChild("ArenaClarity"))':"ArenaClarity",
        'require(game:GetService("ReplicatedStorage").Shared.ClarityPlan)':"ClarityPlan",
        'require(script.Parent:WaitForChild("ArenaRoutes"))':"Routes",
        'require(script.Parent:WaitForChild("StageMechanics"))':"StageMechanics",
        'require(script.Parent:WaitForChild("ImportedModels"))':"Imported",
    }),
    ("RushFeatures","src/server/RushFeatures.luau",{"require(RS.Shared.RushRules)":"RushRules","require(RS.Shared.Rules)":"Rules","require(script.Parent.ArenaClarity)":"ArenaClarity"}),
    ("ArenaIdentity","src/server/ArenaIdentity.luau",{"require(RS.Shared.IdentityRules)":"IdentityRules","require(script.Parent.ArenaClarity)":"ArenaClarity"}),
    ("OrbPool","src/server/OrbPool.luau",{"require(script.Parent.Arena)":"Arena",'require(game:GetService("ReplicatedStorage").Shared.PoolLedger)':"PoolLedger"}),
    ("OrbField","src/server/OrbField.luau",{"require(RS.Shared.Rules)":"Rules","require(RS.Shared.Match)":"Match","require(RS.Shared.EventFormation)":"EventFormation","require(RS.Shared.RushRules)":"RushRules","require(script.Parent.OrbPool)":"OrbPool"}),
    ("BotPresentation","src/server/BotPresentation.luau",{"require(RS.Shared.Match)":"Match","require(RS.Shared.RunnerChoreography)":"RunnerChoreography","require(script.Parent.ImportedModels)":"Imported"}),
]
chunks=[]
for name,path,replacements in modules:
    s=(root/path).read_text()
    for old,new in replacements.items():
        assert s.count(old)==1,(path,old)
        # Use a unique alias to avoid a same-name declaration shadowing the input.
        s=s.replace(old,"__"+new)
    chunks.append(f"local __{name}=(function()\n"+s+"\nend)()")
# Test file refers to injected aliases to avoid existing live place modules.
chunks.append((root/"tests/engine-probe.luau").read_text())
out.write_text("\n".join(chunks))
print("Combined candidate module bytes:",out.stat().st_size)
