-- Apply real HUD widget geometry using the explicit view contract.
local H={}
local Layout=require(game:GetService("ReplicatedStorage").Shared.Layout)
local Ballot=require(game:GetService("ReplicatedStorage").Shared.TrialBallot)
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
    local stage,rank,timer,timerRule,bank,carry,meter=view.stage,view.rank,view.timer,view.timerRule,view.bank,view.carry,view.meter
    local hint,guideText,leaderRows,voteSub,podiumRows,winner,awards,haulAward=view.hint,view.guideText,view.leaderRows,view.voteSub,view.podiumRows,view.winner,view.awards,view.haulAward
    local resultPersonal=view.resultPersonal
    local short=plan.short
    local mm=short and 76 or 104
    minimap.frame.Position=UDim2.fromOffset(8,plan.minimapY); minimap.frame.Size=UDim2.fromOffset(mm,mm)
    for _,pair in ipairs({{top,plan.top},{lead,plan.lead},{dash,plan.dash},{guide,plan.guide},{result,plan.result},{career,plan.career},{toggle,plan.scoreButton},{mute,plan.mute},{toast,plan.toast}}) do put(pair[1],pair[2]) end
    -- The slim header lives in Roblox's top bar strip when it fits there.
    top.Parent=plan.topInBar and view.barGui or view.gui
    put(view.resultInvite,plan.resultInvite)
    view.resultInvite.Text=plan.resultInviteInside and "Invite" or "Invite friends"
    topMax.MaxSize=Vector2.new(560,plan.top.h)
    resultMax.MaxSize=Vector2.new(460,plan.result.h)
    view.quickPlay.layout(Ballot.plan(plan.w,plan.h,plan.touch))
    local extra=prefs.largeText and 2 or 0
    local header=Layout.header(short)
    local slim=header.slim==true
    view.slim=slim
    stage.TextSize=(slim and 10 or 13)+extra; rank.TextSize=13+extra; timer.TextSize=(slim and 16 or 22)+extra
    rank.Visible=not slim; hint.Visible=not slim
    if slim then
        -- One slim row: BANKED/timer/CARRY captions, numbers below, stage under the timer.
        stage.Position=UDim2.new(.5,-80,0,header.stageY); stage.Size=UDim2.fromOffset(160,header.stageH)
        stage.TextXAlignment=Enum.TextXAlignment.Center
        timer.Position=UDim2.new(.5,-36,0,header.timerY); timer.Size=UDim2.fromOffset(72,header.timerH)
        timerRule.Visible=false
    else
        stage.Position=UDim2.fromOffset(10,2); stage.Size=UDim2.new(.50,-48,0,26)
        stage.TextXAlignment=Enum.TextXAlignment.Left
        rank.Position=UDim2.new(.50,38,0,2); rank.Size=UDim2.new(.50,-48,0,26)
        timer.Position=UDim2.new(.50,-36,0,1); timer.Size=UDim2.fromOffset(72,27)
        timerRule.Visible=true; timerRule.Position=UDim2.new(.5,0,0,28)
    end
    local captionY,numberY=header.captionY,header.numberY
    local numberW=slim and UDim2.new(.5,-92,0,header.numberH) or UDim2.new(.48,-12,0,header.numberH)
    view.bankCaption.Position=UDim2.fromOffset(12,captionY)
    view.carryCaption.Position=slim and UDim2.new(.5,80,0,captionY) or UDim2.new(.5,0,0,captionY)
    view.bankCaption.Size=slim and UDim2.new(.5,-92,0,header.captionH) or UDim2.new(.48,-12,0,header.captionH)
    view.carryCaption.Size=slim and UDim2.new(.5,-92,0,header.captionH) or UDim2.new(.5,-12,0,header.captionH)
    view.bankCaption.TextSize=slim and 9 or 11; view.carryCaption.TextSize=slim and 9 or 11
    view.bankCaption.TextColor3=view.gold; view.carryCaption.TextColor3=view.cyan
    bank.Position=UDim2.fromOffset(12,numberY); bank.Size=numberW
    bank.TextSize=(slim and 20 or 27)+extra
    carry.Position=slim and UDim2.new(.5,80,0,numberY) or UDim2.new(.5,0,0,numberY); carry.Size=numberW
    carry.TextSize=(slim and 20 or 27)+extra
    meter.Position=UDim2.new(0,12,0,header.meterY)
    meter.Size=UDim2.new(1,-24,0,header.meterH)
    hint.Position=UDim2.new(0,10,0,header.hintY)
    hint.Size=UDim2.new(1,view.hotBank.Visible and -147 or -20,0,header.hintH)
    hint.TextTruncate=Enum.TextTruncate.AtEnd
    hint.TextXAlignment=view.hotBank.Visible and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
    if slim then
        -- The hot-bank countdown takes the stage line under the timer while it runs.
        view.hotBank.Position=UDim2.new(.5,-80,0,header.stageY)
        view.hotBank.Size=UDim2.fromOffset(160,header.stageH)
        view.hotBank.TextXAlignment=Enum.TextXAlignment.Center
        stage.Visible=not view.hotBank.Visible
    else
        view.hotBank.Position=UDim2.new(1,-137,0,header.hintY)
        view.hotBank.Size=UDim2.fromOffset(127,header.hintH)
        view.hotBank.TextXAlignment=Enum.TextXAlignment.Right
        stage.Visible=true
    end
    view.hotBank.TextSize=(slim and 11 or 14)+(prefs.largeText and 1 or 0)
    view.hotBank.Font=view.ui.font.display
    hint.TextSize=(plan.top.w<360 and 12 or 13)+extra
    guideText.TextSize=plan.compact and 14 or 15
    for i,row in ipairs(leaderRows) do
        local height=short and 18 or 23
        row.Position=UDim2.fromOffset(8,29+(i-1)*height)
        row.Size=UDim2.new(1,-16,0,height-1)
        row.Visible=29+i*height<=plan.lead.h
        view.ui.resizeScoreRow(row,height,false,prefs.largeText)
    end
    toast.TextSize=plan.tiny and 12 or 15
    for i,row in ipairs(podiumRows) do
        row.Position=UDim2.fromOffset(15,(short and 28 or 45)+(i-1)*(short and 19 or 27))
        row.Size=UDim2.new(1,-30,0,short and 19 or 25)
        view.ui.resizeScoreRow(row,short and 19 or 25,true,prefs.largeText)
    end
    winner.Position=UDim2.fromOffset(10,short and 3 or 10); winner.Size=UDim2.new(1,plan.resultInviteInside and -124 or -20,0,short and 24 or 29)
    winner.TextSize=short and 15 or 19
    awards.Position=UDim2.new(0,10,0,short and 87 or 126)
    awards.Size=UDim2.new(1,-20,0,short and 20 or 18)
    haulAward.Position=UDim2.new(0,10,0,short and 107 or 145)
    haulAward.Size=UDim2.new(1,-20,0,18)
    haulAward.Visible=not short
    for _,tile in ipairs(view.resultMetrics) do tile.Visible=plan.expandedResult end
    resultPersonal.Position=UDim2.new(0,8,1,-24); resultPersonal.Size=UDim2.new(1,-16,0,22); resultPersonal.TextSize=short and 12 or 13

end
-- Reuse the hint row rather than adding a second HUD panel.
function H.hot(view,text,active)
    local show=text~=""
    if view.hotBank.Visible~=show then
        view.hotBank.Visible=show
        view.hint.Size=UDim2.new(1,show and -147 or -20,0,view.hint.Size.Y.Offset)
        view.hint.TextXAlignment=show and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
    end
    if view.slim then view.stage.Visible=not show end
    view.hotBank.Text=text
    view.hotBank.TextColor3=active and Color3.fromRGB(255,151,64) or view.gold
end
return H
