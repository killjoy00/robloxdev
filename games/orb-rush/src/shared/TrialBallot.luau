-- Responsive three-choice ballot. Server stages own voting deadlines.
local B={}
local function rect(x,y,w,h) return {x=math.floor(x),y=math.floor(y),w=math.floor(w),h=math.floor(h)} end
function B.plan(w,h,touch)
    local width=math.min(w-16,touch and math.max(260,math.min(440,w-210)) or 460)
    local dockHeight=116
    local dockY=math.max(4,h-12-dockHeight)
    local dock=rect((w-width)/2,dockY,width,dockHeight)
    local context=rect((w-math.min(width,244))/2,math.max(4,dock.y-50),math.min(width,244),44)
    local panelW=math.min(w-12,940)
    local cols=(panelW<480 and h>=390) and 1 or 3
    local rows=3/cols
    local headerH=62
    local cardH=math.min(cols==1 and 142 or 290,math.max(44,math.floor((h-104-(rows-1)*6)/rows)))
    local footerY=headerH+6+rows*cardH+(rows-1)*6+4
    local panelH=footerY+28
    local panel=rect((w-panelW)/2,math.max(0,(h-panelH)/2),panelW,panelH)
    local guide=rect((w-math.min(240,w-16))/2,math.max(4,context.y-44),math.min(240,w-16),40)
    local dash=rect((w-104)/2,math.max(4,guide.y-53),104,49)
    return {dock=dock,dockCols=3,dockRows=2,context=context,panel=panel,replacesDock=true,guide=guide,dash=dash,
        cardHeight=cardH,headerHeight=headerH,rowY=headerH+6,footerY=footerY,cols=cols,rows=rows}
end
B.modeNames={solo="Solo Rush",teams="Team Rush",vault="Vault Hunt",haul="Full Haul",coop="Co-op Rush",power="Power Rush"}
B.modeGoals={solo="Most points wins",teams="Bank for your team",vault="Chase the moving vault",haul="Bank full loads",coop="Fill the shared vault",power="Use power-ups"}
function B.stateText(state)
    if state.phase=="INTERMISSION" and state.queued and state.voteStage then return (state.voteStage=="arena" and "Map vote" or "Mode vote") end
    if state.queued then return "Queued" end
    return "Ready to play"
end
return B
