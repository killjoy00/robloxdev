-- An isolated client-side lesson using the same Rules module. Never sent to a server,
-- never part of the server's match or profile. Only this training route is scripted.
local T={}
function T.new(R,id,name,look,matchId)
 local s
 s=R.new(3,function()return s.turn>=3 and .001 or .999 end,function()return .5 end)
 s.match=matchId-1
 assert(R.add(s,id,name,false));assert(R.add(s,"lesson-pebble","Pebble",true));assert(R.add(s,"lesson-fin","Fin",true))
 local p=s.players[id];for _,k in ipairs({"animal","suit","accessory","pod","victory"})do p[k]=look and look[k] or nil end
 local pebble=s.players["lesson-pebble"];pebble.animal="turtle";pebble.suit="mint";pebble.accessory="flower";pebble.pod="teacup";pebble.personality="Cautious"
 local fin=s.players["lesson-fin"];fin.animal="shark";fin.suit="sky";fin.accessory="captain";fin.pod="rocket";fin.personality="Daredevil"
 return {rules=R,state=s,id=id,matchId=matchId}
end
local function scripted(t)
 for id,p in pairs(t.state.players)do if p.bot and p.status=="aboard" then t.state.choices[id]={choice=id=="lesson-pebble" and t.state.turn==1 and "escape" or "stay",seq=0}end end
end
function T.start(t,now)
 if not t.rules.start(t.state,t.id,now)then return false end;scripted(t);return true
end
function T.choose(t,m,r,turn,choice,seq,now)return t.rules.choose(t.state,t.id,m,r,turn,choice,seq,now)end
function T.react(t,code,now)return t.rules.react(t.state,t.id,code,now)end
function T.advance(t,now)
 if t.state.phase~="dive" then return false end
 if not t.rules.advance(t.state,now)then return false end
 if t.state.phase=="break" then t.state.phase="finished";t.state.deadline=0;t.state.revision+=1
 elseif t.state.phase=="dive" then scripted(t)end
 return true
end
function T.snapshot(t)
 local s=t.rules.snapshot(t.state,t.id);s.tutorial=true;s.rounds=1;return s
end
return T
