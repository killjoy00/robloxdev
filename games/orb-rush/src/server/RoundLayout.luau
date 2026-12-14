-- One geometry-backed plan, then materialize and admit only complete rounds.
local ModeRegistry=require(game:GetService("ReplicatedStorage").Shared.ModeRegistry)
local Arena=require(script.Parent.Arena)
local Rush=require(script.Parent.RushFeatures)
local Identity=require(script.Parent.ArenaIdentity)
local Placement=require(script.Parent.FeaturePlacement)
local L={}
local catalogs={}
-- Independent authored manifest: ground speed, ground jump, raised jump,
-- launch rings, and fixed mechanism. Never infer required counts from a plan.
local expected={stadium={3,2,0,3,"pulse"},sky={2,0,3,3,"shuttle"},temple={2,2,0,2,"gate"},reactor={3,2,0,3,"conveyor"},frost={2,2,0,2,"glide"},harbor={2,2,0,2,"shuttle"}}
function L.valid(map,mode)
    local plan=map and map.plan
    if not plan or map.layoutFailed or not map.rush or not map.identity then return false,"missing layout" end
    if #map.rush.rails~=2 or #map.identity.rings~=map.identity.config.count or #plan.pads~=map.groundPadCount or #map.spawns~=12 then return false,"missing required device" end
    local manifest=expected[plan.arenaId]
    if not manifest or #map.pads~=manifest[1]+manifest[2]+manifest[3] or map.groundPadCount~=manifest[1]+manifest[2] or #map.identity.rings~=manifest[4] or not map.mechanism or map.mechanism.config.kind~=manifest[5] or not map.mechanism.folder.Parent then return false,"arena manifest mismatch" end
    local mech=map.mechanism
    local device=mech.config.kind=="shuttle" and mech.deck or (mech.config.kind=="gate" and mech.gate or mech.lane)
    if not device or not device.Parent then return false,"missing stage mechanism" end
    local i,speed,jump,elevated=0,0,0,0
    for _,pad in ipairs(map.pads) do
        if not pad.folder.Parent then return false,"missing pad model" end
        if pad.pos.Y<.1 then
            i+=1; if pad.pos~=plan.pads[i] then return false,"pad materialization mismatch" end
            if pad.kind=="speed" then speed+=1 elseif pad.kind=="jump" then jump+=1 else return false,"unknown ground pad" end
        elseif pad.kind=="jump" then elevated+=1 else return false,"unknown elevated pad" end
    end
    if speed~=manifest[1] or jump~=manifest[2] or elevated~=manifest[3] then return false,"pad type manifest mismatch" end
    local timed=0
    for _,rail in ipairs(map.rush.rails) do
        if rail.timed then timed+=1 end
        local found=false
        for _,spec in ipairs(plan.rails) do if spec.timed==rail.timed and spec.center==rail.center and spec.axis==rail.axis and spec.half==rail.half then found=true end end
        if not found or not rail.line.Parent or (rail.timed and rail.half<12) then return false,"rail materialization mismatch" end
    end
    if timed~=1 then return false,"missing distinct grind/shortcut" end
    local raised=0
    for index,ring in ipairs(map.identity.rings) do
        local spec=plan.rings[index]
        if not spec or ring.entry~=spec.entry or ring.landing~=spec.landing or ring.direction~=spec.direction or #ring.parts<12 then return false,"ring materialization mismatch" end
        for _,part in ipairs(ring.parts) do if not part.Parent then return false,"missing ring geometry" end end
        if ring.entry.Y>1 then raised+=1 end
    end
    if raised~=(plan.arenaId=="sky" and 1 or 0) then return false,"elevated ring manifest mismatch" end
    if (ModeRegistry.get(mode).movingVault) and #map.identity.legs~=#map.identity.config.nodes+1 then return false,"missing moving vault legs" end
    local requiredNodes=({stadium=2,sky=6,temple=4,reactor=2,frost=3,harbor=3})[plan.arenaId]
    if not plan.journey or not plan.orbNodes or #map.orbNodes~=requiredNodes or #plan.orbNodes~=requiredNodes then return false,"missing journey or elevated nodes" end
    if not plan.capacity or (ModeRegistry.get(mode).relayVault and not plan.relay) or ((ModeRegistry.get(mode).chargeStations) and not plan.charge) or ((ModeRegistry.get(mode).powerPickups) and #plan.powerSites~=3) then return false,"missing reserved reward/event" end
    return Placement.check(plan.ledger)
end
function L.build(parent,id,mode,rng,noImportedArt)
    local map=Arena.build(parent,id,nil,noImportedArt)
    local cat=catalogs[id]
    if not cat or cat.fingerprint~=Placement.fingerprint(map) then
        local ok,result=pcall(Placement.catalog,map,id)
        if not ok then warn("ORB_LAYOUT_CATALOG_FAILED",id,result); return map,false,tostring(result) end
        cat=result; catalogs[id]=cat
    end
    local plan,rejected=Placement.plan(cat,mode,rng,80)
    if not plan then
        for why,count in pairs(rejected) do warn("ORB_LAYOUT_REJECTED",id,mode,why,count) end
        return map,false,"could not place complete layout"
    end
    return L.materialize(map,id,mode,plan,rng)
end
function L.materialize(map,id,mode,plan,rng)
    plan.arenaId=id; map.plan=plan; map.layoutFailed=nil; map.layoutRng=rng; map.layoutAttempt=plan.attempt
    local ok,err=pcall(function()
        Arena.applyLayout(map,plan)
        Arena.modeArt(map,mode); Rush.build(map,mode); Identity.build(map,id,mode)
    end)
    if not ok then warn("ORB_LAYOUT_MATERIALIZATION_FAILED",id,mode,err); return map,false,tostring(err) end
    local valid,why=L.valid(map,mode)
    return map,valid,why
end
return L
