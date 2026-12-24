-- Four-world campaign remains canonical. Bonus sectors never extend the campaign catalog.
local Campaign=if script then require(script.Parent.Campaign) else require("./Campaign")
local Modes=if script then require(script.Parent.FlightModes) else require("./FlightModes")
local Curve=if script then require(script.Parent.Curve) else require("./Curve")
local Endless=if script then require(script.Parent.Endless) else require("./Endless")
local C={}
C.Endless=Endless
C.Archive={id="silent_archive",name="SILENT ARCHIVE",subtitle="The station beyond the Citadel",description="Destroy the guard ships first",boss="boss_warden",bossName="The Last Custodian",bossAt=65,timeout=250,bossHp=7600,damage=2.3,spawn=1.55,enemies={"archive_relay","archive_shard"},color={242,212,155}}
C.SignalNames={"WRECK TRANSMISSION","UNLISTED DISTRESS CALL","RETURNING ECHO"}

C.Floors={.68,.34,0}
function C.stage(s)
    if s.mode=="archive" then return Modes.stage(C.Archive,s.difficulty,s.coopSize) end
    if Endless.on(s) then return Modes.stage(Endless.stage(s.world,s.endlessDepth),s.difficulty,s.coopSize) end
    local base=Campaign.Worlds[s.world]
    if s.curve then base=Curve.stage(base,s.world) end
    if s.mode~="endless" then return Modes.stage(base,s.difficulty,s.coopSize) end
    local depth=math.max(1,s.endlessDepth or 1)
    local d=math.min(depth,24)
    local v=table.clone(base)
    local last=s.curve and Curve.stage(Campaign.Worlds[4],4) or Campaign.Worlds[4]
    v.id="endless_"..depth;v.name="ENDLESS "..depth.." · "..base.name;v.bossName=base.bossName.." Ascendant"
    v.bossHp=last.bossHp*1.55^d;v.damage=last.damage*1.35^d;v.spawn=math.min(4,last.spawn*1.08^d);v.moduleHp=last.moduleHp*1.48^d
    -- Normalize each themed roster toward Citadel durability before scaling.
    v.enemyHealth=({4,2.3,1.5,1})[s.world]*1.35^d
    v.enemyDamage=({1.8,1.65,1.13,1})[s.world]
    v.enemyFire=1.12^math.min(d,10)
    return Modes.stage(v,s.difficulty,s.coopSize)
end
function C.signalTime(s)
    -- Same seeded opportunity as native, compressed for the shorter Roblox waves.
    return 18+(s.seed+s.world*29)%18
end
function C.castWindow(s)
    return s.signalStatus=="cast" and s.t<s.signalUntil and (s.signalUntil-s.t)%8<=4
end
function C.receive(s)
    s.signalStatus="received";s.signalCount=math.min(2,s.signalCount+1)
end
function C.endlessBonus(cleared)
    return 75*cleared*(cleared+1)/2
end
return C
