-- Resolved records only. Round winners use earned points, not cumulative totals.
local A={}
local Rules=script and require(script.Parent:WaitForChild("Rules")) or require("./Rules")
local function eligible(s,p)return p.status~="spectator" and (s.phase~="finished" or s.tutorial or Rules.completed(p))end
function A.winners(s,overall)
 local best=-1;local winners={}
 for _,p in ipairs(s.players)do
  local points=nil
  if overall then if eligible(s,p) and #(p.dives or {})>0 then points=p.total or 0 end
  else for _,d in ipairs(p.dives or {})do if d.round==s.round then points=d.points;break end end end
  if points~=nil then
   if points>best then best=points;winners={p}
   elseif points==best then table.insert(winners,p)end
  end
 end
 table.sort(winners,function(a,b)return a.id<b.id end)
 if best<=0 then return {},0 end
 return winners,best
end
-- Stable competition ranking: tied scores share a place.
function A.standings(s,overall)
 local rows={}
 for _,q in ipairs(s.players)do
  local d=nil;for _,entry in ipairs(q.dives or {})do if entry.round==s.round then d=entry;break end end
  if overall and #(q.dives or {})>0 and eligible(s,q) or not overall and d then
   table.insert(rows,{player=q,points=overall and (q.total or 0) or d.points,record=d})
  end
 end
 table.sort(rows,function(a,b)return a.points==b.points and a.player.id<b.player.id or a.points>b.points end)
 local rank=0;local last=nil;for i,r in ipairs(rows)do if r.points~=last then rank=i;last=r.points end;r.rank=rank end
 return rows
end
function A.stage(age,imploded,finished)
 if imploded and age<2.6 then return "collapse" end
 if age<7 then return "round" end
 if finished then return "overall" end
 if age<14 then return "podium" end
 return "next"
end
function A.highlights(s)
 local h={}
 local function offer(key,q,d,value)
  if value<=0 then return end
  local prior=h[key]
  if not prior or value>prior.value or value==prior.value and q.id<prior.player.id then h[key]={player=q,record=d,value=value}end
 end
 for _,q in ipairs(s.players)do if eligible(s,q)then for _,d in ipairs(q.dives or {})do
  if d.outcome=="escaped" then offer("deepest",q,d,d.depth or 0);if (d.closeCallBonus or 0)>0 then offer("close",q,d,d.depth or 0)end;if d.solo then offer("solo",q,d,d.points or 0)end
  elseif d.outcome=="lost" then offer("gamble",q,d,math.max(0,((d.depth or 100)/100-1)*((d.depth or 100)/100)/2))end
 end end end
 return h
end
return A
