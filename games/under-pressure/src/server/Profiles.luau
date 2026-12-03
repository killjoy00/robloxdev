-- Server-owned cosmetic profile and personal expedition history.
-- Match scoring never depends on DataStore availability. Failed saves remain session-local.
local DS=game:GetService("DataStoreService")
local store=DS:GetDataStore("UnderPressureProfiles_v1")
local P={}
local function blank()return {records={},identity=nil,identityAt=0}end
local function normalize(value)
 local p=type(value)=="table" and value or blank()
 if type(p.records)~="table" then p.records={}end
 if type(p.identityAt)~="number" then p.identityAt=0 end
 return p
end
function P.load(id)
 local ok,data=pcall(function()return store:GetAsync("player:"..id)end)
 return normalize(ok and data or nil),ok
end
local function merge(data,record,look,at)
 data=normalize(data)
 if look and at>=(data.identityAt or 0) then data.identity=look;data.identityAt=at end
 if record then
  local found=false;for _,v in ipairs(data.records) do if v.id==record.id then found=true;break end end
  if not found then table.insert(data.records,1,record) end
 end
 while #data.records>100 do table.remove(data.records) end
 return data
end
function P.apply(data,record,look,at)return merge(data,record,look,at)end
function P.save(id,record,look,at)
 local ok,data=pcall(function()return store:UpdateAsync("player:"..id,function(old)return merge(old,record,look,at)end)end)
 return ok and normalize(data) or nil,ok
end
function P.summary(data)
 local stats={matches=0,wins=0,best=0,deepest=0,solos=0,implosions=0,dives=0}
 for _,r in ipairs(data.records or {}) do
  stats.matches+=1;if r.rank==1 then stats.wins+=1 end;stats.best=math.max(stats.best,r.total or 0)
  for _,d in ipairs(r.dives or {}) do stats.dives+=1;if d.outcome=="escaped" then stats.deepest=math.max(stats.deepest,d.depth or 0);if d.solo then stats.solos+=1 end elseif d.outcome=="lost" then stats.implosions+=1 end end
 end
 return stats
end
return P
