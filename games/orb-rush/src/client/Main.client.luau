-- Mobile-first presentation. All points, ability cooldowns and votes are server-owned.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local CAS=game:GetService("ContextActionService")
local UIS=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local SoundService=game:GetService("SoundService")
local Tags=game:GetService("CollectionService")
local player=Players.LocalPlayer
local Rules=require(RS:WaitForChild("Shared"):WaitForChild("Rules"))
local Layout=require(RS.Shared:WaitForChild("Layout"))
local Career=require(RS.Shared:WaitForChild("Career"))
local CareerPanel=require(script.Parent:WaitForChild("CareerPanel"))
local Arcade=require(RS.Shared:WaitForChild("Arcade"))
local Presentation=require(script.Parent:WaitForChild("Presentation"))
local Experience=require(RS.Shared:WaitForChild("Experience"))
local Pool=require(script.Parent:WaitForChild("EffectPool"))
local PlayerCamera=require(script.Parent:WaitForChild("PlayerCamera"))
local MiniMap=require(script.Parent:WaitForChild("MiniMap"))
local GuiService=game:GetService("GuiService")
local stateEvent=RS:WaitForChild("OrbRushState")
local actionEvent=RS:WaitForChild("OrbRushAction")
local fxEvent=RS:WaitForChild("OrbRushFX")
local world=workspace:WaitForChild("Orb Rush World")
local orbs=world:WaitForChild("Orbs")
local bots=world:WaitForChild("Bots")
player.CameraMinZoomDistance=7
player.CameraMaxZoomDistance=30
local white=Color3.fromRGB(241,249,255)
local muted=Color3.fromRGB(173,194,219)
local cyan=Color3.fromRGB(53,232,255)
local gold=Color3.fromRGB(255,205,70)
local purple=Color3.fromRGB(192,106,255)
local dark=Color3.fromRGB(13,25,45)
local colors={cyan=cyan,gold=gold,purple=purple}
local gui=Instance.new("ScreenGui"); gui.Name="OrbRushHUD"; gui.ResetOnSpawn=false; gui.DisplayOrder=5; gui.Parent=player:WaitForChild("PlayerGui")
local function rounded(p,r)
    local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,r or 10); c.Parent=p
end
local function card(name,pos,size,anchor,parent)
    local f=Instance.new("Frame"); f.Name=name; f.Position=pos; f.Size=size; f.AnchorPoint=anchor or Vector2.zero
    f.BackgroundColor3=dark; f.BackgroundTransparency=.10; f.BorderSizePixel=0; f.Parent=parent or gui
    rounded(f,12)
    local b=Instance.new("UIStroke"); b.Color=cyan; b.Transparency=.65; b.Thickness=1; b.Parent=f
    return f
end
local function label(p,name,text,pos,size,fontSize,color,bold,align)
    local l=Instance.new("TextLabel"); l.Name=name; l.Text=text; l.Position=pos; l.Size=size; l.BackgroundTransparency=1
    l.Font=bold and Enum.Font.GothamBold or Enum.Font.GothamMedium; l.TextColor3=color or white; l.TextSize=fontSize
    l.TextXAlignment=align or Enum.TextXAlignment.Center; l.TextTruncate=Enum.TextTruncate.AtEnd; l.Parent=p
    return l
end
local function button(p,name,text,pos,size,color)
    local b=Instance.new("TextButton"); b.Name=name; b.Text=text; b.Position=pos; b.Size=size; b.BackgroundColor3=color or Color3.fromRGB(37,58,87)
    b.TextColor3=white; b.TextSize=14; b.Font=Enum.Font.GothamBold; b.AutoButtonColor=true; b.BorderSizePixel=0; b.Parent=p
    rounded(b,9); return b
end
local top=card("Match HUD",UDim2.new(.5,0,0,8),UDim2.new(.94,0,0,104),Vector2.new(.5,0))
local topMax=Instance.new("UISizeConstraint"); topMax.MaxSize=Vector2.new(560,104); topMax.Parent=top
local stage=label(top,"Stage","ORB RUSH",UDim2.new(0,10,0,6),UDim2.new(.50,-48,0,24),15,cyan,true,Enum.TextXAlignment.Left)
local timer=label(top,"Timer","--",UDim2.new(.50,-36,0,4),UDim2.new(0,72,0,30),24,white,true)
local rank=label(top,"Rank","",UDim2.new(.50,38,0,6),UDim2.new(.50,-48,0,24),15,gold,true,Enum.TextXAlignment.Right)
local bank=label(top,"Bank","BANK 0",UDim2.new(0,12,0,34),UDim2.new(.48,-12,0,24),20,gold,true,Enum.TextXAlignment.Left)
local carry=label(top,"Carry","CARRY 0/12",UDim2.new(.5,0,0,34),UDim2.new(.50,-12,0,24),18,white,true,Enum.TextXAlignment.Right)
local meter=Instance.new("Frame"); meter.Name="Carry meter"; meter.Position=UDim2.new(0,12,0,62); meter.Size=UDim2.new(1,-24,0,12); meter.BackgroundColor3=Color3.fromRGB(40,58,84); meter.BorderSizePixel=0; meter.ClipsDescendants=true; meter.Parent=top; rounded(meter,6)
local fill=Instance.new("Frame"); fill.Size=UDim2.fromScale(0,1); fill.BackgroundColor3=cyan; fill.BorderSizePixel=0; fill.Parent=meter; rounded(fill,6)
local carryTicks={}
for i=1,Rules.Capacity-1 do
    local tick=Instance.new("Frame"); tick.Name="Capacity tick"; tick.Position=UDim2.new(i/Rules.Capacity,-1,0,0); tick.Size=UDim2.new(0,2,1,0); tick.BackgroundColor3=dark; tick.BackgroundTransparency=.28; tick.BorderSizePixel=0; tick.ZIndex=3; tick.Parent=meter; table.insert(carryTicks,tick)
end
local hint=label(top,"Hint","Collect glowing orbs • bank at the gold circle",UDim2.new(0,12,0,78),UDim2.new(1,-24,0,20),13,muted,false)
local toast=label(gui,"Feedback","",UDim2.new(.5,0,0,119),UDim2.new(.94,0,0,34),19,gold,true)
toast.AnchorPoint=Vector2.new(.5,0); toast.TextStrokeTransparency=.3; toast.Visible=false
local lead=card("Standings",UDim2.new(1,-10,0,120),UDim2.fromOffset(198,157),Vector2.new(1,0))
label(lead,"Heading","LEADERS",UDim2.fromOffset(12,8),UDim2.new(1,-24,0,20),14,cyan,true,Enum.TextXAlignment.Left)
local leaderRows={}
for i=1,5 do
    leaderRows[i]=label(lead,"Leader "..i,"",UDim2.fromOffset(12,29+(i-1)*23),UDim2.new(1,-24,0,22),14,white,false,Enum.TextXAlignment.Left)
end
local toggle=button(gui,"Standings toggle","Scores",UDim2.new(1,-10,0,118),UDim2.fromOffset(76,34))
toggle.AnchorPoint=Vector2.new(1,0)
local dash=button(gui,"Dash","DASH",UDim2.new(1,-18,1,-185),UDim2.fromOffset(88,60),Color3.fromRGB(22,114,151))
dash.AnchorPoint=Vector2.new(1,1); dash.TextSize=17
local dashSub=label(dash,"Cooldown","Q / X",UDim2.new(0,0,1,-18),UDim2.new(1,0,0,15),11,muted,false)
local dashCharge=Instance.new("Frame"); dashCharge.Name="Dash charge"; dashCharge.Position=UDim2.new(0,6,1,-5); dashCharge.Size=UDim2.new(1,-12,0,3); dashCharge.BackgroundColor3=cyan; dashCharge.BorderSizePixel=0; dashCharge.Parent=dash; rounded(dashCharge,2)
local mute=button(gui,"Audio toggle","Sound on",UDim2.new(0,10,0,118),UDim2.fromOffset(82,32))
mute.TextSize=12
local vote=card("Lobby vote",UDim2.new(.5,0,0,166),UDim2.new(.94,0,0,116),Vector2.new(.5,0))
local voteMax=Instance.new("UISizeConstraint"); voteMax.MaxSize=Vector2.new(500,116); voteMax.Parent=vote
local voteButtons,modeButtons,voteTabs={},{},{}
local mapNames={stadium="Stadium",sky="Sky Circuit",temple="Lost Temple",reactor="Reactor Core",frost="Frost Station",harbor="Sunset Harbor"}
local mapInfo={stadium="Speed lanes",sky="Raised decks",temple="Ruins & ramps",reactor="Energy conduits",frost="Research decks",harbor="Cargo routes"}
local votePage=1
local function updateVotePage()
    for i,id in ipairs(Rules.Maps) do voteButtons[id].Visible=votePage==math.ceil(i/3) end
    for _,btn in pairs(modeButtons) do btn.Visible=votePage==3 end
    for i,btn in ipairs(voteTabs) do btn.BackgroundColor3=votePage==i and Color3.fromRGB(26,112,132) or Color3.fromRGB(37,58,87) end
end
for i,name in ipairs({"Maps 1–3","Maps 4–6","Mode"}) do
    local btn=button(vote,"Vote tab "..i,name,UDim2.new((i-1)/3,5,0,4),UDim2.new(1/3,-10,0,44))
    btn.TextSize=12; voteTabs[i]=btn
    btn.Activated:Connect(function() votePage=i; updateVotePage() end)
end
for i,id in ipairs(Rules.Maps) do
    local btn=button(vote,id,mapNames[id],UDim2.new(((i-1)%3)/3,5,0,52),UDim2.new(1/3,-10,0,44))
    btn.TextSize=12; btn.TextWrapped=true
    btn.Activated:Connect(function() actionEvent:FireServer("vote",id) end)
    voteButtons[id]=btn
end
for i,id in ipairs(Arcade.ModeOrder) do
    local btn=button(vote,id,Arcade.ModeInfo[id].name,UDim2.new((i-1)/4,3,0,52),UDim2.new(.25,-6,0,44))
    btn.TextSize=11; btn.TextWrapped=true; modeButtons[id]=btn
    btn.Activated:Connect(function() actionEvent:FireServer("mode",id) end)
end
updateVotePage()
local voteSub=label(vote,"Map info","Vote for an arena and mode",UDim2.new(0,8,0,96),UDim2.new(1,-16,0,10),10,muted,false)
local careerToggle=button(gui,"Career toggle","Career",UDim2.new(0,10,0,155),UDim2.fromOffset(82,32))
local queueToggle=button(gui,"Queue toggle","Join next",UDim2.new(1,-112,0,118),UDim2.fromOffset(104,44))
local career=card("Career",UDim2.new(0,10,0,191),UDim2.fromOffset(360,320))
local presentation=Presentation.create(player,gui)
local cameraFX=PlayerCamera.create(player,bots)
local minimap=MiniMap.create(gui)
local spectate=button(gui,"Spectate","Watch",UDim2.fromOffset(8,170),UDim2.fromOffset(104,44))
spectate.Visible=false
local careerPanel=CareerPanel.create(career,actionEvent,presentation)
local result=card("Round results",UDim2.new(.5,0,0,162),UDim2.new(.94,0,0,194),Vector2.new(.5,0))
local resultMax=Instance.new("UISizeConstraint"); resultMax.MaxSize=Vector2.new(460,194); resultMax.Parent=result
local winner=label(result,"Winner","ROUND COMPLETE",UDim2.new(0,12,0,10),UDim2.new(1,-24,0,29),18,gold,true)
local podiumRows={}
for i=1,3 do
    podiumRows[i]=label(result,"Place "..i,"",UDim2.fromOffset(15,45+(i-1)*27),UDim2.new(1,-30,0,25),16,white,true)
end
local awards=label(result,"Awards","",UDim2.new(0,10,0,129),UDim2.new(1,-20,0,24),13,cyan,true)
local haulAward=label(result,"Haul award","",UDim2.new(0,10,0,154),UDim2.new(1,-20,0,23),13,muted,false)
local resultPersonal=label(result,"Personal reward","",UDim2.new(0,10,1,-24),UDim2.new(1,-20,0,22),13,gold,true)
local guide=card("Direction",UDim2.new(.5,0,1,-22),UDim2.fromOffset(236,48),Vector2.new(.5,1))
local arrow=label(guide,"Arrow","↑",UDim2.fromOffset(7,2),UDim2.fromOffset(42,44),28,gold,true)
local guideText=label(guide,"Target","BANK",UDim2.fromOffset(52,2),UDim2.new(1,-58,1,-4),14,gold,true,Enum.TextXAlignment.Left)
local state=nil
local showScores=false
local showCareer=false
local soundOn=true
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
-- Original adaptive arcade motif using local Roblox sound samples, no external
-- asset permissions or unverified paid music. Separate effects and music buses.
local musicBus=Instance.new("SoundGroup"); musicBus.Name="OrbRushMusic"; musicBus.Volume=.38; musicBus.Parent=SoundService
local effectsBus=Instance.new("SoundGroup"); effectsBus.Name="OrbRushEffects"; effectsBus.Volume=.8; effectsBus.Parent=SoundService
local function makeSound(name,path,volume,bus)
    local s=Instance.new("Sound"); s.Name=name; s.SoundId=path; s.Volume=volume; s.SoundGroup=bus or effectsBus; s.Parent=SoundService; return s
end
local ping="rbxasset://sounds/electronicpingshort.wav"
local audio={
    pickup=makeSound("Orb pickup",ping,.42),
    bank=makeSound("Bank chime",ping,.65),
    dash=makeSound("Dash","rbxasset://sounds/action_jump.mp3",.30),
    countdown=makeSound("Countdown",ping,.44),
    event=makeSound("Event chime",ping,.55),
    finish=makeSound("Victory chime",ping,.65),
    bass=makeSound("Arcade bass",ping,.14,musicBus),
    melody=makeSound("Arcade melody",ping,.11,musicBus),
    percussion=makeSound("Arcade percussion","rbxasset://sounds/action_footsteps_plastic.mp3",.08,musicBus),
}
local function play(id,pitch)
    local s=audio[id]
    if soundOn and s then s.PlaybackSpeed=pitch or 1; s:Stop(); s:Play() end
end
local duckUntil=0
local function cue(id,notes)
    duckUntil=workspace:GetServerTimeNow()+.65
    for i,n in ipairs(notes) do
        task.delay((i-1)*.10,function() play(id,2^(n/12)) end)
    end
end
mute.Activated:Connect(function()
    actionEvent:FireServer("settings",{key="sound",value=not prefs.sound})
end)
task.spawn(function()
    local sounds={}; for _,s in pairs(audio) do table.insert(sounds,s) end
    pcall(function() game:GetService("ContentProvider"):PreloadAsync(sounds) end)
end)
local beatIndex=0
local bassLine={-12,-12,-9,-9,-5,-5,-7,-7}
local motifs={stadium={0,7,3,10,5,12,7,3},sky={0,12,7,14,9,16,12,7},temple={0,3,5,7,10,7,5,3},reactor={0,0,6,7,3,0,10,6},frost={0,7,12,16,14,12,7,5},harbor={0,4,7,9,12,9,7,4}}
task.spawn(function()
    while gui.Parent do
        if state and state.playing and prefs.music and prefs.sound then
            beatIndex+=1
            local step=(beatIndex-1)%16+1
            local rushed=state.seconds<=30
            local final=state.seconds<=10
            musicBus.Volume=soundOn and (workspace:GetServerTimeNow()<duckUntil and .13 or (final and .47 or .38)) or 0
            if step%2==1 then play("bass",2^(bassLine[(math.floor((step-1)/2)%8)+1]/12)) end
            local motif=motifs[state.mapId] or motifs.stadium
            if rushed or step%4~=0 then play("melody",2^((motif[(step-1)%#motif+1]+(step>8 and 2 or 0))/12)) end
            if rushed and step%2==0 then play("percussion",final and 1.4 or 1.1) end
            task.wait(final and .18 or (rushed and .26 or .37))
        else
            beatIndex=0; task.wait(.3)
        end
    end
end)
local oldSecond=nil
local oldRound=nil
local oldPhase=nil
stateEvent.OnClientEvent:Connect(function(s)
    if not s.profile and state then s.profile=state.profile; s.rankings=state.rankings end
    if not s.profile then return end
    local oldPrefs=prefs; prefs=Experience.settings(s.profile.settings)
    soundOn=prefs.sound; mute.Text=soundOn and "Sound on" or "Sound off"
    effectsBus.Volume=soundOn and .8 or 0
    if oldPrefs.sound~=prefs.sound or oldPrefs.music~=prefs.music then musicBus.Volume=soundOn and prefs.music and .38 or 0 end
    if not soundOn then for _,snd in pairs(audio) do snd:Stop() end end
    if not prefs.music then for _,id in ipairs({"bass","melody","percussion"}) do audio[id]:Stop() end end
    presentation:setEnabled(prefs.motion); cameraFX.enabled=prefs.motion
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
    local progress=s.inMatch and s.carry/s.capacity or (s.profile.progress and s.profile.progress.into/s.profile.progress.needed or s.tutorial/2)
    fill.BackgroundColor3=s.inMatch and s.carry>=10 and gold or cyan
    for _,tick in ipairs(carryTicks) do tick.Visible=s.inMatch end
    Tween:Create(fill,TweenInfo.new(.16),{Size=UDim2.fromScale(progress,1)}):Play()
    if s.playing then
        if s.mode=="vault" then
            hint.Text=s.seconds<=10 and "FINAL VAULT • center bank open" or ("VAULT MOVES IN "..Arcade.vaultSeconds(s.seconds).."s • follow gold beacon")
        elseif s.mode=="haul" then
            hint.Text=s.seconds<=10 and "FINAL BANK • only full loads win" or (s.carry==Rules.Capacity and "FULL LOAD • bank now!" or "Fill to 12 • only full hauls count")
        elseif s.seconds<=10 then hint.Text="FINAL BANK • unbanked points do not count"
        elseif s.relayPos and workspace:GetServerTimeNow()<s.relayUntil then hint.Text="RELAY OPEN • bank at either vault"
        elseif s.carry>=10 then hint.Text="Almost full • return to the gold bank"
        elseif s.eventName~="" then hint.Text=s.eventName.." • follow the event beacon"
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
    voteSub.Text=votePage==3 and (s.modeVote and Arcade.ModeInfo[s.modeVote].goal or "Choose a mode • ties solo") or (s.vote and (mapNames[s.vote].." • "..mapInfo[s.vote]) or "Arena ties rotate • mode ties solo")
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
local localFX=Instance.new("Folder"); localFX.Name="Local Orb Rush Effects"; localFX.Parent=workspace
local transient=Pool.new(localFX,96)
local flying={}
local visuals={}
local decorations={}
local eventMarker=nil
local relayMarker=nil
local trialMarker=nil
local activityMarker=nil
local chargeMarker=nil
local pickupChain=0
local lastPickupAt=0
local ambient={}
local ambientRefresh=0
local function effectPart(name,kind,size,pos)
    local p=Instance.new("Part"); p.Name=name; p.Shape=Enum.PartType.Ball; p.Size=Vector3.new(size,size,size); p.Material=Enum.Material.Neon
    p.Color=colors[kind] or gold; p.Position=pos; p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.Parent=localFX
    return p
end
local function burst(pos,color,count,distance)
    for i=1,count do
        local angle=i*math.pi*2/count
        local spark=transient:acquire("Energy spark",color,.32,pos); if not spark then break end
        local delta=Vector3.new(math.cos(angle)*distance,1.5+(i%3),math.sin(angle)*distance)
        local t=Tween:Create(spark,TweenInfo.new(.48,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Position=pos+delta,Transparency=1,Size=Vector3.new(.08,.08,.08)})
        t.Completed:Once(function() transient:release(spark) end); t:Play()
    end
end
local function ring(pos,color,size)
    local p=transient:acquire("Pulse",color,1,pos); if not p then return end; p.Shape=Enum.PartType.Cylinder
    p.CFrame=CFrame.new(pos.X,math.max(.55,pos.Y-2.45),pos.Z)*CFrame.Angles(0,0,math.pi/2)
    p.Color=color; p.Size=Vector3.new(.15,2,2); p.Transparency=.42
    local tween=Tween:Create(p,TweenInfo.new(.55,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=Vector3.new(.12,size,size),Transparency=1})
    tween.Completed:Once(function() transient:release(p) end); tween:Play()
end
fxEvent.OnClientEvent:Connect(function(kind,a,b,c)
    if kind=="pickup" then
        local part=transient:acquire("Magnetic pickup",colors[a] or gold,1.25,b)
        if part then table.insert(flying,{part=part,start=b,t=workspace:GetServerTimeNow()}) end
        local t=workspace:GetServerTimeNow()
        pickupChain=t-lastPickupAt<=2.5 and pickupChain+1 or 1; lastPickupAt=t
        flash("+"..c.." ORB"..(pickupChain>=3 and ("  •  "..pickupChain.." chain") or ""),colors[a]); play("pickup",a=="purple" and 1.5 or (a=="gold" and 1.2 or math.min(1.3,1+pickupChain*.04)))
        if a=="purple" then burst(b,purple,6,3) end
    elseif kind=="bank" then
        pickupChain=0
        flash("+"..a.." BANKED!"..(a==Rules.Capacity and " • FULL HAUL" or ""),gold); cue("bank",{0,7,12})
        local target=(typeof(c)=="Vector3" and c or Vector3.zero)+Vector3.new(0,3.5,0)
        for i=1,math.min(8,a) do
            local angle=i*math.pi/4
            local spark=transient:acquire("Bank transfer",gold,.65,b+Vector3.new(math.cos(angle)*2,1,math.sin(angle)*2)); if not spark then break end
            local animation=Tween:Create(spark,TweenInfo.new(.25+i*.025,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Position=target,Size=Vector3.new(.18,.18,.18),Transparency=.55})
            animation.Completed:Once(function() transient:release(spark) end); animation:Play()
        end
        burst(target,gold,8,6)
        ring(target,gold,math.min(28,12+a)); bank.TextColor3=white
        task.delay(.18,function() if bank.Parent then bank.TextColor3=gold end end)
    elseif kind=="bankWorld" then
        if state and state.inMatch then ring(a,gold,math.min(22,8+b)) end
    elseif kind=="dash" or kind=="speed" or kind=="jump" then
        if kind=="dash" and typeof(b)=="Vector3" and b.Magnitude>.1 then
            cameraFX.dashUntil=workspace:GetServerTimeNow()+.35
            for i=1,5 do
                local pos=a-b*i*1.7
                local streak=transient:acquire("Dash streak",cyan,.28,pos)
                if streak then
                    streak.Size=Vector3.new(.2,.2,4.8); streak.CFrame=CFrame.lookAt(pos,pos+b)
                    local anim=Tween:Create(streak,TweenInfo.new(.22+i*.025),{Transparency=1,Size=Vector3.new(.08,.08,2)})
                    anim.Completed:Once(function() transient:release(streak) end); anim:Play()
                end
            end
            local char=player.Character; local root=char and char:FindFirstChild("HumanoidRootPart")
            if root then root.AssemblyLinearVelocity=Vector3.new(b.X*Rules.DashSpeed,root.AssemblyLinearVelocity.Y,b.Z*Rules.DashSpeed) end
        end
        play("dash",kind=="jump" and 1.3 or 1)
        ring(a,kind=="jump" and purple or cyan,10)
        burst(a,kind=="jump" and purple or cyan,6,4)
    elseif kind=="capacity" then flash("ORB +"..a.." • only "..b.." capacity left",gold)
    elseif kind=="lost" then pickupChain=0; flash("-"..a.." unbanked • "..b,Color3.fromRGB(255,115,125))
    elseif kind=="event" then
        if state and state.playing then flash(a,purple); cue("event",{0,3,7,12}); ring(b,purple,24) end
    elseif kind=="practice" then flash(a==1 and "Great! Now bank it." or (a==2 and "Banked! Now try DASH." or "TRAINING COMPLETE • match queued"),cyan); play("bank",1.2)
    elseif kind=="relay" then
        if state and state.playing then flash(c or "RELAY OPEN",gold); cue("event",{0,7,12}); ring(a,gold,16) end
    elseif kind=="vaultMove" then
        if state and state.playing then flash("VAULT MOVED • follow gold",gold); cue("event",{0,7,12}); ring(a,gold,20) end
    elseif kind=="chargeOpen" then
        if state and state.playing then flash("DASH RECHARGE OPEN",cyan); cue("event",{0,5,12}); ring(a,cyan,12) end
    elseif kind=="recharged" then flash("DASH RECHARGED",cyan); burst(a,cyan,8,4); cue("bank",{0,12})
    elseif kind=="activityStart" then flash(a.." • GO!",cyan); cue("event",{0,7,12})
    elseif kind=="activityStep" then flash(a.."/"..b.." targets",cyan); play("pickup",1+a*.05)
    elseif kind=="activityTimeout" then flash(a.." • time up",gold); play("finish",.75)
    elseif kind=="activityFinish" then flash(string.format("FINISH %.2fs • best %.2fs",a,b),gold); cue("finish",{0,4,7,12})
    elseif kind=="trialStep" then flash(a==1 and "TIME TRIAL START!" or ("Checkpoint "..a.."/"..b),cyan); play("pickup",1.2)
    elseif kind=="trialFinish" then flash(string.format("FINISH %.2fs • best %.2fs",a,b),gold); cue("finish",{0,4,7,12})
    elseif kind=="finish" then
        if not state or not state.wasParticipant then return end
        pickupChain=0
        flash("ROUND COMPLETE",gold); cue("finish",b and {0,4,7,12} or {0,-3,-7})
        if not b then return end
        local center=Vector3.new(0,5,183)
        ring(Vector3.new(0,0,183),gold,28)
        if c=="rings" then
            for i=1,3 do task.delay(i*.18,function() ring(Vector3.new(0,0,183),i%2==0 and cyan or gold,18+i*8) end) end
        elseif c=="comet" then
            for i=1,5 do task.delay(i*.12,function() burst(center+Vector3.new((i-3)*4,4+i,0),purple,8,5) end) end
        elseif c=="prism" then
            for i=1,6 do task.delay(i*.10,function() burst(center,Color3.fromHSV(i/6,.7,1),7,8+i) end) end
        elseif c=="supernova" then
            for i=1,4 do task.delay(i*.15,function() ring(center,gold,10+i*8); burst(center+Vector3.new(0,i*2,0),i%2==0 and purple or gold,12,5+i*2) end) end
        end
        for i=1,12 do
            local pos=Vector3.new(0,5,183); local spark=effectPart("Celebration",i%2==0 and "gold" or "cyan",.5,pos)
            local angle=i*math.pi/6
            local animation=Tween:Create(spark,TweenInfo.new(1.1,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Position=pos+Vector3.new(math.cos(angle)*12,5+i%4,math.sin(angle)*12),Transparency=1})
            animation.Completed:Once(function() spark:Destroy() end); animation:Play()
        end
    end
end)
local function clearDecoration(model)
    local d=decorations[model]
    if d then
        for _,obj in ipairs(d.parts) do obj:Destroy() end
        for _,obj in ipairs(d.auraParts or {}) do obj:Destroy() end
        decorations[model]=nil
    end
end
local function decorate(model,root,amount,t)
    local trailId=model:GetAttribute("OrbRushTrail") or "classic"
    local titleId=model:GetAttribute("OrbRushTitle") or "rookie"
    local level=model:GetAttribute("OrbRushLevel") or 1
    local item=Career.item("trail",trailId) or Career.Trails[1]
    local color=Color3.fromRGB(table.unpack(item.rgb))
    if item.style=="prism" then color=Color3.fromHSV((t*.12)%1,.65,1) end
    local d=decorations[model]
    if d and d.root~=root then clearDecoration(model); d=nil end
    if not d then
        local a=Instance.new("Attachment"); a.Name="Local Orb Trail A"; a.Position=Vector3.new(-.6,-.65,.6); a.Parent=root
        local b=Instance.new("Attachment"); b.Name="Local Orb Trail B"; b.Position=Vector3.new(.6,-.65,.6); b.Parent=root
        local trail=Instance.new("Trail"); trail.Name="OrbRush local trail"; trail.Attachment0=a; trail.Attachment1=b; trail.Lifetime=.28; trail.MinLength=.1
        trail.LightEmission=.9; trail.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.22),NumberSequenceKeypoint.new(1,1)}); trail.WidthScale=NumberSequence.new(1,0); trail.Enabled=false; trail.Parent=root
        local tag=Instance.new("BillboardGui"); tag.Name="Local Career Title"; tag.Size=UDim2.fromOffset(158,22); tag.StudsOffset=Vector3.new(0,4.2,0); tag.MaxDistance=42; tag.AlwaysOnTop=false; tag.Parent=root
        local label=Instance.new("TextLabel"); label.Size=UDim2.fromScale(1,1); label.BackgroundTransparency=1; label.Font=Enum.Font.GothamBold; label.TextSize=12; label.TextStrokeTransparency=.35; label.TextTruncate=Enum.TextTruncate.AtEnd; label.Parent=tag
        local outline=Instance.new("Highlight"); outline.Name="Team outline"; outline.Adornee=model; outline.DepthMode=Enum.HighlightDepthMode.Occluded; outline.FillTransparency=.96; outline.OutlineTransparency=.30; outline.Enabled=false; outline.Parent=model
        d={root=root,parts={a,b,trail,tag,outline},trail=trail,tag=tag,label=label,outline=outline,auraParts={}}; decorations[model]=d
    end
    d.trail.Color=ColorSequence.new(color)
    d.trail.Enabled=amount>0 and root.AssemblyLinearVelocity.Magnitude>5
    local title=Career.item("title",titleId)
    local team=model:GetAttribute("OrbRushTeam")
    local teamVisible=state and state.inMatch and (team=="cyan" or team=="gold")
    d.label.Text=teamVisible and (team=="cyan" and "CYAN TEAM" or "GOLD TEAM") or ("Lv "..level.."  •  "..(title and title.name or "Rookie"))
    d.label.TextColor3=teamVisible and (team=="cyan" and cyan or gold) or color
    d.tag.Enabled=teamVisible==true or (state~=nil and not state.playing and model:GetAttribute("OrbRushLevel")~=nil)
    d.outline.Enabled=teamVisible==true
    if teamVisible then d.outline.OutlineColor=team=="cyan" and cyan or gold; d.outline.FillColor=d.outline.OutlineColor end
    local auraId=model:GetAttribute("OrbRushAura") or "none"
    local aura=Career.item("aura",auraId)
    local showAura=aura and aura.rgb and (root.Position-workspace.CurrentCamera.CFrame.Position).Magnitude<65
    local count=showAura and 4 or 0
    while #d.auraParts>count do table.remove(d.auraParts):Destroy() end
    while #d.auraParts<count do table.insert(d.auraParts,effectPart("Wearable aura","cyan",.30,root.Position)) end
    if showAura then
        for i,spark in ipairs(d.auraParts) do
            local angle=t*(aura.style=="pulse" and 1.5 or 2.2)+i*math.pi/2
            local radius=aura.style=="pulse" and (1.5+math.sin(t*3)*.3) or 1.3
            spark.Position=root.Position+Vector3.new(math.cos(angle)*radius,aura.style=="halo" and 3 or 2.2+math.sin(angle*2)*.4,math.sin(angle)*radius)
            spark.Color=aura.style=="spectrum" and Color3.fromHSV((t*.14+i*.22)%1,.65,1) or Color3.fromRGB(table.unpack(aura.rgb))
            spark.Transparency=.20
        end
    end
    return color,item.style
end
local function visualFor(model)
    local v=visuals[model]
    if not v then v={}; visuals[model]=v end
    local amount=model:GetAttribute("OrbRushCarry") or 0
    local count=math.ceil(amount/3)
    while #v>count do table.remove(v):Destroy() end
    while #v<count do table.insert(v,effectPart("Carried orb",amount>=10 and "gold" or "cyan",.68,Vector3.zero)) end
    return v,amount
end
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
        if state.playing and remain<=10 then top.BackgroundColor3=Color3.fromRGB(40,27,42):Lerp(dark,(math.sin(t*5)+1)*.28) else top.BackgroundColor3=dark end
    end
    if t-last<1/24 then return end
    last=t
    if t>=ambientRefresh then
        ambientRefresh=t+1
        local found={}
        for _,part in ipairs(Tags:GetTagged("OrbRushAmbientLight")) do
            if part:IsA("BasePart") and part:IsDescendantOf(world) then found[part]=ambient[part] or part.Transparency end
        end
        ambient=found
    end
    for part,base in pairs(ambient) do
        if part.Parent then part.LocalTransparencyModifier=.10+.08*math.sin(t*1.8+part.Position.X*.07+part.Position.Z*.05) end
    end
    local char=player.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    for i=#flying,1,-1 do
        local e=flying[i]; local a=math.clamp((t-e.t)/.22,0,1)
        if not root or a>=1 then transient:release(e.part); table.remove(flying,i)
        else e.part.Position=e.start:Lerp(root.Position,a*a) end
    end
    if prefs.minimap and not showScores and (not plan or plan.h>=300) then minimap.update(state,root,t) else minimap.frame.Visible=false end
    for _,orb in ipairs(orbs:GetChildren()) do
        local y=orb:GetAttribute("OriginY")
        if y and root and (orb.Position-root.Position).Magnitude<70 then orb.Position=Vector3.new(orb.Position.X,y+math.sin(t*3+orb.Position.X*.08)*.24,orb.Position.Z) end
    end
    local active={}
    for _,p in ipairs(Players:GetPlayers()) do if p.Character then active[p.Character]=true end end
    for _,b in ipairs(bots:GetChildren()) do active[b]=true end
    for model in pairs(active) do
        local r=model:FindFirstChild("HumanoidRootPart")
        if r then
            local v,amount=visualFor(model)
            local color,style=decorate(model,r,amount,t)
            for i,orb in ipairs(v) do
                local a=t*2.4+i*math.pi*2/math.max(1,#v)
                if style=="comet" then
                    orb.Position=r.CFrame:PointToWorldSpace(Vector3.new(math.sin(a)*1.1,.65+math.sin(t*3+i)*.35,2.2+(i-1)*.85))
                else
                    orb.Position=r.Position+Vector3.new(math.cos(a)*2.7,.9+math.sin(t*3+i)*.35,math.sin(a)*2.7)
                end
                orb.Color=style=="prism" and Color3.fromHSV((t*.12+i*.15)%1,.65,1) or color
            end
        end
    end
    for model,v in pairs(visuals) do
        if not active[model] then for _,p in ipairs(v) do p:Destroy() end; visuals[model]=nil; clearDecoration(model) end
    end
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
    local practiceFolder=world:FindFirstChild("Orb Rush Lobby")
    local practiceOrb=practiceFolder and practiceFolder:FindFirstChild("Practice collectible")
    if practiceOrb and state then practiceOrb.LocalTransparencyModifier=state.tutorial>=1 and 1 or 0 end
    local activityTarget=state and not state.inMatch and state.activityTarget and state.activity and t<state.activity.deadline
    if activityTarget then
        if not activityMarker then activityMarker=effectPart("Arcade target","cyan",2,state.activityTarget) end
        activityMarker.Position=state.activityTarget+Vector3.new(0,math.sin(t*5)*.25,0)
    elseif activityMarker then activityMarker:Destroy(); activityMarker=nil end
    local charge=state and state.playing and state.chargePos and t<state.chargeUntil and not state.chargeUsed
    if charge then
        if not chargeMarker then
            chargeMarker=effectPart("Dash recharge","cyan",1,state.chargePos)
            chargeMarker.Shape=Enum.PartType.Cylinder; chargeMarker.Size=Vector3.new(.15,9,9); chargeMarker.Transparency=.28
            local tag=Instance.new("BillboardGui"); tag.Size=UDim2.fromOffset(130,30); tag.StudsOffset=Vector3.new(0,3.2,0); tag.MaxDistance=85; tag.Parent=chargeMarker
            local l=Instance.new("TextLabel"); l.Name="Charge time"; l.BackgroundTransparency=1; l.Size=UDim2.fromScale(1,1); l.TextColor3=cyan; l.TextStrokeTransparency=.25; l.Font=Enum.Font.GothamBold; l.TextSize=15; l.Parent=tag
        end
        chargeMarker.CFrame=CFrame.new(state.chargePos+Vector3.new(0,.14,0))*CFrame.Angles(0,0,math.pi/2)
        chargeMarker:FindFirstChildOfClass("BillboardGui")["Charge time"].Text="CHARGE "..math.ceil(state.chargeUntil-t).."s"
    elseif chargeMarker then chargeMarker:Destroy(); chargeMarker=nil end
    local trialTarget=state and not state.activityTarget and not state.queued and not state.inMatch and state.trialTarget and (state.trial.next>1 or state.tutorial>=2)
    if trialTarget then
        if not trialMarker then
            trialMarker=effectPart("Next checkpoint","cyan",1,trialTarget)
            trialMarker.Shape=Enum.PartType.Cylinder; trialMarker.Size=Vector3.new(.12,4.5,4.5); trialMarker.Transparency=.45
        end
        trialMarker.CFrame=CFrame.new(trialTarget-Vector3.new(0,2.62,0))*CFrame.Angles(0,0,math.pi/2)
    elseif trialMarker then trialMarker:Destroy(); trialMarker=nil end
    local relay=state and state.playing and state.relayPos and t<state.relayUntil
    if relay then
        if not relayMarker then
            relayMarker=effectPart("Relay vault","gold",1,state.relayPos)
            relayMarker.Shape=Enum.PartType.Cylinder; relayMarker.Size=Vector3.new(.15,12,12); relayMarker.Transparency=.45
            local tag=Instance.new("BillboardGui"); tag.Size=UDim2.fromOffset(130,36); tag.StudsOffset=Vector3.new(0,4,0); tag.MaxDistance=95; tag.Parent=relayMarker
            local title=Instance.new("TextLabel"); title.Name="Relay time"; title.Size=UDim2.fromScale(1,1); title.BackgroundTransparency=1; title.TextColor3=gold; title.TextStrokeTransparency=.3; title.Font=Enum.Font.GothamBlack; title.TextSize=16; title.Parent=tag
        end
        relayMarker.CFrame=CFrame.new(state.relayPos+Vector3.new(0,.12,0))*CFrame.Angles(0,0,math.pi/2)
        local tag=relayMarker:FindFirstChildOfClass("BillboardGui"); if tag then tag["Relay time"].Text="RELAY "..math.ceil(state.relayUntil-t).."s" end
    elseif relayMarker then relayMarker:Destroy(); relayMarker=nil end
    local show=state and state.playing and state.eventPos and t<state.eventUntil
    if show then
        if not eventMarker then
            eventMarker=effectPart("Event beacon","purple",1,state.eventPos+Vector3.new(0,7,0))
            eventMarker.Shape=Enum.PartType.Block; eventMarker.Size=Vector3.new(.5,14,.5); eventMarker.Transparency=.4
        end
        eventMarker.Position=state.eventPos+Vector3.new(0,7,0)
    elseif eventMarker then eventMarker:Destroy(); eventMarker=nil end
end)
career.Visible=false; result.Visible=false; vote.Visible=false; lead.Visible=false; dash.Visible=false; toggle.Visible=false; guide.Visible=false; queueToggle.Visible=false
if RunService:IsStudio() then require(script.Parent:WaitForChild("StudioAudit")).start(gui,stateEvent,fxEvent) end
actionEvent:FireServer("ready")
