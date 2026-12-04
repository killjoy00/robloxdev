local L=require("../src/shared/StarportLayout")
local C=require("../src/shared/Campaign")
local M=require("../src/shared/Meta")
local A=require("../src/shared/Choices")
local used={}
for i,id in ipairs(C.ShipOrder) do
    local b=L.ship(i,id);assert(b.value==id and b.x>=-63 and b.x<=63 and b.promptZ>b.z and not used[b.id]);used[b.id]=true
    local t,key=L.resolve(b.id,C.Ships,M.Pilots,A.Artifacts);assert(t=="fleet" and key==id)
end
for _,s in ipairs(L.Stations) do
    assert(not used[s.id] and math.abs(s.x)<L.Floor[1]/2 and math.abs(s.z)<L.Floor[2]/2)
    used[s.id]=true;assert(L.resolve(s.id,C.Ships,M.Pilots,A.Artifacts)==s.tab)
end
for _,id in ipairs(M.PilotOrder) do local t,k=L.resolve("pilot:"..id,C.Ships,M.Pilots,A.Artifacts);assert(t=="pilots" and k==id) end
for _,id in ipairs(A.ArtifactOrder) do local t,k=L.resolve("artifact:"..id,C.Ships,M.Pilots,A.Artifacts);assert(t=="artifacts" and k==id) end
for _,id in ipairs({"ship:invalid","pilot:invalid","artifact:invalid","launch","buyShip","ship:vanguard:bogus"}) do assert(L.resolve(id,C.Ships,M.Pilots,A.Artifacts)==nil) end
assert(L.available({}) and not L.available(nil))
for _,key in ipairs({"loading","busy","blocked","run","suspended","pendingPurchase"}) do assert(not L.available({[key]=true})) end
assert(not C.owned({stats={}},"lancer") and C.owned({stats={}},"vanguard"))
print("Starport: all seven ship berths, ten stations, pilot/artifact lookups and busy/ownership guards passed")
return true
