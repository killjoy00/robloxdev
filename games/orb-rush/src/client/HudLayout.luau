-- Apply real HUD widget geometry using the explicit view contract.
local H={}
local Layout=require(game:GetService("ReplicatedStorage").Shared.Layout)
function H.put(obj,r)
    obj.AnchorPoint=Vector2.zero
    obj.Position=UDim2.fromOffset(r.x,r.y)
    obj.Size=UDim2.fromOffset(r.w,r.h)
end
local put=H.put
function H.apply(view,plan,prefs)
    assert(view.meter and view.meter:IsA("Frame"),"HudView must export carry meter")
    local minimap,spectate,top,lead,dash,guide,vote,result=view.minimap,view.spectate,view.top,view.lead,view.dash,view.guide,view.vote,view.result
    local career,careerToggle,queueToggle,toggle,mute,toast,topMax,resultMax=view.career,view.careerToggle,view.queueToggle,view.toggle,view.mute,view.toast,view.topMax,view.resultMax
    local voteMax,stage,rank,timer,timerRule,bank,carry,meter=view.voteMax,view.stage,view.rank,view.timer,view.timerRule,view.bank,view.carry,view.meter
    local hint,guideText,leaderRows,voteSub,podiumRows,winner,awards,haulAward=view.hint,view.guideText,view.leaderRows,view.voteSub,view.podiumRows,view.winner,view.awards,view.haulAward
    local resultPersonal=view.resultPersonal
    local short=plan.short
    local mm=short and 76 or 104
    minimap.frame.Position=UDim2.fromOffset(8,plan.top.h+62); minimap.frame.Size=UDim2.fromOffset(mm,mm)
    spectate.Position=UDim2.fromOffset(8,plan.top.h+62)
    for _,pair in ipairs({{top,plan.top},{lead,plan.lead},{dash,plan.dash},{guide,plan.guide},{vote,plan.vote},{result,plan.result},{career,plan.career},{careerToggle,plan.careerButton},{queueToggle,plan.queueButton},{toggle,plan.scoreButton},{mute,plan.mute},{toast,plan.toast}}) do put(pair[1],pair[2]) end
    topMax.MaxSize=Vector2.new(560,plan.top.h)
    resultMax.MaxSize=Vector2.new(460,plan.result.h)
    voteMax.MaxSize=Vector2.new(500,plan.vote.h)
    local extra=prefs.largeText and 2 or 0
    stage.TextSize=(short and 12 or 14)+extra; rank.TextSize=(short and 12 or 14)+extra; timer.TextSize=(short and 21 or 24)+extra
    timerRule.Position=UDim2.new(.5,0,0,short and 27 or 32)
    local header=Layout.header(short)
    local captionY,numberY=header.captionY,header.numberY
    view.bankCaption.Position=UDim2.fromOffset(12,captionY)
    view.carryCaption.Position=UDim2.new(.5,0,0,captionY)
    view.bankCaption.Size=UDim2.new(.48,-12,0,header.captionH); view.carryCaption.Size=UDim2.new(.5,-12,0,header.captionH)
    view.bankCaption.TextSize=short and 9 or 10; view.carryCaption.TextSize=short and 9 or 10
    bank.Position=UDim2.fromOffset(12,numberY); bank.Size=UDim2.new(.48,-12,0,header.numberH)
    bank.TextSize=short and 16 or (20+extra)
    carry.Position=UDim2.new(.5,0,0,numberY); carry.Size=UDim2.new(.50,-12,0,header.numberH)
    carry.TextSize=short and 16 or (19+extra)
    timer.Size=UDim2.fromOffset(72,short and 23 or 28)
    meter.Position=UDim2.new(0,12,0,header.meterY)
    meter.Size=UDim2.new(1,-24,0,header.meterH)
    hint.Position=UDim2.new(0,10,0,header.hintY)
    hint.Size=UDim2.new(1,-20,0,header.hintH)
    hint.TextSize=(plan.top.w<360 and 11 or 13)+extra
    guideText.TextSize=plan.compact and 12 or 14
    for i,row in ipairs(leaderRows) do
        local height=short and 18 or 23
        row.Position=UDim2.fromOffset(8,29+(i-1)*height)
        row.Size=UDim2.new(1,-16,0,height-1)
        row.Visible=29+i*height<=plan.lead.h
        view.ui.resizeScoreRow(row,height,false,prefs.largeText)
    end
    for id,tile in pairs(view.mapTiles) do
        local btn=view.voteButtons[id]
        btn.Size=UDim2.new(1/3,-10,0,plan.expandedVote and 110 or 44)
        tile.layout(plan.expandedVote)
    end
    for i,id in ipairs(view.modeOrder) do
        local btn=view.modeButtons[id]
        if plan.expandedVote then
            btn.Position=UDim2.new(((i-1)%2)/2,5,0,52+math.floor((i-1)/2)*55)
            btn.Size=UDim2.new(.5,-10,0,51); btn.TextSize=14
        else
            btn.Position=UDim2.new((i-1)/4,3,0,52)
            btn.Size=UDim2.new(.25,-6,0,44); btn.TextSize=11
        end
    end
    voteSub.Position=UDim2.new(0,8,0,plan.expandedVote and 162 or 96)
    voteSub.Size=UDim2.new(1,-16,0,14); voteSub.TextSize=plan.tiny and 10 or 11
    view.lobbyStrip.Position=UDim2.fromOffset(8,181)
    view.lobbyStrip.Size=UDim2.new(1,-16,0,29); view.lobbyStrip.Visible=plan.lobbyDetail
    toast.TextSize=plan.tiny and 12 or 15
    for i,row in ipairs(podiumRows) do
        row.Position=UDim2.fromOffset(15,(short and 28 or 45)+(i-1)*(short and 19 or 27))
        row.Size=UDim2.new(1,-30,0,short and 19 or 25)
        view.ui.resizeScoreRow(row,short and 19 or 25,true,prefs.largeText)
    end
    winner.Position=UDim2.fromOffset(10,short and 3 or 10); winner.Size=UDim2.new(1,-20,0,short and 24 or 29)
    winner.TextSize=short and 15 or 19
    awards.Position=UDim2.new(0,10,0,short and 87 or 126)
    awards.Size=UDim2.new(1,-20,0,short and 20 or 18)
    haulAward.Position=UDim2.new(0,10,0,short and 107 or 145)
    haulAward.Size=UDim2.new(1,-20,0,18)
    haulAward.Visible=not short
    for _,tile in ipairs(view.resultMetrics) do tile.Visible=plan.expandedResult end
    resultPersonal.Position=UDim2.new(0,8,1,-24); resultPersonal.Size=UDim2.new(1,-16,0,22); resultPersonal.TextSize=short and 12 or 13

end
return H
