-- One geometry-backed plan, then materialize and admit only complete rounds.
local ModeRegistry=require(game:GetService("ReplicatedStorage").Shared.ModeRegistry)
local Arena=require(script.Parent.Arena)
local Rush=require(script.Parent.RushFeatures)
local Identity=require(script.Parent.ArenaIdentity)
local Placement=require(script.Parent.FeaturePlacement)
local L={}
local catalogs={}
-- Independent authored manifest: ground speed, ground jump, raised jump,
-- and fixed mechanism. Never infer required counts from a plan.
local expected={stadium={3,2,0,"pulse"},sky={2,0,3,"shuttle"},temple={2,2,0,"gate"},reactor={3,2,0,"conveyor"},frost={2,2,0,"glide"},harbor={2,2,0,"shuttle"}}
function L.valid(map,mode)
    local plan=map and map.plan
    if not plan or map.layoutFailed or not map.rush or not map.identity then return false,"missing layout" end
    if not plan.shortcutAudit or plan.shortcutAudit.qualified or #plan.rails~=0 or #map.rush.rails~=0 then return false,"unqualified legacy shortcut" end
    local cut=plan.bankCut
    local expectedRings=cut and 1 or 0
    if #plan.rings~=expectedRings or #map.identity.rings~=expectedRings then return false,"unqualified ring count" end
    if cut then
        local actual=map.bankCut
        local ring=map.identity.rings[1]
        local folder=map.folder:FindFirstChild("Bank return terrace")
        local wall=folder and folder:FindFirstChild("Return terrace divider")
        if not actual or actual.entry~=cut.entry or not cut.audit.qualified or not wall or not wall.CanCollide or not ring.bankCut or ring.entry~=cut.entry or ring.landing~=cut.landing then return false,"incomplete bank cut" end
    elseif map.bankCut or map.folder:FindFirstChild("Bank return terrace") then return false,"unqualified terrace" end
    if #plan.pads~=map.groundPadCount or #map.spawns~=12 then return false,"missing required device" end
    local manifest=expected[plan.arenaId]
    if not manifest or #map.pads~=manifest[1]+manifest[2]+manifest[3] or map.groundPadCount~=manifest[1]+manifest[2] or not map.mechanism or map.mechanism.config.kind~=manifest[4] or not map.mechanism.folder.Parent then return false,"arena manifest mismatch" end
    local mech=map.mechanism
    local device=mech.config.kind=="shuttle" and mech.deck or (mech.config.kind=="gate" and mech.gate or mech.lane)
    if mech.config.kind=="shuttle" then
        if not mech.retired or device or #mech.folder:GetChildren()~=0 then return false,"unqualified shuttle present" end
    elseif mech.retired or not device or not device.Parent then return false,"missing stage mechanism" end
    local i,speed,jump,elevated=0,0,0,0
    for _,pad in ipairs(map.pads) do
        if not pad.folder.Parent then return false,"missing pad model" end
        if pad.pos.Y<.1 then
            i+=1; if pad.pos~=plan.pads[i] then return false,"pad materialization mismatch" end
            if pad.kind=="speed" then speed+=1 elseif pad.kind=="jump" then jump+=1 else return false,"unknown ground pad" end
        elseif pad.kind=="jump" then elevated+=1 else return false,"unknown elevated pad" end
    end
    if speed~=manifest[1] or jump~=manifest[2] or elevated~=manifest[3] then return false,"pad type manifest mismatch" end
    if (ModeRegistry.get(mode).movingVault) and #map.identity.legs~=#map.identity.config.nodes+1 then return false,"missing moving vault legs" end
    local requiredNodes=({stadium=2,sky=6,temple=4,reactor=2,frost=3,harbor=3})[plan.arenaId]
    if not plan.seedGround or #plan.seedGround~=2 or not plan.orbNodes or #map.orbNodes~=requiredNodes or #plan.orbNodes~=requiredNodes then return false,"missing seed or elevated nodes" end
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
