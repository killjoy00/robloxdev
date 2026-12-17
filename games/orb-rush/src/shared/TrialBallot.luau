-- Responsive three-choice ballot. Server stages own voting deadlines.
local B={}
local function rect(x,y,w,h) return {x=math.floor(x),y=math.floor(y),w=math.floor(w),h=math.floor(h)} end
function B.plan(w,h,touch)
    local width=math.min(w-16,touch and math.max(260,math.min(440,w-210)) or 460)
    local dockHeight=116
    local dockY=math.max(4,h-12-dockHeight)
    local dock=rect((w-width)/2,dockY,width,dockHeight)
    local context=rect((w-math.min(width,244))/2,math.max(4,dock.y-50),math.min(width,244),44)
    -- Phones in landscape (short screens): a compact ballot, not a full-screen one.
    local compact=touch and h<390
    local panelW=compact and math.min(560,math.max(math.floor(w*.72),math.min(w-12,420))) or math.min(w-12,940)
    local cols=(panelW<480 and h>=390) and 1 or 3
    local rows=3/cols
    local headerH=62
    local cardH=math.min(cols==1 and 142 or (compact and 104 or 310),math.max(44,math.floor((h-84-(rows-1)*6)/rows)))
    local footerY=headerH+6+rows*cardH+(rows-1)*6+4
    local panelH=footerY+8
    local panel=rect((w-panelW)/2,math.max(0,(h-panelH)/2),panelW,panelH)
    local guide=rect((w-math.min(240,w-16))/2,math.max(4,context.y-44),math.min(240,w-16),40)
    local dash=rect((w-104)/2,math.max(4,guide.y-53),104,49)
    return {dock=dock,dockCols=4,dockRows=2,context=context,panel=panel,replacesDock=true,guide=guide,dash=dash,
        cardHeight=cardH,headerHeight=headerH,rowY=headerH+6,footerY=footerY,cols=cols,rows=rows,compact=compact}
end
B.modeNames={solo="Solo Rush",teams="Team Rush",vault="Vault Hunt",haul="Full Haul",coop="Co-op Rush",power="Power Rush"}
B.modeGoals={solo="Most points wins",teams="Bank for your team",vault="Chase the moving vault",haul="Bank full loads",coop="Fill the shared vault",power="Use power-ups"}
function B.stateText(state)
    if state.phase=="INTERMISSION" and state.queued and state.voteStage then return (state.voteStage=="arena" and "Map vote" or "Mode vote") end
    if state.queued then return "Queued" end
    return ""
end
-- Only report a meaningful live phase; idle Play needs no explanation.
-- breather: seconds between results and the first ballot (Rules.VoteBreather).
function B.dockStatus(state,remaining,stageRemaining,resultsSeconds,intermission,breather)
    local function timeText(n) return string.format("%d:%02d",math.floor(n/60),n%60) end
    if state.phase=="WAITING" then return "" end
    if state.phase=="INTERMISSION" then
        if state.queued and state.voteStage then
            return (state.voteStage=="arena" and "Map vote" or "Mode vote").." • "..stageRemaining.."s"
        end
        return "Next match in "..remaining.."s"
    elseif state.phase=="COUNTDOWN" then return "Match starts in "..remaining.."s"
    elseif state.phase=="RESULTS" and state.queued then return "Voting in "..(remaining+(breather or 0)).."s"
    elseif state.phase=="PLAYING" and state.queued then return "Next match ~"..timeText(remaining+resultsSeconds+intermission+(breather or 0))
    end
    return ""
end
return B
