-- One geometry-backed plan, then materialize and admit only complete rounds.
local Arena=require(script.Parent.Arena)
local Rush=require(script.Parent.RushFeatures)
local Identity=require(script.Parent.ArenaIdentity)
local Placement=require(script.Parent.FeaturePlacement)
local L={}
local catalogs={}
local expected={stadium={5,0,"pulse"},sky={2,3,"shuttle"},temple={4,0,"gate"},reactor={5,0,"conveyor"},frost={4,0,"glide"},harbor={4,0,"shuttle"}}
function L.valid(map,mode)
    local plan=map and map.plan
    if not plan or map.layoutFailed or not map.rush or not map.identity then return false,"missing layout" end
    if #map.rush.rails~=2 or #map.identity.rings~=map.identity.config.count or #plan.pads~=map.groundPadCount or #map.spawns~=12 then return false,"missing required device" end
    local manifest=expected[plan.arenaId]
    if not manifest or #map.pads~=manifest[1]+manifest[2] or map.groundPadCount~=manifest[1] or not map.mechanism or map.mechanism.config.kind~=manifest[3] or not map.mechanism.folder.Parent then return false,"arena manifest mismatch" end
    local i=0
    for _,pad in ipairs(map.pads) do if pad.pos.Y<.1 then i+=1; if pad.pos~=plan.pads[i] or not pad.folder.Parent then return false,"pad materialization mismatch" end end end
    for _,rail in ipairs(map.rush.rails) do
        local found=false
        for _,spec in ipairs(plan.rails) do if spec.timed==rail.timed and spec.center==rail.center and spec.axis==rail.axis and spec.half==rail.half then found=true end end
        if not found or not rail.line.Parent or (rail.timed and rail.half<12) then return false,"rail materialization mismatch" end
    end
    local raised=0
    for index,ring in ipairs(map.identity.rings) do
        local spec=plan.rings[index]
        if not spec or ring.entry~=spec.entry or ring.landing~=spec.landing or ring.direction~=spec.direction or #ring.parts<12 then return false,"ring materialization mismatch" end
        if ring.entry.Y>1 then raised+=1 end
    end
    if map.folder.Name=="Sky Circuit" and raised<1 then return false,"missing elevated ring" end
    if mode=="vault" and #map.identity.legs~=#map.identity.config.nodes+1 then return false,"missing moving vault legs" end
    if not plan.capacity or (mode~="vault" and not plan.relay) or ((mode=="vault" or mode=="haul") and not plan.charge) or ((mode=="coop" or mode=="power") and #plan.powerSites~=3) then return false,"missing reserved reward/event" end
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
    plan.arenaId=id; map.plan=plan; map.layoutFailed=nil; map.layoutRng=rng; map.layoutAttempt=plan.attempt
    Arena.applyLayout(map,plan)
    Arena.modeArt(map,mode); Rush.build(map,mode); Identity.build(map,id,mode)
    local valid,why=L.valid(map,mode)
    return map,valid,why
end
return L
