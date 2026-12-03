-- Resolved records only. Round winners use earned points, not cumulative totals.
local A={}
function A.winners(s,overall)
 local best=-1;local winners={}
 for _,p in ipairs(s.players)do
  local points=nil
  if overall then if p.status~="spectator" and #(p.dives or {})>0 then points=p.total or 0 end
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
return A
