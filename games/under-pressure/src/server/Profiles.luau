-- Server-owned lifetime career and cosmetic profile; UpdateAsync is authoritative.
local DS=game:GetService("DataStoreService")
local store=DS:GetDataStore("UnderPressureProfiles_v1")
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Rules=require(shared:WaitForChild("Rules"))
local Ledger=require(shared:WaitForChild("ProfileLedger"))
local Cosmetics=require(shared:WaitForChild("CosmeticCatalog"))
local Progress=require(shared:WaitForChild("Progression"))
local P={}
local function unlock(p)
 local stats=Ledger.summary(p)
 for id in pairs(Rules.earnedVictories(stats))do p.unlocked[id]=true end
 p.unlocked=Cosmetics.earn(stats,p.unlocked)
 if p.progress.weeklyReward then p.unlocked["suit:aurora"]=true;p.unlocked.aurora=true end
 return p
end
function P.load(id)
 local ok,data=pcall(function()return store:GetAsync("player:"..id)end)
 return unlock(Ledger.normalize(ok and data or nil)),ok
end
function P.copy(data)return Ledger.copy(data)end
function P.apply(data,record,look,at)return unlock(Ledger.apply(data,record,look,at))end
function P.save(id,record,look,at)
 local ok,data=pcall(function()return store:UpdateAsync("player:"..id,function(old)return P.apply(old,record,look,at)end)end)
 return ok and unlock(Ledger.normalize(data)) or nil,ok
end
function P.progress(data,at)local p=Ledger.normalize(data);return Progress.view(p.progress,Ledger.summary(p),at)end
function P.summary(data)return Ledger.summary(data)end
function P.unlocked(data)
 local p=unlock(Ledger.normalize(data));return table.clone(p.unlocked)
end
return P
