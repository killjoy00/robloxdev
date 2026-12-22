local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local player=Players.LocalPlayer
local remote=RS:WaitForChild("StarRunChannel")
local Run=require(RS:WaitForChild("Shared"):WaitForChild("Run"))
local Typography=require(RS:WaitForChild("Shared"):WaitForChild("Typography"))
local FlightLayout=require(RS:WaitForChild("Shared"):WaitForChild("FlightLayout"))
local Catalog=Run.Abilities
local Build=Run.Build
local Campaign=Run.Campaign
local Meta=Run.Meta
local Arsenal=Run.Arsenal
local Rival=Run.Rival
local Engines=Run.Engines
local Choices=Run.Choices
local Passives=Run.Passives
local Drafts=Run.Drafts
local Results=Run.Results
local Art=require(script.Parent:WaitForChild("Art"))
local FX=require(script.Parent:WaitForChild("Effects"))
local Assist=require(RS.Shared:WaitForChild("FlightAssist"))
local Look=require(RS.Shared:WaitForChild("CombatLook"))
local UX=require(script.Parent:WaitForChild("UX"))
local Progression=require(RS:WaitForChild("Shared"):WaitForChild("Progression"))
local Audio=require(script.Parent:WaitForChild("Audio"))
local audio=Audio.new()
local Career=require(RS:WaitForChild("Shared"):WaitForChild("Career"))
local reduced=false
local audioSettings={}
local pendingAudio={}
local audioRetryAt=0
local convoyModels={}
local leaveAt=0
local C={
    bg=Color3.fromRGB(7,13,28),panel=Color3.fromRGB(15,27,48),line=Color3.fromRGB(48,75,112),
    white=Color3.fromRGB(247,250,255),muted=Color3.fromRGB(190,210,231),cyan=Color3.fromRGB(79,229,255),
    amber=Color3.fromRGB(255,204,107),red=Color3.fromRGB(255,92,104),green=Color3.fromRGB(103,233,177),purple=Color3.fromRGB(175,130,255),steel=Color3.fromRGB(135,160,187)
}
local roleColors={attack=C.amber,defense=C.cyan,control=C.purple,support=C.green}
local function new(class,parent,props)
    local o=Instance.new(class)
    for k,v in pairs(props or {}) do o[k]=v end
    o.Parent=parent
    return o
end
local function box(parent,pos,size,color)
    return new("Frame",parent,{Position=pos,Size=size,BackgroundColor3=color or C.panel,BorderSizePixel=0})
end
local function text(parent,pos,size,content,max,color)
    local l=new("TextLabel",parent,{Position=pos,Size=size,BackgroundTransparency=1,Text=content,Font=Enum.Font.SourceSans,TextStrokeTransparency=1,
        TextColor3=color or C.white,TextScaled=false,TextSize=max or 22,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left})
    Typography.set(l,max or 22)
    return l
end
local function outline(o,color)
    new("UICorner",o,{CornerRadius=UDim.new(0,8)})
    new("UIStroke",o,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=color or C.line,Thickness=1,Transparency=.28})
end
local function button(parent,pos,size,label,fn,color)
    local b=new("TextButton",parent,{Position=pos,Size=size,BackgroundColor3=C.panel,BorderSizePixel=0,Text=label,
        TextColor3=color or C.white,Font=Enum.Font.SourceSansBold,TextWrapped=true,TextScaled=false,TextSize=17,AutoButtonColor=true})
    Typography.set(b,17)
    outline(b,color or C.line)
    -- Solid high-contrast buttons keep text sharp and avoid gradient-dimmed labels.
    b.Activated:Connect(fn)
    return b
end
local starport
local qaActive=false;local liveState=nil;local qaAction=nil
local function action(name,arg)
    if qaActive then if qaAction then qaAction(name,arg) end;return end
    if starport and (name=="launch" or name=="launchShip" or name=="firstFlight" or name=="resumeFlight") then
        starport:depart(name,arg)
    else remote:FireServer(name,arg) end
end
local gui=new("ScreenGui",player:WaitForChild("PlayerGui"),{Name="StarRun",ResetOnSpawn=false,DisplayOrder=10,IgnoreGuiInset=false})
local root=box(gui,UDim2.fromScale(0,0),UDim2.fromScale(1,1),C.bg)
root.Name="FlightRoot"
local function place(o,r) o.Position=UDim2.fromOffset(r.x,r.y);o.Size=UDim2.fromOffset(r.w,r.h) end
-- Keep the native ScreenGui text on solid, dark panels.
local header=text(root,UDim2.fromScale(.045,.015),UDim2.fromScale(.69,.065),"STAR / RUN",30,C.cyan)
header.Font=Enum.Font.SourceSansBold
local core=text(root,UDim2.fromScale(.73,.015),UDim2.fromScale(.23,.065),"CORES --",19,C.amber)
core.TextXAlignment=Enum.TextXAlignment.Right
local detail=text(root,UDim2.fromScale(.045,.082),UDim2.fromScale(.53,.047),"CONNECTING TO HANGAR",16,C.muted)
local function audioCaption(channel)
    local level=channel=="music" and audio.musicLevel or audio.effectsLevel
    return (channel=="music" and "Music " or "SFX ")..(level==0 and "Off" or tostring(level))
end
local musicButton,fxButton
musicButton=button(root,UDim2.fromScale(.60,.074),UDim2.fromScale(.18,.055),audioCaption("music"),function()
    Audio.cycle(audio,"music");pendingAudio.music=audio.musicLevel;musicButton.Text=audioCaption("music")
end,C.purple)
fxButton=button(root,UDim2.fromScale(.795,.074),UDim2.fromScale(.16,.055),audioCaption("effects"),function()
    Audio.cycle(audio,"effects");pendingAudio.effects=audio.effectsLevel;fxButton.Text=audioCaption("effects")
end,C.cyan)
for _,b in ipairs({musicButton,fxButton}) do Typography.fixed(b,14) end
local function meter(y,color)
    local track=box(root,UDim2.fromScale(.045,y),UDim2.fromScale(.91,.025),C.line)
    local fill=box(track,UDim2.fromScale(0,0),UDim2.fromScale(1,1),color)
    local label=text(track,UDim2.fromScale(.18,0),UDim2.fromScale(.64,1),"",12,C.white)
    -- Dim the plate for contrast, but keep the remaining fill readable behind it.
    label.BackgroundColor3=C.bg;label.BackgroundTransparency=.45
    label.TextXAlignment=Enum.TextXAlignment.Center
    label.ZIndex=3
    return track,fill,label
end
local hullTrack,hullFill,hullLabel=meter(.136,C.green)
local shieldTrack,shieldFill,shieldLabel=meter(.17,C.cyan)
local viewport=new("ViewportFrame",root,{Position=UDim2.fromScale(.045,.211),Size=UDim2.fromScale(.91,.579),BackgroundColor3=Color3.fromRGB(8,17,36),
    BorderSizePixel=0,Ambient=Color3.fromRGB(116,142,188),LightColor=Color3.fromRGB(235,243,255),LightDirection=Vector3.new(-1,-2,-1)})
outline(viewport)
local world=new("WorldModel",viewport,{})
local shockwaves=FX.new(world)
local camera=new("Camera",viewport,{})
viewport.CurrentCamera=camera
local function updateCamera()
    local size=viewport.AbsoluteSize
    local aspect=math.max(.2,size.X/math.max(1,size.Y))
    local span=math.max(47,28/aspect)
    camera.FieldOfView=math.clamp(math.deg(2*math.atan(span/144)),12,100)
    camera.CFrame=CFrame.lookAt(Vector3.new(0,72,-5),Vector3.new(0,0,-5),Vector3.new(0,0,-1))
end
viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateCamera)
updateCamera()
local presentation=require(script.Parent:WaitForChild("FlightPresentation")).new(root,viewport,world,camera,C)
local function part(parent,size,color,cf,material,kind)
    return new(kind or "Part",parent,{Size=size,Color=color,CFrame=cf,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,
        Material=material or Enum.Material.Metal})
end
local displayedShip="vanguard"
local displayedWorld=1
local displayedDestination=nil
local function ship(kind)
    return Art.ship(world,kind,kind=="player" and displayedShip or nil,displayedWorld)
end
local rng=Random.new(193)
local stars={}
for i=1,134 do
    local depth=i%3
    local size=rng:NextNumber(.045,.15)*(depth==2 and 1.3 or 1)
    local x,z=rng:NextNumber(-40,40),rng:NextNumber(-42,27)
    local tint=depth==0 and Color3.fromRGB(74,98,166) or (depth==1 and Color3.fromRGB(121,179,238) or Color3.fromRGB(218,233,255))
    local star=part(world,Vector3.new(size,size,size*(depth+1)),tint,CFrame.new(x,-7-depth,z),Enum.Material.Neon)
    star.Transparency=rng:NextNumber(.18,.62)
    stars[i]={part=star,x=x,z=z,y=-7-depth,speed=rng:NextNumber(1.0,2.6)*(depth+1)}
end
-- Three layers of drifting, deliberately dim debris; no collision or gameplay impact.
local debris={}
for i=1,17 do
    local x=(i%2==0 and -1 or 1)*rng:NextNumber(13,29)
    local z=rng:NextNumber(-44,29)
    local radius=rng:NextNumber(.7,2.8)
    local p=part(world,Vector3.new(radius*1.6,radius*.8,radius),Color3.fromRGB(39+i%3*7,45+i%4*4,65+i%5*5),CFrame.new(x,-4,z),Enum.Material.Slate)
    local mesh=new("SpecialMesh",p,{MeshType=Enum.MeshType.Sphere,Scale=Vector3.new(1,.82,1.2)})
    debris[i]={part=p,x=x,z=z,angle=rng:NextNumber(0,6),spin=rng:NextNumber(-.22,.22),speed=rng:NextNumber(1.7,4.6)}
end
local backgroundBattle={}
for i=1,14 do
    local side=i%2==0 and 1 or -1
    local tint=side==1 and Color3.fromRGB(64,113,146) or Color3.fromRGB(117,64,77)
    local body=part(world,Vector3.new(.85,.24,2.0),tint,CFrame.new(),Enum.Material.Metal,"WedgePart")
    local wing=part(world,Vector3.new(1.65,.11,.95),tint:Lerp(C.steel,.2),CFrame.new(),Enum.Material.Metal,"WedgePart")
    local trail=part(world,Vector3.new(.12,.10,3.2),tint,CFrame.new(),Enum.Material.Neon)
    local flash=part(world,Vector3.new(.07,.07,3),tint,CFrame.new(),Enum.Material.Neon);flash.Transparency=1
    body.Transparency=.48; trail.Transparency=.83
    table.insert(backgroundBattle,{body=body,wing=wing,trail=trail,flash=flash,side=side,offset=i*1.7,speed=1.0+i%3*.23})
end
local wreckage={}
local function wreckBurst(x,z,big)
    if reduced or presentation.low then return end
    for i=1,(big and 6 or 2) do
        if #wreckage>=48 then break end
        local a=rng:NextNumber(0,math.pi*2); local life=rng:NextNumber(.7,1.35)
        local f=part(world,Vector3.new(rng:NextNumber(.2,.6),.18,rng:NextNumber(.45,1.05)),Color3.fromRGB(87,103,133),CFrame.new(x,.35,z),Enum.Material.Metal,"WedgePart")
        table.insert(wreckage,{part=f,x=x,z=z,vx=math.cos(a)*6,vz=math.sin(a)*6,angle=a,left=life,life=life})
    end
end
local sceneFolder,sceneItems=Art.scene(world,1)
Art.applyPalette(viewport,1)
local function environment(index,destination)
    if displayedWorld==index and displayedDestination==destination then return end
    displayedWorld=index;displayedDestination=destination
    sceneFolder:Destroy()
    sceneFolder,sceneItems=Art.scene(world,index,destination)
    local p=Art.applyPalette(viewport,index,destination)
    for i,v in ipairs(stars) do v.part.Color=Color3.fromRGB(p.star[1],p.star[2],p.star[3]):Lerp(C.white,(i%3)*.18) end
    for _,v in ipairs(debris) do v.part.Color=Color3.fromRGB(p.debris[1],p.debris[2],p.debris[3]) end
end
local sparks={}
local function burst(x,z,color,big)
    if reduced or presentation.low then return end
    local amount=big and 18 or 7
    for _=1,amount do
        if #sparks>=115 then break end
        local angle=rng:NextNumber(0,2*math.pi)
        local speed=rng:NextNumber(3,big and 18 or 10)
        local life=rng:NextNumber(.24,big and .85 or .48)
        local size=rng:NextNumber(.11,big and .55 or .3)
        local p=part(world,Vector3.new(size,size,size*2),color,CFrame.new(x,.6,z),Enum.Material.Neon)
        table.insert(sparks,{part=p,x=x,z=z,vx=math.cos(angle)*speed,vz=math.sin(angle)*speed,left=life,life=life,size=size,angle=angle})
    end
end
local function beamPart(color,width)
    local p=part(world,Vector3.new(width,width,1),color,CFrame.new(),Enum.Material.Neon)
    p.Transparency=1
    return p
end
local own=ship("player")
own:PivotTo(CFrame.new(0,0,12))
local shield=part(world,Vector3.new(5.7,.12,5.7),C.cyan,CFrame.new(0,-.55,12),Enum.Material.Neon)
shield.Shape=Enum.PartType.Cylinder
shield.Size=Vector3.new(.12,5.7,5.7)
shield.CFrame=CFrame.new(0,-.55,12)*CFrame.Angles(0,0,math.pi/2)
shield.Transparency=1
local tracer=beamPart(C.cyan,.12)
local tracerGlow=beamPart(Color3.fromRGB(64,144,255),.28)
local castBeam=beamPart(C.purple,.22)
local beam=part(world,Vector3.new(1.6,.25,38),C.red,CFrame.new(0,-.65,-7),Enum.Material.Neon)
beam.Transparency=1
local beamLanes={beamPart(C.red,.8),beamPart(C.red,.8)}
local novaFlash=part(world,Vector3.new(.15,2,2),C.amber,CFrame.new(0,-.4,12)*CFrame.Angles(0,0,math.pi/2),Enum.Material.Neon)
novaFlash.Shape=Enum.PartType.Cylinder; novaFlash.Transparency=1
local hitFlash=part(world,Vector3.new(.13,5.4,5.4),C.red,CFrame.new(0,-.46,12)*CFrame.Angles(0,0,math.pi/2),Enum.Material.Neon)
hitFlash.Shape=Enum.PartType.Cylinder; hitFlash.Transparency=1
local hiddenPose=CFrame.new(1000,-100,0)
local decoyShip=ship("escort")
decoyShip:PivotTo(hiddenPose)
local wingModels,guardModels={},{}
for i=1,4 do wingModels[i]=ship("escort"); guardModels[i]=ship("escort"); wingModels[i]:PivotTo(hiddenPose); guardModels[i]:PivotTo(hiddenPose) end
local warning=text(root,UDim2.fromScale(.12,.215),UDim2.fromScale(.76,.055),"",20,C.red)
warning.TextXAlignment=Enum.TextXAlignment.Center
warning.ZIndex=4;warning.BackgroundColor3=C.bg
local bossTrack=box(root,UDim2.fromScale(.18,.276),UDim2.fromScale(.64,.018),C.line)
bossTrack.ZIndex=4; bossTrack.Visible=false
local bossFill=box(bossTrack,UDim2.fromScale(0,0),UDim2.fromScale(1,1),C.red)
bossFill.ZIndex=5
local cue=text(root,UDim2.fromScale(.10,.716),UDim2.fromScale(.80,.055),"",15,C.cyan)
cue.TextXAlignment=Enum.TextXAlignment.Center
cue.ZIndex=4;cue.BackgroundColor3=C.bg
local xp=text(root,UDim2.fromScale(.045,.797),UDim2.fromScale(.70,.022),"",14,C.muted)
local worldText=text(root,UDim2.fromScale(.40,.797),UDim2.fromScale(.30,.022),"",15,C.white)
worldText.TextXAlignment=Enum.TextXAlignment.Right;worldText.Name="WorldProgress";xp.Name="ExperienceText"
local buildText=text(root,UDim2.fromScale(.045,.820),UDim2.fromScale(.70,.024),"",12,C.cyan)
buildText.Name="LoadoutSummary"
local linkText=text(root,UDim2.fromScale(.045,.197),UDim2.fromScale(.91,.014),"",10,C.green)
local latest=nil
local draw
local hangarTab="fleet"
local fleetIndex=1
local pilotIndex=1
local rivalIndex=1
local rivalHistory=false
local artifactIndex=1
local merchantPage=1
local groupIndex=1
local upgradePage=1
local removeMode=false
local resultPage="overview"
local resultKey=nil
local convoyHUD=require(script.Parent:WaitForChild("ConvoyHUD")).new(root,action,C)
local ux=UX.new(root,C,button,box,text,outline,function()
    if not latest or latest.run or latest.loading or latest.busy or latest.pendingPurchase then return end
    local goal=Progression.next(latest.profile,Campaign,Meta)
    if not latest.profile.firstFlightSeen then action("firstFlight");return end
    hangarTab=goal.tab or "fleet"
    if goal.tab=="fleet" and goal.id then fleetIndex=table.find(Campaign.ShipOrder,goal.id) or fleetIndex end
    if goal.tab=="pilots" and goal.id then pilotIndex=table.find(Meta.PilotOrder,goal.id) or pilotIndex end
    if goal.tab=="upgrades" then
        groupIndex,upgradePage=Progression.upgradeLocation(Meta,goal.id)
    end
    draw(latest)
end,function()
    if not latest or latest.run or latest.loading or latest.busy or latest.pendingPurchase then return end
    action(latest.profile.firstFlightSeen and "firstFlight" or "skipFirstFlight")
end)
ux.pod=Art.escapePod(world);ux.pod:PivotTo(hiddenPose)
ux.pause=button(root,UDim2.fromScale(.76,.795),UDim2.fromScale(.195,.047),"Pause",function()
    if latest and latest.run and latest.run.coop then
        if os.clock()-leaveAt<3 and leaveAt>0 then action("coopExit");leaveAt=0 else leaveAt=os.clock();ux.pause.Text="LEAVE? TAP AGAIN" end
    else action("pause",true) end
end,C.cyan);ux.pause.Visible=false;ux.pause.ZIndex=4;ux.pause.Name="PauseButton";ux.xp.Name="ExperienceBar";Typography.fixed(ux.pause,17)
ux.warp=UX.warpBanner(root,C,box,text,outline)
local fleetTab=button(root,UDim2.fromScale(.045,.137),UDim2.fromScale(.175,.06),"FLEET",function()
    hangarTab="fleet"
    if latest then draw(latest) end
end,C.cyan)
local pilotTab=button(root,UDim2.fromScale(.227,.137),UDim2.fromScale(.175,.06),"PILOTS",function()
    hangarTab="pilots"; if latest then draw(latest) end
end,C.purple)
local upgradeTab=button(root,UDim2.fromScale(.409,.137),UDim2.fromScale(.175,.06),"HANGAR",function()
    hangarTab="upgrades"
    if latest then draw(latest) end
end,C.amber)
local activeButtons={}
local abilityNames,abilityStates={},{}
local rivalTab=button(root,UDim2.fromScale(.591,.137),UDim2.fromScale(.175,.06),"RIVALS",function() hangarTab="rivals"; rivalIndex=1; if latest then draw(latest) end end,C.red)
local cooldownBars={}
local artifactTab=button(root,UDim2.fromScale(.773,.137),UDim2.fromScale(.182,.06),"ARTIFACT",function() hangarTab="artifacts"; if latest then draw(latest) end end,C.green)
for i=1,4 do
    local slot=i
    local b=button(root,UDim2.fromScale(.045+(i-1)*.23,.85),UDim2.fromScale(.218,.115),"EMPTY",function()
        local r=latest and latest.run
        local id=r and r.slots[slot]
        if r and r.phase=="combat" and id and r.cooldowns[id]<=0 then action("cast",id) end
    end)
    b.Name="AbilitySlot"..i;b.Text="";b.TextScaled=false;b.TextWrapped=false
    activeButtons[i]=b
    local name=text(b,UDim2.fromScale(.04,.08),UDim2.fromScale(.92,.42),"",15,C.white)
    local state=text(b,UDim2.fromScale(.04,.49),UDim2.fromScale(.92,.32),"",13,C.muted)
    for _,label in ipairs({name,state}) do
        label.TextScaled=false;label.TextWrapped=false;label.TextTruncate=Enum.TextTruncate.AtEnd
        label.TextXAlignment=Enum.TextXAlignment.Center;label.ZIndex=b.ZIndex+1
    end
    name.Name="AbilityName";state.Name="AbilityStatus"
    name.Font=Enum.Font.SourceSansBold;name.TextSize=15;state.TextSize=12
    abilityNames[i]=name;abilityStates[i]=state
    local rail=box(b,UDim2.fromScale(.06,.90),UDim2.fromScale(.88,.055),C.line)
    local fill=box(rail,UDim2.fromScale(0,0),UDim2.fromScale(1,1),C.cyan)
    cooldownBars[i]=fill
end
-- One safe-area layout owns all critical flight UI rectangles.
local function layoutFlight()
    local h,w=root.AbsoluteSize.Y,root.AbsoluteSize.X
    if h<=0 or w<=0 then return end
    local l=FlightLayout.screen(w,h,latest and latest.run~=nil)
    local compact,narrow=l.compact,l.narrow
    local function fixed(label,size,single)
        Typography.fixed(label,size)
        if single then label.TextWrapped=false;label.TextTruncate=Enum.TextTruncate.AtEnd end
    end
    for _,pair in ipairs({{header,l.header},{core,l.core},{detail,l.detail},{musicButton,l.music},{fxButton,l.effects},{hullTrack,l.hull},{shieldTrack,l.shield},{linkText,l.status},{viewport,l.viewport},{xp,l.xp},{worldText,l.world},{ux.xp,l.rail},{buildText,l.loadout},{ux.pause,l.pause}}) do place(pair[1],pair[2]) end
    fixed(header,compact and 20 or 27,true);fixed(core,compact and 16 or 21,true)
    fixed(detail,compact and 14 or 17,true)
    fixed(musicButton,compact and 14 or 16,true);fixed(fxButton,compact and 14 or 16,true)
    fixed(hullLabel,compact and 13 or 16,true);fixed(shieldLabel,compact and 13 or 16,true)
    fixed(linkText,compact and 13 or 16,true)
    fixed(xp,compact and 15 or 18,true);fixed(worldText,compact and 15 or 18,true)
    fixed(buildText,compact and 14 or 17,true);Typography.fixed(ux.pause,compact and 18 or 21)
    local arena=FlightLayout.arena(l,latest and latest.run and latest.run.coop==true)
    for _,pair in ipairs({{warning,arena.warning},{ux.charge,arena.charge},{bossTrack,arena.boss},{convoyHUD.root,arena.convoy},{convoyHUD.notice,arena.notice},{convoyHUD.raid,arena.raid},{convoyHUD.controls,arena.wing},{cue,arena.cue}}) do place(pair[1],pair[2]) end
    local goalY=l.viewport.y+3
    place(ux.goal,{x=l.margin,y=goalY,w=math.floor(l.usable*.72),h=compact and 38 or 48})
    place(ux.guide,{x=l.margin+math.floor(l.usable*.72)+4,y=goalY,w=l.usable-math.floor(l.usable*.72)-4,h=compact and 38 or 48})
    fixed(warning,compact and 16 or 22,true);fixed(cue,compact and 14 or 17,true)
    for i,b in ipairs(activeButtons) do
        place(b,l.ability[i])
        local name,state=abilityNames[i],abilityStates[i]
        name.Position=UDim2.fromOffset(4,3);name.Size=UDim2.new(1,-8,0,l.abilityHeight-24)
        name.TextWrapped=l.abilityHeight>=52;name.TextTruncate=name.TextWrapped and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd
        Typography.fixed(name,compact and 14 or (narrow and 16 or 19))
        state.Position=UDim2.new(0,4,1,-21);state.Size=UDim2.new(1,-8,0,15)
        fixed(state,compact and 13 or 14,true)
    end
    for i,b in ipairs({fleetTab,pilotTab,upgradeTab,rivalTab,artifactTab}) do place(b,l.nav[i]);Typography.fixed(b,narrow and 14 or 16) end
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
    layoutFlight()
    if latest and draw then task.defer(function() if latest then draw(latest) end end) end
end)
layoutFlight()

local overlay=box(root,UDim2.fromScale(.06,.225),UDim2.fromScale(.88,.69),C.bg)
overlay.Name="FlightModal"
overlay.ZIndex=5; outline(overlay)
local title=text(overlay,UDim2.fromScale(.05,.035),UDim2.fromScale(.90,.12),"HANGAR",30,C.cyan)
title.Font=Enum.Font.SourceSansBold; title.ZIndex=6
local descBox=new("ScrollingFrame",overlay,{Position=UDim2.fromScale(.05,.155),Size=UDim2.fromScale(.90,.15),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=4,ScrollBarImageColor3=C.muted,ClipsDescendants=true,ZIndex=6})
local desc=text(descBox,UDim2.fromOffset(0,0),UDim2.new(1,-8,0,0),"Loading profile...",16,C.white)
desc.ZIndex=7;desc.AutomaticSize=Enum.AutomaticSize.Y;desc.TextYAlignment=Enum.TextYAlignment.Top
Typography.fixed(desc,16)
local previousDescription=desc.Text
desc:GetPropertyChangedSignal("Text"):Connect(function()
    if desc.Text~=previousDescription then descBox.CanvasPosition=Vector2.new(0,0);previousDescription=desc.Text end
end)
local function descriptionLayout()
    Typography.fixed(desc,root.AbsoluteSize.Y<500 and 14 or 16)
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(descriptionLayout);descriptionLayout()
local resultScroll=new("ScrollingFrame",overlay,{Position=UDim2.fromScale(.05,.29),Size=UDim2.fromScale(.90,.43),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=4,ScrollBarImageColor3=C.muted,ZIndex=7,Visible=false})
local resultContent=new("Frame",resultScroll,{Size=UDim2.new(1,-9,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,ZIndex=7})
local resultLayout=new("UIListLayout",resultContent,{Padding=UDim.new(0,7),SortOrder=Enum.SortOrder.LayoutOrder})
local function resultRow(label,value,ratio,color)
    local row=new("Frame",resultContent,{Size=UDim2.new(1,0,0,38),BackgroundColor3=C.panel,BorderSizePixel=0,LayoutOrder=#resultContent:GetChildren(),ZIndex=7})
    outline(row,C.line)
    if ratio then
        local fill=box(row,UDim2.fromScale(0,.90),UDim2.fromScale(math.clamp(ratio,0,1),.10),color)
        fill.ZIndex=8
    end
    local left=text(row,UDim2.fromScale(.035,.05),UDim2.fromScale(.66,.80),label,15,C.white);left.ZIndex=8
    local right=text(row,UDim2.fromScale(.70,.05),UDim2.fromScale(.265,.80),value,15,color or C.cyan);right.TextXAlignment=Enum.TextXAlignment.Right;right.ZIndex=8
end
local function resultNote(label,note,color)
    local row=new("Frame",resultContent,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=C.panel,BorderSizePixel=0,LayoutOrder=#resultContent:GetChildren(),ZIndex=7})
    outline(row,color or C.line)
    new("UIPadding",row,{PaddingTop=UDim.new(0,8),PaddingBottom=UDim.new(0,8),PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,12)})
    new("UIListLayout",row,{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder})
    local heading=text(row,UDim2.new(),UDim2.new(1,0,0,0),label,17,color or C.cyan);heading.ZIndex=8;heading.AutomaticSize=Enum.AutomaticSize.Y;heading.Font=Enum.Font.SourceSansBold;heading.LayoutOrder=1;Typography.fixed(heading,17)
    local body=text(row,UDim2.new(),UDim2.new(1,0,0,0),note,16,C.white);body.ZIndex=8;body.AutomaticSize=Enum.AutomaticSize.Y;body.LayoutOrder=2;Typography.fixed(body,16)
end
local function fmt(n) return tostring(math.floor((n or 0)+.5)) end
local function showResults(r,page,profile,settled,practice)
    local key=tostring(r.t)..":"..tostring(r.kills)..":"..page..":"..tostring(settled)..":"..tostring(practice)..":"..profile.cores
    if key==resultKey then return end
    resultKey=key;resultScroll.CanvasPosition=Vector2.zero
    for _,child in ipairs(resultContent:GetChildren()) do if child~=resultLayout then child:Destroy() end end
    local stats=r.results or Results.new()
    if page=="overview" then
        if r.firstFlight then
            if r.guideBeat=="ejection" then
                resultNote("Training complete","You tested your weapons and defensive ability. The Harvester overload was a planned extraction, not a failed build.",C.green)
            else
                resultNote("Training ended early","You can replay First Flight from the flight simulator. Normal runs let you improve your build and try again.",C.amber)
            end
            if settled and r.cores>0 then
                resultNote(practice and "Recovery grant · practice" or "Recovery grant saved",
                    "+"..r.cores.." Cores. "..(practice and "Use them during this practice session. Not saved." or "Spend them on permanent upgrades before the next launch."),C.cyan)
            end
        end
        if settled then
            local goal=Progression.next(profile,Campaign,Meta)
            local detail=goal.description..(goal.cost and (" · "..goal.cost.." Cores") or "")
            if not string.match(detail,"[%.!]$") then detail..="." end
            if goal.tab=="upgrades" then detail..=" Tap Upgrades after returning to the station." end
            resultNote("Next flight · "..goal.title,detail,C.green)
        end
        resultRow("Damage dealt",fmt(stats.totalDealt),nil,C.amber)
        resultRow("Damage sustained",fmt(stats.totalTaken),nil,C.red)
        resultRow("Hull damage",fmt(stats.hullLost),nil,C.red)
        resultRow("Shield damage",fmt(stats.shieldLost),nil,C.cyan)
        resultRow("Damage prevented",fmt(r.prevented),nil,C.green)
        resultRow("Beams interrupted",fmt(r.beamsCancelled),nil,C.cyan)
        resultRow("Abilities used",fmt(stats.abilityUses),nil,C.purple)
        resultRow("Critical hits",fmt(r.critCount),nil,C.amber)
        resultRow("Mine damage intercepted",fmt(stats.projectileDamage),nil,C.green)
        resultRow("Flight time",string.format("%d:%02d",math.floor(r.t/60),math.floor(r.t%60)),nil,C.cyan)
        if #r.routeHistory>0 then for i,id in ipairs(r.routeHistory) do resultRow("World "..(i+1),Run.Expeditions.Specs[id].name,nil,C.cyan) end end
        if r.mode=="endless" then resultRow("Bonus sectors",tostring(r.endlessCleared),nil,C.green) elseif r.mode=="archive" then resultRow("Archive",r.archiveWon and "CLEARED" or "NOT CLEARED",nil,C.amber);resultRow("Protected campaign payout",tostring(r.campaignPayout),nil,C.green) end
        local worst=Results.rows(stats.taken)[1]
        if worst and not r.win and not r.firstFlight then
            resultNote("BIGGEST DAMAGE SOURCE: "..(Results.TakenNames[worst.id] or worst.id),fmt(worst.value/math.max(stats.totalTaken,.001)*100).."% of damage taken. "..(Results.Tips[worst.id] or Results.Tips.unknown),C.red)
        end
    elseif page=="dealt" or page=="taken" then
        local total=page=="dealt" and stats.totalDealt or stats.totalTaken
        local color=page=="dealt" and C.amber or C.red
        local rows=Results.rows(page=="dealt" and stats.dealt or stats.taken)
        if #rows==0 then resultNote("NO DAMAGE RECORDED","No effective damage in this category.",color) end
        for _,row in ipairs(rows) do
            local label=page=="taken" and (Results.TakenNames[row.id] or row.id) or Results.name(row.id,Catalog,Build)
            resultRow(label,fmt(row.value).." / "..fmt(row.value/math.max(total,.001)*100).."%",row.value/math.max(total,.001),color)
        end
        if page=="taken" then
            resultNote("ENEMY SOURCES","Actual shield and hull loss, grouped by attacking enemy.",C.red)
            for _,row in ipairs(Results.rows(stats.takenSources)) do
                resultRow(string.gsub(row.id,"_"," "),fmt(row.value),row.value/math.max(total,.001),C.red)
            end
        end
    else
        for _,id in ipairs(Build.WeaponOrder) do
            if r.weaponRanks[id] then resultRow(Build.Weapons[id].name,"R"..r.weaponRanks[id],nil,C.amber) end
        end
        for _,id in ipairs(r.slots) do resultRow(Catalog.ById[id].name,"R"..r.abilityRanks[id],nil,C.purple) end
        for _,row in ipairs(Results.rows(r.systemRanks)) do local spec=Run.Passives.Specs[row.id];resultRow(spec and spec.name or row.id,"R"..row.value,nil,C.cyan) end
        for _,spec in ipairs(Build.Synergies) do if r.synergies[spec.id] then resultRow(spec.name,"ACTIVE",nil,C.green) end end
        for _,spec in ipairs(Build.Links) do if r.links[spec.id] then resultRow(spec.name,"LINK",nil,C.green) end end
        for _,id in ipairs(Engines.Order) do
            local tier=r.engineTiers[id] or 0
            local spec=Engines.Specs[id]
            if tier>0 then resultRow(spec.name,"T"..tier.." / "..fmt(r.engineProcs[id]),nil,C.green)
            elseif r.phase=="paused" then resultNote(spec.name,"Requires "..spec.primary.." + "..spec.secondary.." + "..(spec.third or table.concat(spec.thirdAny or {}," / ")),C.muted) end
        end
        for _,id in ipairs(Build.WeaponOrder) do
            for _,spec in ipairs(Arsenal.Evolutions[id]) do if r.evolutions[id]==spec.id then resultRow(spec.name,"EVOLUTION",nil,C.amber) end end
        end
        for id in pairs(r.prototypes) do if Choices.Prototypes[id] then resultRow(Choices.Prototypes[id].name,"PROTOTYPE",nil,C.purple) end end
        if r.mutation then resultRow(Arsenal.Mutations[r.mutation].name,"MUTATION",nil,C.purple) end
        if r.artifactId~="standard" then resultRow(Choices.Artifacts[r.artifactId].name,"ARTIFACT",nil,C.green) end
        for _,row in ipairs(Results.rows(stats.casts)) do resultRow(Results.name(row.id,Catalog,Build),fmt(row.value).." casts",nil,C.cyan) end
    end
end
local choices={}
local callbacks={}
local scrollCards=false
local cardKey=nil
local choiceScroll=new("ScrollingFrame",overlay,{Position=UDim2.new(.05,0,0,96),Size=UDim2.new(.90,0,1,-150),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=6,ScrollBarImageColor3=C.muted,ClipsDescendants=true,Visible=false,ZIndex=6})
new("UIListLayout",choiceScroll,{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
for i=1,4 do
    local n=i
    local b=button(overlay,UDim2.fromScale(.05,.33+(i-1)*.155),UDim2.fromScale(.90,.13),"",function() if callbacks[n] then callbacks[n]() end end)
    b.ZIndex=6;b.LayoutOrder=i; choices[i]=b
end
local primary=button(overlay,UDim2.fromScale(.05,.815),UDim2.fromScale(.90,.14),"LAUNCH",function() if callbacks[5] then callbacks[5]() end end,C.cyan)
primary.ZIndex=6
local tools={}
for i=1,3 do
    local index=i
    local b=button(overlay,UDim2.fromScale(.05+(i-1)*.305,.80),UDim2.fromScale(.29,.105),"",function() if callbacks[5+index] then callbacks[5+index]() end end,C.cyan)
    b.ZIndex=7; b.Visible=false; tools[i]=b
end
local groupButtons={}
for i,name in ipairs(Meta.Groups) do
    local index=i
    local b=button(overlay,UDim2.fromScale(.035+(i-1)*.187,.18),UDim2.fromScale(.18,.09),string.upper(name),function() groupIndex=index; upgradePage=1; if latest then draw(latest) end end,C.amber)
    b.ZIndex=7; b.Visible=false; groupButtons[i]=b
    Typography.set(b,13)
end
local pilotTrait=text(overlay,UDim2.fromScale(.05,.18),UDim2.fromScale(.90,.13),"",30,C.purple)
pilotTrait.ZIndex=7; pilotTrait.TextXAlignment=Enum.TextXAlignment.Center; pilotTrait.Font=Enum.Font.SourceSansBold; pilotTrait.Visible=false
local portrait=new("ViewportFrame",overlay,{Position=UDim2.fromScale(.30,.17),Size=UDim2.fromScale(.40,.31),BackgroundColor3=C.panel,BorderSizePixel=0,ZIndex=7,Ambient=Color3.fromRGB(95,110,147),LightColor=C.white,Visible=false})
outline(portrait,C.red)
local portraitWorld=new("WorldModel",portrait,{})
local portraitCamera=new("Camera",portrait,{CFrame=CFrame.lookAt(Vector3.new(0,1,8),Vector3.new(0,1,0)),FieldOfView=38})
portrait.CurrentCamera=portraitCamera
local portraitSeed=nil
local function showPortrait(record)
    portrait.Visible=true
    if portraitSeed==record.seed then return end
    portraitSeed=record.seed
    portraitWorld:ClearAllChildren()
    local random=Random.new(record.seed)
    local tint=Color3.fromHSV(random:NextNumber(),.46,.80)
    local trim=tint:Lerp(C.white,.33)
    local accent=({charged_barrage=C.red,interceptor_screen=C.cyan,reactive_shield=C.green,hunter_lock=C.amber,mine_scatter=C.purple})[record.trait] or C.red
    local function piece(size,x,y,z,color,rotation,mat,class)
        return part(portraitWorld,size,color,CFrame.new(x,y,z)*CFrame.Angles(0,0,rotation or 0),mat or Enum.Material.Metal,class)
    end
    piece(Vector3.new(3.35,.76,1.35),0,-.35,0,C.steel)
    piece(Vector3.new(1.35,.66,.94),0,.10,.03,C.bg)
    for _,side in ipairs({-1,1}) do
        piece(Vector3.new(1.05,.68,1.1),side*1.16,-.13,.08,tint,-side*.18)
        piece(Vector3.new(.53,.09,.16),side*1.16,.16,.67,accent,-side*.18,Enum.Material.Neon)
        piece(Vector3.new(.55,.29,.18),side*.92,-.27,.68,trim,side*.09)
    end
    local helmet=piece(Vector3.new(1.95,2.1,1.55),0,1.2,0,tint)
    local mesh=new("SpecialMesh",helmet,{MeshType=Enum.MeshType.Sphere,Scale=Vector3.new(1,1,1)})
    local brow=piece(Vector3.new(1.84,.24,.49),0,1.78,.61,trim,0,Enum.Material.Metal)
    local visor=piece(Vector3.new(1.70,.65,.45),0,1.40,.68,C.bg)
    local visorShape=random:NextInteger(1,3)
    for _,side in ipairs({-1,1}) do
        local angle=visorShape==1 and side*.13 or (visorShape==2 and -side*.18 or 0)
        local width=visorShape==3 and .68 or .57
        piece(Vector3.new(width,.20,.14),side*.40,1.44,.95,accent,angle,Enum.Material.Neon)
        piece(Vector3.new(width*.66,.055,.08),side*.40,1.50,.99,C.white,angle,Enum.Material.Neon)
        piece(Vector3.new(.32,.92,.58),side*.99,1.12,0,C.steel)
        piece(Vector3.new(.16,.44,.60),side*1.11,1.15,0,trim)
        piece(Vector3.new(.37,.29,.37),side*.64,.84,.63,C.bg,side*.34)
        piece(Vector3.new(.32,.09,.09),side*.64,.91,.84,accent,side*.34,Enum.Material.Neon)
        if random:NextInteger(1,3)==1 then
            piece(Vector3.new(.10,.54,.08),side*.79,1.82,.62,C.white,-side*.33)
        end
    end
    piece(Vector3.new(.78,.40,.48),0,.71,.71,C.line)
    for i=1,3 do piece(Vector3.new(.09,.21,.08),(i-2)*.18,.71,.97,C.bg) end
    local crest=random:NextInteger(1,3)
    for i=1,crest do piece(Vector3.new(.13,.44,.16),(i-(crest+1)/2)*.22,2.05,.55,accent,0,Enum.Material.Neon) end
    local antenna=random:NextInteger(1,2)==1
    if antenna then
        piece(Vector3.new(.10,.68,.10),.91,2.0,-.04,C.steel,-.12)
        piece(Vector3.new(.16,.16,.16),.95,2.36,-.04,accent,0,Enum.Material.Neon)
    end
end
local enemies,bullets,friendlyShots,mines,capturedShips={},{},{},{},{}
local oldRun=nil
local shotId=-1
local shotFade=0
local castId=0
local novaFade=0
local novaDuration=.65
local novaRadius=48
local hitId=0
local hitFade=0
local castFade=0
local beamEvent=0
local beamFade=0
local counterCueUntil=0
local counterCue=""
local counterSuccess=false
local bossIntro=0
local visualTime=0
local lastWeaponEvent=0
local lastDestroyEvent=0
local lastShieldBreak=0
local engineCueUntil=0
local engineCue=""
local pressureCueUntil=0
local pressureCue=""
local weaponFx={free={}}
local weaponColors={pulse=C.cyan,seeker=Color3.fromRGB(120,220,255),arc=Color3.fromRGB(155,194,255),lance=Color3.fromRGB(185,154,255),execution=C.white,storm=C.green,prism_engine=C.purple,fortress=C.cyan}
local function weaponFlash(event)
    -- A charging hostile beam gets the visual channel; friendly effects
    -- remain visible, but cannot saturate the arena during the warning.
    local charging=latest and latest.run and latest.run.beam>0
    if charging and #weaponFx>=6 then return end
    if presentation.low and #weaponFx>=12 then return end
    if #weaponFx>=40 then return end
    local a,b=Vector3.new(event.x,.72,event.z),Vector3.new(event.tx,.72,event.tz)
    local distance=(b-a).Magnitude
    if distance<.05 then return end
    local color=weaponColors[event.kind] or C.cyan
    local width=(event.kind=="lance" or event.kind=="prism_engine" or event.kind=="fortress") and .30 or ((event.kind=="arc" or event.kind=="storm") and .18 or (event.kind=="execution" and .24 or .11))
    local duration=event.kind=="prism_engine" and .40 or (event.kind=="lance" and .25 or ((event.kind=="arc" or event.kind=="storm") and .22 or .13))
    local function segment(from,to,w,col,alpha)
        if #weaponFx>=40 or (to-from).Magnitude<.03 then return end
        local p=table.remove(weaponFx.free) or beamPart(col,w)
        p.Color=col;p.Size=Vector3.new(w,w,(to-from).Magnitude)
        p.CFrame=CFrame.lookAt((from+to)/2,to)
        p.Transparency=alpha
        table.insert(weaponFx,{part=p,left=duration,life=duration,alpha=alpha})
    end
    if reduced or presentation.low or charging then
        segment(a,b,width,color,charging and .68 or .30)
    elseif event.kind=="arc" or event.kind=="storm" then
        local dir=(b-a).Unit
        local normal=Vector3.new(dir.Z,0,-dir.X)
        local p=a
        for i=1,5 do
            local target=a:Lerp(b,i/5)
            if i<5 then target+=normal*(i%2==0 and -.36 or .36) end
            segment(p,target,width,color,.06)
            if i==3 then segment(target,target+normal*.85+dir*.65,width*.45,color,.42) end
            p=target
        end
    else
        segment(a,b,width*2.8,color,.63)
        segment(a,b,width,event.kind=="lance" and Color3.fromRGB(244,220,255) or color:Lerp(C.white,.30),.02)
        if event.kind=="lance" or event.kind=="prism_engine" then
            local normal=Vector3.new((b-a).Unit.Z,0,-(b-a).Unit.X)*.29
            segment(a+normal,b+normal,width*.36,C.white,.30)
            segment(a-normal,b-normal,width*.36,C.white,.30)
        end
    end
end
local function reconcile(objects,items,create,removed)
    local alive={}
    for _,v in ipairs(items) do
        alive[v.id]=true
        local obj=objects[v.id]
        if not obj then
            obj={instance=create(v),x=v.x,z=v.z-(v.incoming and 5 or 0),targetX=v.x,targetZ=v.z,kind=v.kind,hp=v.hp}
            objects[v.id]=obj
        end
        if obj.hp and v.hp and v.hp<obj.hp and visualTime-(obj.lastImpact or -1)>.13 then
            obj.lastImpact=visualTime
            if objects==enemies and not presentation.low then burst(obj.x,obj.z,Color3.fromRGB(238,232,185),false) end
        end
        obj.hp=v.hp; obj.incoming=v.incoming; obj.protected=v.protected; obj.rivalMine=v.rivalMine; obj.fuse=v.fuse
        obj.targetX=v.x; obj.targetZ=v.z
    end
    for id,obj in pairs(objects) do
        if not alive[id] then if removed then removed(obj) end; obj.instance:Destroy(); objects[id]=nil end
    end
end
local function clearObjects(objects)
    for id,obj in pairs(objects) do obj.instance:Destroy(); objects[id]=nil end
end
local function setChoice(i,label,fn,info)
    local b=choices[i]
    b.Visible=label~=nil
    b.BackgroundColor3=C.panel;b.TextColor3=C.white;b.Text=label or ""
    UX.card(b,label,scrollCards,info)
    callbacks[i]=fn
    b.Active=fn~=nil; b.AutoButtonColor=fn~=nil
end
local function setPrimary(label,fn)
    primary.Visible=label~=nil
    primary.Text=label or ""
    local introSkip=label=="Skip intro"
    primary.TextWrapped=not introSkip
    Typography.set(primary,introSkip and 16 or 18,14)
    primary.BackgroundColor3=C.panel;primary.TextColor3=introSkip and C.muted or C.cyan
    primary:FindFirstChildOfClass("UIStroke").Color=introSkip and C.line or C.cyan
    primary.Active=fn~=nil; primary.AutoButtonColor=fn~=nil
    callbacks[5]=fn
end
local function setTool(i,label,fn)
    local b=tools[i]; b.Visible=label~=nil; b.Text=label or ""; callbacks[5+i]=fn; b.Active=fn~=nil; b.AutoButtonColor=fn~=nil; b.TextColor3=fn and C.cyan or C.muted
    Typography.set(b,17,14)
end
draw=function(s)
    latest=s
    local r=s.run
    reduced=s.profile.settings and s.profile.settings.reduced==true or false
    presentation:observe(s,oldRun)
    UX.goal(ux,Progression.next(s.profile,Campaign,Meta),not r and not s.suspended and not s.blocked and hangarTab=="fleet" and not s.loading,s.profile.firstFlightSeen)
    UX.combat(ux,r)
    require(script.Parent.ConvoyHUD).draw(convoyHUD,r,s.blocked or s.unsavedStart)
    -- Responsive arena overlays and flight sidebars are reapplied on phase changes.
    layoutFlight()
    local foot=FlightLayout.screen(root.AbsoluteSize.X,root.AbsoluteSize.Y,r~=nil)
    local arena=FlightLayout.arena(foot,r and r.coop==true)
    convoyHUD.notice.Visible=convoyHUD.notice.Visible and arena.roomForNotice
    convoyHUD.raid.Visible=convoyHUD.raid.Visible and arena.roomForRaid
    ux.pause.Visible=r~=nil and r.phase=="combat" and not r.firstFlight and not s.blocked and not s.unsavedStart
    ux.pause.Text=r and r.coop and (leaveAt>0 and os.clock()-leaveAt<3 and "Confirm leave" or "Leave convoy") or "Pause"
    local stage=r and Run.stage(r) or Campaign.Worlds[1]
    if r and oldRun and (r.world~=oldRun.world or r.mode~=oldRun.mode or r.endlessDepth~=oldRun.endlessDepth) then UX.beginWarp(ux,Run.Expeditions.Specs[r.destination] and Run.Expeditions.Specs[r.destination].name or stage.name) end
    local preview=Campaign.ShipOrder[fleetIndex]
    if not r and hangarTab~="fleet" then preview=s.selectedShip or "vanguard" end
    local shipId=r and r.shipId or preview
    environment(r and (r.mode=="archive" and 5 or r.world) or 1,r and r.destination)
    if displayedShip~=shipId then
        own:Destroy(); displayedShip=shipId; own=ship("player")
    end
    local livery=r and r.paint or (s.profile.styles or {})[shipId] or "standard"
    if not (r and r.coop and r.paint) and not Career.styleOwned(s.profile,livery,s.premium) then livery="standard" end
    Art.style(own,livery)
    Art.decal(own,((r and r.identity) or s.profile.identity or {}).decal or "none")
    local visibleWings={}
    for _,m in ipairs(r and r.convoy or {}) do
        if m.active and not m.captain then
            visibleWings[m.id]=true
            local model=convoyModels[m.id]
            if model and model:GetAttribute("Disabled")~=m.downed then model:Destroy();model=nil;convoyModels[m.id]=nil end
            if not model then
                model=m.downed and Art.escapePod(world,(m.identity or {}).pod) or Art.ship(world,"player",m.shipId,r.world);model.Name="Convoy_"..m.role;model:ScaleTo(.86)
                model:SetAttribute("Disabled",m.downed==true)
                if not m.downed then Art.style(model,m.paint or "standard");Art.decal(model,(m.identity or {}).decal or "none") end;convoyModels[m.id]=model
                local g=new("BillboardGui",model.PrimaryPart,{Size=UDim2.fromOffset(90,21),StudsOffset=Vector3.new(0,1.7,0),AlwaysOnTop=true})
                local l=text(g,UDim2.fromScale(0,0),UDim2.fromScale(1,1),string.upper(m.role),12,C.green);l.TextXAlignment=Enum.TextXAlignment.Center;l.BackgroundColor3=C.bg;l.BackgroundTransparency=.08;l.TextWrapped=false;l.TextTruncate=Enum.TextTruncate.AtEnd
            end
            model:PivotTo(presentation.formation and hiddenPose or CFrame.new(m.x,.15,m.z))
        end
    end
    for id,model in pairs(convoyModels) do if not visibleWings[id] then model:Destroy();convoyModels[id]=nil end end
    scrollCards=not s.blocked and not s.unsavedStart and ((r and r.phase=="draft" and not (r.coop and not r.coopCaptain)) or (not r and not s.suspended and hangarTab=="upgrades"))==true
    choiceScroll.Visible=scrollCards
    local previewing=not r and not s.suspended and not s.blocked and hangarTab=="fleet"
    local desiredScale=previewing and 1.65 or 1
    if math.abs(own:GetScale()-desiredScale)>.01 then own:ScaleTo(desiredScale) end
    local hangarVisible=not r and not s.suspended and not s.blocked
    fleetTab.Visible=hangarVisible;pilotTab.Visible=hangarVisible;upgradeTab.Visible=hangarVisible;rivalTab.Visible=hangarVisible;artifactTab.Visible=hangarVisible
    artifactTab.TextColor3=hangarTab=="artifacts" and C.green or C.muted
    rivalTab.TextColor3=hangarTab=="rivals" and C.red or C.muted
    portrait.Visible=false
    pilotTab.TextColor3=hangarTab=="pilots" and C.purple or C.muted
    fleetTab.TextColor3=hangarTab=="fleet" and C.cyan or C.muted
    upgradeTab.TextColor3=hangarTab=="upgrades" and C.amber or C.muted
    overlay.Position=previewing and UDim2.fromScale(.06,.49) or UDim2.fromScale(.06,.225)
    overlay.Size=previewing and UDim2.fromScale(.88,.47) or UDim2.fromScale(.88,.69)
    descBox.Size=previewing and UDim2.fromScale(.9,.30) or UDim2.fromScale(.9,.15)
    descBox.Position=UDim2.fromScale(.05,.155)
    title.Position=UDim2.fromScale(.05,.035);title.Size=UDim2.fromScale(.90,.12)
    resultScroll.Position=UDim2.fromScale(.05,.29);resultScroll.Size=UDim2.fromScale(.90,.43)
    primary.Position=UDim2.fromScale(.05,.815); primary.Size=UDim2.fromScale(.90,.14)
    for _,b in ipairs(groupButtons) do b.Visible=false end
    pilotTrait.Visible=false
    resultScroll.Visible=false;descBox.Visible=true
    if not r or (r.phase~="ended" and r.phase~="paused") then resultPage="overview";resultKey=nil end
    for i,b in ipairs(tools) do b.Position=UDim2.fromScale(.05+(i-1)*.305,.80); b.Size=UDim2.fromScale(.29,.105); setTool(i,nil,nil) end
    setChoice(4,nil,nil)
    if not r or r.phase~="draft" or not oldRun or oldRun.phase~="draft" or oldRun.level~=r.level or oldRun.banishes~=r.banishes then removeMode=false end
    for i,b in ipairs(choices) do
        if scrollCards then
            if b.Parent~=choiceScroll then b.Parent=choiceScroll;b.Size=UDim2.new(1,-10,0,68) end
        else
            if b.Parent~=overlay then b.Parent=overlay end
            b.Position=UDim2.fromScale(.05,.33+(i-1)*.155);b.Size=UDim2.fromScale(.90,.13)
        end
    end
    core.Text=string.format("CORES %d",s.profile.cores)
    UX.tabs({fleetTab,pilotTab,upgradeTab,rivalTab,artifactTab},hangarTab,C)
    overlay.BackgroundColor3=C.panel:Lerp(C.bg,.62)
    header.Text=r and r.firstFlight and "FIRST FLIGHT / DEBRIS BELT" or r and (stage.name..(r.mode=="campaign" and (" / "..string.format("%02d",r.world)) or "")) or "STAR / RUN"
    header.TextColor3=r and Color3.fromRGB(stage.color[1],stage.color[2],stage.color[3]) or C.cyan
    if r and s.simulator then header.Text="SIMULATOR / "..stage.name;header.TextColor3=C.purple
    elseif r and r.dailyDay then header.Text="DAILY / "..stage.name;header.TextColor3=C.amber
    elseif r and r.coop then header.Text="CONVOY / "..stage.name;header.TextColor3=C.green
    elseif r and r.difficulty~="normal" then header.Text=string.upper(r.difficulty).." / "..stage.name end
    detail.Text=r and string.format("%s  /  LV %d  /  %02d:%02d  /  %d KILLS",string.upper(Campaign.Ships[r.shipId].name).."/"..Meta.Pilots[r.pilotId].name:match("^[^ ]+"),r.level,math.floor(r.worldT/60),math.floor(r.worldT%60),r.kills)
        or (s.practice and "TEMPORARY PRACTICE  /  SAVES OFF" or ("BEST: WORLD "..(s.profile.stats.maxWorld or 0).."/4  /  "..Meta.Pilots[s.selectedPilot or "rookie"].name))
    if r and r.coop then detail.Text=string.upper(r.coopRole).." / "..string.upper(Campaign.Ships[r.personalShipId or r.shipId].name).." / LV "..r.level
    elseif r and r.dailyDay then detail.Text=r.dailyDay.." UTC / "..r.dailyScore.." PTS / LV "..r.level end
    if r and root.AbsoluteSize.Y<440 and root.AbsoluteSize.X>=560 then
        if r.firstFlight then header.Text="FIRST FLIGHT"
        elseif r.dailyDay then header.Text="DAILY / "..r.world
        elseif r.coop then header.Text="CONVOY / "..r.world
        elseif r.mode=="archive" then header.Text="SILENT ARCHIVE"
        elseif r.mode=="endless" then header.Text="ENDLESS / "..r.endlessDepth
        else header.Text=stage.name end
        detail.Text="LV "..r.level.."  ·  "..string.format("%02d:%02d",math.floor(r.worldT/60),math.floor(r.worldT%60)).."  ·  "..r.kills.." K"
    end
    hullTrack.Visible=r~=nil; shieldTrack.Visible=r~=nil
    for _,b in ipairs(activeButtons) do b.Visible=r~=nil and r.phase=="combat" and not r.coopDowned and not s.blocked and not s.unsavedStart end
    xp.Visible=r~=nil and r.phase=="combat";worldText.Visible=xp.Visible
    buildText.Visible=xp.Visible
    ux.xp.Visible=xp.Visible
    linkText.Visible=r~=nil
    overlay.Visible=s.blocked or s.unsavedStart or not r or (r.phase~="combat" and r.phase~="ejection")
    warning.Text=""
    cue.Text="";cue.TextColor3=C.cyan
    bossTrack.Visible=false
    if r then
        if r.phase=="combat" and r.pilotProc>0 and (not oldRun or oldRun.pilotProc~=r.pilotProc) then burst(0,12,C.purple,true) end
        if r.phase=="combat" and r.arsenalProc>0 and (not oldRun or oldRun.arsenalProc~=r.arsenalProc) then burst(0,12,C.amber,true) end
        if not oldRun then lastDestroyEvent=0; lastShieldBreak=0; FX.clear(shockwaves); engineCueUntil=0; engineCue=""; pressureCueUntil=0; pressureCue=""; shotId=-1; castId=0; novaFade=0; hitId=0; hitFade=0; castFade=0; beamEvent=0; beamFade=0; counterCueUntil=0; counterCue=""; bossIntro=0; lastWeaponEvent=0 end
        if r.directorSerial>0 and (not oldRun or oldRun.directorSerial~=r.directorSerial) then
            pressureCue=r.directorLast; pressureCueUntil=visualTime+1.6
        end
        if r.engineSerial>0 and (not oldRun or oldRun.engineSerial~=r.engineSerial) then
            local spec=Engines.Specs[r.lastEngine]
            if spec then
                engineCue=string.upper(spec.name)..(r.engineOnline and (" / TIER "..r.engineTiers[r.lastEngine].." ONLINE") or " / PROC")
                engineCueUntil=visualTime+2
                burst(0,12,C.green,true)
            end
        end
        if r.boss and not (oldRun and oldRun.boss and oldRun.world==r.world) then
            bossIntro=2.5
            if not presentation.low then for _,e in ipairs(r.enemies) do if Campaign.isBoss(e.kind) then FX.emit(shockwaves,e.x,e.z,Color3.fromRGB(255,192,82),"arrival");break end end end
        end
        if r.boss and oldRun and r.bossPhase~=oldRun.bossPhase and r.world==oldRun.world then
            if not presentation.low then for _,e in ipairs(r.enemies) do if Campaign.isBoss(e.kind) then FX.emit(shockwaves,e.x,e.z,C.amber,"phase"); break end end end
        end
        hullFill.Size=UDim2.fromScale(math.clamp(r.hull/r.maxHull,0,1),1)
        shieldFill.Size=UDim2.fromScale(math.clamp(r.shield/r.maxShield,0,1),1)
        hullLabel.Text=string.format("HULL  %d / %d",math.ceil(r.hull),r.maxHull)
        shieldLabel.Text=string.format("SHIELD  %d / %d",math.ceil(r.shield),r.maxShield)
        xp.Text=r.mode=="archive" and "No XP" or (r.draftFlow and r.xp>=r.need and "Upgrade queued" or string.format("XP %d/%d",r.xp,r.need))
        worldText.Text=r.mode=="archive" and "Archive" or r.boss and "Boss" or r.mode=="endless" and ("Endless "..r.endlessDepth) or ("World "..r.world.."/4")
        if r.firstFlight then xp.Text="Training";worldText.Text=math.min(7,r.guideStage or 0).."/7" end
        local weapons,synergyNames,linkNames={},{},{}
        for _,id in ipairs(Build.WeaponOrder) do
            if r.weaponRanks[id] then
                local evo=r.evolutions[id] and Arsenal.evolution(id,r.evolutions[id])
                table.insert(weapons,(evo and string.upper(evo.name) or string.upper(id)).." "..r.weaponRanks[id])
            end
        end
        for _,spec in ipairs(Build.Synergies) do if r.synergies[spec.id] then table.insert(synergyNames,spec.name) end end
        for _,spec in ipairs(Build.Links) do if r.links[spec.id] then table.insert(linkNames,spec.name) end end
        if r.artifactId=="drone_armada" then table.insert(weapons,"DRONE ARMADA") end
        if foot.narrow then
            buildText.Text=(weapons[1] or "No weapon")..(#weapons>1 and (" +"..(#weapons-1)) or "")..(#synergyNames>0 and (" · "..#synergyNames.." links") or "")
        else buildText.Text=table.concat(weapons," · ")..(#synergyNames>0 and (" · "..#synergyNames.." synergies") or "") end
        if r.mutation then linkText.Text=Arsenal.Mutations[r.mutation].name end
        local statuses={}
        for _,id in ipairs({"ion","corrosion","disrupt","heat","gravity"}) do
            if (r.statuses[id] or 0)>0 then table.insert(statuses,string.upper(id).." "..math.ceil(r.statuses[id]).."s") end
        end
        local pilotStatus=r.engineerTurret>0 and "TURRET ACTIVE" or (r.hunterMarkTime>0 and "HUNTER MARK" or "")
        linkText.Text=#statuses>0 and table.concat(statuses,"  /  ") or (pilotStatus~="" and pilotStatus or (r.mutation and ("MUTATION: "..string.upper(Arsenal.Mutations[r.mutation].name)) or table.concat(linkNames,"   •   ")))
        local engineNames={}
        for _,id in ipairs(Engines.Order) do
            local tier=r.engineTiers[id] or 0
            if tier>0 then table.insert(engineNames,Engines.Specs[id].name.." T"..tier) end
        end
        if #statuses==0 and #engineNames>0 then
            linkText.Text=visualTime<engineCueUntil and engineCue or table.concat(engineNames," / ")
            if #r.allies>0 then linkText.Text..=" / FLEET "..#r.allies end
        end
        if #statuses==0 and #engineNames==0 and r.artifactId~="standard" then linkText.Text=Choices.Artifacts[r.artifactId].name end
        linkText.TextColor3=#statuses>0 and C.red or C.green
        for i,b in ipairs(activeButtons) do
            local id=r.slots[i]
            local spec=id and Catalog.ById[id]
            if spec then
                local cd=r.cooldowns[id] or 0
                local color=spec.fusion and C.purple or roleColors[spec.role]
                abilityNames[i].Text=spec.name
                abilityStates[i].Text=string.format("%d · %s · %s",i,"R"..r.abilityRanks[id],cd<=0 and "Ready" or string.format("%.1fs",cd))
                abilityNames[i].TextColor3=cd<=0 and color or C.white
                abilityStates[i].TextColor3=cd<=0 and C.white or C.muted
                cooldownBars[i].BackgroundColor3=color
                cooldownBars[i].Size=UDim2.fromScale(math.clamp(1-cd/Catalog.cooldown(id,r.abilityRanks[id]),0,1),1)
                b.TextColor3=cd<=0 and color or C.muted
                b.BackgroundColor3=cd<=0 and C.panel:Lerp(color,.13) or C.panel
                b:FindFirstChildOfClass("UIStroke").Color=cd<=0 and color or C.line
                if cd<=0 and r.beam>0 and r.guideBeat~="harvester" and not (r.coop and not r.coopCaptain) then
                    local counter,verb=Look.beamCounter(r)
                    if id==counter and verb~="wait" then
                        abilityStates[i].Text=i..(verb=="block" and " · BLOCK NOW" or " · STOP BEAM")
                        b.BackgroundColor3=C.panel:Lerp(C.green,.4)
                        b:FindFirstChildOfClass("UIStroke").Color=C.green
                    end
                end
                b.Active=cd<=0
            else
                if r.coop and not r.coopCaptain then b.Visible=false end
                abilityNames[i].Text="Empty";abilityNames[i].TextColor3=C.muted
                abilityStates[i].Text="Draft ability";abilityStates[i].TextColor3=C.muted;b.BackgroundColor3=C.panel
                b:FindFirstChildOfClass("UIStroke").Color=C.line
                b.Active=false
                cooldownBars[i].Size=UDim2.fromScale(0,1)
            end
        end
        shield.Transparency=r.guard>0 and .68 or ((r.effects.barrier or 0)>0 and .78 or 1)
        if r.beamEvent~=beamEvent then
            beamEvent=r.beamEvent
            if r.lastBeam=="fired" then beamFade=.30 else burst(0,-14,C.cyan,true) end
            if oldRun and (not r.coop or r.coopCaptain or r.lastBeam=="cancelled") then
                local outcome,success=Look.counterOutcome(r)
                counterCue=outcome or "";counterSuccess=success;counterCueUntil=visualTime+2.6
                if success then
                    counterCue=Look.successText(r)
                    Audio.play(audio,{key="card",group="ui",gain=.38,pitch=1.35,priority=5})
                end
            end
        end
        beam.Transparency=r.beam>0 and .80 or (beamFade>0 and .28 or 1)
        if r.phase=="combat" then
            warning.Text=r.beam>0 and string.format("BEAM CHARGING  %.1fs",r.beam) or (r.boss and string.upper(stage.bossName) or "")
            if r.mode=="archive" and r.boss then
                warning.Text=r.beam>0 and string.format("LOCK / CAST ANY ABILITY  %.1fs",r.beam) or (r.archiveExposed and "CORE EXPOSED / ATTACK" or "CORE SEALED")
                cue.Text="PHASE "..r.bossPhase.." / "..(r.beam>0 and Run.Continuation.Attacks[r.bossPhase] or (r.archiveExposed and "ATTACK WINDOW" or ("NEXT LOCK "..string.format("%.1fs",r.archiveNext))))
                cue.TextColor3=r.archiveExposed and C.green or C.amber
            elseif r.firstFlight and r.guideBeat=="harvester" then cue.Text="Training complete · automatic ejection";cue.TextColor3=C.amber
            elseif r.beam>0 then
                if r.firstFlight and table.find(r.slots,"aegis") then
                    cue.Text=r.guard>r.beam and "Guard is up · hold steady" or (r.cooldowns.aegis or 0)<=0 and "Beam incoming · tap Aegis now" or "Beam incoming · Aegis cooling down"
                else
                    local id,kind=Look.beamCounter(r)
                    local spec=id and Catalog.ById[id]
                    if spec then
                        cue.Text=spec.name..(kind=="interrupt" and " / interrupt now" or kind=="block" and " / block now" or " / wait until 1.5s")
                    else cue.Text=kind end
                end
            elseif not r.firstFlight and visualTime<counterCueUntil and counterCue~="" then
                cue.Text=counterCue;cue.TextColor3=counterSuccess and C.green or C.amber
            elseif r.firstFlight and r.guideDefenseAt and r.t-r.guideDefenseAt<3.2 then
                cue.Text=r.guideDefense=="blocked" and "Beam blocked! Save Aegis for heavy attacks." or "Beam hit. Time Aegis before the next shot."
                cue.TextColor3=r.guideDefense=="blocked" and C.green or C.amber
            elseif Assist.lesson(r) then cue.Text=Assist.lesson(r)
            elseif r.firstFlight and r.guideWing and r.worldT>=25 and r.worldT<28 then cue.Text=r.guideWing
            elseif r.worldT<6 then local route=Run.Expeditions.Specs[r.destination];cue.Text=route and (string.upper(route.name).." / "..route.tag) or (stage.subtitle.." / "..stage.description)
            elseif r.mode=="campaign" and r.world==1 and r.worldT<24 then
                local escort=false
                for _,enemy in ipairs(r.enemies) do if enemy.formationName=="Gunship escort" and enemy.kind=="gunship" then escort=true;break end end
                if escort and not r.dailyDay and not r.coop then
                    cue.Text=table.find(r.slots,"flak") and "Gunship missiles / use Flak" or table.find(r.slots,"aegis") and "Gunship missiles / time Aegis" or "Gunship missiles / focus heavy threats"
                else cue.Text=(s.profile.stats.finishedRuns or 0)<3 and "Auto-fire · tap ready abilities" or "Auto-fire · draft weapons and abilities" end
            elseif r.worldT<stage.bossAt and r.worldT>=stage.bossAt-6 then cue.Text="Heavy contact approaching."
            elseif r.boss and r.bossCue and r.bossCue~="" then
                cue.Text=(r.world>=3 and ("PHASE "..r.bossPhase.." / ") or "")..r.bossCue
            elseif r.boss and r.world>1 then
                for _,e in ipairs(r.enemies) do if e.kind=="module" then cue.Text="Destroy boss components to weaken its defenses."; break end end
            end
        end
        if r.mode=="campaign" and r.world>=2 and r.signalStatus~="" then
            if r.signalStatus=="cast" then linkText.Text=(r.signalWindow and "CAST NOW" or "WAIT FOR RECEIVER").." / "..math.ceil(r.signalRemaining).."s / "..r.signalCount.."/2";linkText.TextColor3=r.signalWindow and C.green or C.amber
            elseif r.signalStatus=="courier" then linkText.Text="INTERCEPT MARKED COURIER / "..math.ceil(r.signalRemaining).."s";linkText.TextColor3=C.amber
            elseif r.signalStatus=="received" then linkText.Text="COORDINATES RECOVERED / "..r.signalCount.."/2";linkText.TextColor3=C.green end
        end
        if r.phase=="ejection" then
            warning.Text="PILOT EJECTING";warning.TextColor3=C.amber;cue.Text="Recovery capsule launched. Signal acquired."
            if not oldRun or oldRun.phase~="ejection" then
                ux.ejectProgress=0;FX.emit(shockwaves,0,12,C.amber,"boss");wreckBurst(0,12,true);burst(0,12,C.amber,true)
            end
        end
        if r.shieldBreakId>lastShieldBreak then
            lastShieldBreak=r.shieldBreakId; if not presentation.low then FX.emit(shockwaves,0,12,C.cyan,"shield") end
        end
        if r.hitId~=hitId then
            hitId=r.hitId
            hitFade=.30
            if r.lastHit=="hull" and not presentation.low then FX.emit(shockwaves,0,12,C.red,"impact")
            elseif r.lastHit=="blocked" and not presentation.low then FX.emit(shockwaves,0,12,C.green,"blocked") end
            hitFlash.Color=r.lastHit=="hull" and C.red or (r.lastHit=="blocked" and C.green or C.cyan)
        end
        if r.phase=="combat" and (r.boss or r.rival) then
            for _,enemy in ipairs(r.enemies) do
                if Campaign.isBoss(enemy.kind) or enemy.rival then
                    if enemy.rival and not r.boss then
                        warning.Text=r.beam>0 and string.format("RIVAL BEAM %.1fs",r.beam) or string.upper(r.rival.name)
                        if r.beam<=0 and visualTime>=counterCueUntil then cue.Text=r.rivalCue~="" and r.rivalCue or Rival.Traits[r.rival.trait].name end
                    end
                    bossTrack.Visible=true
                    bossFill.BackgroundColor3=enemy.protected and C.amber or C.red
                    bossFill.Size=UDim2.fromScale(math.clamp(enemy.hp/enemy.maxHp,0,1),1)
                    break
                end
            end
        end
        if r.phase=="combat" and r.beam<=0 and visualTime<counterCueUntil and counterSuccess then
            cue.Text=counterCue;cue.TextColor3=C.green
        end
        if oldRun and (r.autoCount or 0)>(oldRun.autoCount or 0) and r.autoLast then
            ux.autoUntil=visualTime+2
            ux.autoText="Auto +"..((r.autoCount or 0)-(oldRun.autoCount or 0)).." · "..string.gsub(r.autoLast,"_"," ")
        elseif not oldRun then ux.autoUntil=nil end
        if r.phase=="combat" and r.beam<=0 and cue.Text=="" and ux.autoUntil and visualTime<ux.autoUntil then
            cue.Text=ux.autoText
        end
        if r.castId~=castId then
            castId=r.castId
            local spec=Catalog.ById[r.lastCast]
            local color=spec and (spec.fusion and C.purple or roleColors[spec.role]) or C.cyan
            novaFlash.Color=color
            local wide=r.lastCast=="nova" or r.lastCast=="overload" or r.lastCast=="emp" or (spec and spec.fusion)
            novaDuration=wide and .65 or .32
            novaRadius=wide and 48 or 12
            novaFade=novaDuration
            burst(0,12,color,false)
            if r.lastCast=="strike" or r.lastCast=="siphon" or r.lastCast=="railstorm" or r.lastCast=="scrap_converter" then
                local a,b=Vector3.new(0,.7,12),Vector3.new(r.castX,.7,r.castZ)
                if (a-b).Magnitude>.1 then
                    castBeam.Color=color
                    castBeam.Size=Vector3.new(.30,.30,(a-b).Magnitude)
                    castBeam.CFrame=CFrame.lookAt((a+b)/2,b)
                    castFade=.33; burst(r.castX,r.castZ,color,true)
                end
            end
        end
        reconcile(enemies,r.enemies,function(v)
            local m=ship(v.kind)
            if v.pack then m:ScaleTo(.64) end
            if v.phaseObjective or v.kind=="module" then
                for i=1,8 do
                    local a=i*math.pi/4
                    local ring=part(m,Vector3.new(.12,.12,1.05),v.phaseObjective and C.amber or C.red,CFrame.new(math.cos(a)*1.6,.25,math.sin(a)*1.6)*CFrame.Angles(0,-a,0),Enum.Material.Neon)
                    ring.Name="ObjectiveRing"
                end
            end
            if v.courier then
                for i=1,8 do local a=i*math.pi/4;local ring=part(m,Vector3.new(.13,.12,1.15),C.amber,CFrame.new(math.cos(a)*1.8,.30,math.sin(a)*1.8)*CFrame.Angles(0,-a,0),Enum.Material.Neon);ring.Name="SignalMarker" end
            end
            if v.pressure then
                m:ScaleTo(.86)
                local glow=part(m,Vector3.new(.22,.16,.9),C.amber,CFrame.new(0,.75,0),Enum.Material.Neon); glow.Name="ScoutBeacon"
            elseif v.formation then
                local glow=part(m,Vector3.new(.30,.14,1.1),C.red,CFrame.new(0,.8,0),Enum.Material.Neon); glow.Name="FormationBeacon"
            end
            if v.rival then
                m:ScaleTo(1.38)
                local flag=part(m,Vector3.new(.20,.20,1.10),C.amber,CFrame.new(0,1.1,-.7),Enum.Material.Neon); flag.Name="RivalEmblem"
                for i=1,12 do
                    local angle=i*math.pi/6
                    local glow=part(m,Vector3.new(.18,.13,1.8),C.red,CFrame.new(math.cos(angle)*4.1,.65,math.sin(angle)*4.1)*CFrame.Angles(0,-angle,0),Enum.Material.Neon)
                    glow.Name="RivalRing"
                end
            end
            return m
        end) -- Only actual destruction events emit explosions, not despawns or escapes.
        reconcile(capturedShips,r.allies,function(v)
            local m=ship(v.kind)
            m:ScaleTo(.77)
            for _,p in ipairs(m:GetDescendants()) do
                if p:IsA("BasePart") and p.Material==Enum.Material.Neon then p.Color=C.green end
            end
            local beacon=part(m,Vector3.new(.38,.22,1.5),C.green,CFrame.new(0,1.3,0),Enum.Material.Neon)
            beacon.Name="CapturedBeacon"
            local indicator=new("BillboardGui",beacon,{Size=UDim2.fromOffset(45,7),StudsOffset=Vector3.new(0,1,0),AlwaysOnTop=true})
            local rail=new("Frame",indicator,{Size=UDim2.fromScale(1,1),BackgroundColor3=C.bg,BorderSizePixel=0})
            new("Frame",rail,{Name="AllyHealth",Size=UDim2.fromScale(1,1),BackgroundColor3=C.green,BorderSizePixel=0})
            return m
        end,function(o) burst(o.x,o.z,C.green,true) end)
        for _,v in ipairs(r.allies) do
            local obj=capturedShips[v.id]
            local bar=obj and obj.instance:FindFirstChild("AllyHealth",true)
            if bar then bar.Size=UDim2.fromScale(math.clamp(v.hp/v.maxHp,0,1),1) end
        end
        reconcile(bullets,r.bullets,function(v)
            local spec=Look.projectile(v.rivalMine and "mine" or v.kind,"enemy",v.status,presentation.highContrast)
            local p=part(world,Vector3.new(table.unpack(spec.size)),Color3.fromRGB(table.unpack(spec.color)),CFrame.new(v.x,.52,v.z),Enum.Material.Neon)
            if spec.shape=="round" then p.Shape=Enum.PartType.Ball end
            return p
        end)
        reconcile(friendlyShots,r.friendly,function(v)
            local spec=Look.projectile(v.kind,"friendly",nil,presentation.highContrast)
            local p=part(world,Vector3.new(table.unpack(spec.size)),Color3.fromRGB(table.unpack(spec.color)),CFrame.new(v.x,.66,v.z),Enum.Material.Neon)
            if spec.shape=="round" then p.Shape=Enum.PartType.Ball end
            return p
        end) -- No explosion on timeout or disappearing projectile; destruction events own impacts.
        reconcile(mines,r.mines,function(v)
            local p=part(world,Vector3.new(.78,.32,.78),C.purple,CFrame.new(v.x,.5,v.z),Enum.Material.Neon)
            p.Shape=Enum.PartType.Ball
            return p
        end,function(o) burst(o.x,o.z,C.purple,true) end)
        for _,event in ipairs(r.destroyEvents or {}) do
            if event.id>lastDestroyEvent then
                local tint=event.heavy and C.amber or C.red
                wreckBurst(event.x,event.z,event.heavy); burst(event.x,event.z,tint,event.heavy)
                if not reduced and (event.heavy or not presentation.low) then FX.emit(shockwaves,event.x,event.z,tint,event.heavy and "boss" or "light") end
                lastDestroyEvent=event.id
            end
        end
        for _,event in ipairs(r.weaponEvents) do
            if event.id>lastWeaponEvent then
                weaponFlash(event)
                lastWeaponEvent=event.id
            end
        end
        if r.phase=="combat" and cue.Text=="" and visualTime<pressureCueUntil then cue.Text=pressureCue; cue.TextColor3=C.amber end
        if s.blocked or s.unsavedStart then
            title.Text=s.blocked and "SAVE SESSION CLOSED" or "PREPARING CHECKPOINT";title.TextColor3=C.amber
            descBox.Size=UDim2.fromScale(.90,.32);desc.Text=s.message or "Saving flight..."
            for i=1,4 do setChoice(i,nil,nil) end
            setPrimary(s.blocked and "REJOIN TO RESUME" or (s.busy and "SAVING..." or "RETRY CHECKPOINT"),not s.blocked and not s.busy and function() action("retryCheckpoint") end or nil)
        elseif r.phase=="campaignChoice" or r.phase=="endlessChoice" then
            local endless=r.phase=="endlessChoice"
            title.Text=endless and "ESCALATION SECTOR SECURED" or "CAMPAIGN VICTORY";title.TextColor3=C.green
            descBox.Size=UDim2.fromScale(.90,.17)
            desc.Text=endless and (r.endlessCleared.." bonus sectors cleared / "..r.cores.." Cores bankable. Continue with your existing build.") or ("Void Regent defeated. "..r.campaignPayout.." Cores secured. Choose how the flight ends. Hidden coordinates: "..r.signalCount.."/2.")
            setChoice(1,"PLAY ENDLESS / KEEP BUILD\nEscalating enemy fleets and boss rewards.",function() action("continueCampaign","endless") end)
            setChoice(2,not endless and (r.signalCount>=2 and "ENTER THE SILENT ARCHIVE\nNo extra XP or Cores. The Custodian awaits." or "SILENT ARCHIVE LOCKED / "..r.signalCount.."/2 coordinates") or nil,not endless and r.signalCount>=2 and function() action("continueCampaign","archive") end or nil)
            setChoice(3,nil,nil);setChoice(4,nil,nil)
            setPrimary("BANK "..r.cores.." CORES / FINISH",function() action("continueCampaign","finish") end)
        elseif r.phase=="signal" then
            title.Text=r.signalName;title.TextColor3=C.amber
            desc.Text="Unknown coordinates / "..r.signalCount.."/2. Collect two transmissions before the Citadel falls to reveal a hidden sector."
            setChoice(1,"TUNE RECEIVER\nCast any ready ability when CAST NOW appears (52s).",function() action("signal","cast") end)
            setChoice(2,"INTERCEPT COURIER\nDestroy the marked ship within 24 seconds.",function() action("signal","courier") end)
            setChoice(3,nil,nil);setChoice(4,nil,nil)
            setPrimary("IGNORE SIGNAL",function() action("signal","ignore") end)
        elseif r.phase=="archiveIntro" then
            title.Text="THE SILENT ARCHIVE";title.TextColor3=C.amber
            descBox.Size=UDim2.fromScale(.90,.43);desc.Text="The station beyond the Citadel. Your "..r.campaignPayout.." campaign Cores are protected. No XP or Cores are earned here. Break relay patrols, then interrupt each Custodian lock with any ready ability to expose its sealed core. Three phases. Victory unlocks the Custodian Core artifact."
            for i=1,4 do setChoice(i,nil,nil) end
            setPrimary("ENTER THE ARCHIVE",function() action("continueCampaign","enter") end)
        elseif r.phase=="paused" then
            title.Text="Flight paused";title.TextColor3=C.cyan
            desc.Text=string.format("%s / Level %d  •  %s\n%s",stage.name,r.level,Campaign.Ships[r.shipId].name,s.busy and "Saving flight..." or (s.message and s.message:find("failed",1,true) and s.message or "Combat stopped. Inspect, change speed or suspend."))
            local m=FlightLayout.modal(root.AbsoluteSize.X,root.AbsoluteSize.Y,"pause")
            place(overlay,m.panel);place(title,m.title);place(descBox,m.context);place(resultScroll,m.list)
            resultScroll.Visible=true;showResults(r,resultPage=="overview" and "build" or resultPage,s.profile,false,s.practice or s.simulator)
            for i=1,4 do setChoice(i,nil,nil) end
            for i,v in ipairs({{"build","Build"},{"dealt","Dealt"},{"taken","Taken"}}) do
                local key,label=v[1],v[2];place(choices[i],m.tabs[i])
                setChoice(i,label,function() resultPage=key;draw(latest) end);Typography.fixed(choices[i],18)
                local selected=resultPage==key or (resultPage=="overview" and key=="build")
                choices[i].TextColor3=selected and C.bg or C.white;choices[i].BackgroundColor3=selected and C.cyan or C.panel
            end
            place(primary,m.resume);place(tools[1],m.tools[1]);place(tools[2],m.tools[2])
            setTool(1,"Speed "..tostring(r.speed or 1).."x",not s.busy and function() local speeds={.5,1,2,3};local i=table.find(speeds,r.speed or 1) or 2;action("speed",speeds[i%#speeds+1]) end or nil)
            setTool(2,s.simulator and "EXIT SIMULATOR" or s.practice and "NO SAVES" or "SUSPEND & EXIT",s.simulator and function() action("simExit") end or not s.practice and not s.busy and function() action("suspend") end or nil)
            setPrimary(s.busy and "Saving..." or "Resume",not s.busy and function() action("pause",false) end or nil)
            Typography.fixed(tools[1],18);Typography.set(tools[2],18,15);Typography.fixed(primary,22)
            primary.BackgroundColor3=s.busy and C.panel or C.cyan;primary.TextColor3=s.busy and C.white or C.bg
        elseif r.phase=="guide" then
            title.Text=r.guideBeat=="aegis" and "Incoming beam" or "First Flight"; title.TextColor3=C.cyan
            local guideLayout=FlightLayout.guide(root.AbsoluteSize.X,root.AbsoluteSize.Y,r.guideBeat=="aegis")
            place(overlay,guideLayout.panel);place(title,guideLayout.title);place(descBox,guideLayout.context)
            place(choices[1],guideLayout.choices[1])
            if guideLayout.choices[2] then place(choices[2],guideLayout.choices[2]) end
            place(primary,guideLayout.skip)
            if r.guideBeat=="aegis" then
                desc.Text="Block the red beam with Aegis now. On the next warning, tap the lit Aegis button yourself."
                setChoice(1,"Activate Aegis",function() action("guide","aegis") end)
                setChoice(2,"Continue without Aegis",function() action("guide","continue") end)
            else
                desc.Text="Your ship flies and fires. You time the shield and pick upgrades. Block the red beam, then escape with your Cores."
                setChoice(1,"Begin training",function() action("guide","continue") end)
                setChoice(2,nil,nil)
            end
            -- Training is the main path. Skip stays available but quiet.
            choices[1].BackgroundColor3=C.cyan;choices[1].TextColor3=C.bg
            setChoice(3,nil,nil);setChoice(4,nil,nil)
            setPrimary("Skip intro",function() action("skipFirstFlight") end)
        elseif r.phase=="merchant" then
            title.Text="BLACK MARKET"; title.TextColor3=C.amber
            descBox.Size=UDim2.fromScale(.90,.15)
            if r.merchantStep=="signal" then
                merchantPage=1; desc.Text="A trader is hailing your ship. Combat paused. Inspect the offers or fly on."
                setChoice(1,"HAIL TRADER",function() action("merchant","hail") end)
                for i=2,4 do setChoice(i,nil,nil) end
                setPrimary("IGNORE SIGNAL",function() action("merchant","leave") end)
            elseif r.merchantStep=="shop" then
                desc.Text="One deal per visit. "..r.merchantFunds.." earned Cores available. Preview the exact cost before accepting."
                local pages=math.max(1,math.ceil(#r.merchantOffers/3)); merchantPage=math.clamp(merchantPage,1,pages)
                for i=1,3 do
                    local offer=r.merchantOffers[(merchantPage-1)*3+i]
                    choices[i].Position=UDim2.fromScale(.05,.30+(i-1)*.14); choices[i].Size=UDim2.fromScale(.90,.125)
                    setChoice(i,offer and (offer.name.." / "..offer.tag.."\n"..offer.description) or nil,offer and function() action("merchantPreview",offer.id) end or nil)
                    choices[i].TextColor3=C.white
                end
                setChoice(4,nil,nil)
                setTool(1,"< PAGE",merchantPage>1 and function() merchantPage-=1; draw(latest) end or nil)
                setTool(2,merchantPage.."/"..pages,nil)
                setTool(3,"PAGE >",merchantPage<pages and function() merchantPage+=1; draw(latest) end or nil)
                for i,b in ipairs(tools) do b.Position=UDim2.fromScale(.05+(i-1)*.305,.735); b.Size=UDim2.fromScale(.29,.10) end
                primary.Position=UDim2.fromScale(.05,.86); primary.Size=UDim2.fromScale(.90,.10)
                setPrimary("LEAVE TRADER",function() action("merchant","leave") end)
            elseif r.merchantStep=="confirm" then
                local offer=nil; for _,v in ipairs(r.merchantOffers) do if v.id==r.merchantSelected then offer=v; break end end
                desc.Text=offer and (offer.name.."\n"..offer.description) or "Offer unavailable"
                setChoice(1,offer and ("PRICE: "..offer.cost) or nil,nil)
                local affordable=offer and (offer.id~="repair" or r.merchantFunds>=8) and (offer.id~="sell_hull" or r.maxHull>35)
                setChoice(2,affordable and "CONFIRM TRADE" or "CANNOT AFFORD",affordable and function() action("merchant","accept") end or nil)
                setChoice(3,"BACK TO OFFERS",function() action("merchant","back") end)
                setPrimary("LEAVE TRADER",function() action("merchant","leave") end)
            else
                desc.Text=r.merchantReceipt.."\nTrade complete. Changes apply only to this flight."
                for i=1,4 do setChoice(i,nil,nil) end
                setPrimary("CONTINUE FLIGHT",function() action("merchant","leave") end)
            end
        elseif r.phase=="rivalIntro" or r.phase=="rivalVictory" then
            local spec=Rival.Traits[r.rival.trait]
            title.Text=r.phase=="rivalIntro" and "RIVAL SIGHTED!" or "RIVAL DEFEATED!"; title.TextColor3=r.phase=="rivalIntro" and C.red or C.green
            showPortrait(r.rival)
            descBox.Position=UDim2.fromScale(.05,.47); descBox.Size=UDim2.fromScale(.90,.30)
            desc.Text=r.rival.name.."  /  "..r.rival.defeats.." defeats\n"..spec.name.." / "..(r.phase=="rivalIntro" and spec.counter or "Personal revenge achieved. Finish your run to record the trophy.").."\n"..Rival.flavor(r.rival)
            for i=1,4 do setChoice(i,nil,nil) end
            setPrimary("CONTINUE",function() action("continueRival") end)
        elseif r.phase=="fusionSwap" then
            local id=r.pendingSwap; local spec=Catalog.ById[id]
            title.Text="REPLACE AN ACTIVE?"; title.TextColor3=C.purple
            desc.Text="Learn "..spec.name.." at rank 1 to pursue a fusion. The removed ability loses its ranks. Partners and completed fusions are protected."
            for i,slot in ipairs(Drafts.swapTargets(r,id,Catalog)) do
                choices[i].Position=UDim2.fromScale(.05,.33+(i-1)*.145); choices[i].Size=UDim2.fromScale(.90,.13)
                setChoice(i,"REPLACE "..Catalog.ById[slot].name.."  /  R"..r.abilityRanks[slot],function() action("resolveSwap",slot) end)
                choices[i].TextColor3=C.white; choices[i]:FindFirstChildOfClass("UIStroke").Color=C.amber
            end
            setPrimary("BACK TO DRAFT",function() action("resolveSwap","back") end)
        elseif r.phase=="fusionChoice" then
            local id=r.pendingFusion; local spec=Catalog.Fusions[id]
            title.Text=string.upper(spec.name); title.TextColor3=C.purple
            descBox.Size=UDim2.fromScale(.9,.24)
            desc.Text=Catalog.ById[spec.parts[1]].name.." + "..Catalog.ById[spec.parts[2]].name.."\nBoth reached rank 5. Fuse to free one active slot, or keep them separate for this run."
            choices[1].Position=UDim2.fromScale(.05,.42); choices[1].Size=UDim2.fromScale(.9,.18)
            choices[2].Position=UDim2.fromScale(.05,.63); choices[2].Size=UDim2.fromScale(.9,.13)
            setChoice(1,"FORM "..spec.name.."\n"..spec.description,function() action("resolveFusion","fuse") end)
            setChoice(2,"KEEP BOTH ABILITIES",function() action("resolveFusion","keep") end)
            choices[1].TextColor3=C.white; choices[2].TextColor3=C.white
            choices[1]:FindFirstChildOfClass("UIStroke").Color=C.purple
            setPrimary(nil,nil)
        elseif r.phase=="draft" then
            local queued=r.queuedDrafts or 1
            title.Text=queued>1 and ("UPGRADES · "..queued.." READY") or ("LEVEL "..r.level.." / UPGRADE")
            desc.Text=removeMode and "Remove one card from this run." or (queued>1 and "Choose upgrades in succession. Combat stays paused." or string.format("Choose one upgrade. %d/4 active slots.",#r.slots))
            if r.firstFlight then
                title.Text=r.guideBeat=="weapon" and "FIRST WEAPON DRAFT" or "STRENGTHEN YOUR BUILD"
                desc.Text=r.guideBeat=="weapon" and "Pick a weapon. Each changes how you attack the next enemy formation." or "Choose a stronger existing weapon or add a new attack. All weapons fire automatically."
            end
            for i=1,4 do
                if not scrollCards then choices[i].Position=UDim2.fromScale(.05,.27+(i-1)*.125);choices[i].Size=UDim2.fromScale(.90,.113) end
                local id=r.offers[i]
                local found=nil
                for _,u in ipairs(Run.Upgrades) do if u.id==id then found=u; break end end
                local label=nil;local cardInfo=nil
                if found then
                    if found.ability then
                        local rank=r.abilityRanks[id]
                        label=found.name.."  /  "..(rank and ("R"..rank.." → R"..math.min(10,rank+3)) or (found.fusion and "FUSION • FREE A SLOT" or "NEW ABILITY")).."\n"..found.description
                    elseif found.weapon then
                        local rank=r.weaponRanks[id]
                        label=found.name.."  /  "..(rank and ("R"..rank.." → R"..math.min(10,rank+3)) or "NEW WEAPON").."\n"..found.description
                    else
                        local native=Passives.Specs[id]
                        local detail,milestone=Passives.cardText(r,found)
                        local name=r.parityProgression and native and native.name or found.name
                        label=id=="repair" and (name.."\n"..detail) or (name.."  /  R"..(r.systemRanks[id] or 0).." → R"..Passives.nextRank(r,found).."\n"..detail..(milestone and ("\n"..milestone) or ""))
                    end
                    local _,hint=Drafts.relevance(r,id,Build,Catalog,Passives,Engines)
                    if not hint then hint=Engines.hint(r,id) end
                    if #Drafts.swapTargets(r,id,Catalog)>0 then label=found.name.."  /  REPLACE ACTIVE\n"..found.description end
                    local head,body=label:match("^([^\n]*)\n(.*)$")
                    local name,meta=(head or label):match("^(.-)%s+/%s+(.+)$")
                    cardInfo={title=name or head or label,meta=meta or (found.ability and "Active ability" or found.weapon and "Weapon" or "Ship system"),body=body or "",hint=hint or ""}
                    if r.firstFlight then
                        local roleHint=({arc="Crowd control · chain between clustered ships",seeker="Focused damage · missiles track armored targets",lance="Piercing · line up several enemies",pulse="Reliable rapid fire"})[id]
                        if roleHint then cardInfo.hint=roleHint end
                    end
                    if not r.firstFlight then
                        local payoff=Look.cardPayoff(id,r,Catalog)
                        if payoff then cardInfo.hint=payoff..(cardInfo.hint~="" and (" · "..cardInfo.hint) or "") end
                    end
                    if r.curatedOffer==id then cardInfo.hint=(r.firstFlight and "Recommended" or "Build pick")..(cardInfo.hint~="" and (" · "..cardInfo.hint) or "") end
                    if hint then label..="\n"..(r.curatedOffer==id and "BUILD PICK: " or "")..hint end
                    if r.firstFlight and r.curatedOffer==id then label="RECOMMENDED  •  "..label end
                end
                setChoice(i,label,found and not (removeMode and id=="repair" and r.parityProgression) and function() action(removeMode and "banish" or "choose",{id=id,serial=r.draftSerial or 0}) end or nil,cardInfo)
                if found and found.ability then choices[i]:FindFirstChildOfClass("UIStroke").Color=found.fusion and C.purple or roleColors[Catalog.ById[id].role]
                elseif found and found.weapon then choices[i]:FindFirstChildOfClass("UIStroke").Color=weaponColors[id] or C.amber
                else
                    local before=found and (r.systemRanks[found.id] or 0) or 0
                    local after=found and Passives.nextRank(r,found) or 0
                    choices[i]:FindFirstChildOfClass("UIStroke").Color=found and Passives.Specs[found.id] and (Passives.crossed(before,after,5) or Passives.crossed(before,after,10)) and C.amber or C.line
                end
            end
            setPrimary(nil,nil)
            setTool(1,"REROLL "..r.rerolls,r.rerolls>0 and function() removeMode=false; action("reroll",{serial=r.draftSerial or 0}) end or nil)
            setTool(2,(removeMode and "CANCEL" or "REMOVE "..r.banishes),r.banishes>0 and function() removeMode=not removeMode; draw(latest) end or nil)
            setTool(3,"SKIP "..r.skips,r.skips>0 and function() removeMode=false; action("skip",{serial=r.draftSerial or 0}) end or nil)
        elseif r.phase=="evolution" then
            local weapon=r.evolutionWeapon
            title.Text="WEAPON EVOLUTION"; title.TextColor3=C.purple
            desc.Text=Build.Weapons[weapon].name.." reached rank 5. Choose a permanent specialization for this run."
            for i,spec in ipairs(Arsenal.Evolutions[weapon]) do
                local id=spec.id
                choices[i].Position=UDim2.fromScale(.05,.35+(i-1)*.21); choices[i].Size=UDim2.fromScale(.90,.19)
                setChoice(i,spec.name.." / "..spec.role.."\n"..spec.description,function() action("evolve",id) end)
                choices[i].TextColor3=C.white; choices[i]:FindFirstChildOfClass("UIStroke").Color=C.purple
            end
            setChoice(3,nil,nil); setChoice(4,nil,nil); setPrimary(nil,nil)
        elseif r.phase=="intermission" and #r.prototypeOffers>0 then
            title.Text="PROTOTYPE LAB"; title.TextColor3=C.purple
            desc.Text="World "..r.stageClears.." cleared. Install one experimental upgrade for this flight, or take 10 Cores."
            for i=1,3 do
                local id=r.prototypeOffers[i]; local spec=id and Choices.Prototypes[id]
                choices[i].Position=UDim2.fromScale(.05,.31+(i-1)*.14); choices[i].Size=UDim2.fromScale(.90,.13)
                setChoice(i,spec and (spec.name.."\n"..spec.benefit.." / "..spec.cost) or nil,spec and function() action("prototype",id) end or nil)
                choices[i].TextColor3=C.white; choices[i]:FindFirstChildOfClass("UIStroke").Color=C.purple
            end
            setPrimary("SKIP / +10 CORES",function() action("skipPrototype") end)
        elseif r.phase=="intermission" and #r.mutationOffers>0 then
            local nextStage=Campaign.Worlds[r.world+1]
            title.Text="MUTATION LAB"; title.TextColor3=C.amber
            desc.Text="World "..r.stageClears.." cleared. Install one optional weapon mutation per run. Permanent hull or shield trade-off for this run only."
            for i=1,3 do
                local id=r.mutationOffers[i]
                local spec=id and Arsenal.Mutations[id]
                choices[i].Position=UDim2.fromScale(.05,.33+(i-1)*.13); choices[i].Size=UDim2.fromScale(.90,.12)
                setChoice(i,spec and (spec.name.."  /  "..spec.market_cost.."\n"..spec.description) or nil,spec and function() action("mutate",id) end or nil)
                choices[i].TextColor3=C.white; choices[i]:FindFirstChildOfClass("UIStroke").Color=C.amber
            end
            setTool(1,"BANK & EXIT",function() action("retreat") end)
            tools[1].Position=UDim2.fromScale(.05,.73); tools[1].Size=UDim2.fromScale(.90,.08)
            primary.Position=UDim2.fromScale(.05,.84); primary.Size=UDim2.fromScale(.90,.12)
            setPrimary(r.expeditions and "SKIP WORKSHOP" or ("SKIP LAB / JUMP TO "..nextStage.name),function() action(r.expeditions and "skipMutation" or "advance") end)
        elseif r.phase=="intermission" and r.expeditions then
            local nextStage=Campaign.Worlds[r.world+1]
            local chosen=Run.Expeditions.Specs[r.pendingDestination]
            title.Text=chosen and "JUMP COORDINATES LOCKED" or "CHOOSE YOUR EXPEDITION";title.TextColor3=C.cyan
            descBox.Size=chosen and UDim2.fromScale(.90,.40) or UDim2.fromScale(.90,.13)
            desc.Text=chosen and (chosen.name.." / "..nextStage.name.."\n"..chosen.benefit.." "..chosen.cost) or ("World "..r.stageClears.." secured. Select a destination for "..nextStage.name..". Effects last one world.")
            for i=1,3 do
                local id=r.routeOffers[i];local spec=Run.Expeditions.Specs[id]
                choices[i].Position=UDim2.fromScale(.05,.29+(i-1)*.16);choices[i].Size=UDim2.fromScale(.90,.15)
                setChoice(i,not chosen and spec and (spec.tag.." / "..spec.name.."\n"..spec.benefit.." "..spec.cost) or nil,not chosen and spec and function() action("destination",id) end or nil)
                if spec then local tint=Color3.fromRGB(table.unpack(spec.color));choices[i].TextColor3=C.white;choices[i]:FindFirstChildOfClass("UIStroke").Color=tint end
            end
            setTool(1,"BANK & EXIT",function() action("retreat") end);tools[1].Position=UDim2.fromScale(.05,.79);tools[1].Size=UDim2.fromScale(.34,.15)
            primary.Position=UDim2.fromScale(.42,.79);primary.Size=UDim2.fromScale(.53,.15)
            setPrimary(chosen and ("JUMP / "..nextStage.name) or "SELECT DESTINATION",chosen and function() action("advance") end or nil)
        elseif r.phase=="intermission" then
            local nextStage=Campaign.Worlds[r.world+1]
            title.Text="WORLD "..r.stageClears.." CLEARED"; title.TextColor3=C.green
            desc.Text=stage.bossName.." defeated. Your build carries forward. Repair "..math.floor(r.warpRepair*100+.5).."% hull and restore shields on departure."..(r.mutation and (" / "..Arsenal.Mutations[r.mutation].name.." installed.") or "")
            setChoice(1,"NEXT: "..nextStage.name.."\n"..nextStage.description,nil)
            setChoice(2,"BANK REWARDS & RETURN",function() action("retreat") end)
            setChoice(3,"World-clear bonus: "..r.worldBonus.." Cores",nil)
            for _,b in ipairs(choices) do b.TextColor3=C.white; b:FindFirstChildOfClass("UIStroke").Color=C.line end
            setPrimary("JUMP TO "..nextStage.name,function() action("advance") end)
        elseif r.phase=="ended" then
            title.Text=r.firstFlight and (r.guideBeat=="ejection" and "Training complete" or "Training ended") or (r.mode=="archive" and (r.archiveWon and "ARCHIVE CONQUERED" or "ARCHIVE RETREAT") or (r.mode=="endless" and "ENDLESS COMPLETE" or (r.win and "CAMPAIGN COMPLETE" or "RUN COMPLETE")))
            title.TextColor3=r.win and C.green or C.cyan
            if s.simulator then title.Text="SIMULATOR COMPLETE";title.TextColor3=C.purple
            elseif r.dailyDay then title.Text="DAILY / "..r.dailyScore.." POINTS";title.TextColor3=C.amber
            elseif r.coop then title.Text="CONVOY / "..(r.win and "VICTORY" or "FLIGHT COMPLETE");title.TextColor3=C.green end
            local m=FlightLayout.modal(root.AbsoluteSize.X,root.AbsoluteSize.Y,"results")
            place(overlay,m.panel);place(title,m.title);place(descBox,m.context);place(resultScroll,m.list);place(primary,m.resume)
            desc.Text=r.reason.."  •  "..(r.firstFlight and "Training flight" or (r.mode=="endless" and (r.endlessCleared.." bonus sectors") or (r.stageClears.."/4 worlds"))).."  •  "..r.kills.." kills  •  +"..r.cores.." Cores\n"..(s.message or "")
            for i=1,4 do setChoice(i,nil,nil) end
            resultScroll.Visible=true;showResults(r,resultPage,s.profile,s.settled,s.practice or s.simulator)
            local tabs={{"overview","Summary"},{"dealt","Dealt"},{"taken","Taken"},{"build","Build"}}
            for i,v in ipairs(tabs) do
                local key,label=v[1],v[2]
                place(choices[i],m.tabs[i])
                setChoice(i,label,function() resultPage=key; draw(latest) end);Typography.fixed(choices[i],root.AbsoluteSize.X<480 and 15 or 18)
                choices[i].TextColor3=resultPage==key and C.bg or C.white
                choices[i].BackgroundColor3=resultPage==key and C.cyan or C.panel
                choices[i]:FindFirstChildOfClass("UIStroke").Color=resultPage==key and C.cyan or C.line
            end
            if s.busy then setPrimary("SAVING...",nil)
            elseif s.settled then setPrimary("Return to Starport",function() action("hangar") end)
            else setPrimary("Retry save",function() action("settle") end) end
            Typography.fixed(primary,20);if s.settled then primary.BackgroundColor3=C.cyan;primary.TextColor3=C.bg end
        end
    else
        FX.clear(shockwaves)
        for i=#weaponFx,1,-1 do local fx=table.remove(weaponFx,i);fx.part.Transparency=1;table.insert(weaponFx.free,fx.part) end
        clearObjects(enemies); clearObjects(bullets); clearObjects(friendlyShots); clearObjects(mines); clearObjects(capturedShips); shield.Transparency=1; beam.Transparency=1; tracer.Transparency=1; tracerGlow.Transparency=1; castBeam.Transparency=1; castFade=0; novaFlash.Transparency=1; novaFade=0; hitFlash.Transparency=1; hitFade=0
        if s.blocked or s.suspended then
            title.Text=s.blocked and "SAVE SESSION CLOSED" or "SUSPENDED FLIGHT";title.TextColor3=s.blocked and C.amber or C.cyan
            descBox.Size=UDim2.fromScale(.90,.42)
            local f=s.suspended
            desc.Text=s.blocked and s.message or (f.stage.." / "..Campaign.Ships[f.shipId].name.."\nLevel "..f.level.." / "..string.format("%d:%02d",math.floor(f.t/60),math.floor(f.t%60)).." flight time\nYour build, RNG, route and combat state are preserved.\n"..(s.message or ""))
            for i=1,4 do setChoice(i,nil,nil) end
            setPrimary(s.blocked and "REJOIN TO RECOVER" or "RESUME SAVED FLIGHT",not s.blocked and not s.busy and function() action("resumeFlight") end or nil)
        elseif hangarTab=="fleet" then
            local spec=Campaign.Ships[preview]
            local owned=Campaign.owned(s.profile,preview)
            local chosen=s.selectedShip==preview
            local busy=s.loading or s.busy or s.pendingPurchase
            title.Text=string.format("%02d/%02d  /  %s",fleetIndex,#Campaign.ShipOrder,spec.name).." / "..spec.role; title.TextColor3=Color3.fromRGB(spec.color[1],spec.color[2],spec.color[3])
            local loadout={}
            for _,id in ipairs(Build.WeaponOrder) do
                if spec.weapons[id] then table.insert(loadout,Build.Weapons[id].name.." R"..spec.weapons[id]) end
            end
            if preview=="haven" then table.insert(loadout,"Permanent drones") end
            desc.Text=string.format("%d hull  /  %d shield  /  %s\n%s  +  %s\n%s",spec.hull,spec.shield,Catalog.ById[spec.signature].name,table.concat(loadout," + "),spec.description,owned and "UNLOCKED" or spec.unlock)
            choices[1].Position=UDim2.fromScale(.05,.48); choices[1].Size=UDim2.fromScale(.43,.14)
            choices[2].Position=UDim2.fromScale(.52,.48); choices[2].Size=UDim2.fromScale(.43,.14)
            choices[3].Position=UDim2.fromScale(.05,.65); choices[3].Size=UDim2.fromScale(.90,.12)
            setChoice(1,"< PREV",function() fleetIndex=(fleetIndex-2)%#Campaign.ShipOrder+1; draw(latest) end)
            setChoice(2,"NEXT >",function() fleetIndex=fleetIndex%#Campaign.ShipOrder+1; draw(latest) end)
            local canBuy=spec.cost and s.profile.cores>=spec.cost and not busy
            local progress=spec.stat and string.format("  (%d/%d)",math.min(spec.target,s.profile.stats[spec.stat] or 0),spec.target) or ""
            if owned then setChoice(3,chosen and "SELECTED" or "SELECT "..string.upper(spec.name),(not chosen and not busy) and function() action("selectShip",preview) end or nil)
            elseif spec.cost then setChoice(3,"BUY  /  "..spec.cost.." CORES",canBuy and function() action("buyShip",preview) end or nil)
            else setChoice(3,spec.unlock..progress,nil) end
            for _,b in ipairs(choices) do b.TextColor3=C.white; b:FindFirstChildOfClass("UIStroke").Color=C.line end
            if s.loading or s.busy then setPrimary("LOADING...",nil)
            elseif s.pendingPurchase then setPrimary("RETRY PURCHASE SAVE",function() action("retryPurchase") end)
            elseif owned then
                local pilot=Meta.Pilots[s.selectedPilot or "rookie"].name:match("^[^ ]+")
                setPrimary(s.profile.firstFlightSeen and ("BOARD "..string.upper(spec.name).." / "..pilot.." / "..Choices.Artifacts[s.selectedArtifact or "standard"].name) or "BEGIN FIRST FLIGHT",function() action("launchShip",preview) end)
            else setPrimary("SHIP LOCKED",nil) end
        elseif hangarTab=="artifacts" then
            local id=Choices.ArtifactOrder[artifactIndex]; local spec=Choices.Artifacts[id]
            local owned=Choices.owned(s.profile,id); local selected=s.selectedArtifact==id
            local busy=s.loading or s.busy or s.pendingPurchase
            title.Text=spec.name; title.TextColor3=C.green
            pilotTrait.Text="RUN MODIFIER"; pilotTrait.Visible=true
            descBox.Position=UDim2.fromScale(.05,.31); descBox.Size=UDim2.fromScale(.9,.18)
            desc.Text=spec.description.."\n"..(owned and "AVAILABLE" or "Defeat the Last Custodian in the Silent Archive to unlock.")
            choices[1].Position=UDim2.fromScale(.05,.50); choices[1].Size=UDim2.fromScale(.43,.11)
            choices[2].Position=UDim2.fromScale(.52,.50); choices[2].Size=UDim2.fromScale(.43,.11)
            choices[3].Position=UDim2.fromScale(.05,.65); choices[3].Size=UDim2.fromScale(.90,.12)
            setChoice(1,"< PREV",function() artifactIndex=(artifactIndex-2)%#Choices.ArtifactOrder+1; draw(latest) end)
            setChoice(2,"NEXT >",function() artifactIndex=artifactIndex%#Choices.ArtifactOrder+1; draw(latest) end)
            setChoice(3,owned and (selected and "SELECTED" or "SELECT ARTIFACT") or "LOCKED",owned and not selected and not busy and function() action("selectArtifact",id) end or nil)
            for _,b in ipairs(choices) do b.TextColor3=C.white end
            setPrimary("BACK TO FLEET",function() hangarTab="fleet"; draw(latest) end)
        elseif hangarTab=="rivals" then
            local list={}
            if s.profile.rivalActive then table.insert(list,s.profile.rivalActive) end
            for i=#(s.profile.rivalArchive or {}),1,-1 do table.insert(list,s.profile.rivalArchive[i]) end
            rivalIndex=math.clamp(rivalIndex,1,math.max(1,#list))
            local entry=list[rivalIndex]
            title.Text="RIVAL JOURNAL"; title.TextColor3=C.red
            if entry then
                local active=s.profile.rivalActive and s.profile.rivalActive.id==entry.id
                title.Text=entry.name
                if rivalHistory then
                    local history=entry.history or {}
                    local lines={}
                    local outcomes={created="FIRST DEFEAT",escaped="ESCAPED",defeated="DEFEATED YOU",retired="YOU WON"}
                    for i=#history,math.max(1,#history-4),-1 do
                        local row=history[i]
                        table.insert(lines,"Flight "..row.run.." · World "..row.world.." · "..outcomes[row.outcome])
                    end
                    descBox.Position=UDim2.fromScale(.05,.155); descBox.Size=UDim2.fromScale(.9,.37)
                    desc.Text="ENCOUNTER HISTORY / LAST "..#lines.." RECORDED\n"..(#lines>0 and table.concat(lines,"\n") or "Earlier encounters predate detailed recording.").."\n"..entry.encounters.." sightings · "..entry.escapes.." escapes · "..entry.defeats.." defeats"
                else
                    showPortrait(entry)
                    descBox.Position=UDim2.fromScale(.05,.45); descBox.Size=UDim2.fromScale(.90,.22)
                    desc.Text=(active and "ACTIVE" or "RETIRED").." · "..Rival.Traits[entry.trait].name.." · World "..entry.world.."\n"..string.gsub(entry.source,"_"," ").." → "..string.gsub(Rival.combatKind(entry),"_"," ").."\n"..Rival.flavor(entry)
                end
                choices[1].Position=UDim2.fromScale(.05,.68); choices[1].Size=UDim2.fromScale(.23,.115)
                choices[2].Position=UDim2.fromScale(.72,.68); choices[2].Size=UDim2.fromScale(.23,.115)
                choices[3].Position=UDim2.fromScale(.29,.68); choices[3].Size=UDim2.fromScale(.42,.115)
                setChoice(1,"< PREV",#list>1 and function() rivalIndex=(rivalIndex-2)%#list+1; draw(latest) end or nil)
                setChoice(2,"NEXT >",#list>1 and function() rivalIndex=rivalIndex%#list+1; draw(latest) end or nil)
                setChoice(3,rivalHistory and "PORTRAIT" or "HISTORY",function() rivalHistory=not rivalHistory; draw(latest) end)
            else desc.Text="No rival yet. An enemy that genuinely destroys your ship may become a personal nemesis."; setChoice(1,nil,nil); setChoice(2,nil,nil); setChoice(3,nil,nil) end
            setChoice(4,nil,nil)
            setPrimary("BACK TO FLEET",function() hangarTab="fleet"; draw(latest) end)
        elseif hangarTab=="pilots" then
            local id=Meta.PilotOrder[pilotIndex]
            local spec=Meta.Pilots[id]
            local owned=Meta.pilotOwned(s.profile,id)
            local selected=s.selectedPilot==id
            local busy=s.loading or s.busy or s.pendingPurchase
            title.Text=spec.name; title.TextColor3=C.purple
            pilotTrait.Text=spec.trait; pilotTrait.Visible=true
            descBox.Position=UDim2.fromScale(.05,.31); descBox.Size=UDim2.fromScale(.9,.18)
            local progress=spec.stat and string.format(" (%d/%d)",math.min(spec.target,s.profile.stats[spec.stat] or 0),spec.target) or ""
            desc.Text=spec.description.."\n"..(owned and "UNLOCKED" or (spec.unlock or "")..progress)
            choices[1].Position=UDim2.fromScale(.05,.50); choices[1].Size=UDim2.fromScale(.43,.11)
            choices[2].Position=UDim2.fromScale(.52,.50); choices[2].Size=UDim2.fromScale(.43,.11)
            choices[3].Position=UDim2.fromScale(.05,.65); choices[3].Size=UDim2.fromScale(.90,.12)
            setChoice(1,"< PREV",function() pilotIndex=(pilotIndex-2)%#Meta.PilotOrder+1; draw(latest) end)
            setChoice(2,"NEXT >",function() pilotIndex=pilotIndex%#Meta.PilotOrder+1; draw(latest) end)
            if owned then setChoice(3,selected and "SELECTED" or "SELECT PILOT",(not selected and not busy) and function() action("selectPilot",id) end or nil)
            elseif spec.purchase then setChoice(3,"BUY / "..spec.cost.." CORES",(not busy and s.profile.cores>=spec.cost) and function() action("buyPilot",id) end or nil)
            else setChoice(3,"PILOT LOCKED",nil) end
            for _,b in ipairs(choices) do b.TextColor3=C.white; b:FindFirstChildOfClass("UIStroke").Color=C.line end
            if s.loading or s.busy then setPrimary("LOADING...",nil)
            elseif s.pendingPurchase then setPrimary("RETRY PURCHASE SAVE",function() action("retryPurchase") end)
            else setPrimary("LAUNCH WITH "..Meta.Pilots[s.selectedPilot or "rookie"].name:match("^[^ ]+"),function() action("launch") end) end
        else
            local group=Meta.Groups[groupIndex]
            local entries={}
            for _,u in ipairs(Meta.Hangar) do if u.group==group then table.insert(entries,u) end end
            local pages=math.max(1,math.ceil(#entries/3))
            upgradePage=math.clamp(upgradePage,1,pages)
            title.Text="HANGAR / "..string.upper(group); title.TextColor3=C.amber
            for i,b in ipairs(groupButtons) do b.Visible=true; b.TextColor3=i==groupIndex and C.amber or C.muted end
            descBox.Position=UDim2.fromScale(.05,.275); descBox.Size=UDim2.fromScale(.9,.075)
            desc.Text=s.loading and "Loading profile..." or string.format("%d upgrades  /  Page %d of %d",#entries,upgradePage,pages)
            for i=1,3 do
                local u=entries[(upgradePage-1)*3+i]
                if not scrollCards then choices[i].Position=UDim2.fromScale(.05,.36+(i-1)*.125);choices[i].Size=UDim2.fromScale(.90,.115) end
                if u then
                    local rank=s.profile.hangar[u.id] or 0
                    local price=Meta.price(u.id,rank)
                    local can=not s.loading and not s.busy and not s.pendingPurchase and price and s.profile.cores>=price
                    local id=u.id
                    local label=u.name.."  "..rank.."/"..u.max.."  /  "..(price and price.." C" or "MAX").."\n"..u.description
                    local metadata=price and string.format("Rank %d → %d / %d · %d Cores",rank,rank+1,u.max,price) or string.format("Rank %d/%d · Maxed",rank,u.max)
                    local goal=Progression.starter(s.profile,Meta)
                    local hint=price and (can and "Install permanently" or (s.busy or s.pendingPurchase) and "Waiting for save" or "Not enough Cores") or "Fully upgraded"
                    if goal and goal.id==id and can then hint="Recommended for your next flight · tap to install" end
                    setChoice(i,label,can and function() action("buy",id) end or nil,{title=u.name,meta=metadata,body=u.description,hint=hint,locked=not can})
                    choices[i].TextColor3=can and C.white or C.muted
                    choices[i]:FindFirstChildOfClass("UIStroke").Color=can and C.amber or C.line
                else setChoice(i,nil,nil) end
            end
            for i,b in ipairs(tools) do b.Position=UDim2.fromScale(.05+(i-1)*.305,.745); b.Size=UDim2.fromScale(.29,.10) end
            setTool(1,"< PAGE",upgradePage>1 and function() upgradePage-=1; draw(latest) end or nil)
            setTool(2,"PAGE "..upgradePage.."/"..pages,nil)
            setTool(3,"PAGE >",upgradePage<pages and function() upgradePage+=1; draw(latest) end or nil)
            primary.Position=UDim2.fromScale(.05,.86); primary.Size=UDim2.fromScale(.90,.10)
            if s.loading or s.busy then setPrimary("LOADING...",nil)
            elseif s.pendingPurchase then setPrimary("RETRY PURCHASE SAVE",function() action("retryPurchase") end)
            else setPrimary("LAUNCH "..string.upper(Campaign.Ships[s.selectedShip or "vanguard"].name),function() action("launch") end) end
        end
    end
    if r and r.phase=="draft" then
        title.TextColor3=C.cyan
        for _,b in ipairs(choices) do b.TextColor3=C.white end
    end
    if r and r.coop and not r.coopCaptain and r.phase~="combat" and r.phase~="ended" then
        title.Text="CAPTAIN SELECTING";title.TextColor3=C.green
        desc.Text="The captain is choosing the command build or route. Your own wing hull and specialization remain separate."
        for i=1,4 do setChoice(i,nil,nil) end
        for i=1,3 do setTool(i,nil,nil) end
        setPrimary("LEAVE CONVOY / NO PAYOUT",function() action("coopExit") end)
    end
    if r and r.phase=="coopDeparture" then
        overlay.Visible=not presentation.formation
        title.Text="CONVOY DEPARTURE";title.TextColor3=C.green
        desc.Text=string.format("Formation locked. Combat begins in %.1fs. Every pilot has an independent hull and one rescue charge.",r.coopDepartureRemaining or 0)
        for i=1,4 do setChoice(i,nil,nil) end
        for i=1,3 do setTool(i,nil,nil) end
        setPrimary("LEAVE CONVOY",function() action("coopExit") end)
    end
    if scrollCards then
        local m=FlightLayout.modal(root.AbsoluteSize.X,root.AbsoluteSize.Y,r and "draft" or "hangar")
        place(overlay,m.panel);place(title,m.title);place(choiceScroll,m.list)
        local key
        if r then
            place(descBox,m.context)
            for i,b in ipairs(tools) do place(b,m.tools[i]) end
            key="draft:"..r.level..":"..(r.draftSerial or 0)..":"..tostring(removeMode)..":"..table.concat(r.offers or {},",")
        else
            title.Text=Meta.Groups[groupIndex].." upgrades · "..s.profile.cores.." Cores"
            descBox.Visible=false
            for i,b in ipairs(groupButtons) do place(b,m.groups[i]);Typography.fixed(b,root.AbsoluteSize.X<480 and 14 or 16) end
            for i,b in ipairs(tools) do place(b,m.tools[i]) end
            setPrimary(nil,nil) -- Return to the port to fly.
            if s.pendingPurchase then
                setTool(1,nil,nil);setTool(2,s.busy and "Saving..." or "Retry save",not s.busy and function() action("retryPurchase") end or nil);setTool(3,nil,nil)
            end
            key="hangar:"..groupIndex..":"..upgradePage
        end
        if key~=cardKey then choiceScroll.CanvasPosition=Vector2.new(0,0);cardKey=key end
    else cardKey=nil end
    if r and (r.phase=="paused" or r.phase=="draft") then presentation:clear();ux.warp.left=0;ux.warp.panel.Visible=false end
    warning.BackgroundTransparency=warning.Text=="" and 1 or .08
    cue.BackgroundTransparency=cue.Text=="" and 1 or .08
    presentation:focus(r,choices,primary,activeButtons)
    oldRun=r
    if starport then starport:update(s) end
end
local StarportClient=require(script.Parent:WaitForChild("StarportClient"))
starport=StarportClient.new(root,function(tab,key)
    if tab=="fleet" then fleetIndex=table.find(Campaign.ShipOrder,key or latest.selectedShip) or 1
    elseif tab=="pilots" and key then pilotIndex=table.find(Meta.PilotOrder,key) or 1
    elseif tab=="artifacts" and key then artifactIndex=table.find(Choices.ArtifactOrder,key) or 1
    elseif tab=="upgrades" and key then groupIndex,upgradePage=Progression.upgradeLocation(Meta,key)
    elseif tab=="rivals" then rivalIndex=1
    elseif tab=="recovery" then tab="fleet" end
    hangarTab=tab;draw(latest)
end,function(name,arg) if not qaActive then remote:FireServer(name,arg) end end,function(group,cycle)
    if cycle then Audio.cycle(audio,group);musicButton.Text=audioCaption("music");fxButton.Text=audioCaption("effects") end
    return Audio.label(audio,group)
end,function(key,gain,pitch) Audio.play(audio,{key=key,group="ui",gain=gain,pitch=pitch,priority=3}) end)
for i=1,4 do setChoice(i,nil,nil) end
setPrimary("CONNECTING...",nil)
remote.OnClientEvent:Connect(function(s)
    liveState=s
    if qaActive then return end
    if latest and not latest.loading and not s.loading then
        local unlocked=Progression.unlocks(latest.profile,s.profile,Campaign,Meta)
        if not Choices.owned(latest.profile,"custodian_core") and Choices.owned(s.profile,"custodian_core") then table.insert(unlocked,{kind="ARTIFACT",name="Custodian Core",id="custodian_core"}) end
        UX.queueUnlocks(ux,unlocked)
        if #unlocked>0 then Audio.play(audio,{key="victory",group="result",gain=.45,pitch=1.15,priority=6}) end
    end
    audio.portAmbient=not s.run and not s.loading and not s.blocked
    for _,key in ipairs({"music","effects"}) do
        local value=s.profile.settings and s.profile.settings[key]
        if value~=nil and audioSettings[key]~=value then
            audioSettings[key]=value
            if pendingAudio[key]==value then pendingAudio[key]=nil end
            if pendingAudio[key]==nil then Audio.setLevel(audio,key,value) end
        end
    end
    musicButton.Text=audioCaption("music");fxButton.Text=audioCaption("effects")
    Audio.observe(audio,s.run)
    draw(s)

end)
task.spawn(function()
    while not liveState do action("ready"); task.wait(1) end
end)
if RunService:IsStudio() then
    local Fixtures=require(RS.Shared:WaitForChild("VisualFixtures"))
    local QA=require(script.Parent:WaitForChild("VisualQA"))
    local savedPending
    local function resetPreview()
        starport:cleanup();starport:leaveInspection()
        starport:clearStylePreview();starport.nav:select(nil)
        starport.panel=false;starport.custom=nil;starport.arcadeEnd=nil;starport.arcadeArea.Visible=false
        starport.state=nil;oldRun=nil;presentation:clear()
        ux.warp.left=0;ux.warp.panel.Visible=false
        table.clear(ux.queue);ux.toast.Visible=false
    end
    local function showPreview(name)
        if not qaActive then
            if not liveState or liveState.loading or liveState.busy or liveState.blocked or liveState.run or liveState.suspended or starport.transition then return "Enter QA from an idle lobby." end
            savedPending=table.clone(pendingAudio);table.clear(pendingAudio)
            qaActive=true;starport.qaPreview=true
        end
        resetPreview()
        local s,previous=Fixtures.build(name)
        hangarTab=name=="Hangar upgrades" and "upgrades" or "fleet"
        groupIndex=1;upgradePage=1;resultKey=nil
        resultPage=name=="Damage dealt" and "dealt" or name=="Damage taken" and "taken" or "overview"
        starport.panel=name=="Hangar upgrades"
        draw(s)
        if name=="Departure" then starport:depart("launch")
        elseif previous then starport:arrive(previous,s);starport:visibility()
        elseif name=="Gravity Hop" then starport:track("course")
        elseif name=="Station map" then starport:openCustom("map") end
        return "Preview: "..name.." • no server writes"
    end
    local function exitPreview()
        if not qaActive then return "No active preview." end
        resetPreview();qaActive=false;starport.qaPreview=false
        root.Position=UDim2.fromScale(0,0);root.Size=UDim2.fromScale(1,1)
        pendingAudio=savedPending or {}
        if liveState then hangarTab="fleet";resultPage="overview";resultKey=nil;draw(liveState) end
        return "Restored the actual Studio session."
    end
    qaAction=function(name,arg)
        if not latest or not latest.run then return end
        if name=="pause" and arg==true then showPreview("Paused build")
        elseif name=="pause" and arg==false then showPreview("Combat")
        elseif name=="speed" then latest.run.speed=arg;draw(latest)
        elseif name=="hangar" then showPreview("Recovery") end
    end
    QA.attach(player:WaitForChild("PlayerGui"),root,starport,{
        show=showPreview,exit=exitPreview,
        size=function(w,h)
            if not qaActive then return "Choose a preview first." end
            if starport.transition or not root.Visible then return "Use Studio device emulation for station scenes." end
            if w then
                local parentSize=gui.AbsoluteSize
                if parentSize.X<w or parentSize.Y<h then return "Viewport too small; use Studio device emulation." end
                root.Position=UDim2.new(.5,-math.floor(w/2),.5,-math.floor(h/2));root.Size=UDim2.fromOffset(w,h)
            else root.Position=UDim2.fromScale(0,0);root.Size=UDim2.fromScale(1,1) end
            return w and ("Flight preview "..w.." × "..h) or "Actual device size"
        end,
    })
end
UIS.InputBegan:Connect(function(input,processed)
    if processed or not latest or not latest.run then return end
    local keys={Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four}
    local index=table.find(keys,input.KeyCode) or table.find({Enum.KeyCode.ButtonX,Enum.KeyCode.ButtonY,Enum.KeyCode.ButtonL1,Enum.KeyCode.ButtonR1},input.KeyCode)
    if input.KeyCode==Enum.KeyCode.ButtonR3 and latest.run.coop then require(script.Parent.ConvoyHUD).focus(convoyHUD);return end
    -- Keyboard drafts use exactly the same visible choices/receipts as
    -- touch, and never run while a wing member is awaiting the captain.
    local digit=table.find(keys,input.KeyCode)
    if digit and latest.run.phase=="draft" and not (latest.run.coop and not latest.run.coopCaptain) then
        if not latest.blocked and not latest.unsavedStart and choices[digit].Visible and choices[digit].Active and callbacks[digit] then callbacks[digit]() end
        return
    end
    local id=index and latest.run.slots[index]
    if input.KeyCode==Enum.KeyCode.P and not latest.run.firstFlight and not latest.run.coop then
        if latest.run.phase=="combat" then action("pause",true) elseif latest.run.phase=="paused" then action("pause",false) end
    elseif id and latest.run.phase=="combat" and latest.run.cooldowns[id]<=0 then action("cast",id) end
end)
RunService.RenderStepped:Connect(function(dt)
    if not qaActive and latest and not latest.run and not latest.suspended and not latest.busy and not latest.loading and not latest.blocked and os.clock()-audioRetryAt>.8 then
        for key,value in pairs(pendingAudio) do
            if latest.profile.settings[key]==value then pendingAudio[key]=nil else audioRetryAt=os.clock();action("preference",{key=key,value=value});break end
        end
    end
    presentation:tick(dt)
    if starport then starport.lowDetail=presentation.low;starport:tick(dt) end
    dt=math.min(dt,.05)
    visualTime+=dt
    Audio.tick(audio,dt)
    local r=latest and latest.run
    UX.tick(ux,dt,not root.Visible or overlay.Visible or r~=nil)
    if starport and not root.Visible then return end
    FX.tick(shockwaves,dt)
    UX.tickWarp(ux,dt)
    local combat=r and r.phase=="combat"
    if combat and not presentation.low then
        for _,v in ipairs(stars) do
            v.z+=v.speed*dt
            if v.z>30 then v.z=-43 end
            v.part.Position=Vector3.new(v.x,v.y,v.z)
        end
        for _,v in ipairs(debris) do
            v.z+=v.speed*dt; v.angle+=v.spin*dt
            if v.z>32 then v.z=-44 end
            v.part.CFrame=CFrame.new(v.x,-4,v.z)*CFrame.Angles(v.angle*.3,v.angle,v.angle*.4)
        end
    end
    Art.animate(sceneItems,dt,visualTime,combat==true and not presentation.low)
    for i,v in ipairs(backgroundBattle) do
        local t=visualTime*v.speed+v.offset
        local z=-36+((t*3.4)%70); local x=v.side*(18+5*math.sin(t*.47))
        local yaw=v.side*.6+math.sin(t*.5)*.35
        local cf=CFrame.new(x,-12-i%2,z)*CFrame.Angles(0,yaw,0)
        if combat and not presentation.low then
            v.body.CFrame=cf;v.body.Transparency=.48;v.wing.CFrame=cf*CFrame.new(0,-.06,.35);v.wing.Transparency=.60
            v.trail.CFrame=cf*CFrame.new(0,0,-2.1); v.trail.Transparency=.83+.11*math.sin(t*5)
            -- Low-contrast volleys move across the distant opposing fleet, never the gameplay plane.
            local f=(t*.68)%1
            local from=Vector3.new(x,-13,z); local to=Vector3.new(-v.side*19,-13,z+7)
            local a,b=from:Lerp(to,f),from:Lerp(to,math.min(1,f+.13))
            if f<.68 then
                v.flash.Size=Vector3.new(.065,.065,math.max(.05,(b-a).Magnitude));v.flash.CFrame=CFrame.lookAt((a+b)*.5,b);v.flash.Transparency=.68+.20*f
            else v.flash.Transparency=1 end
        else v.body.Transparency=1;v.wing.Transparency=1;v.trail.Transparency=1;v.flash.Transparency=1 end
    end
    for i=#wreckage,1,-1 do
        local v=wreckage[i]; v.left-=dt
        if v.left<=0 then v.part:Destroy(); table.remove(wreckage,i)
        else
            v.x+=v.vx*dt; v.z+=v.vz*dt
            v.part.CFrame=CFrame.new(v.x,.15,v.z)*CFrame.Angles(v.angle+visualTime*3,v.angle,visualTime*2)
            v.part.Transparency=1-v.left/v.life
        end
    end
    local previewing=not r and hangarTab=="fleet"
    if r and r.phase=="ejection" then
        own:PivotTo(hiddenPose)
        local target=math.clamp(1-(r.ejectionRemaining or 0)/2.4,0,1)
        ux.ejectProgress=(ux.ejectProgress or 0)+(target-(ux.ejectProgress or 0))*(1-math.exp(-dt*12))
        local f=ux.ejectProgress;ux.pod:PivotTo(CFrame.new(13*f,.5+f*1.4,12+5*f)*CFrame.Angles(0,-1.2,-.25*f))
    else
        ux.pod:PivotTo(hiddenPose)
        own:PivotTo((presentation.formation or (r and r.firstFlight and r.phase=="ended")) and hiddenPose or (previewing and CFrame.new(0,.3,-13.8)*CFrame.Angles(0,visualTime*.34,0) or CFrame.new(0,math.sin(visualTime*3)*.1,12)*CFrame.Angles(0,0,math.sin(visualTime*1.8)*.035)))
    end
    local function animateEngines(model,offset)
        if presentation.low then return end
        for _,p in ipairs(model:GetChildren()) do
            if p.Name=="EngineFlame" then p.Transparency=.13+math.sin(visualTime*24+offset)*.10
            elseif p.Name=="EngineTrail" then p.Transparency=.66+.12*math.sin(visualTime*14+offset) end
        end
    end
    animateEngines(own,0)
    local alpha=1-math.exp(-dt*14)
    for id,o in pairs(enemies) do
        local dx,dz=(o.targetX-o.x)*alpha,(o.targetZ-o.z)*alpha
        o.x+=dx;o.z+=dz
        local isBoss=Campaign.isBoss(o.kind)
        local heading,bank=Look.motion(dx,dz,dt)
        if isBoss then heading*=.22;bank*=.30 end
        if reduced then heading=0;bank=0 end
        o.heading=(o.heading or 0)+(heading-(o.heading or 0))*alpha
        o.bank=(o.bank or 0)+(bank-(o.bank or 0))*alpha
        o.instance:PivotTo(CFrame.new(o.x,reduced and 0 or math.sin(visualTime*2+id)*.08,o.z)*CFrame.Angles(0,o.heading,o.bank))
        animateEngines(o.instance,id)
        if isBoss and r then Art.pose(o.instance,r.bossPhase,r.beam,visualTime) end
        local glow=o.instance:FindFirstChild("ArrivalGlow")
        if o.incoming and not glow then
            glow=part(o.instance,Vector3.new(.10,3.1,3.1),C.cyan,CFrame.new(o.x,.28,o.z)*CFrame.Angles(0,0,math.pi/2),Enum.Material.Neon); glow.Name="ArrivalGlow"; glow.Shape=Enum.PartType.Cylinder;glow.Transparency=.74
        elseif glow and not o.incoming then glow:Destroy() end
        if glow and o.incoming then glow.CFrame=CFrame.new(o.x,.28,o.z)*CFrame.Angles(0,reduced and 0 or visualTime*3,0)*CFrame.Angles(0,0,math.pi/2); glow.Transparency=reduced and .74 or .71+.10*math.sin(visualTime*8) end
        local field=o.instance:FindFirstChild("ProtectiveField")
        if o.protected and not field then
            field=part(o.instance,Vector3.new(.12,5.3,5.3),C.cyan,CFrame.new(o.x,.65,o.z)*CFrame.Angles(0,0,math.pi/2),Enum.Material.Neon);field.Name="ProtectiveField";field.Shape=Enum.PartType.Cylinder;field.Transparency=.83
        elseif field and not o.protected then field:Destroy();field=nil end
        if field then field.CFrame=CFrame.new(o.x,.36,o.z)*CFrame.Angles(0,0,math.pi/2);field.Transparency=.82+.07*math.sin(visualTime*10) end
    end
    for id,o in pairs(capturedShips) do
        o.x+=(o.targetX-o.x)*alpha; o.z+=(o.targetZ-o.z)*alpha
        o.instance:PivotTo(CFrame.new(o.x,math.sin(visualTime*2+id)*.1,o.z)*CFrame.Angles(0,math.pi,0))
        animateEngines(o.instance,id)
    end
    local function moveShots(objects,y)
        for _,o in pairs(objects) do
            local dx,dz=o.targetX-o.x,o.targetZ-o.z
            o.x+=dx*alpha; o.z+=dz*alpha
            if dx*dx+dz*dz>.00001 then
                local pos=Vector3.new(o.x,y,o.z)
                o.instance.CFrame=CFrame.lookAt(pos,pos+Vector3.new(dx,0,dz))
            else o.instance.Position=Vector3.new(o.x,y,o.z) end
        end
    end
    moveShots(bullets,.4); moveShots(friendlyShots,.65)
    for _,o in pairs(bullets) do
        if o.rivalMine then o.instance.Transparency=.10+.28*(.5+.5*math.sin(visualTime*(o.fuse and o.fuse<1 and 24 or 10))) end
    end
    for _,o in pairs(mines) do
        o.instance.Position=Vector3.new(o.targetX,.55+math.sin(visualTime*12)*.13,o.targetZ)
        o.instance.Transparency=.12+.12*math.sin(visualTime*20)
    end
    local effect=r and r.phase~="ended" and r.effects or {}
    local escorts=r and r.phase~="ended" and r.escortCount or 0
    local guards=r and r.phase~="ended" and r.guardCount or 0
    for i=1,4 do
        local x=(i-(escorts+1)/2)*2.4
        wingModels[i]:PivotTo(i<=escorts and CFrame.new(x,.1,12+math.sin(visualTime*4+i)*.7) or hiddenPose)
        local angle=visualTime*2+i*math.pi*.5
        guardModels[i]:PivotTo(i<=guards and CFrame.new(math.sin(angle)*3.8,.15,12+math.cos(angle)*2.6)*CFrame.Angles(0,angle,0) or hiddenPose)
    end
    decoyShip:PivotTo((effect.decoy or 0)>0 and CFrame.new(8,.1,12) or hiddenPose)
    for i=#weaponFx,1,-1 do
        local fx=weaponFx[i]
        fx.left-=dt
        if fx.left<=0 then fx.part.Transparency=1;table.insert(weaponFx.free,fx.part);table.remove(weaponFx,i)
        else fx.part.Transparency=1-(1-fx.alpha)*fx.left/fx.life end
    end
    for i=#sparks,1,-1 do
        local p=sparks[i]
        p.left-=dt
        if p.left<=0 then p.part:Destroy(); table.remove(sparks,i)
        else
            p.x+=p.vx*dt; p.z+=p.vz*dt
            p.part.CFrame=CFrame.new(p.x,.5,p.z)*CFrame.Angles(0,p.angle+visualTime,0)
            p.part.Transparency=1-p.left/p.life
        end
    end
    if combat and r.beam>0 then
        -- Existing pooled friendly trails are suppressed immediately, not
        -- merely on the next shot, so the emitter lanes remain readable.
        for _,fx in ipairs(weaponFx) do fx.part.Transparency=math.max(fx.part.Transparency,.68) end
    end
    if combat and bossIntro>0 then
        bossIntro=math.max(0,bossIntro-dt)
        if r.beam<=0 and r.mode~="archive" then warning.Text="WARNING / "..string.upper(Run.stage(r).bossName); warning.TextColor3=C.amber end
    else warning.TextColor3=presentation.highContrast and C.amber or C.red end
    if hitFade>0 then
        hitFade=math.max(0,hitFade-dt)
        hitFlash.Transparency=reduced and 1 or 1-.45*hitFade/.30
    else hitFlash.Transparency=1 end
    if novaFade>0 then
        novaFade=math.max(0,novaFade-dt)
        local radius=2+novaRadius*(1-novaFade/novaDuration)
        novaFlash.Size=Vector3.new(.15,radius,radius)
        novaFlash.Transparency=reduced and 1 or 1-.34*novaFade/novaDuration
    else novaFlash.Transparency=1 end
    if castFade>0 then
        castFade=math.max(0,castFade-dt)
        castBeam.Transparency=1-castFade/.33
    else castBeam.Transparency=1 end
    for _,lane in ipairs(beamLanes) do lane.Transparency=1 end
    if r and r.beam>0 then
        beam.Size=Vector3.new(.45+2.1*(1-math.min(1,r.beam/2.6)),.25,38)
        beam.Color=presentation.highContrast and Color3.fromRGB(255,230,40) or C.red
        beam.Transparency=reduced and .50 or .62+.10*math.sin(visualTime*20)
        if r.rivalBeam and r.rivalBeamSource and #r.rivalBeamLanes>0 then
            beam.Transparency=1
            local emitter=enemies[r.rivalBeamSource]
            for i,x in ipairs(r.rivalBeamLanes) do
                local lane=beamLanes[i]
                if lane and emitter then
                    local from=Vector3.new(emitter.x+x,-.58,emitter.z); local to=Vector3.new(x,-.58,12)
                    lane.Size=Vector3.new(.48+1.2*(1-math.min(1,r.beam/1.9)),.22,(to-from).Magnitude)
                    lane.CFrame=CFrame.lookAt((from+to)*.5,to); lane.Color=beam.Color;lane.Transparency=reduced and .50 or .54+.12*math.sin(visualTime*24)
                end
            end
        elseif r.bossEmitters and #r.bossEmitters>0 then
            beam.Transparency=1
            for i,id in ipairs(r.bossEmitters) do
                local lane=beamLanes[i]; local emitter=enemies[id]
                if lane and emitter then
                    local from=Vector3.new(emitter.x,-.6,emitter.z); local to=Vector3.new(0,-.6,12)
                    lane.Size=Vector3.new(.45+1.8*(1-math.min(1,r.beam/1.8)),.20,(to-from).Magnitude)
                    lane.CFrame=CFrame.lookAt((from+to)*.5,to); lane.Color=beam.Color;lane.Transparency=reduced and .50 or .57+.10*math.sin(visualTime*20)
                end
            end
        end
    end
    if beamFade>0 then
        beamFade=math.max(0,beamFade-dt)
        if r and r.beam<=0 then beam.Transparency=1-.62*beamFade/.30 end
    end
    if shotFade>0 then
        shotFade=math.max(0,shotFade-dt)
        tracer.Transparency=1-shotFade/.16
        tracerGlow.Transparency=1-.35*shotFade/.16
    end
end)
