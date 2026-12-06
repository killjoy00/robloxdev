-- Device-safe pixel budgets; the actual game world takes priority over chrome.
local M={}
function M.plan(w,h)
 w=math.max(1,math.floor(w));h=math.max(1,math.floor(h))
 local compact=w<740 or h<500
 local short=compact and w>h and h<430
 local console=not compact and 228 or short and math.clamp(math.floor(h*.32),72,100) or math.clamp(math.floor(h*.26),148,162)
 local harbor=not compact and 146 or short and 82 or 112
 local strip=compact and 40 or 49
 local top=compact and strip+4 or 176
 local bottom=h-console-8
 return {w=w,h=h,compact=compact,short=short,console=console,harbor=harbor,strip=strip,sceneTop=top,sceneBottom=bottom,sceneHeight=math.max(1,bottom-top),sceneCenter=(top+bottom)/2}
end
-- Fit the actual seats, not an arbitrary width designed for a desktop cabin.
function M.fit(seats,aspect,clearFraction)
 if #seats==0 then return nil end
 local minX,maxX,minY,maxY,minZ,maxZ=math.huge,-math.huge,math.huge,-math.huge,math.huge,-math.huge
 for _,s in ipairs(seats)do
  local k=s.scale
  minX=math.min(minX,s.x-2.1*k);maxX=math.max(maxX,s.x+2.1*k)
  minY=math.min(minY,s.y);maxY=math.max(maxY,s.y+4.5*k)
  minZ=math.min(minZ,s.z-1.6*k);maxZ=math.max(maxZ,s.z+1.6*k)
 end
 local tan=math.tan(math.rad(34))
 local halfW=(maxX-minX)/2+1.4
 local halfH=(maxY-minY)/2+.8
 local depth=(maxZ-minZ)/2
 local dist=math.max(13,halfW/(tan*math.max(.35,aspect)*.9)+depth+2,halfH/(tan*math.clamp(clearFraction,.25,.9)*.90)+depth+2)
 return {x=(minX+maxX)/2,y=(minY+maxY)/2,z=(minZ+maxZ)/2,distance=dist}
end
-- Decisions outrank optional panels; routine snapshots must not dismiss a drawer.
function M.closeForDecision(compact,previousKey,nextKey,choosing)
 return compact and choosing and previousKey~=nextKey
end
-- Outcome cards and explicitly opened drawers never compete for the same space.
-- On phones the result card temporarily owns the console's area, with Continue
-- returning to the normal rematch/harbor controls immediately.
function M.presentation(compact,phase,choosing,drawerOpen,outcomePending)
 local outcome=outcomePending and not drawerOpen and not choosing and (phase=="break" or phase=="finished")
 local console=not (compact and (outcome or (drawerOpen and not choosing)))
 return outcome==true,console
end
function M.outcomeHeight(plan)
 return math.max(1,math.min(380,plan.h-plan.strip-4-8-44))
end
return M
