-- Responsive lobby dock and a dedicated, centered two-step ballot.
local B={}
local function rect(x,y,w,h) return {x=math.floor(x),y=math.floor(y),w=math.floor(w),h=math.floor(h)} end
function B.plan(w,h,touch)
    local width=math.min(w-16,touch and math.max(260,math.min(440,w-210)) or 460)
    local dockHeight=116
    local dockY=math.max(4,h-(touch and 12 or 12)-dockHeight)
    local dock=rect((w-width)/2,dockY,width,dockHeight)
    local context=rect((w-math.min(width,244))/2,math.max(4,dock.y-50),math.min(width,244),44)
    local panelW=math.min(w-12,760)
    local cols=panelW>=450 and 3 or (h>=350 and 2 or 3)
    local rows=math.ceil(6/cols)
    local headerH=44
    local cardH=math.min(118,math.max(44,math.floor((h-112-(rows-1)*6)/rows)))
    local panelH=headerH+8+rows*cardH+(rows-1)*6+54
    local panel=rect((w-panelW)/2,math.max(2,(h-panelH)/2),panelW,panelH)
    local guide=rect((w-math.min(240,w-16))/2,math.max(4,context.y-44),math.min(240,w-16),40)
    local dash=rect((w-104)/2,math.max(4,guide.y-53),104,49)
    return {dock=dock,dockCols=3,dockRows=2,context=context,panel=panel,replacesDock=true,guide=guide,dash=dash,
        cardHeight=cardH,headerHeight=headerH,rowY=headerH+8,footerY=headerH+8+rows*cardH+(rows-1)*6+6,cols=cols,rows=rows}
end
B.modeNames={solo="Solo Rush",teams="Team Rush",vault="Vault Hunt",haul="Full Haul",coop="Co-op Rush",power="Power Rush"}
B.modeGoals={solo="Most points wins",teams="Bank as a team",vault="Moving vault",haul="Bank full loads",coop="Shared vault goal",power="Use power-ups"}
function B.stateText(state)
    if state.phase=="INTERMISSION" and state.queued then return "Vote • "..state.seconds.."s" end
    if state.queued then return "Queued" end
    return "Ready to play"
end
return B
