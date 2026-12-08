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
local Ballot=require(RS.Shared:WaitForChild("TrialBallot"))
local chatFocus=require(script.Parent:WaitForChild("ChatFocus")).create()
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
local dashSub,dashCharge,mute,vote=view.dashSub,view.dashCharge,view.mute,view.vote
local quickPlay=view.quickPlay
local careerToggle,queueToggle,career,presentation,cameraFX=view.careerToggle,view.queueToggle,view.career,view.presentation,view.cameraFX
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
    if size.X<=0 or size.Y<=0 then size=cam.ViewportSize end
    plan=Layout.plan(size.X,size.Y,UIS.TouchEnabled)
    compact=plan.compact
    HudLayout.apply(view,plan,prefs)
end
local function visibility()
    if not state or not plan then return end
    local lobby=not state.inMatch and not (state.phase=="RESULTS" and state.wasParticipant)
    local ballotPlan=Ballot.plan(plan.w,plan.h,UIS.TouchEnabled)
    if not lobby or showCareer then quickPlay.opened=false end
    local voting=lobby and quickPlay.opened and quickPlay.eligible and not showCareer
    local profileOpen=lobby and showCareer
    vote.Visible=voting
    quickPlay.dock.Visible=lobby and not (voting and ballotPlan.replacesDock)
    career.Visible=profileOpen
    quickPlay.queue.Visible=not profileOpen; quickPlay.auto.Visible=not profileOpen
    quickPlay.open.Visible=not profileOpen and quickPlay.eligible
    quickPlay.status.Visible=not profileOpen and not quickPlay.eligible
    careerToggle.Visible=true
    careerToggle.Text=profileOpen and "Close" or "Profile"
    if profileOpen then
        local width=math.min(plan.w-16,440)
        local height=math.min(480,ballotPlan.dock.y-12)
        career.AnchorPoint=Vector2.zero
        career.Position=UDim2.fromOffset(math.floor((plan.w-width)/2),math.max(4,ballotPlan.dock.y-height-6))
        career.Size=UDim2.fromOffset(width,height)
    end
    -- Keep the native chat, but make explicit modal clicks exclusive and
    -- restore the player's prior chat state immediately when closed.
    chatFocus.set(voting or profileOpen)
    result.Visible=state.phase=="RESULTS" and state.wasParticipant
    local scoreModal=state.playing and showScores and plan.short
    top.Visible=(state.inMatch or result.Visible) and not scoreModal
    dash.Visible=state.playing or (lobby and not state.queued and state.tutorial==2 and not profileOpen and not voting and not cameraFX.watching)
    mute.Visible=state.inMatch and not result.Visible and not scoreModal
    if profileOpen or result.Visible or voting then toast.Visible=false end
    if not state.playing then showScores=false end
    toggle.Visible=state.playing and compact
    put(toggle,plan.scoreButton)
    if scoreModal then toggle.Position=UDim2.fromOffset(plan.scoreButton.x,4) end
    lead.Visible=state.playing and (not compact or showScores)
    spectate.Visible=lobby and state.phase=="PLAYING" and not profileOpen and not voting and (state.tutorial>=3 or state.queued)
    spectate.Position=UDim2.fromOffset(ballotPlan.dock.x,math.max(4,ballotPlan.dock.y-50))
    spectate.Text=cameraFX.watching and "Next view" or "Watch"
    if not spectate.Visible and cameraFX.watching then cameraFX:restore(); watchingName=nil end
    if not prefs.minimap or showScores or plan.h<300 then minimap.frame.Visible=false end
    local training=lobby and not state.queued and state.tutorial<3
    local activity=lobby and state.activityTarget~=nil
    guide.Visible=(state.playing and not scoreModal) or ((training or activity) and not cameraFX.watching and not profileOpen and not voting)
    view.pass.Visible=guide.Visible and state.playing and state.passTarget~=nil and (state.passAmount or 0)>0
    if view.pass.Visible then view.pass.Text="PASS +"..state.passAmount.." → "..(state.passName or "TEAMMATE")..(UIS.TouchEnabled and "" or "  [E]") end
    if state.playing then put(guide,plan.guide); put(dash,plan.dash)
    else
        put(guide,ballotPlan.guide)
        if training and state.tutorial==2 then
            put(dash,ballotPlan.dash)
        end
    end
    if lobby and not profileOpen and not voting then
        -- Short instructional status, not the entire competitive HUD.
        hint.TextWrapped=false
        toast.Position=UDim2.fromOffset(ballotPlan.dock.x,math.max(4,ballotPlan.dock.y-(training and state.tutorial==2 and 137 or 82)))
        toast.Size=UDim2.fromOffset(ballotPlan.dock.w,28)
    else put(toast,plan.toast) end
end
quickPlay.changed=function()
    showCareer=false
    visibility()
end
gui.Destroying:Connect(function() chatFocus.set(false) end)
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
careerToggle.Activated:Connect(function() showCareer=not showCareer; quickPlay.opened=false; visibility() end)
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt,who)
    if who~=player or not prompt:IsDescendantOf(world) or not state or state.inMatch then return end
    if prompt.Name=="OrbRushQueuePrompt" then
        cameraFX:restore(); actionEvent:FireServer("queue",not state.queued); return
    end
    if prompt.Name=="OrbRushActivity" then
        if state.tutorial<3 then flash("Finish training or choose Skip & play",cyan,2)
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
    elseif quickPlay.dock.Visible or vote.Visible then
        if quickPlay.eligible then quickPlay.setOpen(not quickPlay.opened); if quickPlay.opened then selectVisible(vote) else GuiService.SelectedObject=quickPlay.eligible and quickPlay.open or queueToggle end
        else showCareer=not showCareer; visibility(); if showCareer then selectVisible(career) else GuiService.SelectedObject=queueToggle end end
    end
    return Enum.ContextActionResult.Sink
end,false,Enum.KeyCode.ButtonY)
CAS:BindAction("OrbRushCloseMenu",function(_,input)
    if input~=Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
    if showCareer or showScores or cameraFX.watching or quickPlay.opened then quickPlay.opened=false; showCareer=false; showScores=false; cameraFX:restore(); GuiService.SelectedObject=nil; visibility(); return Enum.ContextActionResult.Sink end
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
local function requestPass()
    if state and state.playing and view.pass.Visible and state.passTarget then actionEvent:FireServer("pass",state.passTarget) end
end
view.pass.Activated:Connect(requestPass)
CAS:BindAction("OrbRushPass",function(_,inputState)
    if inputState==Enum.UserInputState.Begin and state and state.playing and view.pass.Visible then requestPass(); return Enum.ContextActionResult.Sink end
    return Enum.ContextActionResult.Pass
end,false,Enum.KeyCode.E,Enum.KeyCode.ButtonR1)
local lastJumpRequest=-100
UIS.JumpRequest:Connect(function()
    local t=workspace:GetServerTimeNow(); local fresh=t-lastJumpRequest>.25; lastJumpRequest=t
    local char=player.Character; local hum=char and char:FindFirstChildOfClass("Humanoid")
    if fresh and state and state.playing and state.power=="jump" and t<(state.powerUntil or 0) and hum and hum.FloorMaterial==Enum.Material.Air then actionEvent:FireServer("airJump") end
end)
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
        quickPlay.opened=false
        if s.inMatch or s.phase~="PLAYING" then cameraFX:restore(); watchingName=nil end
        if s.phase~="COUNTDOWN" and s.phase~="RESULTS" then presentation:stop() end
    end
    state=s
    quickPlay.update(s)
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
    if s.inMatch and s.mode=="coop" then
        stage.Text="SHARED VAULT"; rank.Text=tostring(s.coopBank or 0).."/"..tostring(s.coopGoal or 0); stage.TextColor3=view.modeColors.coop
    elseif s.inMatch and s.mode=="power" then stage.Text="POWER RUSH"; stage.TextColor3=view.modeColors.power end
    if s.playing and s.finalRush then
        stage.Text=s.mode=="teams" and ((s.team=="cyan" and "CYAN" or "GOLD").." RUSH") or (s.seconds<=10 and "FINAL BANK" or "FINAL RUSH")
        stage.TextColor3=s.identity and Color3.fromRGB(table.unpack(s.identity.color)) or gold
    end
    local modeAccent=s.inMatch and view.modeColors[s.mode] or cyan
    if modeAccent then top:FindFirstChildOfClass("UIStroke").Color=modeAccent end
    view.bankCaption.Text=s.inMatch and (s.mode=="haul" and "FULL HAULS" or "BANKED") or "PERSONAL BEST"
    bank.Text=tostring(s.inMatch and (s.mode=="haul" and s.fullHauls or s.bank) or s.profile.best)
    view.carryCaption.Text=s.inMatch and (s.capacity>Rules.Capacity and "CARRY +1" or "CARRY") or (s.phase=="RESULTS" and s.wasParticipant and "ROUND SCORE" or "CAREER LEVEL")
    carry.Text=s.inMatch and (s.carry.." / "..s.capacity) or tostring(s.phase=="RESULTS" and s.wasParticipant and s.objective or (s.profile.progress and s.profile.progress.level or 1))
    local progress=s.inMatch and s.carry/s.capacity or (s.tutorial<3 and s.tutorial/3 or (s.profile.progress and s.profile.progress.into/s.profile.progress.needed or 0))
    fill.BackgroundColor3=s.inMatch and s.carry==s.capacity and gold or (s.inMatch and s.carry>=10 and Color3.fromRGB(255,173,86) or cyan)
    carry.TextColor3=s.inMatch and s.carry==s.capacity and gold or white
    for i,tick in ipairs(carryTicks) do tick.Visible=s.inMatch and i<s.capacity; tick.Position=UDim2.new(i/s.capacity,-1,0,0) end
    if fill:GetAttribute("LastFraction")~=progress then
        fill:SetAttribute("LastFraction",progress)
        Tween:Create(fill,TweenInfo.new(.16,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.fromScale(progress,1)}):Play()
    end
    if s.playing then
        if s.mode=="vault" then
            hint.Text=s.seconds<=10 and "FINAL VAULT • center bank open" or (s.vaultMoving and ("VAULT MOVING • arrives "..(s.vaultETA or 0).."s") or ("VAULT STOPS • departs "..(s.vaultETA or 0).."s"))
        elseif s.mode=="haul" then
            hint.Text=s.seconds<=10 and "FINAL BANK • only full loads win" or (s.carry==s.capacity and "FULL LOAD • bank now!" or "Fill to "..s.capacity.." • only full hauls count")
        elseif s.seconds<=10 then hint.Text="FINAL BANK • unbanked points do not count"
        elseif s.carry==s.capacity then hint.Text="FULL LOAD • bank now!"
        elseif s.finalRush and s.identity then hint.Text=s.identity.final.." • bank before time expires"
        elseif s.power and workspace:GetServerTimeNow()<(s.powerUntil or 0) then
            local names={magnet="MAGNET • collect nearby",jump="DOUBLE JUMP • jump again in air",dash="QUICK DASH • shorter cooldown"}
            hint.Text=(names[s.power] or "POWER").." • "..math.ceil(s.powerUntil-workspace:GetServerTimeNow()).."s"
        elseif s.relayPos and workspace:GetServerTimeNow()<s.relayUntil then hint.Text="RELAY OPEN • bank at either vault"
        elseif s.carry>=10 then hint.Text=s.mode=="teams" and s.teamGoal and not s.teamGoal.complete and "Fill to "..s.capacity.." for the team goal" or "Almost full • return to the gold bank"
        elseif s.eventName~="" then hint.Text=s.eventName.." • follow the event beacon"
        elseif s.eventPreview then hint.Text=s.eventPreview.name.." • INCOMING "..math.max(0,math.ceil(s.eventPreview.untilAt-workspace:GetServerTimeNow())).."s"
        elseif s.mode=="coop" then hint.Text=(s.coopBank>=s.coopGoal and "VAULT FILLED • keep banking!" or ("FILL THE SHARED VAULT • "..s.coopBank.."/"..s.coopGoal))
        elseif s.mode=="teams" and s.teamGoal and not s.teamGoal.complete then hint.Text="TEAM • "..math.min(3,s.teamGoal.hauls).."/3 loads • "..math.min(2,s.teamGoal.count).."/2 runners"
        elseif s.mode=="power" and #(s.powerTargets or {})>0 then hint.Text="COLLECT A POWER • magnet, jump or dash"
        elseif s.mechanism and s.mechanism.status then hint.Text=s.mechanism.name.." • "..s.mechanism.status.." "..(s.mechanism.seconds or 0).."s"
        elseif s.identity then hint.Text=s.identity.name..(s.identity.open and " • launch rings ready" or (" • rings open in "..(s.identity.eta or 0).."s"))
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
    else hint.Text=not s.queued and "Practice mode • join the queue when ready" or (s.phase=="PLAYING" and "You'll join the next match" or "Ready to play • choose an arena") end
    for i,row in ipairs(leaderRows) do
        view.ui.setScoreRow(row,s.leaders[i],player.UserId,s.mode,false)
    end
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
    local personalScore=personal and (s.mode=="coop" and ("YOU CONTRIBUTED "..personal.points.." pts") or ("YOU #"..personal.rank.."  •  "..personal.objective..(s.mode=="haul" and " hauls" or " pts"))) or ""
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
local cameraClarity=require(script.Parent:WaitForChild("CameraClarity")).create(world)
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
        timerRule.BackgroundColor3=state.playing and remain<=15 and (state.identity and Color3.fromRGB(table.unpack(state.identity.color)) or gold) or (state.inMatch and view.modeColors[state.mode] or cyan)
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
    local reliefActive=camera and camera.CameraType==Enum.CameraType.Custom and root and not cameraFX.watching and state~=nil and state.phase~="RESULTS"
    if not reliefActive then cameraClarity.clear() end
    if t-last<1/quality.hz then return end
    last=t
    cameraClarity.clear()
    sceneDetail.update(t,focus,quality,prefs.motion,state and state.finalRush)
    meshLOD.update(t,focus,prefs.lowGraphics)
    worldVisuals.update(state,t,root,prefs.motion,quality)
    if reliefActive then cameraClarity.update(t,camera.CFrame,root.Position,root.AssemblyLinearVelocity) end
    if prefs.minimap and not showScores and (not plan or plan.h>=300) then minimap.update(state,root,t) else minimap.frame.Visible=false end
    guidance.update(state,root,t)
end)
career.Visible=false; result.Visible=false; vote.Visible=false; lead.Visible=false; dash.Visible=false; toggle.Visible=false; guide.Visible=false; queueToggle.Visible=false; quickPlay.dock.Visible=false
if RunService:IsStudio() then require(script.Parent:WaitForChild("StudioAudit")).start(gui,stateEvent,fxEvent) end
actionEvent:FireServer("ready")
