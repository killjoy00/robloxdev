local R = {}
R.points = {1, 3, 6, 10, 15, 21, 28}
R.hazards = {0, .05, .10, .25, .40, .60, 1}
function R.new(capacity, random)
 return {capacity=capacity or 100, random=random or math.random, players={}, phase="lobby", match=0, round=0, turn=0, deadline=0, started=0, revision=0, choices={}, host=nil, last=nil}
end
function R.add(s,id,name,bot)
 if s.players[id] then return false end
 local count=0
 for _ in pairs(s.players) do count+=1 end
 if count>=s.capacity then return false end
 s.players[id]={id=id,name=name,bot=bot==true,total=0,earned=0,status=(s.phase=="lobby" or s.phase=="finished") and "ready" or "spectator"}
 if not s.host and not bot then s.host=id end
 s.revision+=1
 return true
end
local function open(s,now)
 s.started=now
 s.deadline=now+6.5
 s.choices={}
 for id,p in pairs(s.players) do
  if p.bot and p.status=="aboard" then
   local chance=({.96,.86,.72,.54,.35,.15,0})[s.turn]
   s.choices[id]={choice=s.random()<chance and "stay" or "escape",seq=0}
  end
 end
 s.revision+=1
end
local function begin(s,now)
 s.phase="dive"
 s.round+=1
 s.turn=1
 s.last=nil
 s.failure=#R.points
 for i,h in ipairs(R.hazards) do
  if s.random()<h then s.failure=i; break end
 end
 for _,p in pairs(s.players) do
  if p.status~="spectator" then p.status="aboard"; p.earned=0 end
 end
 open(s,now)
end
function R.start(s,id,now)
 if s.host~=id or (s.phase~="lobby" and s.phase~="finished") then return false end
 local count=0
 for _ in pairs(s.players) do count+=1 end
 if count<3 then return false end
 s.match+=1
 s.round=0
 for _,p in pairs(s.players) do p.status="ready";p.total=0;p.earned=0 end
 begin(s,now)
 return true
end
function R.choose(s,id,match,round,turn,choice,seq,now)
 local p=s.players[id]
 if not p or p.status~="aboard" or s.phase~="dive" or now>=s.deadline or match~=s.match or round~=s.round or turn~=s.turn then return false end
 if (choice~="stay" and choice~="escape") or type(seq)~="number" or seq~=math.floor(seq) or seq<1 or seq>1e9 then return false end
 local prev=s.choices[id]
 if prev and seq<=prev.seq then return seq==prev.seq and choice==prev.choice end
 s.choices[id]={choice=choice,seq=seq}
 return true
end
function R.advance(s,now)
 if s.phase=="break" and now>=s.deadline then begin(s,now);return true end
 if s.phase~="dive" or now<s.deadline then return false end
 local escaped,lost,aboard={},{},{}
 for id,p in pairs(s.players) do
  if p.status=="aboard" then
   local c=s.choices[id]
   if not c or c.choice=="escape" then
    p.status="escaped";p.earned=R.points[s.turn];p.total+=p.earned;table.insert(escaped,id)
   else table.insert(aboard,p) end
  end
 end
 local imploded=#aboard>0 and s.turn==s.failure
 if imploded then
  for _,p in ipairs(aboard) do p.status="lost";table.insert(lost,p.id) end
 end
 s.last={depth=s.turn*100,escaped=escaped,lost=lost,imploded=imploded}
 s.choices={}
 if imploded or #aboard==0 then
  s.phase=s.round==6 and "finished" or "break"
  s.started=now
  s.deadline=s.phase=="break" and now+4 or 0
  s.revision+=1
 else s.turn+=1;open(s,now) end
 return true
end
function R.snapshot(s,id)
 local players={}
 for _,p in pairs(s.players) do table.insert(players,table.clone(p)) end
 return {phase=s.phase,host=s.host,match=s.match,round=s.round,turn=s.turn,started=s.started,deadline=s.deadline,depth=math.max(1,s.turn)*100,points=R.points[math.max(1,s.turn)],nextPoints=R.points[s.turn+1],revision=s.revision,players=players,last=s.last,ownChoice=s.choices[id]}
end
return R
