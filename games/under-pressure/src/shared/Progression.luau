-- Server-derived UTC challenge windows and durable discoveries.
local P={}
local Events;if script then Events=require(script.Parent:WaitForChild("Events"))else Events=require("./Events")end
local DAY=86400000
local function blank()return {matches=0,online=0,escapes=0,deep=0,close=0,solo=0,wins=0,score=0,bestDepth=0}end
function P.keys(at)local d=math.floor((at or 0)/DAY);return d,math.floor((d+3)/7)end
local function fresh()return {days={},weeks={},discoveries={},weeklyReward=false,events={},eventCount=0}end
local function goals(day)return {{"matches",1,"Complete an expedition"},({{"deep",2,"Bank two escapes at 400m+"},{"close",1,"Earn a close call"},{"solo",1,"Escape last aboard"},{"escapes",5,"Bank five escapes"}})[day%4+1],day%2==0 and {"escapes",4,"Bank four escapes"} or {"wins",1,"Finish first or tied first"}}end
local weekly={{"matches",7,"Complete seven expeditions"},{"online",3,"Complete three human-only expeditions"},{"deep",8,"Bank eight escapes at 400m+"}}
local function rows(b,g)local r,n={},0;for _,v in ipairs(g)do local x=math.min(b[v[1]] or 0,v[2]);local done=x>=v[2];if done then n+=1 end;table.insert(r,{label=v[3],value=x,goal=v[2],done=done})end;return r,n end
function P.normalize(p,records)
 if type(p)~="table" then p=fresh();for _,r in ipairs(records or {})do P.add(p,r)end end
 p.days=p.days or {};p.weeks=p.weeks or {};p.discoveries=p.discoveries or {};p.events=p.events or {};p.eventCount=p.eventCount or 0;return p
end
function P.copy(p)p=P.normalize(p);local out=fresh();for k,v in pairs(p.days)do out.days[k]=table.clone(v)end;for k,v in pairs(p.weeks)do out.weeks[k]=table.clone(v)end;out.discoveries=table.clone(p.discoveries);out.weeklyReward=p.weeklyReward==true;out.events=table.clone(p.events);out.eventCount=p.eventCount;return out end
function P.add(p,r)
 if type(r.at)~="number" or r.at<=0 then return end
 local day,week=P.keys(r.at);local d,w=tostring(day),tostring(week)
 for _,v in ipairs(r.dives or {})do if v.outcome=="escaped" and type(v.round)=="number" and v.round>=1 and v.round<=6 then p.discoveries[tostring(v.round)]=true end end
 if #(r.dives or {})~=6 then return end
 for _,pair in ipairs({{p.days,d},{p.weeks,w}})do
  local map,key=pair[1],pair[2];local b=map[key] or blank();map[key]=b;b.matches+=1;if r.rank==1 then b.wins+=1 end
  local online=r.practice==false and (r.eligibleOnline==true or (r.eligibleOnline==nil and #(r.opponents or {})>=2));if online then b.online+=1;b.score=math.max(b.score,math.max(0,math.floor(r.total or 0)))end
  for _,v in ipairs(r.dives)do if v.outcome=="escaped" then b.escapes+=1;local depth=v.depth or 0;if depth>=400 then b.deep+=1 end;if (v.closeCallBonus or 0)>0 then b.close+=1 end;if v.solo then b.solo+=1 end;if online then b.bestDepth=math.max(b.bestDepth,math.max(0,math.floor(depth)))end end end
 end
 local ek=Events.admit(r.startedAt,r.at,r.practice==false and r.eligibleOnline==true);if ek then p.eventCount+=1;p.events[ek]=math.max(p.events[ek] or 0,math.max(0,math.floor(r.total or 0)))end
 local newest=0;for k in pairs(p.events)do newest=math.max(newest,tonumber(k) or 0)end;for k in pairs(p.events)do if (tonumber(k) or 0)<newest-8*7*DAY then p.events[k]=nil end end
 local _,n=rows(p.weeks[w],weekly);if n==3 then p.weeklyReward=true end
 for _,pair in ipairs({{p.days,day,14},{p.weeks,week,8}})do local map,newest,limit=pair[1],pair[2],pair[3];for k in pairs(map)do newest=math.max(newest,tonumber(k) or newest)end;for k in pairs(map)do if not tonumber(k) or tonumber(k)<newest-limit then map[k]=nil end end end
end
function P.level(stats)local xp=(stats.matches or 0)*40+(stats.dives or 0)*5+(stats.wins or 0)*15+(stats.closeCalls or 0)*5;local l=math.floor(math.sqrt(xp/100))+1;return {xp=xp,level=l,from=(l-1)^2*100,next=l^2*100}end
function P.view(p,stats,at)
 p=P.normalize(p);local day,week=P.keys(at);local d=p.days[tostring(day)] or blank();local w=p.weeks[tostring(week)] or blank();local daily,dd=rows(d,goals(day));local wk,wd=rows(w,weekly)
 local cup=Events.view(at);cup.best=p.events[cup.key] or 0;cup.completed=p.eventCount;cup.qualifiedScores=table.clone(p.events)
 return {cup=cup,day=day,week=week,daily=daily,weekly=wk,dailyDone=dd,weeklyDone=wd,weeklyReward=p.weeklyReward==true,discoveries=table.clone(p.discoveries),level=P.level(stats),dayReset=(day+1)*DAY,weekReset=((week+1)*7-3)*DAY,dayScore=d.score,weekScore=w.score,dayDepth=d.bestDepth,weekDepth=w.bestDepth}
end
return P
