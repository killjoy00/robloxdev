-- Presentation only; never use the hidden hull limit or alter server timers.
local M={}
function M.pose(depth,fraction,active,reduced)
 local d=math.max(0,(tonumber(depth) or 100)-100)
 local f=math.clamp(tonumber(fraction) or 0,0,1)
 local pulse=active and math.sin(math.pi*math.clamp(f/.30,0,1)) or 0
 if reduced then d=math.floor(d/100)*100;pulse=0 end
 return {travel=d*.105,dark=math.clamp(((tonumber(depth) or 100)-100)/650,0,1),pulse=pulse,
  -- ShipArt's bow is on the left, so positive roll pitches it down.
  tilt=not reduced and active and (.105+pulse*.15) or 0,
  drop=not reduced and active and (-.15-pulse*.50) or 0}
end
function M.bandY(origin,travel,layer,span)
 return (origin+travel*(.30+layer*.34)+span*.5)%span-span*.5
end
-- Classify only public time and resolved outcomes, not the pending choice.
function M.beat(phase,fraction,age,escaped,imploded)
 if phase=="lobby" then return "ready" end
 if escaped>0 and age<.45 then return "release" end
 if imploded then return "collapse" end
 if escaped>0 and age<2.15 then return "release" end
 if phase=="dive" then return fraction<.25 and "approach" or "decision" end
 return "complete"
end
-- Representative visual rigs only. Keep own pod first; scoreboard counts are untouched.
function M.visiblePods(ids,own)
 local ordered=table.clone(ids)
 table.sort(ordered,function(a,b)if a==own then return b~=own elseif b==own then return false end;return a<b end)
 while #ordered>12 do table.remove(ordered)end
 return ordered
end
return M
