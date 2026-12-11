-- Public-only server selection, no Roblox dependency.
local R={}
-- MemoryStore HashMap AND SortedMap SetAsync return whether an existing key
-- was overwritten. false is a successful INSERT, not a rejected write.
-- The protected-call status is the success indicator. Keep raw provider
-- errors and ticket/code contents out of client messages and logs.
function R.writeMemory(map,key,value,expiration,sortKey)
 local ok=pcall(function()
  if sortKey~=nil then map:SetAsync(key,value,expiration,sortKey)
  else map:SetAsync(key,value,expiration)end
 end)
 return ok
end
-- Roblox's current reserved-server route uses a server-generated GUID. The
-- destination's game.PrivateServerId is that exact ID; no access code is needed.
function R.reservedId(id)
 if type(id)~="string" or #id~=36 then return nil end
 local a,b,c,d,e=id:match("^(%x+)%-(%x+)%-(%x+)%-(%x+)%-(%x+)$")
 return a and #a==8 and #b==4 and #c==4 and #d==4 and #e==12 and id or nil
end
function R.expeditionTicket(t,id,place,now)
 if not R.reservedId(id) or type(t)~="table" or t.privateId~=id or t.place~=place or type(t.expires)~="number" or t.expires<=now or type(t.ids)~="table" or (t.mode~="practice" and t.mode~="public" and t.mode~="mega") then return nil end
 local seen={};local count=#t.ids
 if count>100 or (t.mode=="practice" and count~=1) or (t.mode=="public" and count<3) or (t.mode=="mega" and count<12) then return nil end
 for _,member in ipairs(t.ids)do if type(member)~="string" or not member:match("^%d+$") or seen[member]then return nil end;seen[member]=true end
 return t
end
function R.partyEntry(entry,place,now)
 if type(entry)~="table" or entry.place~=place or type(entry.expires)~="number" or entry.expires<=now or not R.reservedId(entry.privateId) then return nil end
 return entry
end
-- Correlation only: these tokens never grant admission.
function R.transferData(data,token)
 local out=table.clone(data or {});out.transferToken=token;return out
end
function R.matchesTransfer(token,options)
 if not R.reservedId(token) or not options then return false end
 local ok,data=pcall(function()return options:GetTeleportData()end)
 return ok and type(data)=="table" and data.transferToken==token
end
function R.currentAttempt(map,key,attempt)
 return attempt~=nil and map[key]==attempt
end
function R.canRecoverSave(session,now)
 return session~=nil and not session.loading and #session.queue>0 and type(session.failedSince)=="number" and now-session.failedSince>=10
end
function R.retryDelay(attempt,reason)
 if attempt>=3 then return nil end
 if reason=="Unauthorized" or reason=="GameNotFound" or reason=="GameEnded" or reason=="GameFull" or reason=="IsTeleporting" then return nil end
 return reason=="Flooded" and 5 or attempt==1 and 1.5 or 3
end
function R.code(raw)
 if type(raw)~="string" then return nil end
 local s=string.upper(raw):gsub("%s+",""):gsub("%-","")
 return #s==12 and s:match("^[A-F0-9]+$") and s or nil
end
function R.eligible(v,ownJob,place,now)
 return type(v)=="table" and type(v.job)=="string" and v.job~="" and v.job~=ownJob and v.place==place and v.public==true and v.phase=="lobby" and type(v.count)=="number" and v.count>=1 and type(v.capacity)=="number" and v.count<v.capacity and type(v.at)=="number" and now-v.at<=20 and v.at<=now+5 and (not v.depart or type(v.depart)=="number" and v.depart-now>=8)
end
function R.best(rows,ownJob,place,now)
 local best=nil
 for _,row in ipairs(rows or {})do local v=row.value;if R.eligible(v,ownJob,place,now) and (not best or v.count>best.count or v.count==best.count and v.job<best.job)then best=v end end
 return best
end
function R.minimum(mode)return mode=="practice" and 1 or mode=="mega" and 12 or 3 end
function R.bay(key)return (key=="kelp" or key=="coral" or key=="mega" or key=="practice") and key or nil end
function R.crewTarget(v,ownJob,place,now,wanted)
 if not R.eligible(v,ownJob,place,now) or type(v.bays)~="table" then return nil end
 local best=nil
 for _,b in ipairs(v.bays)do
  local key=type(b)=="table" and R.bay(b.id)
  if key and key~="practice" and (not wanted or wanted==key or wanted=="regular" and key~="mega") and b.open==true and b.launching~=true and type(b.count)=="number" and b.count>=1 and type(b.min)=="number" and type(b.capacity)=="number" and b.count<b.capacity and (not b.depart or type(b.depart)=="number" and b.depart-now>=12) then
   local score=math.min(b.count,b.min)*1000/math.max(b.min,1)+b.count
   if not best or score>best.score or score==best.score and key<best.bay then best={job=v.job,bay=key,score=score,count=b.count}end
  end
 end
 return best
end
function R.bestCrew(rows,ownJob,place,now,wanted)
 local best=nil;for _,row in ipairs(rows or {})do local v=R.crewTarget(row.value,ownJob,place,now,wanted);if v and (not best or v.score>best.score or v.score==best.score and v.job<best.job)then best=v end end;return best
end
-- Local harbor selection uses actual queue state and the same readiness metric
-- as remote discovery. Never send a regular-crew request to a Mega event.
function R.localCrew(bays,player,now,wanted)
 local best=nil;local own=nil
 for _,b in ipairs(bays or {})do
  if type(b)=="table" and R.bay(b.id) then
   if type(b.members)=="table" and table.find(b.members,player) then own=b end
   if b.id~="practice" and (wanted==b.id or wanted=="regular" and b.id~="mega") and b.open==true and not b.launching and type(b.count)=="number" and type(b.capacity)=="number" and b.count<b.capacity and type(b.min)=="number" and b.min>0 and (not b.due or b.due-now>=4) then
    local score=math.min(b.count,b.min)*1000/b.min+b.count
    local item={bay=b.id,score=score,count=b.count,name=b.name}
    if not best or score>best.score or score==best.score and b.id=="kelp" then best=item end
   end
  end
 end
 if own then return {bay=own.id,name=own.name,count=own.count,own=true,score=math.huge}end
 return best
end
function R.preferLocal(localBay,remote)
 -- Favor avoiding a cross-server transfer when readiness is nearly equivalent.
 return localBay~=nil and (localBay.own or not remote or (localBay.count>0 and localBay.score+200>=remote.score))
end
function R.inviteToken(raw)
 if type(raw)~="string" or raw:sub(1,3)~="DT:" then return nil end
 return R.reservedId(raw:sub(4))
end
function R.inviteEntry(entry,place,now)
 if type(entry)~="table" or entry.place~=place or type(entry.expires)~="number" or entry.expires<=now or not R.bay(entry.bay) then return nil end
 if entry.party and not R.code(entry.party) then return nil end
 if not entry.party and not R.reservedId(entry.job) then return nil end
 return entry
end
return R
