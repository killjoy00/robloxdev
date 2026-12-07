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
local P=require(RS.Shared:WaitForChild("PresentationRules"))
local Screen=require(RS.Shared:WaitForChild("ScreenComposition"))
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
local lastToastPriority=0
local function flash(text,color,priority)
    local t=workspace:GetServerTimeNow()
    priority=priority or 1
    if priority<lastToastPriority and t<toastUntil-.6 then return end
    lastToastPriority=priority
    toast.Text=text; toast.TextColor3=color or gold; view.toastStroke.Color=color or gold
    toast.Visible=not showScores and not showCareer and not result.Visible and not vote.Visible
    toastUntil=t+1.7
end
local HudLayout=require(script.Parent:WaitForChild("HudLayout"))
local put=HudLayout.put
local function layout()
    local cam=workspace.CurrentCamera
    if not cam then return end
    local size=gui.AbsoluteSize
    if size.X<280 or size.Y<230 then size=cam.ViewportSize end
    plan=Layout.plan(size.X,size.Y,UIS.TouchEnabled)
    compact=plan.compact
    HudLayout.apply(view,plan,prefs)
end
local function visibility()
    if not state then return end
    dash.Visible=state.playing or (not state.inMatch and not state.queued and state.tutorial==2 and not showCareer and not cameraFX.watching)
    vote.Visible=state.phase=="INTERMISSION" and state.queued and not showCareer
    result.Visible=state.phase=="RESULTS" and state.wasParticipant
    careerToggle.Visible=not state.inMatch and not result.Visible and state.phase~="COUNTDOWN"
    queueToggle.Visible=careerToggle.Visible
    local queueStatus,queueAction=Screen.lobby(state.queued,state.tutorial,state.phase)
    queueToggle.Text=queueAction; queueToggle.TextWrapped=true; queueToggle.TextSize=12
    view.lobbyStrip.Text=queueStatus
    queueToggle.BackgroundColor3=state.queued and Color3.fromRGB(37,58,87) or Color3.fromRGB(26,112,132)
    career.Visible=careerToggle.Visible and showCareer
    local modal=career.Visible and plan and plan.short
    local tinyVote=vote.Visible and plan and plan.voteOverlay
    local scoreModal=state.playing and showScores and plan and plan.short
    top.Visible=not modal and not tinyVote and not scoreModal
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
    mute.Visible=not result.Visible and not modal and not scoreModal
    if showCareer or result.Visible or vote.Visible then toast.Visible=false end
    if not state.playing then showScores=false end
    toggle.Visible=state.playing and compact
    if plan then
        put(toggle,plan.scoreButton)
        if scoreModal then toggle.Position=UDim2.fromOffset(plan.scoreButton.x,4) end
    end
    lead.Visible=state.playing and (not compact or showScores)
    spectate.Visible=state.phase=="PLAYING" and not state.inMatch and not showCareer and (state.tutorial>=3 or state.queued)
    spectate.Text=cameraFX.watching and "Next view" or "Watch"
    if not spectate.Visible and cameraFX.watching then cameraFX:restore(); watchingName=nil end
    if not prefs.minimap or showScores or (plan and plan.h<300) then minimap.frame.Visible=false end
    guide.Visible=(state.playing and not scoreModal) or (not cameraFX.watching and not showCareer and not state.inMatch and not result.Visible and (state.activityTarget~=nil or state.tutorial<3 or (not state.queued and state.trialTarget~=nil)) and (state.phase~="INTERMISSION" or not state.queued or not plan or plan.guideInLobby))
end
local viewportConnection=nil
local function hookCamera()
    if viewportConnection then viewportConnection:Disconnect(); viewportConnection=nil end
    local cam=workspace.CurrentCamera
    if cam then viewportConnection=cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() layout(); visibility() end) end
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
        if state.tutorial<3 then flash("Finish training or choose Skip & join",cyan,2)
        elseif state.queued then flash("Leave the queue first to play arcade games",cyan,2) else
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
    if state.playing and compact then showScores=not showScores; toggle.Text=showScores and "Close" or "Scores"; visibility(); if showScores then GuiService.SelectedObject=toggle else GuiService.SelectedObject=nil end
    elseif careerToggle.Visible then showCareer=not showCareer; visibility(); if showCareer then selectVisible(career) elseif vote.Visible then selectVisible(vote) else GuiService.SelectedObject=queueToggle end end
    return Enum.ContextActionResult.Sink
end,false,Enum.KeyCode.ButtonY)
CAS:BindAction("OrbRushCloseMenu",function(_,input)
    if input~=Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
    if showCareer or showScores or cameraFX.watching then showCareer=false; showScores=false; cameraFX:restore(); GuiService.SelectedObject=nil; visibility(); return Enum.ContextActionResult.Sink end
    return Enum.ContextActionResult.Pass
end,false,Enum.KeyCode.ButtonB)
local lastDashIntent=-100
local function requestDash()
    if state and (state.playing or (not state.inMatch and not state.queued and state.tutorial==2)) and workspace:GetServerTimeNow()>=state.dashReadyAt then
        local t=workspace:GetServerTimeNow()
        if t-lastDashIntent<.22 then return end
        lastDashIntent=t; cameraFX:anticipateDash()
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
        lastToastPriority=0; toast.Visible=false; toastUntil=0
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
    local modeAccent=s.inMatch and view.modeColors[s.mode] or cyan
    if modeAccent then top:FindFirstChildOfClass("UIStroke").Color=modeAccent end
    view.bankCaption.Text=s.inMatch and (s.mode=="haul" and "FULL HAULS" or "BANKED") or "PERSONAL BEST"
    bank.Text=tostring(s.inMatch and (s.mode=="haul" and s.fullHauls or s.bank) or s.profile.best)
    view.carryCaption.Text=s.inMatch and "CARRY" or (s.phase=="RESULTS" and s.wasParticipant and "ROUND SCORE" or "CAREER LEVEL")
    carry.Text=s.inMatch and (s.carry.." / "..s.capacity) or tostring(s.phase=="RESULTS" and s.wasParticipant and s.objective or (s.profile.progress and s.profile.progress.level or 1))
    local progress=s.inMatch and s.carry/s.capacity or (s.tutorial<3 and s.tutorial/3 or (s.profile.progress and s.profile.progress.into/s.profile.progress.needed or 0))
    fill.BackgroundColor3=s.inMatch and s.carry==s.capacity and gold or (s.inMatch and s.carry>=10 and Color3.fromRGB(255,173,86) or cyan)
    carry.TextColor3=s.inMatch and s.carry==s.capacity and gold or white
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
        elseif s.carry==s.capacity then hint.Text="FULL LOAD • bank now!"
        elseif s.carry>=10 then hint.Text="Almost full • return to the gold bank"
        elseif s.eventName~="" then hint.Text=s.eventName.." • follow the event beacon"
        elseif s.eventPreview then hint.Text=s.eventPreview.name.." • INCOMING "..math.max(0,math.ceil(s.eventPreview.untilAt-workspace:GetServerTimeNow())).."s"
        elseif s.mechanism and s.mechanism.status then hint.Text=s.mechanism.name.." • "..s.mechanism.status.." "..(s.mechanism.seconds or 0).."s"
        else hint.Text=s.mapName.." • cyan +1  gold +3  purple +5" end
    elseif s.inMatch then hint.Text=Arcade.ModeInfo[s.mode].goal
    elseif s.phase=="RESULTS" and s.wasParticipant then
        local reward=s.careerReward
        if reward then hint.Text="+"..reward.xp.." XP  •  "..(reward.leveled and ("LEVEL UP!  "..reward.level) or ("Level "..reward.level))
        else hint.Text="Next match starts soon" end
    elseif s.activity and s.activity.start then hint.Text=string.format("%s • %d/%d • %ds left",Arcade.Activities[s.activity.kind].name,s.activity.next-1,#s.activity.order,math.max(0,math.ceil(s.activity.deadline-workspace:GetServerTimeNow())))
    elseif s.activity and s.activity.finished>0 then hint.Text=string.format("%s best %.2fs",Arcade.Activities[s.activity.kind].name,s.activity.best)
    elseif s.tutorial>=3 and not s.queued and s.trial and s.trial.next>1 and s.trial.start then hint.Text=string.format("TIME TRIAL %.1fs • checkpoint %d/%d",workspace:GetServerTimeNow()-s.trial.start,s.trial.next,s.trialCount)
    elseif s.tutorial>=3 and not s.queued and s.trial and s.trial.best>0 then hint.Text=string.format("TIME TRIAL BEST %.2fs • run again",s.trial.best)
    elseif cameraFX.watching then hint.Text="WATCHING "..(watchingName or "match")
    elseif s.tutorial==0 then hint.Text="1/3 • Walk to the cyan orb"
    elseif s.tutorial==1 then hint.Text="2/3 • Carry the orb to the gold circle"
    elseif s.tutorial==2 then hint.Text="3/3 • Press DASH / Q / X to finish"
    else hint.Text=not s.queued and "Practice mode • tap Join next when ready" or (s.phase=="PLAYING" and "You'll join the next match" or "Ready to play • choose an arena") end
    for i,row in ipairs(leaderRows) do
        view.ui.setScoreRow(row,s.leaders[i],player.UserId,s.mode,false)
    end
    for id,b in pairs(voteButtons) do
        view.mapTiles[id].update(s.counts[id] or 0,s.vote==id)
    end
    for id,btn in pairs(modeButtons) do
        btn.Text=Arcade.ModeInfo[id].name.."\n"..(s.modeCounts[id] or 0).." votes"
        btn.BackgroundColor3=s.modeVote==id and view.modeColors[id]:Lerp(dark,.62) or Color3.fromRGB(37,58,87)
        btn.TextColor3=s.modeVote==id and view.modeColors[id] or white
    end
    voteSub.Text=view.votePage()==3 and (s.modeVote and Arcade.ModeInfo[s.modeVote].goal or "Choose a mode • ties solo") or (s.vote and (mapNames[s.vote].." • "..mapInfo[s.vote]) or "Arena ties rotate • mode ties solo")
    if plan and plan.voteOverlay and s.phase=="INTERMISSION" then voteSub.Text="Next match "..s.seconds.."s • "..voteSub.Text end
    careerPanel:update(s)
    winner.Text=s.winnerText
    for i,row in ipairs(podiumRows) do
        view.ui.setScoreRow(row,s.results[i],player.UserId,s.mode,true)
    end
    local most,largest=nil,nil
    for _,r in ipairs(s.results) do
        if not most or r.collected>most.collected then most=r end
        if not largest or r.largest>largest.largest then largest=r end
    end
    awards.Text=most and most.collected>0 and ("Most orbs: "..most.name.." ("..most.collected..")") or ""
    haulAward.Text=largest and largest.largest>0 and ("Largest deposit: "..largest.name.." ("..largest.largest..")") or ""
    local reward=s.careerReward
    local personal=nil
    for _,r in ipairs(s.results) do if r.id==player.UserId then personal=r; break end end
    local personalScore=personal and ("YOU #"..personal.rank.."  •  "..personal.objective..(s.mode=="haul" and " hauls" or " pts")) or ""
    resultPersonal.Text=reward and ((personalScore~="" and personalScore or (reward.won and "VICTORY" or "COMPLETED")).."  •  +"..reward.xp.." XP") or personalScore
    local summary=Screen.result(personal,reward)
    local values=summary and {summary.banked,summary.orbs,summary.largest}
    for i,tile in ipairs(view.resultMetrics) do tile.Value.Text=values and tostring(values[i]) or "—" end
    if (s.playing or (s.inMatch and s.phase=="COUNTDOWN")) and (oldSecond~=s.seconds or oldPhase~=s.phase) and s.seconds<=10 then play("countdown",s.seconds<=3 and 1.4 or 1) end
    if s.inMatch and s.phase=="COUNTDOWN" and oldPhase~="COUNTDOWN" then
        flash(s.mapName:upper(),cyan)
        if s.endsAt-workspace:GetServerTimeNow()>1.0 then presentation:play("intro",s.mapName:upper(),Arcade.ModeInfo[s.mode].name.." • "..Arcade.ModeInfo[s.mode].goal,s.endsAt-workspace:GetServerTimeNow()) end
    end
    if s.phase=="RESULTS" and s.wasParticipant and oldPhase~="RESULTS" then presentation:play("results",s.winnerText,"Round complete",s.endsAt-workspace:GetServerTimeNow()) end
    if s.playing and (oldRound~=s.round or oldPhase~="PLAYING") then flash("GO!",cyan,3); play("event",1.5) end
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
local quality=P.effectBudget(UIS.TouchEnabled,false,true)
local qualitySignature=""
local sceneDetail=require(script.Parent:WaitForChild("SceneDetail")).create(world)
local meshLOD=require(script.Parent:WaitForChild("MeshLOD")).create(world)
local interpolation=require(script.Parent:WaitForChild("VisualInterpolation")).create(world)
local guidance=require(script.Parent:WaitForChild("Guidance")).create(orbs,guide,arrow,guideText,cyan,gold,purple)
RunService.RenderStepped:Connect(function(dt)
    cameraFX:update(dt,state)
    local t=workspace:GetServerTimeNow()
    if toast.Visible and t>toastUntil then toast.Visible=false end
    if state then
        local cd=math.max(0,state.dashReadyAt-t)
        dash.Text=cd>0 and string.format("%.1fs",cd) or "DASH"
        dash.BackgroundColor3=cd>0 and Color3.fromRGB(45,57,78) or Color3.fromRGB(22,114,151)
        dashSub.Text=UIS.TouchEnabled and (cd>0 and "RECHARGE" or "READY") or "Q / X"
        dashCharge.Size=UDim2.new(math.clamp(1-cd/Rules.DashCooldown,0,1),-12*math.clamp(1-cd/Rules.DashCooldown,0,1),0,3)
        local remain=math.max(0,math.ceil(state.endsAt-t))
        if state.phase=="PLAYING" or state.phase=="INTERMISSION" or state.phase=="COUNTDOWN" then timer.Text=string.format("%02d:%02d",math.floor(remain/60),remain%60) end
        timer.TextColor3=state.playing and remain<=10 and gold or white
        timerRule.BackgroundColor3=state.playing and remain<=10 and gold or (state.inMatch and view.modeColors[state.mode] or cyan)
        timerRule.Size=UDim2.fromOffset(state.playing and math.max(2,48*math.clamp(remain/Rules.RoundSeconds,0,1)) or 48,2)
        if state.playing and remain<=10 then top.BackgroundColor3=Color3.fromRGB(40,27,42):Lerp(dark,prefs.motion and (math.sin(t*5)+1)*.28 or .25) else top.BackgroundColor3=dark end
    end
    local sig=(UIS.TouchEnabled and 1 or 0)+(prefs.lowGraphics and 2 or 0)+(prefs.motion and 4 or 0)
    if qualitySignature~=sig then
        qualitySignature=sig; quality=P.effectBudget(UIS.TouchEnabled,prefs.lowGraphics,prefs.motion)
        characterMotion.setDistance(quality.avatarDistance)
    end
    local camera=workspace.CurrentCamera
    local focus=camera and camera.CFrame.Position
    local char=player.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    interpolation.update(dt,t,focus,quality,prefs.motion,root,state)
    if t-last<1/quality.hz then return end
    last=t
    sceneDetail.update(t,focus,quality,prefs.motion)
    meshLOD.update(t,focus,prefs.lowGraphics)
    worldVisuals.update(state,t,root,prefs.motion,quality)
    if prefs.minimap and not showScores and (not plan or plan.h>=300) then minimap.update(state,root,t) else minimap.frame.Visible=false end
    guidance.update(state,root,t)
end)
career.Visible=false; result.Visible=false; vote.Visible=false; lead.Visible=false; dash.Visible=false; toggle.Visible=false; guide.Visible=false; queueToggle.Visible=false
if RunService:IsStudio() then require(script.Parent:WaitForChild("StudioAudit")).start(gui,stateEvent,fxEvent) end
actionEvent:FireServer("ready")
