-- Lobby readiness and voluntary rematch consensus. Server clock only.
local C={}
function C.new()return {clients={},votes={},arrivalDue=nil,rematchDue=nil}end
function C.client(c,id)c.clients[id]=true end
function C.remove(c,id)c.clients[id]=nil;c.votes[id]=nil end
function C.unvote(c,id)c.votes[id]=nil;c.rematchDue=nil end
function C.vote(c,id,match,actual,players)
 local p=players[id];if match~=actual or not p or p.bot or p.connected==false then return false end
 c.votes[id]=not c.votes[id] or nil;return true
end
function C.count(c,players,available)
 local humans,ready,votes,rematchReady=0,0,0,0;local opted,readyIds={},{}
 for id,p in pairs(players)do if not p.bot and p.connected~=false then
  humans+=1;local ok=available(id) and c.clients[id]==true
  if ok then ready+=1;table.insert(readyIds,id)end
  if c.votes[id] then votes+=1;table.insert(opted,id);if ok then rematchReady+=1 end end
 end end
 table.sort(opted);table.sort(readyIds)
 return {humans=humans,ready=ready,votes=votes,rematchReady=rematchReady,opted=opted,readyIds=readyIds}
end
function C.arrival(c,players,available,min,expected,deadline,now)
 local v=C.count(c,players,available)
 local expired=now>=deadline;local stamp=table.concat(v.readyIds,",")
 if v.ready>=min and (expired or v.ready==v.humans and v.humans>=expected)then
  if c.arrivalStamp~=stamp then c.arrivalDue=nil end
  c.arrivalStamp=stamp;c.arrivalDue=c.arrivalDue or now+4
 else c.arrivalDue=nil;c.arrivalStamp=nil end
 v.due=c.arrivalDue;v.minimum=min;v.expected=expected;v.waitExpired=expired;v.shortfall=expired and v.ready<min
 return v,c.arrivalDue~=nil and now>=c.arrivalDue
end
function C.rematch(c,players,available,min,now)
 local v=C.count(c,players,available)
 if v.humans>=min and v.votes==v.humans and v.rematchReady==v.humans then
  c.rematchDue=c.rematchDue or now+5
 else c.rematchDue=nil end
 v.due=c.rematchDue;v.minimum=min
 return v,c.rematchDue~=nil and now>=c.rematchDue
end
function C.reset(c)c.votes={};c.rematchDue=nil;c.arrivalDue=nil;c.arrivalStamp=nil end
function C.stamp(v)
 if not v then return "" end
 return table.concat({v.humans,v.ready,v.votes,v.rematchReady,v.minimum or 0,v.expected or 0,tostring(v.due),tostring(v.waitExpired),table.concat(v.opted,","),table.concat(v.readyIds or {},",")},":")
end
return C
