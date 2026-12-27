local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local player=Players.LocalPlayer
local remote=RS:WaitForChild("StarRunChannel")
local Run=require(RS:WaitForChild("Shared"):WaitForChild("Run"))
local Typography=require(RS:WaitForChild("Shared"):WaitForChild("Typography"))
local Fit=require(RS:WaitForChild("Shared"):WaitForChild("ScreenFit"))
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
local UpgradeIcons=require(RS.Shared:WaitForChild("UpgradeIcons"))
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
local root=box(Fit.attach(gui),UDim2.fromScale(0,0),UDim2.fromScale(1,1),C.bg)
root.Name="FlightRoot";root.ZIndex=0
-- In flight the battle fills the whole screen behind the controls, including the
-- strips beside the notch and under Roblox's top bar.
local arenaGui=new("ScreenGui",player.PlayerGui,{Name="StarRunArena",ResetOnSpawn=false,DisplayOrder=6,ScreenInsets=Enum.ScreenInsets.None})
local arenaHost=new("Frame",arenaGui,{Name="Arena",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,Visible=root.Visible})
root:GetPropertyChangedSignal("Visible"):Connect(function() arenaHost.Visible=root.Visible end)
local function plate(name)
    local o=box(root,UDim2.fromOffset(0,0),UDim2.fromOffset(0,0),C.bg)
    o.Name=name;o.BackgroundTransparency=.32;o.Visible=false;new("UICorner",o,{CornerRadius=UDim.new(0,8)})
    return o
end
local infoPlate,healthPlate=plate("FlightInfo"),plate("FlightHealth")
local function place(o,r) o.Position=UDim2.fromOffset(r.x,r.y);o.Size=UDim2.fromOffset(r.w,r.h) end
-- Keep the native ScreenGui text on solid, dark panels.
local header=text(root,UDim2.fromScale(.045,.015),UDim2.fromScale(.69,.065),"STAR / RUN",30,C.cyan)
header.Font=Enum.Font.SourceSansBold
local core=text(root,UDim2.fromScale(.73,.015),UDim2.fromScale(.23,.065),"CORES --",19,C.amber)
core.TextXAlignment=Enum.TextXAlignment.Right
local detail=text(root,UDim2.fromScale(.045,.082),UDim2.fromScale(.53,.047),"Loading...",16,C.muted)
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
    local label=text(track,UDim2.fromScale(0,0),UDim2.fromScale(1,1),"",12,C.white)
    -- Dim the plate for contrast, but keep the remaining fill readable behind it.
    label.BackgroundColor3=C.bg;label.BackgroundTransparency=.55
    label.TextXAlignment=Enum.TextXAlignment.Center
    label.ZIndex=3
    return track,fill,label
end
local hullTrack,hullFill,hullLabel=meter(.136,C.green)
local shieldTrack,shieldFill,shieldLabel=meter(.17,C.cyan)
local viewport=new("ViewportFrame",root,{Position=UDim2.fromScale(.045,.211),Size=UDim2.fromScale(.91,.579),BackgroundColor3=Color3.fromRGB(8,17,36),
    BorderSizePixel=0,ZIndex=0,Ambient=Color3.fromRGB(116,142,188),LightColor=Color3.fromRGB(235,243,255),LightDirection=Vector3.new(-1,-2,-1)})
outline(viewport)
local world=new("WorldModel",viewport,{})
local shockwaves=FX.new(world)
local camera=new("Camera",viewport,{})
viewport.CurrentCamera=camera
local cameraBase=CFrame.new()
local arenaFrame,arenaCorner=viewport:FindFirstChildOfClass("UIStroke"),viewport:FindFirstChildOfClass("UICorner")
-- Damage flashes the edge of the screen; menus dim the battle behind them.
local arenaEdge=new("UIStroke",new("Frame",arenaHost,{Name="DamageEdge",Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,1,-12),BackgroundTransparency=1,ZIndex=2}),{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=C.red,Thickness=6,Transparency=1})
local scrim=new("Frame",arenaHost,{Name="MenuDim",Size=UDim2.fromScale(1,1),BackgroundColor3=C.bg,BackgroundTransparency=.35,BorderSizePixel=0,ZIndex=3,Visible=false})
local flightView=nil
local function updateCamera()
    if flightView then
        local v=FlightLayout.camera(flightView)
        camera.FieldOfView=math.clamp(math.deg(2*math.atan(v.span/144)),12,100)
        cameraBase=CFrame.lookAt(Vector3.new(v.x,72,v.z),Vector3.new(v.x,0,v.z),Vector3.new(0,0,-1));camera.CFrame=cameraBase
        return
    end
    local size=viewport.AbsoluteSize
    local aspect=math.max(.2,size.X/math.max(1,size.Y))
    local span=math.max(47,28/aspect)
    camera.FieldOfView=math.clamp(math.deg(2*math.atan(span/144)),12,100)
    cameraBase=CFrame.lookAt(Vector3.new(0,72,-5),Vector3.new(0,0,-5),Vector3.new(0,0,-1));camera.CFrame=cameraBase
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
    return Art.ship(world,kind,kind=="player" and displayedShip or nil,displayedWorld,presentation.low)
end
local rng=Random.new(193)
local stars={}
for i=1,194 do
    local depth=i%3
    local size=rng:NextNumber(.045,.15)*(depth==2 and 1.3 or 1)
    -- The last sixty fill the sides of wide desktop views.
    local x,z=i<=134 and rng:NextNumber(-40,40) or (i%2==0 and 1 or -1)*rng:NextNumber(40,72),rng:NextNumber(-42,27)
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
local sceneFolder,sceneItems
local function environment(index,destination)
    if sceneFolder and displayedWorld==index and displayedDestination==destination then return end
    displayedWorld=index;displayedDestination=destination
    if sceneFolder then sceneFolder:Destroy() end
    sceneFolder,sceneItems=Art.scene(world,index,destination)
    local p=Art.applyPalette(viewport,index,destination)
    for i,v in ipairs(stars) do
        v.part.Color=Color3.fromRGB(p.star[1],p.star[2],p.star[3]):Lerp(C.white,(i%3)*.18)
        v.clear=v.clear or v.part.Transparency
        v.part.Transparency=(i*37)%100<(p.stars or 1)*100 and v.clear or 1
    end
    for _,v in ipairs(debris) do
        v.part.Color=Color3.fromRGB(p.debris[1],p.debris[2],p.debris[3]);v.part.Transparency=p.rocks==false and 1 or 0
    end
end
environment(1)
local own=ship("player")
own:PivotTo(CFrame.new(0,0,12))
local Autopilot=require(script.Parent:WaitForChild("Autopilot"))
local autopilot=Autopilot.new(world,C.cyan)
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
local linkText=text(root,UDim2.fromScale(.045,.197),UDim2.fromScale(.91,.014),"",10,C.green)
linkText.Name="FlightStatus";linkText.BackgroundColor3=C.bg;linkText.TextXAlignment=Enum.TextXAlignment.Center
new("UICorner",linkText,{CornerRadius=UDim.new(0,6)})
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
local focusUpgrade=nil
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
        groupIndex=Progression.upgradeLocation(Meta,goal.id);focusUpgrade=goal.id
    end
    draw(latest)
end,function()
    if not latest or latest.run or latest.loading or latest.busy or latest.pendingPurchase then return end
    action(latest.profile.firstFlightSeen and "firstFlight" or "skipFirstFlight")
end)
ux.pod=Art.escapePod(world);ux.pod:PivotTo(hiddenPose)
ux.pause=button(root,UDim2.fromScale(.76,.795),UDim2.fromScale(.195,.047),"Pause",function()
    if latest and latest.run and latest.run.coop then
        if os.clock()-leaveAt<3 and leaveAt>0 then action("coopExit");leaveAt=0 else leaveAt=os.clock();ux.pause.Text="Leave? Tap again" end
    elseif latest and latest.run and latest.run.firstFlight then action("skipFirstFlight")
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
-- Inside a Starport menu, Back takes the title's place.
local function layoutBack(l)
    if not starport or latest and latest.run then return end
    l=l or FlightLayout.screen(Fit.width(root),Fit.height(root),false)
    local shown=starport.back.Visible
    header.Visible=not shown
    place(detail,shown and l.menuDetail or l.detail)
    local o=(root.AbsolutePosition-starport.gui.AbsolutePosition)/Fit.of(root)
    place(starport.back,{x=l.back.x+o.X,y=l.back.y+o.Y,w=l.back.w,h=l.back.h})
    starport.back.Text=l.narrow and "BACK" or "BACK TO PORT"
end
-- One safe-area layout owns all critical flight UI rectangles.
local function layoutFlight()
    local h,w,k=Fit.height(root),Fit.width(root),Fit.of(root)
    if h<=0 or w<=0 then return end
    local run=latest and latest.run
    -- The Studio preview shrinks root to imitate other screens; it gets no bleed.
    local bleed
    if run and root.Size.X.Scale==1 and root.Size.Y.Scale==1 then
        local a,b=(root.AbsolutePosition-arenaGui.AbsolutePosition)/k,arenaGui.AbsoluteSize/k
        bleed={left=math.max(0,a.X),top=math.max(0,a.Y),right=math.max(0,b.X-a.X-w),bottom=math.max(0,b.Y-a.Y-h)}
        local free=game:GetService("GuiService").TopbarInset
        bleed.freeLeft=free.Min.X/k;bleed.freeRight=free.Max.X/k -- measured from the safe area
    end
    local l=FlightLayout.screen(w,h,run~=nil,bleed,run~=nil and run.coop==true)
    local compact,narrow=l.compact,l.narrow
    flightView=run and l or nil
    if run then
        local o=root.AbsolutePosition-arenaGui.AbsolutePosition
        viewport.Parent=arenaHost -- real pixels: the arena is not on the scaled canvas
        place(viewport,{x=o.X-l.bleed.left*k,y=o.Y-l.bleed.top*k,w=(l.w+l.bleed.left+l.bleed.right)*k,h=(l.h+l.bleed.top+l.bleed.bottom)*k})
        place(infoPlate,l.info);place(healthPlate,l.health)
    else viewport.Parent=root;place(viewport,l.viewport) end
    root.BackgroundTransparency=run and 1 or 0
    arenaFrame.Enabled=run==nil;arenaCorner.CornerRadius=UDim.new(0,run and 0 or 8)
    updateCamera()
    local function fixed(label,size,single)
        Typography.fixed(label,size)
        if single then label.TextWrapped=false;label.TextTruncate=Enum.TextTruncate.AtEnd end
    end
    for _,pair in ipairs({{header,l.header},{core,l.core},{detail,l.detail},{musicButton,l.music},{fxButton,l.effects},{hullTrack,l.hull},{shieldTrack,l.shield},{linkText,l.status},{xp,l.xp},{worldText,l.world},{ux.xp,l.rail},{ux.pause,l.pause}}) do place(pair[1],pair[2]) end
    fixed(header,run and (compact and 18 or 21) or compact and 20 or 27,true);fixed(core,compact and 16 or 21,true)
    fixed(detail,compact and 14 or 17,true)
    fixed(musicButton,compact and 14 or 16,true);fixed(fxButton,compact and 14 or 16,true)
    fixed(hullLabel,compact and 13 or 16,true);fixed(shieldLabel,compact and 13 or 16,true)
    fixed(linkText,compact and 13 or 16,true)
    fixed(xp,compact and 14 or 16,true);fixed(worldText,compact and 14 or 16,true)
    Typography.fixed(ux.pause,18)
    local arena=FlightLayout.arena(l,run~=nil and run.coop==true)
    for _,pair in ipairs({{warning,arena.warning},{ux.charge,arena.charge},{bossTrack,arena.boss},{convoyHUD.root,arena.convoy},{convoyHUD.notice,arena.notice},{convoyHUD.raid,arena.raid},{convoyHUD.controls,arena.wing},{cue,arena.cue}}) do place(pair[1],pair[2]) end
    require(script.Parent.ConvoyHUD).arrange(convoyHUD,arena.grid,arena.convoy.h)
    local goalY=l.viewport.y+3
    place(ux.goal,{x=l.margin,y=goalY,w=math.floor(l.usable*.72),h=compact and 38 or 48})
    place(ux.guide,{x=l.margin+math.floor(l.usable*.72)+4,y=goalY,w=l.usable-math.floor(l.usable*.72)-4,h=compact and 38 or 48})
    fixed(warning,compact and 16 or 22,true);fixed(cue,compact and 14 or 17,true)
    for _,b in ipairs({musicButton,fxButton}) do b.ZIndex=1 end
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
    layoutBack(l)
    return l,arena
end
Fit.changed(root,function()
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
local desc=text(descBox,UDim2.fromOffset(0,0),UDim2.new(1,-8,0,0),"Loading...",16,C.white)
desc.ZIndex=7;desc.AutomaticSize=Enum.AutomaticSize.Y;desc.TextYAlignment=Enum.TextYAlignment.Top
Typography.fixed(desc,16)
local previousDescription=desc.Text
desc:GetPropertyChangedSignal("Text"):Connect(function()
    if desc.Text~=previousDescription then descBox.CanvasPosition=Vector2.new(0,0);previousDescription=desc.Text end
end)
local function descriptionLayout()
    Typography.fixed(desc,Fit.height(root)<500 and 14 or 16)
end
Fit.changed(root,descriptionLayout);descriptionLayout()
local resultScroll=new("ScrollingFrame",overlay,{Position=UDim2.fromScale(.05,.29),Size=UDim2.fromScale(.90,.43),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=4,ScrollBarImageColor3=C.muted,ZIndex=7,Visible=false})
local resultContent=new("Frame",resultScroll,{Position=UDim2.fromOffset(2,2),Size=UDim2.new(1,-12,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,ZIndex=7})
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
    local body=text(row,UDim2.new(),UDim2.new(1,0,0,0),note,16,C.white);body.ZIndex=8;body.AutomaticSize=Enum.AutomaticSize.Y;body.LayoutOrder=2;body.Visible=note~="";Typography.fixed(body,16)
end
local function fmt(n) return tostring(math.floor((n or 0)+.5)) end
local function showResults(r,page,profile,settled,practice,simulator,width)
    local key=tostring(width)..":"..tostring(r.t)..":"..tostring(r.destroyed)..":"..page..":"..tostring(settled)..":"..tostring(practice)..":"..profile.cores
    if key==resultKey then return end
    resultKey=key;resultScroll.CanvasPosition=Vector2.zero
    for _,child in ipairs(resultContent:GetChildren()) do if child~=resultLayout then child:Destroy() end end
    local stats=r.results or Results.new()
    if page=="overview" then
        if r.firstFlight then
            if r.guideBeat=="ejection" then
                resultNote("The Harvester always wins this one","It's part of training. In a real run, you can beat it.",C.green)
            else
                resultNote("Want another go?","First Flight is in the Lounge, under Flight Simulator. You can also jump straight into a real run.",C.amber)
            end
        else
            local ship=r.personalShipId or r.shipId
            local paint=r.paint or (profile.styles or {})[ship] or "standard"
            if not r.paint and not Career.styleOwned(profile,paint,latest.premium,ship) then paint="standard" end
            require(script.Parent.RunCardView).draw(resultContent,r,width,simulator,paint,(r.identity or profile.identity or {}).decal or "none")
        end
        if settled then
            local goal=Progression.next(profile,Campaign,Meta)
            local detail=goal.description..(goal.cost and (" Costs "..goal.cost.." Cores") or "")
            if not string.match(detail,"[%.!]$") then detail..="." end
            if goal.tab=="upgrades" then detail..=" Buy it in the Hangar." end
            resultNote("Next: "..goal.title,detail,C.green)
        end
        resultRow("Damage dealt",fmt(stats.totalDealt),nil,C.amber)
        resultRow("Damage taken",fmt(stats.totalTaken),nil,C.red)
        resultRow("Hull damage",fmt(stats.hullLost),nil,C.red)
        resultRow("Shield damage",fmt(stats.shieldLost),nil,C.cyan)
        resultRow("Damage prevented",fmt(r.prevented),nil,C.green)
        resultRow("Beams stopped",fmt(r.beamsCancelled),nil,C.cyan)
        resultRow("Abilities used",fmt(stats.abilityUses),nil,C.purple)
        resultRow("Critical hits",fmt(r.critCount),nil,C.amber)
        resultRow("Damage to mines",fmt(stats.projectileDamage),nil,C.green)
        if r.firstFlight then resultRow("Time",string.format("%d:%02d",math.floor(r.t/60),math.floor(r.t%60)),nil,C.cyan) end
        if #r.routeHistory>0 then for i,id in ipairs(r.routeHistory) do resultRow("World "..(i+1),Run.Expeditions.Specs[id].name,nil,C.cyan) end end
        if r.mode=="endless" then resultRow("Endless sectors cleared",tostring(r.endlessCleared),nil,C.green) elseif r.mode=="archive" then resultRow("Archive",r.archiveWon and "CLEARED" or "NOT CLEARED",nil,C.amber);resultRow("Campaign Cores",tostring(r.campaignPayout),nil,C.green) end
        local worst=Results.rows(stats.taken)[1]
        if worst and not r.win and not r.firstFlight then
            resultNote("What hurt you most: "..(Results.TakenNames[worst.id] or worst.id),fmt(worst.value/math.max(stats.totalTaken,.001)*100).."% of the damage you took. "..(Results.Tips[worst.id] or Results.Tips.unknown),C.red)
        end
    elseif page=="dealt" or page=="taken" then
        local total=page=="dealt" and stats.totalDealt or stats.totalTaken
        local color=page=="dealt" and C.amber or C.red
        local rows=Results.rows(page=="dealt" and stats.dealt or stats.taken)
        if #rows==0 then resultNote("Nothing yet",page=="dealt" and "You haven't dealt any damage." or "You haven't taken any damage.",color) end
        for _,row in ipairs(rows) do
            local label=page=="taken" and (Results.TakenNames[row.id] or row.id) or Results.name(row.id,Catalog,Build)
            resultRow(label,fmt(row.value).." · "..fmt(row.value/math.max(total,.001)*100).."%",row.value/math.max(total,.001),color)
        end
        if page=="taken" then
            resultNote("By enemy","",C.red)
            for _,row in ipairs(Results.rows(stats.takenSources)) do
                resultRow(Results.enemyName(row.id,Campaign),fmt(row.value),row.value/math.max(total,.001),C.red)
            end
        end
    else
        for _,id in ipairs(Build.WeaponOrder) do
            if r.weaponRanks[id] then resultRow(Build.Weapons[id].name,"Rank "..r.weaponRanks[id],nil,C.amber) end
        end
        for _,id in ipairs(r.slots) do resultRow(Catalog.ById[id].name,"Rank "..r.abilityRanks[id],nil,C.purple) end
        for _,row in ipairs(Results.rows(r.systemRanks)) do local spec=Run.Passives.Specs[row.id];resultRow(spec and spec.name or row.id,"Rank "..row.value,nil,C.cyan) end
        for _,spec in ipairs(Build.Synergies) do if r.synergies[spec.id] then resultRow(spec.name,"ACTIVE",nil,C.green) end end
        for _,spec in ipairs(Build.Links) do if r.links[spec.id] then resultRow(spec.name,"ACTIVE",nil,C.green) end end
        local function part(id) local p=Run.Passives.Specs[id];return p and p.name or Results.name(id,Catalog,Build) end
        for _,id in ipairs(Engines.Order) do
            local tier=r.engineTiers[id] or 0
            local spec=Engines.Specs[id]
            if tier>0 then resultRow(spec.name,"Tier "..tier.." · "..fmt(r.engineProcs[id]).." uses",nil,C.green)
            elseif r.phase=="paused" then
                local third={}
                for _,key in ipairs(spec.third and {spec.third} or spec.thirdAny or {}) do table.insert(third,part(key)) end
                resultNote(spec.name,"Needs "..part(spec.primary).." + "..part(spec.secondary).." + "..table.concat(third," or "),C.muted)
            end
        end
        for _,id in ipairs(Build.WeaponOrder) do
            for _,spec in ipairs(Arsenal.Evolutions[id]) do if r.evolutions[id]==spec.id then resultRow(spec.name,"EVOLUTION",nil,C.amber) end end
        end
        for id in pairs(r.prototypes) do if Choices.Prototypes[id] then resultRow(Choices.Prototypes[id].name,"PROTOTYPE",nil,C.purple) end end
        if r.mutation then resultRow(Arsenal.Mutations[r.mutation].name,"MUTATION",nil,C.purple) end
        if r.artifactId~="standard" then resultRow(Choices.Artifacts[r.artifactId].name,"ARTIFACT",nil,C.green) end
        for _,row in ipairs(Results.rows(stats.casts)) do resultRow(Results.name(row.id,Catalog,Build),fmt(row.value).." uses",nil,C.cyan) end
    end
end
local choices={}
local callbacks={}
local scrollCards=false
local cardKey=nil
local choiceScroll=new("ScrollingFrame",overlay,{Position=UDim2.new(.05,0,0,96),Size=UDim2.new(.90,0,1,-150),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=6,ScrollBarImageColor3=C.muted,ClipsDescendants=true,Visible=false,ZIndex=6})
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
-- Every upgrade in a Hangar group is on one page.
local shop={}
for i=1,14 do
    local index="shop"..i
    local b=button(choiceScroll,UDim2.new(),UDim2.fromOffset(200,80),"",function() if callbacks[index] then callbacks[index]() end end)
    b.ZIndex=6;b.Visible=false;shop[i]=b
end
local groupButtons={}
for i,name in ipairs(Meta.Groups) do
    local index=i
    local b=button(overlay,UDim2.fromScale(.035+(i-1)*.187,.18),UDim2.fromScale(.18,.09),string.upper(name),function() groupIndex=index; if latest then draw(latest) end end,C.amber)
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
local castId=0
local hitId=0
local beamEvent=0
local beamPeak=0
local beamTint=C.red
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
            if objects==enemies then FX.sparks(shockwaves,obj.x,obj.z,Color3.fromRGB(255,214,150),3,8) end
        end
        obj.hp=v.hp; obj.maxHp=v.maxHp; obj.incoming=v.incoming; obj.protected=v.protected; obj.rivalMine=v.rivalMine; obj.fuse=v.fuse
        obj.targetX=v.x; obj.targetZ=v.z
    end
    for id,obj in pairs(objects) do
        if not alive[id] then if not (removed and removed(obj,id)) then obj.instance:Destroy() end; objects[id]=nil end
    end
end
local function clearObjects(objects)
    for id,obj in pairs(objects) do obj.instance:Destroy(); objects[id]=nil end
end
local function setCard(b,i,label,fn,info)
    b.Visible=label~=nil
    b.BackgroundColor3=C.panel;b.TextColor3=C.white;b.Text=label or ""
    UX.card(b,label,scrollCards,info)
    callbacks[i]=fn
    b.Active=fn~=nil; b.AutoButtonColor=fn~=nil
    if info then b:FindFirstChildOfClass("UIStroke").Color=info.locked and C.line or info.color end
end
local function setChoice(i,label,fn,info) setCard(choices[i],i,label,fn,info) end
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
    if r and r.phase~="ended" and oldRun and oldRun.phase=="ended" then
        -- "Play again" goes straight from the results into a new fight.
        oldRun=nil;presentation:clear();FX.clear(shockwaves)
        clearObjects(enemies);clearObjects(bullets);clearObjects(friendlyShots);clearObjects(mines);clearObjects(capturedShips)
    end
    reduced=s.profile.settings and s.profile.settings.reduced==true or false
    presentation:observe(s,oldRun)
    Autopilot.observe(autopilot,r)
    UX.goal(ux,Progression.next(s.profile,Campaign,Meta),not r and not s.suspended and not s.blocked and hangarTab=="fleet" and not s.loading,s.profile.firstFlightSeen)
    UX.combat(ux,r)
    require(script.Parent.ConvoyHUD).draw(convoyHUD,r,s.blocked or s.unsavedStart)
    -- Responsive arena overlays and flight sidebars are reapplied on phase changes.
    local foot,arena=layoutFlight()
    if not foot then foot=FlightLayout.screen(640,480,r~=nil);arena=FlightLayout.arena(foot,false) end
    convoyHUD.notice.Visible=convoyHUD.notice.Visible and arena.roomForNotice
    convoyHUD.raid.Visible=convoyHUD.raid.Visible and arena.roomForRaid
    ux.pause.Visible=r~=nil and r.phase=="combat" and not s.blocked and not s.unsavedStart
    ux.pause.Text=r and r.coop and (leaveAt>0 and os.clock()-leaveAt<3 and "Confirm leave" or "Leave convoy") or r and r.firstFlight and "Skip intro" or "Pause"
    local stage=r and Run.stage(r) or Campaign.Worlds[1]
    if r and oldRun and (r.world~=oldRun.world or r.mode~=oldRun.mode or r.endlessDepth~=oldRun.endlessDepth) then UX.beginWarp(ux,Run.Expeditions.Specs[r.destination] and Run.Expeditions.Specs[r.destination].name or stage.name) end
    local preview=Campaign.ShipOrder[fleetIndex]
    if not r and hangarTab~="fleet" then preview=s.selectedShip or "vanguard" end
    local shipId=r and r.shipId or preview
    environment(r and (r.mode=="archive" and 5 or Run.Continuation.Endless.on(r) and Run.Continuation.Endless.area(r.endlessDepth).scene or r.world) or 1,r and r.destination)
    if displayedShip~=shipId then
        own:Destroy(); displayedShip=shipId; own=ship("player")
    end
    local livery=r and r.paint or (s.profile.styles or {})[shipId] or "standard"
    if not (r and r.coop and r.paint) and not Career.styleOwned(s.profile,livery,s.premium,shipId) then livery="standard" end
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
                local l=text(Fit.sign(g,root),UDim2.fromScale(0,0),UDim2.fromScale(1,1),string.upper(m.role),12,C.green);l.TextXAlignment=Enum.TextXAlignment.Center;l.BackgroundColor3=C.bg;l.BackgroundTransparency=.08;l.TextWrapped=false;l.TextTruncate=Enum.TextTruncate.AtEnd
            end
            autopilot.wings[model]=Vector3.new(m.x,.15,m.z-12)
        end
    end
    for id,model in pairs(convoyModels) do if not visibleWings[id] then model:Destroy();convoyModels[id]=nil end end
    scrollCards=not s.blocked and not s.unsavedStart and ((r and FlightLayout.cards(r) and not (r.coop and not r.coopCaptain)) or (not r and not s.suspended and hangarTab=="upgrades"))==true
    choiceScroll.Visible=scrollCards
    local previewing=not r and not s.suspended and not s.blocked and hangarTab=="fleet"
    local desiredScale=previewing and 1.65 or 1
    if math.abs(own:GetScale()-desiredScale)>.01 then own:ScaleTo(desiredScale) end
    local hangarVisible=not r and not s.suspended and not s.blocked
    fleetTab.Visible=hangarVisible;pilotTab.Visible=hangarVisible;upgradeTab.Visible=hangarVisible;rivalTab.Visible=hangarVisible;artifactTab.Visible=hangarVisible
    artifactTab.TextColor3=hangarTab=="artifacts" and C.green or C.muted
    rivalTab.TextColor3=hangarTab=="rivals" and C.red or C.muted
    portrait.Visible=false
    viewport.Visible=r~=nil or hangarTab=="fleet" -- the ship viewer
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
    for i,b in ipairs(shop) do if b.Visible then setCard(b,"shop"..i,nil,nil) end end
    if not r or r.phase~="draft" or not oldRun or oldRun.phase~="draft" or oldRun.level~=r.level or oldRun.banishes~=r.banishes then removeMode=false end
    for i,b in ipairs(choices) do
        if scrollCards then
            if b.Parent~=choiceScroll then b.Parent=choiceScroll end
        else
            if b.Parent~=overlay then b.Parent=overlay end
            b.Position=UDim2.fromScale(.05,.33+(i-1)*.155);b.Size=UDim2.fromScale(.90,.13)
        end
    end
    core.Text=string.format("CORES %d",s.profile.cores)
    UX.tabs({fleetTab,pilotTab,upgradeTab,rivalTab,artifactTab},hangarTab,C)
    overlay.BackgroundColor3=C.panel:Lerp(C.bg,.62)
    header.Text="STAR / RUN"
    header.TextColor3=r and Color3.fromRGB(stage.color[1],stage.color[2],stage.color[3]) or C.cyan
    detail.Text=s.practice and "Practice: nothing is saved" or ("Best: World "..(s.profile.stats.maxWorld or 0).."/4")
    if r then
        -- One short title for every screen size; the meter below shows the world number.
        if s.simulator then header.Text="SIMULATOR";header.TextColor3=C.purple
        elseif r.firstFlight then header.Text="FIRST FLIGHT"
        elseif r.dailyDay then header.Text="DAILY";header.TextColor3=C.amber
        elseif r.coop then header.Text="CONVOY";header.TextColor3=C.green
        elseif r.mode=="archive" then header.Text="SILENT ARCHIVE"
        elseif r.mode=="endless" then header.Text="ENDLESS"
        elseif r.difficulty~="normal" then header.Text=string.upper(r.difficulty)
        else header.Text=stage.name end
        detail.Text="LV "..r.level.."  ·  "..string.format("%02d:%02d",math.floor(r.worldT/60),math.floor(r.worldT%60)).."  ·  "..(r.dailyDay and r.dailyScore.." PTS" or r.destroyed.." kills")
    end
    hullTrack.Visible=r~=nil; shieldTrack.Visible=r~=nil
    for _,b in ipairs(activeButtons) do b.Visible=r~=nil and r.phase=="combat" and not r.coopDowned and not s.blocked and not s.unsavedStart end
    xp.Visible=r~=nil and r.phase=="combat";worldText.Visible=xp.Visible
    ux.xp.Visible=xp.Visible
    linkText.Visible=r~=nil
    overlay.Visible=s.blocked or s.unsavedStart or not r or (r.phase~="combat" and r.phase~="ejection")
    warning.Text=""
    cue.Text="";cue.TextColor3=C.cyan
    bossTrack.Visible=false
    if r then
        if r.phase=="combat" and r.pilotProc>0 and (not oldRun or oldRun.pilotProc~=r.pilotProc) then FX.cast(shockwaves,autopilot.x,autopilot.z,C.purple) end
        if r.phase=="combat" and r.arsenalProc>0 and (not oldRun or oldRun.arsenalProc~=r.arsenalProc) then FX.cast(shockwaves,autopilot.x,autopilot.z,C.amber) end
        if not oldRun then lastDestroyEvent=0; lastShieldBreak=0; FX.clear(shockwaves); engineCueUntil=0; engineCue=""; castId=0; hitId=0; beamEvent=0; counterCueUntil=0; counterCue=""; bossIntro=0; lastWeaponEvent=0 end

        if r.engineSerial>0 and (not oldRun or oldRun.engineSerial~=r.engineSerial) then
            local spec=Engines.Specs[r.lastEngine]
            if spec then
                engineCue=string.upper(spec.name)..(r.engineOnline and (" TIER "..r.engineTiers[r.lastEngine]) or "")
                engineCueUntil=visualTime+2
                FX.cast(shockwaves,autopilot.x,autopilot.z,C.green,"support")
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
        xp.Text=r.mode=="archive" and "No XP" or (r.draftFlow and r.xp>=r.need and "Upgrade ready" or string.format("XP %d/%d",r.xp,r.need))
        worldText.Text=r.mode=="archive" and "Archive" or r.boss and "Boss" or r.mode=="endless" and ("Endless "..r.endlessDepth) or ("World "..r.world.."/4")
        if r.firstFlight then xp.Text="Training";worldText.Text=math.min(7,r.guideStage or 0).."/7" end
        local statuses={}
        for _,id in ipairs({"ion","corrosion","disrupt","heat","gravity"}) do
            if (r.statuses[id] or 0)>0 then table.insert(statuses,string.upper(id).." "..math.ceil(r.statuses[id]).."s") end
        end
        local pilotStatus=r.engineerTurret>0 and "TURRET ACTIVE" or (r.hunterMarkTime>0 and "HUNTER MARK" or "")
        -- Only news belongs over the battle; the full build is on the pause screen.
        linkText.Text=#statuses>0 and table.concat(statuses,"  ·  ") or visualTime<engineCueUntil and engineCue or pilotStatus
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
                if foot.side or (r.coop and not r.coopCaptain) then b.Visible=false end
                abilityNames[i].Text="Empty";abilityNames[i].TextColor3=C.muted
                abilityStates[i].Text="";abilityStates[i].TextColor3=C.muted;b.BackgroundColor3=C.panel
                b:FindFirstChildOfClass("UIStroke").Color=C.line
                b.Active=false
                cooldownBars[i].Size=UDim2.fromScale(0,1)
            end
        end
        if r.beamEvent~=beamEvent then
            beamEvent=r.beamEvent
            if oldRun then FX.resolveBeam(shockwaves,r.lastBeam=="fired",r.beamOutcome=="blocked",beamTint) end
            if oldRun and (not r.coop or r.coopCaptain or r.lastBeam=="cancelled") then
                local outcome,success=Look.counterOutcome(r)
                counterCue=outcome or "";counterSuccess=success;counterCueUntil=visualTime+2.6
                if success then
                    counterCue=Look.successText(r)
                    Audio.play(audio,{key="card",group="ui",gain=.38,pitch=1.35,priority=5})
                end
            end
        end
        if r.phase=="combat" then
            warning.Text=r.beam>0 and string.format("BEAM CHARGING  %.1fs",r.beam) or (r.boss and string.upper(stage.bossName) or "")
            if r.mode=="archive" and r.boss then
                warning.Text=r.beam>0 and string.format("USE ANY ABILITY  %.1fs",r.beam) or (r.archiveExposed and "CORE EXPOSED" or "CORE SEALED")
                cue.Text="Phase "..r.bossPhase.." of 3"..((r.beam>0 or r.archiveExposed) and "" or string.format(" · Next attack in %.1fs",r.archiveNext))
                cue.TextColor3=r.archiveExposed and C.green or C.amber
            elseif r.firstFlight and r.guideBeat=="harvester" then cue.Text="Too strong for now. Ejecting...";cue.TextColor3=C.amber
            elseif r.beam>0 then
                if r.firstFlight and table.find(r.slots,"aegis") then
                    cue.Text=r.guard>r.beam and "Aegis is up" or (r.cooldowns.aegis or 0)<=0 and "Tap Aegis now!" or "Aegis is recharging"
                else
                    local id,kind=Look.beamCounter(r)
                    local spec=id and Catalog.ById[id]
                    if spec then
                        cue.Text="Tap "..spec.name..(kind=="interrupt" and " to stop it" or kind=="block" and " to block it" or " at 1.5s")
                    else cue.Text=kind end
                end
            elseif not r.firstFlight and visualTime<counterCueUntil and counterCue~="" then
                cue.Text=counterCue;cue.TextColor3=counterSuccess and C.green or C.amber
            elseif r.firstFlight and r.guideDefenseAt and r.t-r.guideDefenseAt<3.2 then
                cue.Text=r.guideDefense=="blocked" and "Save Aegis for the big hits." or "That one hit you. Tap Aegis before the next one."
                cue.TextColor3=r.guideDefense=="blocked" and C.green or C.amber
            elseif Assist.lesson(r) then cue.Text=Assist.lesson(r)
            elseif r.firstFlight and r.guideWing and r.worldT>=25 and r.worldT<28 then cue.Text=r.guideWing
            elseif (r.launchBoost or 0)>0 and r.worldT<6 then cue.Text="Launch boost! Your guns fire twice as fast"
            elseif r.worldT<6 then local route=Run.Expeditions.Specs[r.destination];cue.Text=route and route.name or stage.description
            elseif r.mode=="campaign" and r.world==1 and r.worldT<24 then
                local escort=false
                for _,enemy in ipairs(r.enemies) do if enemy.formationName=="Gunship escort" and enemy.kind=="gunship" then escort=true;break end end
                if escort and not r.dailyDay and not r.coop then
                    cue.Text=table.find(r.slots,"flak") and "Tap Flak to clear the missiles" or table.find(r.slots,"aegis") and "Tap Aegis to block the missiles" or "Gunship ahead"
                elseif not r.firstFlight and (s.profile.stats.finishedRuns or 0)<3 then cue.Text="Guns fire on their own. You tap abilities." end
            elseif r.worldT<stage.bossAt and r.worldT>=stage.bossAt-6 then cue.Text="Boss incoming"
            elseif r.boss and r.bossCue and r.bossCue~="" then
                cue.Text=((r.world>=3 or r.ascent) and ("Phase "..r.bossPhase.." · ") or "")..r.bossCue
            elseif r.boss and r.world>1 then
                for _,e in ipairs(r.enemies) do if e.kind=="module" then cue.Text="Break its parts to weaken it"; break end end
            end
        end
        if r.mode=="campaign" and r.world>=2 and r.signalStatus~="" then
            if r.signalStatus=="cast" then linkText.Text=(r.signalWindow and "USE AN ABILITY NOW" or "WAIT").." · "..math.ceil(r.signalRemaining).."s";linkText.TextColor3=r.signalWindow and C.green or C.amber
            elseif r.signalStatus=="courier" then linkText.Text="DESTROY THE MARKED SHIP · "..math.ceil(r.signalRemaining).."s";linkText.TextColor3=C.amber
            elseif r.signalStatus=="received" then linkText.Text="SIGNAL FOUND · "..r.signalCount.."/2";linkText.TextColor3=C.green end
        end
        if r.phase=="ejection" then
            warning.Text="EJECTING";warning.TextColor3=C.amber;cue.Text="Heading back to the Starport"
            if not oldRun or oldRun.phase~="ejection" then
                ux.ejectProgress=0;FX.explode(shockwaves,autopilot.x,autopilot.z,2.4,C.amber,own:Clone(),"boss")
            end
        end
        if r.shieldBreakId>lastShieldBreak then
            lastShieldBreak=r.shieldBreakId; FX.shieldBreak(shockwaves,autopilot.x,autopilot.z)
        end
        if r.hitId~=hitId then
            hitId=r.hitId
            if oldRun then FX.hit(shockwaves,r.lastHit,autopilot.x,autopilot.z) end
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
        if r.castId~=castId then
            castId=r.castId
            local spec=Catalog.ById[r.lastCast]
            local color=spec and (spec.fusion and C.purple or roleColors[spec.role]) or C.cyan
            local wide=r.lastCast=="nova" or r.lastCast=="overload" or r.lastCast=="emp" or (spec and spec.fusion~=nil and spec.fusion~=false)
            if oldRun then
                FX.cast(shockwaves,autopilot.x,autopilot.z,color,spec and spec.role,wide)
                if r.lastCast=="strike" or r.lastCast=="siphon" or r.lastCast=="railstorm" or r.lastCast=="scrap_converter" then
                    FX.ray(shockwaves,Vector3.new(autopilot.x,.8,autopilot.z-1),Vector3.new(r.castX,.8,r.castZ),.42,color,.36)
                    FX.sparks(shockwaves,r.castX,r.castZ,color,16,16)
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
        end,function(o,id) FX.hold(shockwaves,id,o);return true end) -- Held until destruction events decide which ones exploded.
        reconcile(capturedShips,r.allies,function(v)
            local m=ship(v.kind)
            m:ScaleTo(.77)
            for _,p in ipairs(m:GetDescendants()) do
                if p:IsA("BasePart") and p.Material==Enum.Material.Neon then p.Color=C.green end
            end
            local beacon=part(m,Vector3.new(.38,.22,1.5),C.green,CFrame.new(0,1.3,0),Enum.Material.Neon)
            beacon.Name="CapturedBeacon"
            local indicator=new("BillboardGui",beacon,{Size=UDim2.fromOffset(45,7),StudsOffset=Vector3.new(0,1,0),AlwaysOnTop=true})
            local rail=new("Frame",Fit.sign(indicator,root),{Size=UDim2.fromScale(1,1),BackgroundColor3=C.bg,BorderSizePixel=0})
            new("Frame",rail,{Name="AllyHealth",Size=UDim2.fromScale(1,1),BackgroundColor3=C.green,BorderSizePixel=0})
            return m
        end,function(o) FX.explode(shockwaves,o.x,o.z,1.1,C.green) end)
        for _,v in ipairs(r.allies) do
            local obj=capturedShips[v.id]
            local bar=obj and obj.instance:FindFirstChild("AllyHealth",true)
            if bar then bar.Size=UDim2.fromScale(math.clamp(v.hp/v.maxHp,0,1),1) end
        end
        reconcile(bullets,r.bullets,function(v)
            local spec=Look.projectile(v.rivalMine and "mine" or v.kind,"enemy",v.status,presentation.highContrast)
            local p=FX.shot(world,spec,v.rivalMine and "mine" or v.kind,true);p:PivotTo(CFrame.new(v.x,.52,v.z));return p
        end)
        reconcile(friendlyShots,r.friendly,function(v)
            local spec=Look.projectile(v.kind,"friendly",nil,presentation.highContrast)
            local p=FX.shot(world,spec,v.kind,false,FX.tier(v.kind=="seeker" and r.weaponRanks.seeker or 1));p:PivotTo(CFrame.new(v.x,.66,v.z));return p
        end) -- No explosion on timeout or disappearing projectile; destruction events own impacts.
        reconcile(mines,r.mines,function(v)
            local p=FX.shot(world,{size={.78,.32,.78},color={180,140,255}},"mine",false);p:PivotTo(CFrame.new(v.x,.5,v.z));return p
        end,function(o) FX.explode(shockwaves,o.targetX,o.targetZ,1.1,C.purple) end)
        for _,event in ipairs(r.destroyEvents or {}) do
            if event.id>lastDestroyEvent then
                if oldRun then FX.destroyed(shockwaves,event,event.heavy and C.amber or C.red,Campaign.isBoss(event.kind)) end
                lastDestroyEvent=event.id
            end
        end
        FX.release(shockwaves)
        if oldRun and oldRun.phase~="ended" and r.phase=="ended" and not r.win and r.hull<=0 then FX.lost(shockwaves,autopilot.x,autopilot.z,C.amber,own:Clone()) end
        -- Let the last explosion play before the next menu covers the arena.
        if FX.finishing(shockwaves) and not s.blocked and not s.unsavedStart then overlay.Visible=false;shockwaves.waiting=true end
        for _,event in ipairs(r.weaponEvents) do
            if event.id>lastWeaponEvent then
                if event.own then
                    local dx,dz=Autopilot.shift(autopilot,r)
                    event.x+=dx;event.z+=dz
                end
                FX.weapon(shockwaves,event,r.weaponRanks[event.kind] or (event.kind=="execution" and r.weaponRanks.pulse) or 5)
                lastWeaponEvent=event.id
            end
        end

        if s.blocked or s.unsavedStart then
            title.Text=s.blocked and "PLEASE REJOIN" or "GETTING READY";title.TextColor3=C.amber
            descBox.Size=UDim2.fromScale(.90,.32);desc.Text=s.busy and "" or s.message or ""
            for i=1,4 do setChoice(i,nil,nil) end
            setPrimary(not s.blocked and (s.busy and "SAVING..." or "TRY AGAIN") or nil,not s.blocked and not s.busy and function() action("retryCheckpoint") end or nil)
        elseif r.phase=="campaignChoice" or r.phase=="endlessChoice" then
            local endless=r.phase=="endlessChoice"
            title.Text=endless and "ENDLESS SECTOR "..r.endlessCleared.." CLEARED" or "YOU BEAT THE CAMPAIGN";title.TextColor3=C.green
            descBox.Size=UDim2.fromScale(.90,.17)
            desc.Text="Your "..(endless and r.cores or r.campaignPayout).." Cores are safe, even if you keep going and lose."
            local look,kind,sector=Career.nextEndless(s.profile,r.endlessCleared)
            local prize=look and " Clear sector "..sector.." for the "..look.." "..kind.."." or ""
            setChoice(1,endless and "KEEP GOING\nThe next sector is tougher."..prize or "PLAY ENDLESS\nEvery sector is tougher than the last."..prize,function() action("continueCampaign","endless") end)
            setChoice(2,not endless and (r.signalCount>=2 and "ENTER THE SILENT ARCHIVE\nA hidden boss. No XP or Cores." or "SILENT ARCHIVE LOCKED\nYou found "..r.signalCount.." of 2 signals.") or nil,not endless and r.signalCount>=2 and function() action("continueCampaign","archive") end or nil)
            -- Two lines of text need room on a phone, so the panel fills a short screen.
            if Fit.height(root)<500 then overlay.Position=UDim2.fromScale(.06,.04);overlay.Size=UDim2.fromScale(.88,.92) end
            for i=1,2 do choices[i].Position=UDim2.fromScale(.05,.32+(i-1)*.24);choices[i].Size=UDim2.fromScale(.90,.21) end
            setChoice(3,nil,nil);setChoice(4,nil,nil)
            setPrimary("FINISH WITH "..r.cores.." CORES",function() action("continueCampaign","finish") end)
        elseif r.phase=="signal" then
            title.Text=r.signalName;title.TextColor3=C.amber
            desc.Text="Catch two signals before the final boss to open a hidden area. You have "..r.signalCount.."."
            setChoice(1,"TUNE IN\nUse an ability when it says NOW. You have 52 seconds.",function() action("signal","cast") end)
            setChoice(2,"CHASE THE COURIER\nDestroy the marked ship within 24 seconds.",function() action("signal","courier") end)
            setChoice(3,nil,nil);setChoice(4,nil,nil)
            setPrimary("FLY ON",function() action("signal","ignore") end)
        elseif r.phase=="archiveIntro" then
            title.Text="THE SILENT ARCHIVE";title.TextColor3=C.amber
            descBox.Size=UDim2.fromScale(.90,.43);desc.Text="Destroy the guard ships first. When the Custodian charges an attack, use any ability to stop it and expose its core. It has three phases.\n\nWin to unlock the Custodian Core artifact. You won't earn XP or Cores here, but your "..r.campaignPayout.." Cores are safe."
            for i=1,4 do setChoice(i,nil,nil) end
            setPrimary("ENTER THE ARCHIVE",function() action("continueCampaign","enter") end)
        elseif r.phase=="paused" then
            title.Text="Paused";title.TextColor3=C.cyan
            local saveNote=s.message and s.message:find("failed",1,true) and "\n"..s.message or ""
            desc.Text=string.format("%s · Level %d · %s%s",stage.name,r.level,Campaign.Ships[r.shipId].name,saveNote)
            local m=FlightLayout.modal(Fit.width(root),Fit.height(root),"pause")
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
            setTool(2,s.simulator and "EXIT SIMULATOR" or s.practice and "NO SAVES" or "SAVE & EXIT",s.simulator and function() action("simExit") end or not s.practice and not s.busy and function() action("suspend") end or nil)
            setPrimary(s.busy and "Saving..." or "Resume",not s.busy and function() action("pause",false) end or nil)
            Typography.fixed(tools[1],18);Typography.set(tools[2],18,15);Typography.fixed(primary,22)
            primary.BackgroundColor3=s.busy and C.panel or C.cyan;primary.TextColor3=s.busy and C.white or C.bg
        elseif r.phase=="guide" then
            title.Text="Incoming beam"; title.TextColor3=C.cyan
            local guideLayout=FlightLayout.guide(Fit.width(root),Fit.height(root),true)
            place(overlay,guideLayout.panel);place(title,guideLayout.title);place(descBox,guideLayout.context)
            place(choices[1],guideLayout.choices[1]);place(choices[2],guideLayout.choices[2])
            place(primary,guideLayout.skip)
            desc.Text="Block this one with Aegis. Next time, tap the Aegis button yourself."
            setChoice(1,"Use Aegis",function() action("guide","aegis") end)
            setChoice(2,"Don't block",function() action("guide","continue") end)
            -- Training is the main path. Skip stays available but quiet.
            choices[1].BackgroundColor3=C.cyan;choices[1].TextColor3=C.bg
            setChoice(3,nil,nil);setChoice(4,nil,nil)
            setPrimary("Skip intro",function() action("skipFirstFlight") end)
        elseif r.phase=="merchant" then
            title.Text="BLACK MARKET"; title.TextColor3=C.amber
            descBox.Size=UDim2.fromScale(.90,.15)
            if r.merchantStep=="signal" then
                merchantPage=1; desc.Text="A trader wants to talk."
                setChoice(1,"SEE OFFERS",function() action("merchant","hail") end)
                for i=2,4 do setChoice(i,nil,nil) end
                setPrimary("FLY ON",function() action("merchant","leave") end)
            elseif r.merchantStep=="shop" then
                desc.Text="One deal per visit. You have "..r.merchantFunds.." Cores from this run."
                local pages=math.max(1,math.ceil(#r.merchantOffers/3)); merchantPage=math.clamp(merchantPage,1,pages)
                for i=1,3 do
                    local offer=r.merchantOffers[(merchantPage-1)*3+i]
                    choices[i].Position=UDim2.fromScale(.05,.30+(i-1)*.14); choices[i].Size=UDim2.fromScale(.90,.125)
                    setChoice(i,offer and (offer.name.."\n"..offer.description) or nil,offer and function() action("merchantPreview",offer.id) end or nil)
                    choices[i].TextColor3=C.white
                end
                setChoice(4,nil,nil)
                setTool(1,"< PAGE",merchantPage>1 and function() merchantPage-=1; draw(latest) end or nil)
                setTool(2,merchantPage.."/"..pages,nil)
                setTool(3,"PAGE >",merchantPage<pages and function() merchantPage+=1; draw(latest) end or nil)
                for i,b in ipairs(tools) do b.Position=UDim2.fromScale(.05+(i-1)*.305,.735); b.Size=UDim2.fromScale(.29,.10) end
                primary.Position=UDim2.fromScale(.05,.86); primary.Size=UDim2.fromScale(.90,.10)
                setPrimary("FLY ON",function() action("merchant","leave") end)
            elseif r.merchantStep=="confirm" then
                local offer=nil; for _,v in ipairs(r.merchantOffers) do if v.id==r.merchantSelected then offer=v; break end end
                desc.Text=offer and (offer.name.."\n"..offer.description) or "That offer is gone."
                setChoice(1,offer and ("COST: "..offer.cost) or nil,nil)
                local affordable=offer and (offer.id~="repair" or r.merchantFunds>=8) and (offer.id~="sell_hull" or r.maxHull>35)
                setChoice(2,affordable and "TRADE" or "YOU CAN'T AFFORD IT",affordable and function() action("merchant","accept") end or nil)
                setChoice(3,"BACK TO OFFERS",function() action("merchant","back") end)
                setPrimary("FLY ON",function() action("merchant","leave") end)
            else
                desc.Text=r.merchantReceipt.."\nIt lasts until this run ends."
                for i=1,4 do setChoice(i,nil,nil) end
                setPrimary("CONTINUE",function() action("merchant","leave") end)
            end
        elseif r.phase=="rivalIntro" or r.phase=="rivalVictory" then
            local spec=Rival.Traits[r.rival.trait]
            title.Text=r.phase=="rivalIntro" and "RIVAL SIGHTED!" or "RIVAL DEFEATED!"; title.TextColor3=r.phase=="rivalIntro" and C.red or C.green
            showPortrait(r.rival)
            descBox.Position=UDim2.fromScale(.05,.47); descBox.Size=UDim2.fromScale(.90,.30)
            desc.Text=r.rival.name.."\n"..(r.phase=="rivalIntro" and spec.name..": "..spec.counter or "Finish the run to add this win to your rivals list.").."\n"..Rival.flavor(r.rival)
            for i=1,4 do setChoice(i,nil,nil) end
            setPrimary("CONTINUE",function() action("continueRival") end)
        elseif r.phase=="fusionSwap" then
            local id=r.pendingSwap; local spec=Catalog.ById[id]
            title.Text="SWAP AN ABILITY"; title.TextColor3=C.purple
            desc.Text="Pick one to give up for "..spec.name..", which starts at rank 1 and can become part of a fusion."
            local targets=Drafts.swapTargets(r,id,Catalog)
            for i,slot in ipairs(targets) do
                choices[i].Position=UDim2.fromScale(.05,.33+(i-1)*.145); choices[i].Size=UDim2.fromScale(.90,.13)
                setChoice(i,"GIVE UP "..Catalog.ById[slot].name.." · Rank "..r.abilityRanks[slot],function() action("resolveSwap",slot) end)
                choices[i].TextColor3=C.white; choices[i]:FindFirstChildOfClass("UIStroke").Color=C.amber
            end
            for i=#targets+1,4 do setChoice(i,nil,nil) end
            setPrimary("BACK TO UPGRADES",function() action("resolveSwap","back") end)
        elseif r.phase=="fusionChoice" then
            local id=r.pendingFusion; local spec=Catalog.Fusions[id]
            title.Text=string.upper(spec.name); title.TextColor3=C.purple
            descBox.Size=UDim2.fromScale(.9,.24)
            desc.Text=Catalog.ById[spec.parts[1]].name.." + "..Catalog.ById[spec.parts[2]].name.."\nFuse them into one ability and free up a slot."
            choices[1].Position=UDim2.fromScale(.05,.42); choices[1].Size=UDim2.fromScale(.9,.18)
            choices[2].Position=UDim2.fromScale(.05,.63); choices[2].Size=UDim2.fromScale(.9,.13)
            setChoice(1,"FUSE INTO "..spec.name.."\n"..spec.description,function() action("resolveFusion","fuse") end)
            setChoice(2,"KEEP BOTH FOR THIS RUN",function() action("resolveFusion","keep") end)
            setChoice(3,nil,nil);setChoice(4,nil,nil)
            choices[1].TextColor3=C.white; choices[2].TextColor3=C.white
            choices[1]:FindFirstChildOfClass("UIStroke").Color=C.purple
            setPrimary(nil,nil)
        elseif r.phase=="draft" then
            local queued=r.queuedDrafts or 1
            title.Text=queued>1 and (queued.." UPGRADES READY") or ("LEVEL "..r.level)
            desc.Text=removeMode and "Pick one to remove from this run." or string.format("Pick an upgrade. %d/4 ability slots used.",#r.slots)
            if r.firstFlight then
                title.Text=r.guideBeat=="weapon" and "PICK A WEAPON" or "PICK AN UPGRADE"
                desc.Text=r.guideBeat=="weapon" and "It fires by itself." or "Make a weapon stronger or add a new one."
            end
            for i=1,4 do
                local id=r.offers[i]
                local found=nil
                for _,u in ipairs(Run.Upgrades) do if u.id==id then found=u; break end end
                local info=nil
                if found then
                    info={title=found.name,body=found.description,icon=UpgradeIcons.get(id,found.ability and Catalog.ById[id])}
                    if found.ability then
                        local rank=r.abilityRanks[id]
                        info.meta=rank and ("Rank "..rank.." → "..math.min(10,rank+3)) or found.fusion and "Fusion" or "New ability"
                        info.color=found.fusion and C.purple or roleColors[Catalog.ById[id].role]
                    elseif found.weapon then
                        local rank=r.weaponRanks[id]
                        info.meta=rank and ("Rank "..rank.." → "..math.min(10,rank+3)) or "New weapon"
                        info.color=FX.colors[id] or C.amber
                    else
                        local native=Passives.Specs[id]
                        local detail,milestone=Passives.cardText(r,found)
                        local before,after=r.systemRanks[id] or 0,Passives.nextRank(r,found)
                        if r.parityProgression and native then info.title=native.name end
                        info.meta=id=="repair" and "Use now" or ("Rank "..before.." → "..after)
                        info.body=detail;info.hint=milestone
                        info.color=native and (Passives.crossed(before,after,5) or Passives.crossed(before,after,10)) and C.amber or C.steel
                    end
                    local _,hint=Drafts.relevance(r,id,Build,Catalog,Passives,Engines)
                    if #Drafts.swapTargets(r,id,Catalog)>0 then info.meta="Swap";info.body=found.description end
                    if r.firstFlight then hint=({arc="Good against groups",seeker="Good against tough ships",lance="Good against ships in a line",pulse="Fast, steady fire"})[id] or hint
                    else
                        local payoff=Look.cardPayoff(id,r,Catalog)
                        if r.abilityRanks[id] then hint=hint or payoff else hint=payoff or hint end
                        hint=hint or Engines.hint(r,id)
                    end
                    -- One line at the bottom: the most useful thing to know.
                    info.hint=info.hint or hint
                    if r.curatedOffer==id then info.hint=(r.firstFlight and "Recommended" or "Fits your build")..(info.hint and (" · "..info.hint) or "") end
                end
                setChoice(i,info and info.title,info and not (removeMode and id=="repair" and r.parityProgression) and function() action(removeMode and "banish" or "choose",{id=id,serial=r.draftSerial or 0}) end or nil,info)
            end
            setPrimary(nil,nil)
            -- Tools you have none of stay out of the way.
            local list={}
            if removeMode then list={{"Cancel",function() removeMode=false; draw(latest) end}}
            elseif r.firstFlight then list={{"Skip intro",function() action("skipFirstFlight") end}}
            else
                if r.rerolls>0 then table.insert(list,{"Reroll · "..r.rerolls,function() action("reroll",{serial=r.draftSerial or 0}) end}) end
                if r.banishes>0 then table.insert(list,{"Remove one · "..r.banishes,function() removeMode=true; draw(latest) end}) end
                if r.skips>0 then table.insert(list,{"Skip · "..r.skips,function() action("skip",{serial=r.draftSerial or 0}) end}) end
            end
            for i,v in ipairs(list) do setTool(i,v[1],v[2]) end
        elseif r.phase=="evolution" then
            local weapon=r.evolutionWeapon
            title.Text="WEAPON EVOLUTION"; title.TextColor3=C.purple
            desc.Text="Pick how your "..Build.Weapons[weapon].name.." evolves for this run."
            for i,spec in ipairs(Arsenal.Evolutions[weapon]) do
                local id=spec.id
                setChoice(i,spec.name,function() action("evolve",id) end,{title=spec.name,meta=spec.role,body=spec.description,icon=UpgradeIcons.get(weapon),color=C.purple})
            end
            setChoice(3,nil,nil); setChoice(4,nil,nil); setPrimary(nil,nil)
        elseif r.phase=="intermission" and #r.prototypeOffers>0 then
            title.Text="PROTOTYPE LAB"; title.TextColor3=C.purple
            desc.Text="Pick one for this run, or take 10 Cores."
            for i=1,3 do
                local id=r.prototypeOffers[i]; local spec=id and Choices.Prototypes[id]
                setChoice(i,spec and spec.name,spec and function() action("prototype",id) end or nil,spec and {title=spec.name,body=spec.description,icon=UpgradeIcons.get(id),color=C.purple})
            end
            setPrimary("TAKE 10 CORES",function() action("skipPrototype") end)
        elseif r.phase=="intermission" and #r.mutationOffers>0 then
            local nextStage=Campaign.Worlds[r.world+1]
            title.Text="MUTATION LAB"; title.TextColor3=C.amber
            desc.Text="One per run. Each costs hull or shield."
            for i=1,3 do
                local id=r.mutationOffers[i]
                local spec=id and Arsenal.Mutations[id]
                setChoice(i,spec and spec.name,spec and function() action("mutate",id) end or nil,spec and {title=spec.name,meta=Build.Weapons[spec.requires].name,body=spec.description,hint=spec.market_cost,icon=UpgradeIcons.get(spec.requires),color=FX.colors[spec.requires] or C.amber})
            end
            setTool(1,"LEAVE WITH CORES",function() action("retreat") end)
            setPrimary(r.expeditions and "SKIP" or ("SKIP TO "..nextStage.name),function() action(r.expeditions and "skipMutation" or "advance") end)
        elseif r.phase=="intermission" and r.expeditions then
            local nextStage=Campaign.Worlds[r.world+1]
            local chosen=Run.Expeditions.Specs[r.pendingDestination]
            title.Text=chosen and string.upper(chosen.name) or "PICK A ROUTE";title.TextColor3=C.cyan
            descBox.Size=chosen and UDim2.fromScale(.90,.40) or UDim2.fromScale(.90,.13)
            desc.Text=chosen and (chosen.benefit.."\n"..chosen.cost) or ("Your route only changes "..nextStage.name..".")
            for i=1,3 do
                local id=r.routeOffers[i];local spec=Run.Expeditions.Specs[id]
                if chosen then spec=nil end
                setChoice(i,spec and spec.name,spec and function() action("destination",id) end or nil,spec and {title=spec.name,body=spec.benefit,hint=spec.cost,icon=UpgradeIcons.get(id),color=Color3.fromRGB(table.unpack(spec.color))})
            end
            setTool(1,"LEAVE WITH CORES",function() action("retreat") end);tools[1].Position=UDim2.fromScale(.05,.79);tools[1].Size=UDim2.fromScale(.34,.15)
            primary.Position=UDim2.fromScale(.42,.79);primary.Size=UDim2.fromScale(.53,.15)
            setPrimary(chosen and ("JUMP TO "..nextStage.name) or nil,chosen and function() action("advance") end or nil)
        elseif r.phase=="intermission" then
            local nextStage=Campaign.Worlds[r.world+1]
            title.Text="WORLD "..r.stageClears.." CLEARED"; title.TextColor3=C.green
            desc.Text="You keep your build. The jump repairs "..math.floor(r.warpRepair*100+.5).."% of your hull and refills your shield."
            setChoice(1,"NEXT: "..nextStage.name.."\n"..nextStage.description,nil)
            setChoice(2,"LEAVE WITH CORES",function() action("retreat") end)
            setChoice(3,"World bonus: +"..r.worldBonus.." Cores",nil)
            for _,b in ipairs(choices) do b.TextColor3=C.white; b:FindFirstChildOfClass("UIStroke").Color=C.line end
            setPrimary("JUMP TO "..nextStage.name,function() action("advance") end)
        elseif r.phase=="ended" then
            title.Text=r.firstFlight and (r.guideBeat=="ejection" and "Training complete" or "Training ended") or (r.mode=="archive" and (r.archiveWon and "ARCHIVE CLEARED" or "ARCHIVE RUN OVER") or (r.mode=="endless" and "ENDLESS RUN OVER" or (r.win and "YOU BEAT THE CAMPAIGN" or "RUN OVER")))
            title.TextColor3=r.win and C.green or C.cyan
            if s.simulator then title.Text="SIMULATOR RUN OVER";title.TextColor3=C.purple
            elseif r.dailyDay then title.Text="DAILY · "..r.dailyScore.." POINTS";title.TextColor3=C.amber
            elseif r.coop then title.Text="CONVOY "..(r.win and "VICTORY" or "RUN OVER");title.TextColor3=C.green end
            local again=s.settled and not s.busy and not r.coop and not r.firstFlight
            local m=FlightLayout.modal(Fit.width(root),Fit.height(root),"results",again and 2 or 1)
            place(overlay,m.panel);place(title,m.title);place(descBox,m.context);place(resultScroll,m.list);place(primary,m.resume)
            desc.Text=r.reason.." · "..(r.firstFlight and "" or (r.mode=="endless" and (r.endlessCleared.." Endless sectors · ") or (r.stageClears.."/4 worlds · ")))..r.destroyed.." kills · +"..r.cores.." Cores\n"..(s.message or "")
            for i=1,4 do setChoice(i,nil,nil) end
            resultScroll.Visible=true;showResults(r,resultPage,s.profile,s.settled,s.practice or s.simulator,s.simulator,m.list.w-12)
            local tabs={{"overview","Summary"},{"dealt","Dealt"},{"taken","Taken"},{"build","Build"}}
            for i,v in ipairs(tabs) do
                local key,label=v[1],v[2]
                place(choices[i],m.tabs[i])
                setChoice(i,label,function() resultPage=key; draw(latest) end);Typography.fixed(choices[i],Fit.width(root)<480 and 15 or 18)
                choices[i].TextColor3=resultPage==key and C.bg or C.white
                choices[i].BackgroundColor3=resultPage==key and C.cyan or C.panel
                choices[i]:FindFirstChildOfClass("UIStroke").Color=resultPage==key and C.cyan or C.line
            end
            if s.busy then setPrimary("SAVING...",nil)
            elseif again then
                setPrimary("Play again",function() action("again") end)
                setTool(1,"Return to Starport",function() action("hangar") end);place(tools[1],m.leave)
            elseif s.settled then setPrimary("Return to Starport",function() action("hangar") end)
            else setPrimary("Try saving again",function() action("settle") end) end
            Typography.fixed(primary,20);if s.settled then primary.BackgroundColor3=C.cyan;primary.TextColor3=C.bg end
        end
    else
        FX.clear(shockwaves)
        clearObjects(enemies); clearObjects(bullets); clearObjects(friendlyShots); clearObjects(mines); clearObjects(capturedShips);
        if s.blocked or s.suspended then
            title.Text=s.blocked and "PLEASE REJOIN" or "SAVED RUN";title.TextColor3=s.blocked and C.amber or C.cyan
            descBox.Size=UDim2.fromScale(.90,.42)
            local f=s.suspended
            desc.Text=s.blocked and s.message or (f.stage.." · "..Campaign.Ships[f.shipId].name.."\nLevel "..f.level.." · "..string.format("%d:%02d",math.floor(f.t/60),math.floor(f.t%60)).."\n"..(s.message or ""))
            for i=1,4 do setChoice(i,nil,nil) end
            setPrimary(not s.blocked and "RESUME RUN" or nil,not s.blocked and not s.busy and function() action("resumeFlight") end or nil)
        elseif hangarTab=="fleet" then
            local spec=Campaign.Ships[preview]
            local owned=Campaign.owned(s.profile,preview)
            local chosen=s.selectedShip==preview
            local busy=s.loading or s.busy or s.pendingPurchase
            title.Text=string.format("%s · %s  %d/%d",spec.name,spec.role,fleetIndex,#Campaign.ShipOrder); title.TextColor3=Color3.fromRGB(spec.color[1],spec.color[2],spec.color[3])
            local loadout={}
            for _,id in ipairs(Build.WeaponOrder) do
                if spec.weapons[id] then table.insert(loadout,Build.Weapons[id].name..(spec.weapons[id]>1 and " (rank "..spec.weapons[id]..")" or "")) end
            end
            if preview=="haven" then table.insert(loadout,"Permanent drones") end
            desc.Text=string.format("%d hull · %d shield\nStarts with %s, %s\n%s",spec.hull,spec.shield,table.concat(loadout,", "),Catalog.ById[spec.signature].name,spec.description)
            choices[1].Position=UDim2.fromScale(.05,.48); choices[1].Size=UDim2.fromScale(.43,.14)
            choices[2].Position=UDim2.fromScale(.52,.48); choices[2].Size=UDim2.fromScale(.43,.14)
            choices[3].Position=UDim2.fromScale(.05,.65); choices[3].Size=UDim2.fromScale(.90,.12)
            setChoice(1,"< PREV",function() fleetIndex=(fleetIndex-2)%#Campaign.ShipOrder+1; draw(latest) end)
            setChoice(2,"NEXT >",function() fleetIndex=fleetIndex%#Campaign.ShipOrder+1; draw(latest) end)
            local canBuy=spec.cost and s.profile.cores>=spec.cost and not busy
            local progress=spec.stat and string.format("  (%d/%d)",math.min(spec.target,s.profile.stats[spec.stat] or 0),spec.target) or ""
            if owned then setChoice(3,chosen and "SELECTED" or "SELECT "..string.upper(spec.name),(not chosen and not busy) and function() action("selectShip",preview) end or nil)
            elseif spec.cost then setChoice(3,"BUY FOR "..spec.cost.." CORES",canBuy and function() action("buyShip",preview) end or nil)
            else setChoice(3,spec.unlock..progress,nil) end
            for _,b in ipairs(choices) do b.TextColor3=C.white; b:FindFirstChildOfClass("UIStroke").Color=C.line end
            if s.loading or s.busy then setPrimary("LOADING...",nil)
            elseif s.pendingPurchase then setPrimary("TRY SAVING AGAIN",function() action("retryPurchase") end)
            elseif owned then
                setPrimary(s.profile.firstFlightSeen and ("LAUNCH "..string.upper(spec.name)) or "START FIRST FLIGHT",function() action("launchShip",preview) end)
            else setPrimary("LOCKED",nil) end
        elseif hangarTab=="artifacts" then
            local id=Choices.ArtifactOrder[artifactIndex]; local spec=Choices.Artifacts[id]
            local owned=Choices.owned(s.profile,id); local selected=s.selectedArtifact==id
            local busy=s.loading or s.busy or s.pendingPurchase
            title.Text=spec.name; title.TextColor3=C.green

            descBox.Position=UDim2.fromScale(.05,.31); descBox.Size=UDim2.fromScale(.9,.18)
            desc.Text=spec.description..(owned and "" or "\nBeat the Last Custodian in the Silent Archive to unlock it.")
            choices[1].Position=UDim2.fromScale(.05,.50); choices[1].Size=UDim2.fromScale(.43,.11)
            choices[2].Position=UDim2.fromScale(.52,.50); choices[2].Size=UDim2.fromScale(.43,.11)
            choices[3].Position=UDim2.fromScale(.05,.65); choices[3].Size=UDim2.fromScale(.90,.12)
            setChoice(1,"< PREV",function() artifactIndex=(artifactIndex-2)%#Choices.ArtifactOrder+1; draw(latest) end)
            setChoice(2,"NEXT >",function() artifactIndex=artifactIndex%#Choices.ArtifactOrder+1; draw(latest) end)
            setChoice(3,owned and (selected and "SELECTED" or "SELECT") or "LOCKED",owned and not selected and not busy and function() action("selectArtifact",id) end or nil)
            for _,b in ipairs(choices) do b.TextColor3=C.white end
            setPrimary("BACK TO FLEET",function() hangarTab="fleet"; draw(latest) end)
        elseif hangarTab=="rivals" then
            local list={}
            if s.profile.rivalActive then table.insert(list,s.profile.rivalActive) end
            for i=#(s.profile.rivalArchive or {}),1,-1 do table.insert(list,s.profile.rivalArchive[i]) end
            rivalIndex=math.clamp(rivalIndex,1,math.max(1,#list))
            local entry=list[rivalIndex]
            title.Text="RIVALS"; title.TextColor3=C.red
            if entry then
                local active=s.profile.rivalActive and s.profile.rivalActive.id==entry.id
                title.Text=entry.name
                if rivalHistory then
                    local history=entry.history or {}
                    local lines={}
                    local outcomes={created="FIRST BEAT YOU",escaped="ESCAPED",defeated="BEAT YOU",retired="YOU WON"}
                    for i=#history,math.max(1,#history-4),-1 do
                        local row=history[i]
                        table.insert(lines,"Run "..row.run.." · World "..row.world.." · "..outcomes[row.outcome])
                    end
                    descBox.Position=UDim2.fromScale(.05,.155); descBox.Size=UDim2.fromScale(.9,.37)
                    desc.Text=(#lines>0 and table.concat(lines,"\n").."\n" or "").."Seen: "..entry.encounters.." · Escaped: "..entry.escapes.." · Beat you: "..entry.defeats
                else
                    showPortrait(entry)
                    descBox.Position=UDim2.fromScale(.05,.45); descBox.Size=UDim2.fromScale(.90,.22)
                    desc.Text=(active and "Still out there" or "You beat them").." · World "..entry.world.."\n"..Rival.Traits[entry.trait].name.." · Flies a ship like a "..string.gsub(Rival.combatKind(entry),"_"," ").."\n"..Rival.flavor(entry)
                end
                choices[1].Position=UDim2.fromScale(.05,.68); choices[1].Size=UDim2.fromScale(.23,.115)
                choices[2].Position=UDim2.fromScale(.72,.68); choices[2].Size=UDim2.fromScale(.23,.115)
                choices[3].Position=UDim2.fromScale(.29,.68); choices[3].Size=UDim2.fromScale(.42,.115)
                setChoice(1,"< PREV",#list>1 and function() rivalIndex=(rivalIndex-2)%#list+1; draw(latest) end or nil)
                setChoice(2,"NEXT >",#list>1 and function() rivalIndex=rivalIndex%#list+1; draw(latest) end or nil)
                setChoice(3,rivalHistory and "PORTRAIT" or "HISTORY",function() rivalHistory=not rivalHistory; draw(latest) end)
            else desc.Text="No rivals yet. The next enemy that takes you down might come back for more."; setChoice(1,nil,nil); setChoice(2,nil,nil); setChoice(3,nil,nil) end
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
            desc.Text=spec.description..(owned and "" or "\n"..(spec.unlock or "")..progress)
            choices[1].Position=UDim2.fromScale(.05,.50); choices[1].Size=UDim2.fromScale(.43,.11)
            choices[2].Position=UDim2.fromScale(.52,.50); choices[2].Size=UDim2.fromScale(.43,.11)
            choices[3].Position=UDim2.fromScale(.05,.65); choices[3].Size=UDim2.fromScale(.90,.12)
            setChoice(1,"< PREV",function() pilotIndex=(pilotIndex-2)%#Meta.PilotOrder+1; draw(latest) end)
            setChoice(2,"NEXT >",function() pilotIndex=pilotIndex%#Meta.PilotOrder+1; draw(latest) end)
            if owned then setChoice(3,selected and "SELECTED" or "SELECT",(not selected and not busy) and function() action("selectPilot",id) end or nil)
            elseif spec.purchase then setChoice(3,"BUY FOR "..spec.cost.." CORES",(not busy and s.profile.cores>=spec.cost) and function() action("buyPilot",id) end or nil)
            else setChoice(3,"LOCKED",nil) end
            for _,b in ipairs(choices) do b.TextColor3=C.white; b:FindFirstChildOfClass("UIStroke").Color=C.line end
            if s.loading or s.busy then setPrimary("LOADING...",nil)
            elseif s.pendingPurchase then setPrimary("TRY SAVING AGAIN",function() action("retryPurchase") end)
            else setPrimary("START RUN WITH "..string.upper(Meta.Pilots[s.selectedPilot or "rookie"].name:match("^[^ ]+")),function() action("launch") end) end
        else
            local group=Meta.Groups[groupIndex]
            local entries={}
            for _,u in ipairs(Meta.Hangar) do if u.group==group then table.insert(entries,u) end end
            for i,b in ipairs(groupButtons) do b.Visible=true; b.TextColor3=i==groupIndex and C.amber or C.muted end
            for i=1,4 do setChoice(i,nil,nil) end
            local goal=Progression.starter(s.profile,Meta)
            for i,u in ipairs(entries) do
                local id=u.id
                local rank=s.profile.hangar[id] or 0
                local price=Meta.price(id,rank)
                local can=not s.loading and not s.busy and not s.pendingPurchase and price~=nil and s.profile.cores>=price
                local footer=not price and "Maxed" or s.profile.cores<price and ("Costs "..price.." Cores · "..(price-s.profile.cores).." more to go") or (goal and goal.id==id and "Good first upgrade · " or "")..price.." Cores"
                setCard(shop[i],"shop"..i,u.name,can and function() action("buy",id) end or nil,{title=u.name,meta="Rank "..rank.." of "..u.max,body=u.description,hint=footer,icon=UpgradeIcons.get(id),color=C.amber,locked=not can})
                shop[i]:SetAttribute("Upgrade",id)
            end
        end
    end
    if r and r.phase=="draft" then title.TextColor3=C.cyan end
    if r and r.coop and not r.coopCaptain and r.phase~="combat" and r.phase~="ended" then
        title.Text="CAPTAIN IS PICKING";title.TextColor3=C.green
        desc.Text="Hang tight while the captain picks an upgrade or a route."
        for i=1,4 do setChoice(i,nil,nil) end
        for i=1,3 do setTool(i,nil,nil) end
        setPrimary("LEAVE WITHOUT CORES",function() action("coopExit") end)
    end
    if r and r.phase=="coopDeparture" then
        overlay.Visible=not presentation.formation
        title.Text="CONVOY LAUNCHING";title.TextColor3=C.green
        desc.Text=string.format("The fight starts in %.1fs. If a teammate goes down, you can rescue them once.",r.coopDepartureRemaining or 0)
        for i=1,4 do setChoice(i,nil,nil) end
        for i=1,3 do setTool(i,nil,nil) end
        setPrimary("LEAVE CONVOY",function() action("coopExit") end)
    end
    if scrollCards then
        if not r then
            title.Text=Meta.Groups[groupIndex].." upgrades · "..s.profile.cores.." Cores"
            descBox.Visible=false;setPrimary(nil,nil) -- Return to the port to fly.
            if s.pendingPurchase then setTool(1,s.busy and "Saving..." or "Try saving again",not s.busy and function() action("retryPurchase") end or nil) end
        end
        local count=0
        for _,b in ipairs(tools) do if b.Visible then count+=1 end end
        local between=r and r.phase=="intermission"
        if between then count=1 end
        local m=FlightLayout.modal(Fit.width(root),Fit.height(root),r and "draft" or "hangar",count)
        place(overlay,m.panel);place(title,m.title);place(choiceScroll,m.list)
        for i=1,count do place(tools[i],m.tools[i]) end
        if between and tools[1].Visible then
            -- Leaving ends the run, so it stays small and away from the main button.
            local t=m.tools[1];local side=math.floor(t.w*.34)
            place(tools[1],{x=t.x,y=t.y,w=side,h=t.h});place(primary,{x=t.x+side+8,y=t.y,w=t.w-side-8,h=t.h})
        elseif between then place(primary,m.tools[1]) end
        local key
        if r then
            place(descBox,m.context)
            key=r.phase..":"..r.level..":"..(r.draftSerial or 0)..":"..tostring(removeMode)..":"..table.concat(r.offers or {},",")..title.Text
        else
            for i,b in ipairs(groupButtons) do place(b,m.groups[i]);Typography.fixed(b,Fit.width(root)<480 and 14 or 16) end
            key="hangar:"..groupIndex
        end
        local starts=UX.arrange(choiceScroll,r and choices or shop,m.list.w,m.list.h,r and 130 or 220,r~=nil)
        if key~=cardKey then choiceScroll.CanvasPosition=Vector2.new(0,0);cardKey=key end
        if focusUpgrade and not r then
            for b,y in pairs(starts) do if b:GetAttribute("Upgrade")==focusUpgrade then choiceScroll.CanvasPosition=Vector2.new(0,math.max(0,y-2)) end end
            focusUpgrade=nil
        end
    else cardKey=nil end
    if r and (r.phase=="paused" or r.phase=="draft") then presentation:clear();ux.warp.left=0;ux.warp.panel.Visible=false end
    warning.BackgroundTransparency=warning.Text=="" and 1 or .28
    cue.BackgroundTransparency=cue.Text=="" and 1 or .28
    linkText.BackgroundTransparency=linkText.Text=="" and 1 or .28
    -- Flight readouts step aside for menus. Sound controls live on the pause
    -- screen, or beside the readouts in flights that cannot be paused.
    local live=r~=nil and not overlay.Visible
    local covered=r==nil and scrollCards and FlightLayout.modal(Fit.width(root),Fit.height(root),"hangar",0).covers
    core.Visible=r==nil and not covered;scrim.Visible=r~=nil and overlay.Visible
    infoPlate.Visible=live;healthPlate.Visible=live
    if r then
        header.Visible=live;detail.Visible=live;hullTrack.Visible=live;shieldTrack.Visible=live;linkText.Visible=live
        local pausedNow=r.phase=="paused" and overlay.Visible and not s.blocked and not s.unsavedStart
        local shown=pausedNow or (live and r.phase=="combat" and (r.coop or r.firstFlight)==true)
        musicButton.Visible=shown;fxButton.Visible=shown
        if pausedNow then
            local m=FlightLayout.modal(Fit.width(root),Fit.height(root),"pause")
            for i,b in ipairs({musicButton,fxButton}) do
                local t=m.tools[i+2];place(b,{x=m.panel.x+t.x,y=m.panel.y+t.y,w=t.w,h=t.h});b.ZIndex=8
            end
        end
    else
        detail.Visible=not covered;musicButton.Visible=not covered;fxButton.Visible=not covered
        if covered then for _,b in ipairs({fleetTab,pilotTab,upgradeTab,rivalTab,artifactTab}) do b.Visible=false end end
        layoutBack()
    end
    presentation:focus(r,choices,primary,activeButtons)
    oldRun=r
    if starport then starport:update(s) end
end
local StarportClient=require(script.Parent:WaitForChild("StarportClient"))
starport=StarportClient.new(root,function(tab,key)
    if tab=="fleet" then fleetIndex=table.find(Campaign.ShipOrder,key or latest.selectedShip) or 1
    elseif tab=="pilots" and key then pilotIndex=table.find(Meta.PilotOrder,key) or 1
    elseif tab=="artifacts" and key then artifactIndex=table.find(Choices.ArtifactOrder,key) or 1
    elseif tab=="upgrades" and key then groupIndex=Progression.upgradeLocation(Meta,key);focusUpgrade=key
    elseif tab=="rivals" then rivalIndex=1
    elseif tab=="recovery" then tab="fleet" end
    hangarTab=tab;draw(latest)
end,function(name,arg) if not qaActive then remote:FireServer(name,arg) end end,function(group,cycle)
    if cycle then Audio.cycle(audio,group);musicButton.Text=audioCaption("music");fxButton.Text=audioCaption("effects") end
    return Audio.label(audio,group)
end,function(key,gain,pitch) Audio.play(audio,{key=key,group="ui",gain=gain,pitch=pitch,priority=3}) end)
starport.menuChanged=function() layoutBack() end
for i=1,4 do setChoice(i,nil,nil) end
setPrimary("LOADING...",nil)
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
        groupIndex=1;resultKey=nil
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
                local parentSize=gui.AbsoluteSize/Fit.of(gui)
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
    if digit and latest.run.phase=="draft" and overlay.Visible and not (latest.run.coop and not latest.run.coopCaptain) then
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
    shockwaves.low=presentation.low;shockwaves.reduced=reduced;shockwaves.quiet=r~=nil and r.phase=="combat" and r.beam>0
    FX.tick(shockwaves,dt)
    if shockwaves.waiting and not FX.finishing(shockwaves) then shockwaves.waiting=nil;presentation.focusPhase=nil;if latest then draw(latest) end;r=latest and latest.run end
    camera.CFrame=cameraBase+FX.offset(shockwaves)
    arenaEdge.Transparency=1-.85*math.clamp(shockwaves.pulse,0,1)
    UX.tickWarp(ux,dt)
    local combat=r and r.phase=="combat"
    Autopilot.tick(autopilot,dt,combat==true,r~=nil and r.beam>0,reduced)
    if combat and not presentation.low then
        -- Near stars and rocks slide past a little faster when the ship turns.
        for i,v in ipairs(stars) do
            if v.part.Transparency<1 then
                v.z+=v.speed*dt
                if v.z>30 then v.z=-43 end
                v.part.Position=Vector3.new(v.x-autopilot.x*(.05+.05*(i%3)),v.y,v.z)
            end
        end
        for _,v in ipairs(debris) do
            v.z+=v.speed*dt; v.angle+=v.spin*dt
            if v.z>32 then v.z=-44 end
            v.part.CFrame=CFrame.new(v.x-autopilot.x*.22,-4,v.z)*CFrame.Angles(v.angle*.3,v.angle,v.angle*.4)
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
    local previewing=not r and hangarTab=="fleet"
    if r and r.phase=="ejection" then
        own:PivotTo(hiddenPose)
        local target=math.clamp(1-(r.ejectionRemaining or 0)/2.4,0,1)
        ux.ejectProgress=(ux.ejectProgress or 0)+(target-(ux.ejectProgress or 0))*(1-math.exp(-dt*12))
        local f=ux.ejectProgress;ux.pod:PivotTo(CFrame.new(autopilot.x+13*f,.5+f*1.4,autopilot.z+5*f)*CFrame.Angles(0,-1.2,-.25*f))
    else
        ux.pod:PivotTo(hiddenPose)
        own:PivotTo((presentation.formation or (r and r.phase=="ended" and (r.firstFlight or r.hull<=0))) and hiddenPose or (previewing and CFrame.new(0,.3,-13.8)*CFrame.Angles(0,visualTime*.34,0) or CFrame.new(autopilot.x,math.sin(visualTime*3)*.1,autopilot.z)*CFrame.Angles(0,autopilot.heading,autopilot.bank+math.sin(visualTime*1.8)*.035)))
    end
    for model,place in pairs(autopilot.wings) do
        if not model.Parent then autopilot.wings[model]=nil
        else model:PivotTo(presentation.formation and hiddenPose or CFrame.new(place.X+autopilot.x,place.Y,place.Z+autopilot.z)*CFrame.Angles(0,autopilot.heading,autopilot.bank)) end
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
        if isBoss and r then Art.pose(o.instance,r.bossPhase,r.beam,visualTime);if combat and o.maxHp then FX.wounds(shockwaves,o,o.hp/o.maxHp,dt) end end
        local glow=o.instance:FindFirstChild("ArrivalGlow")
        if o.incoming and not glow then
            glow=part(o.instance,Vector3.new(.10,3.1,3.1),C.cyan,CFrame.new(o.x,-.8,o.z)*CFrame.Angles(0,0,math.pi/2),Enum.Material.Neon); glow.Name="ArrivalGlow"; glow.Shape=Enum.PartType.Cylinder;glow.Transparency=.88
        elseif glow and not o.incoming then glow:Destroy() end
        if glow and o.incoming then glow.CFrame=CFrame.new(o.x,-.8,o.z)*CFrame.Angles(0,reduced and 0 or visualTime*3,0)*CFrame.Angles(0,0,math.pi/2); glow.Transparency=reduced and .88 or .87+.05*math.sin(visualTime*8) end
        local field=o.instance:FindFirstChild("ProtectiveField")
        if o.protected and not field then
            field=part(o.instance,Vector3.new(.12,5.3,5.3),C.cyan,CFrame.new(o.x,-.9,o.z)*CFrame.Angles(0,0,math.pi/2),Enum.Material.Neon);field.Name="ProtectiveField";field.Shape=Enum.PartType.Cylinder;field.Transparency=.83
        elseif field and not o.protected then field:Destroy();field=nil end
        if field then field.CFrame=CFrame.new(o.x,-.9,o.z)*CFrame.Angles(0,0,math.pi/2);field.Transparency=.82+.07*math.sin(visualTime*10) end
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
                o.instance:PivotTo(CFrame.lookAt(pos,pos+Vector3.new(dx,0,dz)))
            end
            FX.trail(shockwaves,o,dt,o.x,o.z,objects==bullets)
        end
    end
    moveShots(bullets,.4); moveShots(friendlyShots,.65)
    for _,o in pairs(bullets) do
        if o.rivalMine and o.instance:FindFirstChild("Glow") then o.instance.Glow.Transparency=.10+.28*(.5+.5*math.sin(visualTime*(o.fuse and o.fuse<1 and 24 or 10))) end
    end
    for _,o in pairs(mines) do
        o.instance:PivotTo(CFrame.new(o.targetX,.55,o.targetZ)*CFrame.Angles(0,visualTime,0))
        if o.instance:FindFirstChild("Glow") then o.instance.Glow.Transparency=.2+.2*math.sin(visualTime*12) end
    end
    local effect=r and r.phase~="ended" and r.effects or {}
    local escorts=r and r.phase~="ended" and r.escortCount or 0
    local guards=r and r.phase~="ended" and r.guardCount or 0
    for i=1,4 do
        local x=(i-(escorts+1)/2)*2.4
        wingModels[i]:PivotTo(i<=escorts and CFrame.new(autopilot.x+x,.1,autopilot.z+math.sin(visualTime*4+i)*.7) or hiddenPose)
        local angle=visualTime*2+i*math.pi*.5
        guardModels[i]:PivotTo(i<=guards and CFrame.new(autopilot.x+math.sin(angle)*3.8,.15,autopilot.z+math.cos(angle)*2.6)*CFrame.Angles(0,angle,0) or hiddenPose)
    end
    decoyShip:PivotTo((effect.decoy or 0)>0 and CFrame.new(r.decoyX or 8,.1,r.decoyZ or 12) or hiddenPose)
    if combat and bossIntro>0 then
        bossIntro=math.max(0,bossIntro-dt)
        if r.beam<=0 and r.mode~="archive" then warning.Text=string.upper(Run.stage(r).bossName); warning.TextColor3=C.amber end
    else warning.TextColor3=presentation.highContrast and C.amber or C.red end
    FX.shield(shockwaves,r and r.phase~="ended" and (r.guard>0 and "guard" or (r.effects.barrier or 0)>0 and "barrier") or nil,autopilot.x,autopilot.z,dt)
    if combat and r.hull<r.maxHull*.35 then FX.distress(shockwaves,autopilot.x,autopilot.z,dt) end
    if combat and r.beam>0 then
        beamPeak=math.max(beamPeak,r.beam);beamTint=presentation.highContrast and Color3.fromRGB(255,230,40) or C.red
        local progress=math.clamp(1-r.beam/math.max(.5,beamPeak),0,1);local lanes={}
        if r.rivalBeam and r.rivalBeamSource and #r.rivalBeamLanes>0 then
            local emitter=enemies[r.rivalBeamSource]
            if emitter then for _,x in ipairs(r.rivalBeamLanes) do table.insert(lanes,{emitter.x+x,emitter.z,x}) end end
        elseif r.bossEmitters and #r.bossEmitters>0 then
            for _,id in ipairs(r.bossEmitters) do local emitter=enemies[id];if emitter then table.insert(lanes,{emitter.x,emitter.z,0}) end end
        end
        if #lanes==0 then
            for _,o in pairs(enemies) do if Campaign.isBoss(o.kind) then table.insert(lanes,{o.x,o.z+3,0});break end end
            if #lanes==0 then table.insert(lanes,{0,-26,0}) end
        end
        for i,v in ipairs(lanes) do
            FX.telegraph(shockwaves,i,Vector3.new(v[1],-.6,v[2]),Vector3.new((r.beamX or 0)+v[3],-.6,r.beamZ or 12),progress,beamTint)
            if i==1 then FX.charge(shockwaves,v[1],v[2],progress,beamTint,dt) end
        end
    else beamPeak=0 end
end)
