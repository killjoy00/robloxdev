-- Small, optional ballot. No change to the server's voting or tie policy.
local B={}
local function rect(x,y,w,h) return {x=math.floor(x),y=math.floor(y),w=math.floor(w),h=math.floor(h)} end
function B.plan(w,h,touch)
    -- Dock is in the lower central safe region, away from upper chat/topbar
    -- and the extreme lower left/right mobile movement/jump control zones.
    local width=math.min(w-16,touch and 320 or 400)
    local dockY=h-(touch and (h<390 and 66 or 112) or 56)
    local dock=rect((w-width)/2,dockY,width,44)
    local panelW=math.min(w-16,400)
    local panelH=160
    local y=math.max(4,dock.y-panelH-6)
    -- On very short phones, the expanded panel replaces the dock.
    local replacesDock=y+panelH>dock.y-4
    if replacesDock then y=math.max(4,math.floor((h-panelH)/2)) end
    local panel=rect((w-panelW)/2,y,panelW,panelH)
    return {dock=dock,panel=panel,replacesDock=replacesDock,
        cardHeight=44,headerHeight=44,rowY=48,footerY=141}
end
B.modeNames={solo="Solo",teams="Teams",vault="Moving vault",haul="Full loads"}
B.modeGoals={solo="Most banked points",teams="Shared team score",vault="Bank at moving vault",haul="Bank complete loads"}
function B.stateText(state)
    if state.phase=="INTERMISSION" and state.queued then return "Vote • "..state.seconds.."s" end
    if state.queued then return "Queued" end
    return "Next round"
end
return B
