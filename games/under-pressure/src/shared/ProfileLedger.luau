-- Durable lifetime totals, recent history and bounded replay receipts.
-- No Roblox dependencies: tested against migration, pruning and duplicate delivery.
local L={}
local Progress,Rules
if script then Progress=require(script.Parent:WaitForChild("Progression"));Rules=require(script.Parent:WaitForChild("Rules"))else Progress=require("./Progression");Rules=require("./Rules")end
L.historyLimit=100
L.receiptLimit=1024
local function blankStats()
 return {matches=0,wins=0,best=0,deepest=0,solos=0,implosions=0,dives=0,online=0,practice=0,closeCalls=0,soloLaunches=0}
end
local function count(stats,r)
 stats.matches+=1;if r.rank==1 then stats.wins+=1 end
 if r.practice then stats.practice+=1 else stats.online+=1 end
 stats.best=math.max(stats.best,r.total or 0)
 for _,d in ipairs(r.dives or {})do
  stats.dives+=1
  if d.outcome=="escaped" then
   stats.deepest=math.max(stats.deepest,d.depth or 0)
   if d.solo then stats.solos+=1 end
   if (d.closeCallBonus or 0)>0 then stats.closeCalls+=1 end
   if (d.soloLaunchBonus or 0)>0 then stats.soloLaunches+=1 end
  elseif d.outcome=="lost" then stats.implosions+=1 end
 end
end
local function newer(a,b)
 local at,bt=a.at or 0,b.at or 0
 return at>bt or at==bt and tostring(a.id)>tostring(b.id)
end
local function trim(p)
 table.sort(p.records,newer)
 while #p.records>L.historyLimit do table.remove(p.records)end
 table.sort(p.receipts,newer)
 while #p.receipts>L.receiptLimit do
  local removed=table.remove(p.receipts)
  if not p.receiptFloor or newer(removed,p.receiptFloor)then p.receiptFloor=removed end
 end
end
function L.normalize(value)
 local p=type(value)=="table" and value or {}
 if type(p.records)~="table" then p.records={} end
 if type(p.identityAt)~="number" then p.identityAt=0 end
 if type(p.unlocked)~="table" then p.unlocked={confetti=true} end
 if type(p.lifetime)~="table" then
  p.lifetime=blankStats();p.receipts={};local unique={};local records={}
  for _,r in ipairs(p.records)do if type(r.id)=="string" and not unique[r.id] then
   unique[r.id]=true;count(p.lifetime,r);table.insert(records,r);table.insert(p.receipts,{id=r.id,at=r.at or 0})
  end end
  p.records=records;p.schema=2
 end
 if type(p.receipts)~="table" then p.receipts={} end
 for k,v in pairs(blankStats())do if type(p.lifetime[k])~="number" then p.lifetime[k]=v end end
 p.progress=Progress.normalize(p.progress,p.records);trim(p);return p
end
function L.copy(value)
 local p=L.normalize(value)
 return {schema=2,progress=Progress.copy(p.progress),lifetime=table.clone(p.lifetime),records=table.clone(p.records),receipts=table.clone(p.receipts),receiptFloor=p.receiptFloor,identity=p.identity and table.clone(p.identity),identityAt=p.identityAt,unlocked=table.clone(p.unlocked)}
end
function L.apply(value,record,look,at)
 local p=L.normalize(value)
 if look and at>=p.identityAt then p.identity=look;p.identityAt=at end
 if record and type(record.id)=="string" and Rules.completed(record)then
  local seen=false
  for _,r in ipairs(p.receipts)do if r.id==record.id then seen=true;break end end
  -- Receipts older than the retained window cannot be replayed. A delayed old
  -- submission below the watermark is rejected rather than double-counted.
  if not seen and (not p.receiptFloor or newer(record,p.receiptFloor)) then
   count(p.lifetime,record);Progress.add(p.progress,record);table.insert(p.records,record);table.insert(p.receipts,{id=record.id,at=record.at or 0});trim(p)
  end
 end
 return p
end
function L.summary(value)return table.clone(L.normalize(value).lifetime)end
return L
