-- Mobile-first presentation. All points, ability cooldowns and votes are server-owned.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local ModeRegistry=require(RS.Shared.ModeRegistry)
local HotBank=require(RS.Shared.HotBank)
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
local StarterGui=game:GetService("StarterGui")
local stateEvent=RS:WaitForChild("OrbRushState")
local actionEvent=RS:WaitForChild("OrbRushAction")
local fxEvent=RS:WaitForChild("OrbRushFX")
local world=workspace:WaitForChild("Orb Rush World")
local orbs=world:WaitForChild("Orbs")
local bots=world:WaitForChild("Bots")
player.CameraMinZoomDistance=7
player.CameraMaxZoomDistance=30
local view=require(script.Parent:WaitForChild("HudView")).create(player,actionEvent,bots)
local InvitePrompt=require(script.Parent:WaitForChild("InvitePrompt"))
view.resultInvite.Activated:Connect(function()
    InvitePrompt.prompt(view.resultInvite,"invite_results","Beat my score in Orb Rush!",view.resultInvite.Text)
end)
local white,muted,cyan,gold,purple,dark,colors,gui=view.white,view.muted,view.cyan,view.gold,view.purple,view.dark,view.colors,view.gui
local top,topMax,stage,timer,timerRule,rank,bank,carry=view.top,view.topMax,view.stage,view.timer,view.timerRule,view.rank,view.bank,view.carry
local fill,carryTicks,hint,toast,lead,leaderRows,toggle,dash=view.fill,view.carryTicks,view.hint,view.toast,view.lead,view.leaderRows,view.toggle,view.dash
local dashSub,dashCharge,mute,vote=view.dashSub,view.dashCharge,view.mute,view.vote
local quickPlay=view.quickPlay
local closeCareer=view.ui.button(gui,"Close profile","Close",UDim2.new(),UDim2.fromOffset(120,44))
closeCareer.Visible=false; closeCareer.ZIndex=20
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
local bankTipShown=false
local function flash(text,color,priority,duration)
    local t=workspace:GetServerTimeNow()
    priority=priority or 1
    if priority<lastToastPriority and t<toastUntil-.6 then return end
    lastToastPriority=priority
    toast.Text=text; toast.TextColor3=color or gold; view.toastStroke.Color=color or gold
    toast.Visible=not showScores and not showCareer and not result.Visible and not vote.Visible
    toastUntil=t+(duration or 1.7)
end
local HudLayout=require(script.Parent:WaitForChild("HudLayout"))
local InputMode=require(script.Parent:WaitForChild("InputMode"))
local put=HudLayout.put
local function layout()
    local cam=workspace.CurrentCamera
    if not cam then return end
    local size=gui.AbsoluteSize
    if size.X<=0 or size.Y<=0 then size=cam.ViewportSize end
    local inset=GuiService.TopbarInset
    local bar=inset.Width>0 and {x=inset.Min.X,y=inset.Min.Y,w=inset.Width,h=inset.Height} or nil
    plan=Layout.plan(size.X,size.Y,InputMode.touch(),bar)
    compact=plan.compact
    HudLayout.apply(view,plan,prefs)
end
-- The native roster can cover the compact match HUD. Keep native chat and
-- restore the player's previous roster preference outside the compact match.
local priorPlayerList=nil
local function setCompactPlayerList(hidden)
    if hidden then
        if priorPlayerList~=nil then return end
        local ok,prior=pcall(function()
            local enabled=StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList)
            StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
            return enabled
        end)
        if ok then priorPlayerList=prior end
    elseif priorPlayerList~=nil then
        local ok=pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,priorPlayerList) end)
        if ok then priorPlayerList=nil end
    end
end
-- Auto-join: while the locker/shop is open the next round starts without this
-- player (they stay queued). Coalesced so quick open/close sends one update.
local browsingSent,browsingWanted,browsingPending=false,false,false
local function setBrowsing(open)
    browsingWanted=open==true
    if browsingPending or browsingWanted==browsingSent then return end
    browsingPending=true
    task.delay(.3,function()
        browsingPending=false
        if browsingWanted~=browsingSent then browsingSent=browsingWanted; actionEvent:FireServer("browsing",browsingSent) end
    end)
end
local function visibility()
    if not state or not plan then return end
    local lobby=not state.inMatch and not (state.phase=="RESULTS" and state.wasParticipant)
    local ballotPlan=Ballot.plan(plan.w,plan.h,InputMode.touch())
    if not lobby or showCareer then quickPlay.opened=false end
    local voting=lobby and quickPlay.opened and quickPlay.eligible and not showCareer
    local profileOpen=lobby and showCareer
    quickPlay.sync(voting)
    quickPlay.dock.Visible=lobby and not profileOpen and not voting
    career.Visible=profileOpen
    queueToggle.Visible=true
    closeCareer.Visible=profileOpen
    if profileOpen then
        local width=math.min(plan.w-16,careerPanel.tab=="Locker" and 920 or 460)
        local height=math.min(careerPanel.tab=="Locker" and 650 or 520,math.max(120,plan.h-62))
        local y=math.max(4,math.floor((plan.h-height-52)/2))
        career.AnchorPoint=Vector2.zero
        career.Position=UDim2.fromOffset(math.floor((plan.w-width)/2),y)
        career.Size=UDim2.fromOffset(width,height)
        closeCareer.Position=UDim2.fromOffset(math.floor((plan.w-120)/2),y+height+4)
    end
    -- Keep the native chat, but make explicit modal clicks exclusive and
    -- restore the player's prior chat state immediately when closed.
    chatFocus.set(voting or profileOpen)
    setBrowsing(profileOpen)
    result.Visible=state.phase=="RESULTS" and state.wasParticipant
    if view.resultInvite.Text~="Unavailable" then view.resultInvite.Text=Screen.inviteLabel(view.resultInvite:GetAttribute("Inside"),state.profile.duo) end
    view.resultInvite.Visible=result.Visible; view.resultInvite.Active=result.Visible; view.resultInvite.Selectable=result.Visible
    setCompactPlayerList(voting or (compact and (state.inMatch or result.Visible)))
    local scoreModal=state.playing and showScores and plan.short
    top.Visible=(state.inMatch or result.Visible) and not scoreModal
    dash.Visible=state.playing or (lobby and not state.queued and state.tutorial==2 and not profileOpen and not voting and not cameraFX.watching)
    mute.Visible=false; mute.Active=false; mute.Selectable=false -- sound lives in Profile settings
    if profileOpen or result.Visible or voting then toast.Visible=false end
    if not state.playing then showScores=false end
    toggle.Visible=state.playing and compact
    put(toggle,plan.scoreButton)
    if scoreModal then toggle.Position=UDim2.fromOffset(plan.scoreButton.x,4) end
    lead.Visible=state.playing and (not compact or showScores)
    local canWatch=lobby and state.phase=="PLAYING" and not profileOpen and not voting
    local canVote=lobby and quickPlay.eligible and not profileOpen and not voting
    quickPlay.context.Visible=canVote or canWatch
    quickPlay.open.Visible=canVote; quickPlay.open.Active=canVote; quickPlay.open.Selectable=canVote
    spectate.Visible=canWatch; spectate.Active=canWatch; spectate.Selectable=canWatch; spectate.AutoButtonColor=canWatch
    local roundAction=quickPlay.roundActions(canWatch,canWatch and state.canJumpIn==true and not cameraFX.watching)
    queueToggle.NextSelectionUp=canVote and quickPlay.open or roundAction
    quickPlay.invite.NextSelectionUp=queueToggle
    quickPlay.open.NextSelectionDown=queueToggle; spectate.NextSelectionDown=queueToggle
    spectate.TextColor3=canWatch and white or muted
    spectate.Text=cameraFX.watching and "Next view" or "Watch"
    if not canWatch and cameraFX.watching then cameraFX:restore(); watchingName=nil end
    if not prefs.minimap or showScores or plan.h<300 then minimap.frame.Visible=false end
    local training=lobby and not state.queued and state.tutorial<3
    local activity=lobby and (state.activityTarget~=nil or (state.trial and state.trial.start~=nil))
    guide.Visible=(state.playing and not scoreModal) or ((training or activity) and not cameraFX.watching and not profileOpen and not voting)
    view.pass.Visible=guide.Visible and state.playing and state.passTarget~=nil and (state.passAmount or 0)>0
    if view.pass.Visible then view.pass.Text="PASS +"..state.passAmount.." → "..(state.passName or "TEAMMATE")..({touch="",gamepad="  [R1]",keyboard="  [E]"})[InputMode.kind()] end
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
careerPanel.onTab=function() visibility() end
quickPlay.changed=function()
    showCareer=false
    visibility()
end
gui.Destroying:Connect(function() chatFocus.set(false); setCompactPlayerList(false) end)
local viewportConnection=nil
local function hookCamera()
    if viewportConnection then viewportConnection:Disconnect(); viewportConnection=nil end
    local cam=workspace.CurrentCamera
    if cam then viewportConnection=cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() layout(); visibility() end) end
    layout(); visibility()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hookCamera)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() layout(); visibility() end)
InputMode.changed(function() layout(); visibility() end)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(function() layout(); visibility() end)
hookCamera()
toggle.Activated:Connect(function() showScores=not showScores; toggle.Text=showScores and "Close" or "Scores"; if showScores then toast.Visible=false end; visibility() end)
careerToggle.Activated:Connect(function() showCareer=not showCareer; quickPlay.opened=false; visibility() end)
closeCareer.Activated:Connect(function() showCareer=false; visibility() end)
local function openProfileTab(tab)
    if not state or state.inMatch then return end
    showCareer=true; quickPlay.opened=false; careerPanel.tab=tab
    careerPanel.signature=nil; careerPanel:render(true); visibility()
end
quickPlay.locker.Activated:Connect(function() openProfileTab("Locker") end)
quickPlay.goals.Activated:Connect(function() openProfileTab("Goals") end)
quickPlay.ranks.Activated:Connect(function() openProfileTab("Ranks") end)
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt,who)
    if who~=player or not prompt:IsDescendantOf(world) or not state or state.inMatch then return end
    if prompt.Name=="OrbRushQueuePrompt" then
        cameraFX:restore(); actionEvent:FireServer("queue",not state.queued); return
    end
    if prompt.Name=="OrbRushActivity" then
        showCareer=false; visibility(); actionEvent:FireServer("activity",prompt:GetAttribute("Activity"))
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
    elseif showCareer then
        showCareer=false; visibility(); GuiService.SelectedObject=careerToggle
    elseif quickPlay.dock.Visible or vote.Visible then
        if quickPlay.eligible then quickPlay.setOpen(not quickPlay.opened); if not quickPlay.opened then GuiService.SelectedObject=quickPlay.open end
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
-- Sound is changed only through the existing Career settings controls.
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
    local modePolicy=ModeRegistry.get(s.mode)
    local hud=modePolicy.hud(s)
    rank.Text=hud.rank
    if hud.stage then stage.Text=hud.stage end
    if hud.color then stage.TextColor3=({cyan=cyan,gold=gold,coop=view.modeColors.coop,power=view.modeColors.power})[hud.color] end
    if s.playing and s.finalRush then
        stage.Text=modePolicy.finalStage(s)
        stage.TextColor3=s.identity and Color3.fromRGB(table.unpack(s.identity.color)) or gold
    end
    local modeAccent=s.inMatch and view.modeColors[s.mode] or cyan
    if modeAccent then top:FindFirstChildOfClass("UIStroke").Color=modeAccent end
    local header=Screen.matchHeader(s,modePolicy,Rules.Capacity)
    view.bankCaption.Text=header.bankCaption
    bank.Text=header.bank
    view.carryCaption.Text=header.carryCaption
    carry.Text=header.carry
    local progress=s.inMatch and s.carry/s.capacity or (s.tutorial<3 and s.tutorial/3 or (s.profile.progress and s.profile.progress.into/s.profile.progress.needed or 0))
    fill.BackgroundColor3=s.inMatch and s.carry==s.capacity and gold or (s.inMatch and s.carry>=10 and Color3.fromRGB(255,173,86) or cyan)
    carry.TextColor3=s.inMatch and (s.carry==s.capacity and gold or cyan) or white
    local full=s.playing and s.capacity>0 and s.carry==s.capacity
    hint.TextColor3=full and gold or muted; hint.Font=full and view.ui.font.display or view.ui.font.body
    for i,tick in ipairs(carryTicks) do tick.Visible=s.inMatch and i<s.capacity; tick.Position=UDim2.new(i/s.capacity,-1,0,0) end
    if fill:GetAttribute("LastFraction")~=progress then
        fill:SetAttribute("LastFraction",progress)
        Tween:Create(fill,TweenInfo.new(.16,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.fromScale(progress,1)}):Play()
    end
    if s.playing then
        hint.Text=full and "BANK NOW" or Experience.roundHint(s,workspace:GetServerTimeNow())
    elseif s.inMatch then hint.Text=Arcade.ModeInfo[s.mode].goal
    elseif s.phase=="RESULTS" and s.wasParticipant then
        local reward=s.careerReward
        if reward then hint.Text="+"..reward.xp.." XP  •  "..(reward.leveled and ("LEVEL UP!  "..reward.level) or ("Level "..reward.level))
        else hint.Text="Next match starts soon" end
    elseif s.activity and s.activity.start then hint.Text=string.format("%s • %d/%d • %ds left",Arcade.Activities[s.activity.kind].name,s.activity.next-1,#s.activity.order,math.max(0,math.ceil(s.activity.deadline-workspace:GetServerTimeNow())))
    elseif s.activity and s.activity.finished>0 then hint.Text=string.format("%s best %.2fs",Arcade.Activities[s.activity.kind].name,s.activity.best)
    elseif s.tutorial>=3 and s.trial and s.trial.next>1 and s.trial.start then hint.Text=string.format("TIME TRIAL %.1fs • checkpoint %d/%d",workspace:GetServerTimeNow()-s.trial.start,s.trial.next,s.trialCount)
    elseif s.tutorial>=3 and s.trial and s.trial.best>0 then hint.Text=string.format("TIME TRIAL BEST %.2fs • run again",s.trial.best)
    elseif cameraFX.watching then hint.Text="WATCHING "..(watchingName or "match")
    elseif s.tutorial==0 then hint.Text="1/3 • Walk to the cyan orb"
    elseif s.tutorial==1 then hint.Text="2/3 • Run across the speed pad"
    elseif s.tutorial==2 then hint.Text="3/3 • Bank the orb; dash optional"
    else hint.Text=not s.queued and "Join when ready" or (s.phase=="PLAYING" and "You'll join the next match" or "Ready to play • voting optional") end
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
    local personalScore=personal and modePolicy.personalResult(personal) or ""
    resultPersonal.Text=Screen.personalLine(personalScore,reward)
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
    -- How to score, once per session, just after the first round's GO.
    if s.playing and s.phase=="PLAYING" and oldPhase~="PLAYING" and not bankTipShown then
        bankTipShown=true
        task.delay(1.4,function() if state and state.playing then flash(Experience.BankTip,gold,5,4.5) end end)
    end
    oldRound=s.round; oldSecond=s.seconds; oldPhase=s.phase
    visibility()
end)
local worldVisuals=require(script.Parent:WaitForChild("WorldVisuals")).create({
    player=player,world=world,orbs=orbs,bots=bots,fxEvent=fxEvent,getState=function() return state end,
    flash=flash,play=play,cue=cue,cameraFX=cameraFX,bank=bank,white=white,cyan=cyan,gold=gold,purple=purple,colors=colors,
})
local last=0
-- Effects budget keys on the device class (touch hardware ~ phone/tablet),
-- not the current input, so plugging a controller into a phone stays light.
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
        dashSub.Text=({touch=cd>0 and "RECHARGE" or "READY",gamepad="X",keyboard="Q"})[InputMode.kind()]
        dashCharge.Size=UDim2.new(math.clamp(1-cd/Rules.DashCooldown,0,1),-12*math.clamp(1-cd/Rules.DashCooldown,0,1),0,3)
        local hotText,hotActive="",false
        local score,scoreColor=ModeRegistry.get(state.mode).liveScore(state)
        if state.playing then hotText,hotActive=HotBank.hudText(state.endsAt-t,score) end
        HudLayout.hot(view,hotText,hotActive,score and ({cyan=cyan,gold=gold,coop=view.modeColors.coop})[scoreColor])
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
career.Visible=false; result.Visible=false; vote.Visible=false; lead.Visible=false; dash.Visible=false; toggle.Visible=false; guide.Visible=false; queueToggle.Visible=false; quickPlay.dock.Visible=false; quickPlay.context.Visible=false; quickPlay.shade.Visible=false
if RunService:IsStudio() then require(script.Parent:WaitForChild("StudioAudit")).start(gui,stateEvent,fxEvent) end
actionEvent:FireServer("ready")
