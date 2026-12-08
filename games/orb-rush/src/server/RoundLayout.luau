-- Build only validated round layouts. Retry seeded variants before fallback.
local Arena=require(script.Parent.Arena)
local Rush=require(script.Parent.RushFeatures)
local Identity=require(script.Parent.ArenaIdentity)
local L={}
function L.valid(map,mode)
    return not map.layoutFailed and #map.rush.rails==2 and #map.identity.rings==map.identity.config.count and (mode~="vault" or #map.identity.legs>=3)
end
function L.build(parent,id,mode,rng)
    local candidate
    for attempt=1,5 do
        if candidate then candidate.folder:Destroy() end
        candidate=Arena.build(parent,id,attempt<5 and Random.new(rng:NextInteger(1,2147483646)) or nil)
        Arena.modeArt(candidate,mode); Rush.build(candidate,mode); Identity.build(candidate,id,mode)
        candidate.layoutAttempt=attempt
        if L.valid(candidate,mode) then return candidate,true end
    end
    return candidate,false
end
return L
