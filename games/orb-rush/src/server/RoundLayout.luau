-- One geometry-backed plan, then materialize and admit only complete rounds.
local Arena=require(script.Parent.Arena)
local Rush=require(script.Parent.RushFeatures)
local Identity=require(script.Parent.ArenaIdentity)
local Placement=require(script.Parent.FeaturePlacement)
local L={}
local catalogs={}
function L.valid(map,mode)
    local plan=map and map.plan
    if not plan or map.layoutFailed or not map.rush or not map.identity then return false,"missing layout" end
    if #map.rush.rails~=2 or #map.identity.rings~=map.identity.config.count or #plan.pads~=map.groundPadCount then return false,"missing required device" end
    if mode=="vault" and #map.identity.legs<3 then return false,"missing moving vault legs" end
    if not plan.capacity or (mode~="vault" and not plan.relay) or ((mode=="vault" or mode=="haul") and not plan.charge) or ((mode=="coop" or mode=="power") and #plan.powerSites~=3) then return false,"missing reserved reward/event" end
    return Placement.check(plan.ledger)
end
function L.build(parent,id,mode,rng)
    local map=Arena.build(parent,id)
    local cat=catalogs[id]
    if not cat then
        local ok,result=pcall(Placement.catalog,map,id)
        if not ok then warn("ORB_LAYOUT_CATALOG_FAILED",id,result); return map,false,tostring(result) end
        cat=result; catalogs[id]=cat
    end
    local plan,rejected=Placement.plan(cat,mode,rng,80)
    if not plan then
        for why,count in pairs(rejected) do warn("ORB_LAYOUT_REJECTED",id,mode,why,count) end
        return map,false,"could not place complete layout"
    end
    map.plan=plan; map.layoutFailed=nil; map.layoutRng=rng; map.layoutAttempt=plan.attempt
    Arena.applyLayout(map,plan)
    Arena.modeArt(map,mode); Rush.build(map,mode); Identity.build(map,id,mode)
    local valid,why=L.valid(map,mode)
    return map,valid,why
end
return L
