-- Mobile-first presentation. All points, ability cooldowns and votes are server-owned.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local CAS=game:GetService("ContextActionService")
local UIS=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local player=Players.LocalPlayer
local Rules=require(RS:WaitForChild("Shared"):WaitForChild("Rules"))
local Layout=require(RS.Shared:WaitForChild("Layout"))
local Arcade=require(RS.Shared:WaitForChild("Arcade"))
local Experience=require(RS.Shared:WaitForChild("Experience"))
local GuiService=game:GetService("GuiService")
local stateEvent=RS:WaitForChild("OrbRushState")
local actionEvent=RS:WaitForChild("OrbRushAction")
local fxEvent=RS:WaitForChild("OrbRushFX")
local world=workspace:WaitForChild("Orb Rush World")
local orbs=world:WaitForChild("Orbs")
local bots=world:WaitForChild("Bots")
player.CameraMinZoomDistance=7
player.CameraMaxZoomDistance=30
local view=require(script.Parent:WaitForChild("HudView")).create(player,actionEvent,bots)
local white,muted,cyan,gold,purple,dark,colors,gui=view.white,view.muted,view.cyan,view.gold,view.purple,view.dark,view.colors,view.gui
local top,topMax,stage,timer,timerRule,rank,bank,carry=view.top,view.topMax,view.stage,view.timer,view.timerRule,view.rank,view.bank,view.carry
local fill,carryTicks,hint,toast,lead,leaderRows,toggle,dash=view.fill,view.carryTicks,view.hint,view.toast,view.lead,view.leaderRows,view.toggle,view.dash
local dashSub,dashCharge,mute,vote,voteMax,voteButtons,modeButtons,voteTabs=view.dashSub,view.dashCharge,view.mute,view.vote,view.voteMax,view.voteButtons,view.modeButtons,view.voteTabs
local mapNames,mapInfo,voteSub,careerToggle,queueToggle,career,presentation,cameraFX=view.mapNames,view.mapInfo,view.voteSub,view.careerToggle,view.queueToggle,view.career,view.presentation,view.cameraFX
local characterMotion,minimap,spectate,careerPanel,result,resultMax,winner,podiumRows=view.characterMotion,view.minimap,view.spectate,view.careerPanel,view.result,view.resultMax,view.winner,view.podiumRows
local awards,haulAward,resultPersonal,guide,arrow,guideText=view.awards,view.haulAward,view.resultPersonal,view.guide,view.arrow,view.guideText
local state=nil
local showScores=false
local showCareer=false
local prefs=Experience.settings(nil)
local watchingName=nil
local compact=false
local plan=nil
local toastUntil=0
local function flash(text,color)
    toast.Text=text; toast.TextColor3=color or gold; toast.Visible=not showScores and not showCareer; toastUntil=workspace:GetServerTimeNow()+1.7
end
local function put(obj,r)
    obj.AnchorPoint=Vector2.zero
    obj.Position=UDim2.fromOffset(r.x,r.y)
    obj.Size=UDim2.fromOffset(r.w,r.h)
end
local function layout()
    local cam=workspace.CurrentCamera
    if not cam then return end
    local size=gui.AbsoluteSize
    if size.X<280 or size.Y<230 then size=cam.ViewportSize end
    plan=Layout.plan(size.X,size.Y,UIS.TouchEnabled)
    compact=plan.compact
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
    bank.Position=UDim2.fromOffset(10,short and 27 or 34)
    bank.TextSize=short and 17 or 20
    carry.Position=UDim2.new(.5,0,0,short and 27 or 34)
    carry.TextSize=short and 16 or 18
    meter.Position=UDim2.new(0,12,0,short and 53 or 62)
    meter.Size=UDim2.new(1,-24,0,short and 8 or 12)
    hint.Position=UDim2.new(0,10,0,short and 62 or 78)
    hint.Size=UDim2.new(1,-20,0,19)
    hint.TextSize=(plan.top.w<360 and 11 or 13)+extra
    guideText.TextSize=compact and 12 or 14
    for i,row in ipairs(leaderRows) do
        local height=short and 18 or 23
        row.Position=UDim2.fromOffset(12,29+(i-1)*height)
        row.Size=UDim2.new(1,-24,0,height)
        row.Visible=29+i*height<=plan.lead.h
        row.TextSize=short and 12 or 14
    end
    voteSub.Position=UDim2.new(0,8,0,96)
    for i,row in ipairs(podiumRows) do
        row.Position=UDim2.fromOffset(15,(short and 28 or 45)+(i-1)*(short and 19 or 27))
        row.Size=UDim2.new(1,-30,0,short and 19 or 25)
        row.TextSize=short and 13 or 16
    end
    winner.Position=UDim2.fromOffset(10,short and 3 or 10); winner.Size=UDim2.new(1,-20,0,short and 24 or 29)
    winner.TextSize=short and 15 or 18
    awards.Position=UDim2.new(0,10,0,short and 87 or 129)
    awards.Size=UDim2.new(1,-20,0,short and 20 or 24)
    haulAward.Position=UDim2.new(0,10,0,short and 107 or 144)
    haulAward.Size=UDim2.new(1,-20,0,20)
    haulAward.Visible=not short
    resultPersonal.Position=UDim2.new(0,8,1,-24); resultPersonal.Size=UDim2.new(1,-16,0,22); resultPersonal.TextSize=short and 12 or 13

end
local function visibility()
    if not state then return end
    dash.Visible=state.playing or (not state.inMatch and not state.queued and state.tutorial==2 and not showCareer and not cameraFX.watching)
    vote.Visible=state.phase=="INTERMISSION" and state.queued and not showCareer
    result.Visible=state.phase=="RESULTS" and state.wasParticipant
    careerToggle.Visible=not state.inMatch and not result.Visible and state.phase~="COUNTDOWN"
    queueToggle.Visible=careerToggle.Visible
    queueToggle.Text=state.queued and "Practice" or (state.tutorial<3 and "Skip & play" or "Join next")
    queueToggle.BackgroundColor3=state.queued and Color3.fromRGB(37,58,87) or Color3.fromRGB(26,112,132)
    career.Visible=careerToggle.Visible and showCareer
    local modal=career.Visible and plan and plan.short
    local tinyVote=vote.Visible and plan and plan.tiny
    top.Visible=not modal and not tinyVote
    if modal then
        careerToggle.Position=UDim2.fromOffset(8,4); careerToggle.Size=UDim2.fromOffset(104,44)
        career.Position=UDim2.fromOffset(8,52); career.Size=UDim2.fromOffset(plan.w-16,plan.h-60)
        queueToggle.Visible=false
    elseif plan then put(careerToggle,plan.careerButton); put(career,plan.career) end
    if plan then
        put(queueToggle,plan.queueButton); put(mute,plan.mute); put(vote,plan.vote)
        if tinyVote then
            careerToggle.Position=UDim2.fromOffset(plan.careerButton.x,4); queueToggle.Position=UDim2.fromOffset(plan.queueButton.x,4); mute.Position=UDim2.fromOffset(plan.mute.x,4)
            vote.Position=UDim2.fromOffset(plan.vote.x,54)
        end
    end
    careerToggle.Text=career.Visible and "Close" or "Career"
    careerToggle.ZIndex=3
    mute.Visible=not result.Visible and not modal
    if showCareer then toast.Visible=false end
    toggle.Visible=state.playing and compact
    lead.Visible=state.playing and (not compact or showScores)
    spectate.Visible=state.phase=="PLAYING" and not state.inMatch and not showCareer and (state.tutorial>=3 or state.queued)
    spectate.Text=cameraFX.watching and "Next view" or "Watch"
    if not spectate.Visible and cameraFX.watching then cameraFX:restore(); watchingName=nil end
    if not prefs.minimap or showScores or (plan and plan.h<300) then minimap.frame.Visible=false end
    guide.Visible=state.playing or (not cameraFX.watching and not showCareer and not state.inMatch and not result.Visible and (state.activityTarget~=nil or state.tutorial<3 or (not state.queued and state.trialTarget~=nil)) and (state.phase~="INTERMISSION" or not state.queued or not plan or plan.guideInLobby))
end
local function hookCamera()
    local cam=workspace.CurrentCamera
    if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() layout(); visibility() end) end
    layout(); visibility()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hookCamera)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() layout(); visibility() end)
hookCamera()
toggle.Activated:Connect(function() showScores=not showScores; toggle.Text=showScores and "Close" or "Scores"; if showScores then toast.Visible=false end; visibility() end)
careerToggle.Activated:Connect(function() showCareer=not showCareer; visibility() end)
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt,who)
    if who~=player or not prompt:IsDescendantOf(world) or not state or state.inMatch then return end
    if prompt.Name=="OrbRushActivity" then
        if state.queued then flash("Tap Practice first to play arcade games",cyan) else
            showCareer=false; visibility(); actionEvent:FireServer("activity",prompt:GetAttribute("Activity"))
        end
        return
    end
    if prompt.Name=="OrbRushLockerPrompt" and not result.Visible and state.phase~="COUNTDOWN" then
        showCareer=true; careerPanel.tab="Locker"; careerPanel.signature=nil; careerPanel:render(true); visibility()
    end
end)
queueToggle.Activated:Connect(function() if state and not state.inMatch then cameraFX:restore(); actionEvent:FireServer("queue",not state.queued) end end)
spectate.Activated:Connect(function()
    if not state or state.inMatch or state.phase~="PLAYING" then return end
    watchingName=cameraFX:cycle(state.leaders); visibility()
    if watchingName then flash("WATCHING "..watchingName,cyan) end
end)
local function selectVisible(container)
    for _,obj in ipairs(container:GetDescendants()) do
        if obj:IsA("GuiButton") and obj.Visible and obj.Active then
            local v=obj.Parent; local ok=true
            while v and v~=gui do if v:IsA("GuiObject") and not v.Visible then ok=false; break end; v=v.Parent end
            if ok then GuiService.SelectedObject=obj; return end
        end
    end
end
CAS:BindAction("OrbRushMenu",function(_,input)
    if input~=Enum.UserInputState.Begin or not state then return Enum.ContextActionResult.Pass end
    if state.playing then showScores=not showScores; visibility(); if showScores then GuiService.SelectedObject=toggle else GuiService.SelectedObject=nil end
    elseif careerToggle.Visible then showCareer=not showCareer; visibility(); if showCareer then selectVisible(career) elseif vote.Visible then selectVisible(vote) else GuiService.SelectedObject=queueToggle end end
    return Enum.ContextActionResult.Sink
end,false,Enum.KeyCode.ButtonY)
CAS:BindAction("OrbRushCloseMenu",function(_,input)
    if input~=Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
    if showCareer or showScores or cameraFX.watching then showCareer=false; showScores=false; cameraFX:restore(); GuiService.SelectedObject=nil; visibility(); return Enum.ContextActionResult.Sink end
    return Enum.ContextActionResult.Pass
end,false,Enum.KeyCode.ButtonB)
local function requestDash()
    if state and (state.playing or (not state.inMatch and not state.queued and state.tutorial==2)) and workspace:GetServerTimeNow()>=state.dashReadyAt then
        local char=player.Character; local hum=char and char:FindFirstChildOfClass("Humanoid")
        actionEvent:FireServer("dash",hum and hum.MoveDirection or Vector3.zero)
    end
end
dash.Activated:Connect(requestDash)
CAS:BindAction("OrbRushDash",function(_,inputState)
    if inputState==Enum.UserInputState.Begin and state and (state.playing or (not state.inMatch and not state.queued and state.tutorial==2)) then requestDash(); return Enum.ContextActionResult.Sink end
    return Enum.ContextActionResult.Pass
end,false,Enum.KeyCode.Q,Enum.KeyCode.ButtonX)
local audioController=require(script.Parent:WaitForChild("ArcadeAudio")).create(gui)
local play,cue=audioController.play,audioController.cue
mute.Activated:Connect(function() actionEvent:FireServer("settings",{key="sound",value=not prefs.sound}) end)
local oldSecond=nil
local oldRound=nil
local oldPhase=nil
stateEvent.OnClientEvent:Connect(function(s)
    if not s.profile and state then s.profile=state.profile; s.rankings=state.rankings end
    if not s.profile then return end
    local oldPrefs=prefs; prefs=Experience.settings(s.profile.settings)
    mute.Text=prefs.sound and "Sound on" or "Sound off"
    audioController:update(s,prefs)
    presentation:setEnabled(prefs.motion); cameraFX.enabled=prefs.motion; characterMotion.setEnabled(prefs.motion)
    if oldPrefs.largeText~=prefs.largeText then layout() end
    if oldPhase~=s.phase then
        showScores=false; toggle.Text="Scores"
        if s.inMatch or (s.phase=="RESULTS" and s.wasParticipant) then showCareer=false end
        if s.inMatch or s.phase~="PLAYING" then cameraFX:restore(); watchingName=nil end
        if s.phase~="COUNTDOWN" and s.phase~="RESULTS" then presentation:stop() end
    end
    state=s
    stage.Text=s.playing and s.stage or (s.inMatch and "GET READY" or (s.phase=="INTERMISSION" and "NEXT MATCH" or ((s.phase=="PLAYING" or s.phase=="COUNTDOWN") and "LOBBY" or s.phase)))
    stage.TextColor3=s.playing and (s.seconds<=10 and gold or (s.seconds<=30 and purple or cyan)) or cyan
    timer.Text=string.format("%02d:%02d",math.floor(s.seconds/60),s.seconds%60)
    rank.Text=s.playing and (s.mode=="teams" and ("C "..s.teamScores.cyan.." | G "..s.teamScores.gold) or ("#"..s.rank.." / "..s.total)) or ""
    if s.inMatch and s.mode=="teams" then
        stage.Text=(s.team=="cyan" and "CYAN" or "GOLD").." • "..(s.playing and (s.seconds<=10 and "BANK" or "TEAM") or "READY")
        stage.TextColor3=s.team=="cyan" and cyan or gold
    end
    if s.inMatch and (s.mode=="vault" or s.mode=="haul") then
        stage.Text=s.mode=="vault" and "VAULT HUNT" or "FULL HAUL"
        rank.Text=s.mode=="haul" and ("#"..s.rank.." • "..s.fullHauls.." hauls") or ("#"..s.rank.." / "..s.total)
    end
    bank.Text=s.inMatch and (s.mode=="haul" and ("HAULS "..s.fullHauls) or ("BANK "..s.bank)) or ("BEST "..s.profile.best)
    carry.Text=s.inMatch and ("CARRY "..s.carry.."/"..s.capacity) or (s.phase=="RESULTS" and s.wasParticipant and ("SCORE "..s.objective) or ("LEVEL "..(s.profile.progress and s.profile.progress.level or 1)))
    local progress=s.inMatch and s.carry/s.capacity or (s.tutorial<3 and s.tutorial/3 or (s.profile.progress and s.profile.progress.into/s.profile.progress.needed or 0))
    fill.BackgroundColor3=s.inMatch and s.carry>=10 and gold or cyan
    for _,tick in ipairs(carryTicks) do tick.Visible=s.inMatch end
    if fill:GetAttribute("LastFraction")~=progress then
        fill:SetAttribute("LastFraction",progress)
        Tween:Create(fill,TweenInfo.new(.16,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.fromScale(progress,1)}):Play()
    end
    if s.playing then
        if s.mode=="vault" then
            hint.Text=s.seconds<=10 and "FINAL VAULT • center bank open" or ("VAULT MOVES IN "..Arcade.vaultSeconds(s.seconds).."s • follow gold beacon")
        elseif s.mode=="haul" then
            hint.Text=s.seconds<=10 and "FINAL BANK • only full loads win" or (s.carry==Rules.Capacity and "FULL LOAD • bank now!" or "Fill to 12 • only full hauls count")
        elseif s.seconds<=10 then hint.Text="FINAL BANK • unbanked points do not count"
        elseif s.relayPos and workspace:GetServerTimeNow()<s.relayUntil then hint.Text="RELAY OPEN • bank at either vault"
        elseif s.carry>=10 then hint.Text="Almost full • return to the gold bank"
        elseif s.eventName~="" then hint.Text=s.eventName.." • follow the event beacon"
        elseif s.mechanism and s.mechanism.active then hint.Text=s.mechanism.name.." ACTIVE • cyan +1  gold +3  purple +5"
        else hint.Text=s.mapName.." • cyan +1  gold +3  purple +5" end
    elseif s.inMatch then hint.Text=Arcade.ModeInfo[s.mode].goal
    elseif s.phase=="RESULTS" and s.wasParticipant then
        local reward=s.careerReward
        if reward then hint.Text="+"..reward.xp.." XP  •  "..(reward.leveled and ("LEVEL UP!  "..reward.level) or ("Level "..reward.level))
        else hint.Text="Next match starts soon" end
    elseif s.activity and s.activity.start then hint.Text=string.format("%s • %d/%d • %ds left",Arcade.Activities[s.activity.kind].name,s.activity.next-1,#s.activity.order,math.max(0,math.ceil(s.activity.deadline-workspace:GetServerTimeNow())))
    elseif s.activity and s.activity.finished>0 then hint.Text=string.format("%s best %.2fs",Arcade.Activities[s.activity.kind].name,s.activity.best)
    elseif not s.queued and s.trial and s.trial.next>1 then hint.Text=string.format("TIME TRIAL %.1fs • checkpoint %d/%d",workspace:GetServerTimeNow()-s.trial.start,s.trial.next,s.trialCount)
    elseif not s.queued and s.trial and s.trial.best>0 then hint.Text=string.format("TIME TRIAL BEST %.2fs • run again",s.trial.best)
    elseif cameraFX.watching then hint.Text="WATCHING "..(watchingName or "match")
    elseif s.tutorial==0 then hint.Text="1/3 • Walk to the cyan orb"
    elseif s.tutorial==1 then hint.Text="2/3 • Carry the orb to the gold circle"
    elseif s.tutorial==2 then hint.Text="3/3 • Press DASH / Q / X to finish"
    else hint.Text=not s.queued and "Practice mode • tap Join next when ready" or (s.phase=="PLAYING" and "You'll join the next match" or "Ready to play • choose an arena") end
    for i,row in ipairs(leaderRows) do
        local r=s.leaders[i]
        row.Text=r and (r.rank..". "..r.name.."  "..r.objective) or ""
        row.TextColor3=r and (r.team=="cyan" and cyan or (r.team=="gold" and gold or (r.id==player.UserId and gold or white))) or white
    end
    for id,b in pairs(voteButtons) do
        b.Text=mapNames[id].."\n"..(s.counts[id] or 0).." votes"
        b.BackgroundColor3=s.vote==id and Color3.fromRGB(26,112,132) or Color3.fromRGB(37,58,87)
    end
    for id,btn in pairs(modeButtons) do
        btn.Text=Arcade.ModeInfo[id].name.."\n"..(s.modeCounts[id] or 0).." votes"
        btn.BackgroundColor3=s.modeVote==id and Color3.fromRGB(26,112,132) or Color3.fromRGB(37,58,87)
    end
    voteSub.Text=view.votePage()==3 and (s.modeVote and Arcade.ModeInfo[s.modeVote].goal or "Choose a mode • ties solo") or (s.vote and (mapNames[s.vote].." • "..mapInfo[s.vote]) or "Arena ties rotate • mode ties solo")
    if plan and plan.tiny and vote.Visible then voteSub.Text="Next match "..s.seconds.."s • "..voteSub.Text end
    careerPanel:update(s)
    winner.Text=s.winnerText
    for i,row in ipairs(podiumRows) do
        local r=s.results[i]
        row.Text=r and ((s.mode=="teams" and "MVP #" or "#")..r.rank.."  "..r.name.."  •  "..r.objective..(s.mode=="haul" and " hauls" or "")) or ""
        row.TextColor3=r and (r.team=="cyan" and cyan or (r.team=="gold" and gold or (r.rank==1 and gold or white))) or white
    end
    local most,largest=nil,nil
    for _,r in ipairs(s.results) do
        if not most or r.collected>most.collected then most=r end
        if not largest or r.largest>largest.largest then largest=r end
    end
    awards.Text=most and most.collected>0 and ("Most orbs: "..most.name.." ("..most.collected..")") or ""
    haulAward.Text=largest and largest.largest>0 and ("Largest deposit: "..largest.name.." ("..largest.largest..")") or ""
    local reward=s.careerReward
    resultPersonal.Text=reward and ((reward.won and "VICTORY" or "COMPLETED").."  •  +"..reward.xp.." XP"..(#reward.unlocks>0 and ("  •  "..#reward.unlocks.." unlocks") or "")) or ""
    if (s.playing or (s.inMatch and s.phase=="COUNTDOWN")) and (oldSecond~=s.seconds or oldPhase~=s.phase) and s.seconds<=10 then play("countdown",s.seconds<=3 and 1.4 or 1) end
    if s.inMatch and s.phase=="COUNTDOWN" and oldPhase~="COUNTDOWN" then
        flash(s.mapName:upper(),cyan)
        if s.endsAt-workspace:GetServerTimeNow()>1.7 then presentation:play("intro",s.mapName:upper(),Arcade.ModeInfo[s.mode].name.." • "..Arcade.ModeInfo[s.mode].goal) end
    end
    if s.phase=="RESULTS" and s.wasParticipant and oldPhase~="RESULTS" then presentation:play("results",s.winnerText,"Round complete") end
    if s.playing and (oldRound~=s.round or oldPhase~="PLAYING") then flash("GO!",cyan); play("event",1.5) end
    if s.phase=="RESULTS" and s.careerReward and (s.careerReward.leveled or #s.careerReward.unlocks>0) then
        local unlocks=s.careerReward.unlocks
        hint.Text="LEVEL "..s.careerReward.level.."  •  +"..s.careerReward.xp.." XP"
        if #unlocks>0 then hint.Text=hint.Text.."  •  New unlocks!" end
    end
    oldRound=s.round; oldSecond=s.seconds; oldPhase=s.phase
    visibility()
end)
local worldVisuals=require(script.Parent:WaitForChild("WorldVisuals")).create({
    player=player,world=world,orbs=orbs,bots=bots,fxEvent=fxEvent,getState=function() return state end,
    flash=flash,play=play,cue=cue,cameraFX=cameraFX,bank=bank,white=white,cyan=cyan,gold=gold,purple=purple,colors=colors,
})
local last=0
local nextGuideAt=0
local cachedTarget,cachedName=nil,""
RunService.RenderStepped:Connect(function(dt)
    cameraFX:update(dt,state)
    local t=workspace:GetServerTimeNow()
    if toast.Visible and t>toastUntil then toast.Visible=false end
    if state then
        local cd=math.max(0,state.dashReadyAt-t)
        dash.Text=cd>0 and string.format("%.1fs",cd) or "DASH"
        dash.BackgroundColor3=cd>0 and Color3.fromRGB(45,57,78) or Color3.fromRGB(22,114,151)
        dashSub.Text=UIS.TouchEnabled and "BOOST" or "Q / X"
        dashCharge.Size=UDim2.new(math.clamp(1-cd/Rules.DashCooldown,0,1),-12*math.clamp(1-cd/Rules.DashCooldown,0,1),0,3)
        local remain=math.max(0,math.ceil(state.endsAt-t))
        if state.phase=="PLAYING" or state.phase=="INTERMISSION" or state.phase=="COUNTDOWN" then timer.Text=string.format("%02d:%02d",math.floor(remain/60),remain%60) end
        timer.TextColor3=state.playing and remain<=10 and gold or white
        timerRule.BackgroundColor3=state.playing and remain<=10 and gold or cyan
        timerRule.Size=UDim2.fromOffset(state.playing and math.max(2,48*math.clamp(remain/Rules.RoundSeconds,0,1)) or 48,2)
        if state.playing and remain<=10 then top.BackgroundColor3=Color3.fromRGB(40,27,42):Lerp(dark,(math.sin(t*5)+1)*.28) else top.BackgroundColor3=dark end
    end
    if t-last<1/24 then return end
    last=t
    local char=player.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    worldVisuals.update(state,t,root,prefs.motion)
    if prefs.minimap and not showScores and (not plan or plan.h>=300) then minimap.update(state,root,t) else minimap.frame.Visible=false end
    if state and root and guide.Visible then
        local target=nil; local name="BANK"
        if t>=nextGuideAt then
        nextGuideAt=t+.20
        if state.playing then
            if state.mode=="vault" and Experience.bankAdvice(state.mode,state.carry,state.seconds) then target=state.vaultPos; name="ACTIVE VAULT"
            elseif state.mode=="haul" and state.carry==Rules.Capacity then
                target=Vector3.zero
                if state.relayPos and t<state.relayUntil and (root.Position-state.relayPos).Magnitude<root.Position.Magnitude then target=state.relayPos; name="RELAY BANK" end
            elseif state.chargePos and t<state.chargeUntil and not state.chargeUsed and state.dashReadyAt>t and state.carry<7 and (root.Position-state.chargePos).Magnitude<18 then target=state.chargePos; name="RECHARGE"
            elseif state.mode~="haul" and Experience.canDeposit(state.mode,state.carry,state.seconds) and state.relayPos and t<state.relayUntil and (root.Position-state.relayPos).Magnitude<root.Position.Magnitude then target=state.relayPos; name="RELAY BANK"
            elseif state.carry<10 and state.eventPos and t<state.eventUntil and state.seconds>10 then target=state.eventPos; name="ORB EVENT"
            elseif Experience.bankAdvice(state.mode,state.carry,state.seconds) then target=state.mode=="vault" and state.vaultPos or Vector3.zero
            else
                local nearest,nearestDistance=nil,math.huge
                for _,orb in ipairs(orbs:GetChildren()) do
                    local kind=orb:GetAttribute("Kind"); local value=Rules.Orbs[kind]
                    if value and value+state.carry<=state.capacity then
                        local delta=orb.Position-root.Position
                        local dist=Vector3.new(delta.X,0,delta.Z).Magnitude+math.abs(delta.Y)*2
                        if dist<nearestDistance then nearest,nearestDistance=orb,dist end
                    end
                end
                if nearest and state.seconds>10 then target=nearest.Position; name="ORB +"..Rules.Orbs[nearest:GetAttribute("Kind")]
                elseif Experience.canDeposit(state.mode,state.carry,state.seconds) then target=state.mode=="vault" and state.vaultPos or Vector3.zero
                else name="FIND FITTING ORBS" end
            end
        elseif state.activityTarget then target=state.activityTarget; name="NEXT TARGET"
        elseif not state.queued and state.trialTarget and (state.trial.next>1 or state.tutorial>=2) then target=state.trialTarget; name=state.trial.next==1 and "TRIAL START" or ("STEP "..state.trial.next)
        elseif state.tutorial==0 then target=state.practiceOrb; name="PRACTICE ORB"
        elseif state.tutorial==1 then target=state.practiceBank; name="PRACTICE BANK"
        elseif state.tutorial==2 then name="PRESS DASH" end
        cachedTarget,cachedName=target,name
        end
        target,name=cachedTarget,cachedName
        local cam=workspace.CurrentCamera
        if target and cam then
            local delta=target-root.Position
            local relative=cam.CFrame:VectorToObjectSpace(Vector3.new(delta.X,0,delta.Z))
            arrow.Rotation=math.deg(math.atan2(relative.X,-relative.Z))
            guideText.Text=name.."  "..math.floor(Vector3.new(delta.X,0,delta.Z).Magnitude).." studs"
            local color=(name=="BANK" or name=="PRACTICE BANK" or name=="RELAY BANK" or name=="ACTIVE VAULT") and gold or (name=="ORB EVENT" and purple or cyan)
            arrow.TextColor3=color; guideText.TextColor3=color
        else arrow.Rotation=0; guideText.Text=name; guideText.TextColor3=cyan end
    end

end)
career.Visible=false; result.Visible=false; vote.Visible=false; lead.Visible=false; dash.Visible=false; toggle.Visible=false; guide.Visible=false; queueToggle.Visible=false
if RunService:IsStudio() then require(script.Parent:WaitForChild("StudioAudit")).start(gui,stateEvent,fxEvent) end
actionEvent:FireServer("ready")
