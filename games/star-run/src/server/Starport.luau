-- Shared, walkable Starport One. All cosmetic geometry is anchored; flight state remains private.
local Players=game:GetService("Players")
local Lighting=game:GetService("Lighting")
local RS=game:GetService("ReplicatedStorage")
local shared=RS:WaitForChild("Shared")
local Layout=require(shared:WaitForChild("StarportLayout"))
local Campaign=require(shared:WaitForChild("Campaign"))
local Meta=require(shared:WaitForChild("Meta"))
local Choices=require(shared:WaitForChild("Choices"))
local Art=require(shared:WaitForChild("ShipArt"))
local Decor=require(script.Parent:WaitForChild("StarportDecor"))
local Wardrobe=require(script.Parent:WaitForChild("PilotWardrobe"))
local Port={}
local sessions={}
local root,traffic,trafficEvent
local function rgb(t) return Color3.fromRGB(table.unpack(t)) end
local dark=Color3.fromRGB(28,43,64)
local trim=Color3.fromRGB(90,112,139)
local ivory=Color3.fromRGB(209,226,238)
local cyan=Color3.fromRGB(91,222,247)
local amber=Color3.fromRGB(255,191,91)
local mint=Color3.fromRGB(98,237,177)
local purple=Color3.fromRGB(180,149,255)
local N=Enum.Material.Neon
local function part(parent,name,size,pos,color,mat,collide,shape)
    local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=typeof(pos)=="CFrame" and pos or CFrame.new(pos)
    p.Color=color;p.Material=mat or Enum.Material.SmoothPlastic;p.Anchored=true;p.CanCollide=collide==true;p.CanTouch=false;p.CanQuery=collide==true
    p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
    if shape then p.Shape=shape end
    p.Parent=parent;return p
end
local function block(name,sx,sy,sz,x,y,z,color,mat,collide)
    return part(root,name,Vector3.new(sx,sy,sz),Vector3.new(x,y,z),color,mat,collide)
end
local function prompt(p,id,name,verb)
    local q=Instance.new("ProximityPrompt");q.Name="StarportPrompt";q:SetAttribute("StarportId",id);q.ObjectText=name;q.ActionText=verb or "Inspect";q.MaxActivationDistance=10;q.RequiresLineOfSight=false;q.HoldDuration=0;q.Exclusivity=Enum.ProximityPromptExclusivity.OnePerButton;q.Parent=p
    return q
end
local function npc(x,z,c,id,name,hint)
    block("Crew platform",3.6,.18,3.6,x,.09,z,trim,nil,false)
    block("Crew legs",1.6,1.5,1,x,.92,z,dark)
    block("Crew suit",2,1.8,1.05,x,2.45,z,c)
    for _,side in ipairs({-1,1}) do
        block("Crew sleeve",.55,1.5,.7,x+side*1.34,2.4,z,ivory)
        block("Boot",.72,.48,1.3,x+side*.49,.32,z+.12,dark)
    end
    local helmet=Instance.new("Model");helmet.Name="Crew head";helmet.Parent=root
    local head=part(helmet,"Helmet",Vector3.new(1.6,1.6,1.6),Vector3.new(x,4.1,z),ivory,nil,false,Enum.PartType.Ball);helmet.PrimaryPart=head
    part(helmet,"Helmet visor",Vector3.new(1.22,.64,.23),Vector3.new(x,4.15,z+.71),dark)
    part(helmet,"Visor glow",Vector3.new(.87,.11,.12),Vector3.new(x,4.2,z+.86),c,N)
    helmet:SetAttribute("PortAnimation","crew");helmet:SetAttribute("Phase",x+z)
    -- Decorative crew have no floating labels or redundant prompts.
end
local function droid(x,z,c,index)
    local model=Instance.new("Model");model.Name="Service droid";model.Parent=root
    local body=part(model,"Body",Vector3.new(1.8,1.4,1.8),Vector3.new(x,2.5,z),ivory,nil,false,Enum.PartType.Ball)
    model.PrimaryPart=body;model:SetAttribute("PortAnimation","droid");model:SetAttribute("Phase",index)
    part(model,"Visor",Vector3.new(1.2,.45,.25),Vector3.new(x,2.65,z+.78),dark)
    for _,side in ipairs({-1,1}) do part(model,"Eye",Vector3.new(.23,.23,.13),Vector3.new(x+side*.28,2.68,z+.93),c,N) end
    part(model,"Thruster",Vector3.new(.9,.25,.9),Vector3.new(x,1.72,z),c,N)
end
function Port.build()
    if root then return end
    local old=workspace:FindFirstChild("StarportOne");if old then old:Destroy() end
    root=Instance.new("Folder");root.Name="StarportOne";root.Parent=workspace
    -- Matte surfaces, restrained accents, and a direct sight line from arrival
    -- to the only launch bay. The background is intentionally quiet.
    -- Darker fill and controlled highlights retain shape, contrast and saturated accents.
    Lighting.Ambient=Color3.fromRGB(86,101,128);Lighting.OutdoorAmbient=Color3.fromRGB(75,90,119)
    Lighting.Brightness=1.85;Lighting.ClockTime=14;Lighting.EnvironmentDiffuseScale=.45;Lighting.EnvironmentSpecularScale=.50;Lighting.ExposureCompensation=-.14
    block("Station deck",Layout.Floor[1],1,Layout.Floor[2],0,-.5,0,Color3.fromRGB(40,54,73),Enum.Material.SmoothPlastic,true)
    -- Large, subtle floor sections instead of hundreds of checkerboard tiles.
    for x=-60,60,40 do for z=-54,54,36 do
        block("Deck section",39.65,.055,35.65,x,.0275,z,Color3.fromRGB(49,64,82),Enum.Material.SmoothPlastic,false)
    end end
    block("Launch concourse",18,.08,60,0,.075,14,Color3.fromRGB(67,85,105))
    for _,side in ipairs({-1,1}) do
        block("Launch lane",.38,.12,59,side*9,.13,14,Color3.fromRGB(75,204,220),N)
        block("Side bulkhead",1.5,23,144,side*81,11.5,0,Color3.fromRGB(113,139,164),nil,true)
        block("Side kickplate",1.6,3.2,143,side*80.9,1.6,0,dark)
        block("Side wall inset",1.6,8,143,side*80.8,11,0,Color3.fromRGB(75,94,117),nil,false)
    end
    for _,z in ipairs({5,40}) do
        block("Side access aisle",140,.065,9,0,.065,z,Color3.fromRGB(57,73,92))
    end
    block("Arrival bulkhead",164,23,1.4,0,11.5,71,Color3.fromRGB(104,127,155),nil,true)
    local safety=block("Invisible safety barrier",164,20,1.5,0,10,-59,trim,nil,true);safety.Transparency=1
    -- Preserve an invisible avatar safety barrier, but leave a real central
    -- visual opening for the ship. The shutter alone covers the aperture.
    local aperture=Layout.LaunchAperture
    local wingWidth=(164-2*aperture.halfWidth)/2
    for _,side in ipairs({-1,1}) do
        local glass=block("Panoramic observation window",wingWidth,21,.6,side*(aperture.halfWidth+wingWidth/2),10.5,aperture.z,Color3.fromRGB(75,145,185),Enum.Material.Glass,true);glass.Transparency=.92;glass.Reflectance=0
    end
    block("Launch aperture upper bulkhead",2*aperture.halfWidth,21-aperture.height,1,0,(21+aperture.height)/2,aperture.z,dark,nil,true)
    block("Window header",164,1.6,2,0,21.6,-59,dark,nil,true)
    for _,x in ipairs({-80,-48,-19,19,48,80}) do block("Window mullion",1.2,22,1.7,x,11,-59,Color3.fromRGB(151,177,196),nil,true) end
    block("Outer space",420,200,2,0,45,-145,Color3.fromRGB(9,18,43))
    part(root,"Azure planet",Vector3.new(74,74,74),Vector3.new(45,36,-120),Color3.fromRGB(83,143,193),nil,false,Enum.PartType.Ball)
    part(root,"Moon",Vector3.new(17,17,17),Vector3.new(-55,49,-115),Color3.fromRGB(192,201,221),nil,false,Enum.PartType.Ball)
    local rng=Random.new(1701)
    for i=1,52 do local size=rng:NextNumber(.13,.34);part(root,"Star",Vector3.new(size,size,size),Vector3.new(rng:NextNumber(-150,150),rng:NextNumber(1,90),-143),ivory,N) end
    -- Single bay: a local model represents each player's actual selected hull.
    -- The platform, terminal, gate, signs, and collision geometry are shared.
    Decor.launchBay(root,Layout)
    local gate=Instance.new("Model");gate.Name="LaunchGate";gate.Parent=root
    local slab=part(gate,"Launch shutter",Vector3.new(2*aperture.halfWidth,aperture.height,1.2),Vector3.new(0,aperture.height/2,Layout.Bay.gateZ),dark,Enum.Material.Metal,false);gate.PrimaryPart=slab
    for j=1,4 do part(gate,"Shutter inset",Vector3.new(29.8,.20,.16),Vector3.new(0,j*2.75,Layout.Bay.gateZ+.67),trim,Enum.Material.SmoothPlastic,false) end
    part(gate,"Gate indicator",Vector3.new(27,.30,.20),Vector3.new(0,12.35,Layout.Bay.gateZ+.67),cyan,N)
    for _,s in ipairs(Layout.Zones) do
        local terminal
        if s.id=="launch" then
            -- Low, visible boarding console at the end of the runway, no
            -- elevated sign or hologram to obstruct the ship and its marquee.
            terminal=block("Boarding terminal",4.8,2.6,2.0,0,1.3,Layout.Bay.promptZ,dark,nil,true)
            block("Boarding terminal top",5.1,.26,2.2,0,2.72,Layout.Bay.promptZ,cyan,N)
        elseif s.id=="secret" then
            terminal=block("Maintenance terminal",1.9,2,1.5,s.x,1,s.z,dark,nil,true)
        else terminal=Decor.station(root,s) end
        local q=prompt(terminal,s.id,s.name,s.id=="launch" and "Start run" or s.id=="secret" and "Decode" or "Open")
        q.MaxActivationDistance=s.id=="launch" and 13 or 10
        q.KeyboardKeyCode=Enum.KeyCode.E
        q.GamepadKeyCode=Enum.KeyCode.ButtonX
        q.ClickablePrompt=true
    end
    -- A pair of ambient crew and two service droids stay at the perimeter.
    npc(55,42,mint,nil);npc(-55,42,amber,nil)
    droid(-66,-14,cyan,1);droid(66,28,mint,2)
    Decor.shell(root,Layout)
    Decor.course(root,Layout)
    Decor.upper(root,Layout)
    local lower=block("Observation lift terminal",1.2,2.5,1.2,39,1.25,54,cyan,N,false);prompt(lower,"liftUp","Observation deck","Ascend")
    local upper=block("Concourse lift terminal",1.2,2.5,1.2,39,13.2,54,cyan,N,false);prompt(upper,"liftDown","Main lobby","Descend")
    local obs=block("Observatory terminal",.6,1.5,.6,5,14.8,56.5,mint,N,false);prompt(obs,"observatory","Observation deck","Explore")
    local hidden=block("Hidden observation signal",.6,.6,.6,-24,14.1,65,purple,N,false);prompt(hidden,"observatorySecret","Uncharted beacon","Decode")
    traffic=root:FindFirstChild("TrafficBoard")
    trafficEvent=Instance.new("RemoteEvent");trafficEvent.Name="StarportTraffic";trafficEvent.Parent=RS
    local arrivalPad=block("Arrival pad",13,.11,7,0,.14,Layout.Spawn[3],Color3.fromRGB(84,110,130),nil,false)
    local spawn=Instance.new("SpawnLocation");spawn.Name="Arrival";spawn.Size=Vector3.new(9,.2,6);spawn.Position=Vector3.new(0,.22,Layout.Spawn[3]);spawn.Anchored=true;spawn.Neutral=true;spawn.Duration=0;spawn.Transparency=1;spawn.Parent=root
    -- Recovery scene remains away from the launch lane.
    local recovery=Layout.RecoveryBay
    block("Recovery landing pad",8,.14,8,recovery.x,.07,recovery.z,Color3.fromRGB(35,65,83),Enum.Material.Metal,false)
    for _,dx in ipairs({-3.8,3.8}) do block("Recovery lane light",.16,.14,8,recovery.x+dx,.18,recovery.z,cyan,N,false) end
    local pod=Art.escapePod(root);pod:ScaleTo(2.3);pod:PivotTo(CFrame.new(recovery.x,recovery.y,recovery.z)*CFrame.Angles(0,math.pi,0));pod.Name="Recovery capsule"

end
local function spawn(player,state)
    if state.active or state.spawning or player.Parent~=Players then return end
    state.spawning=true
    task.spawn(function()
        local ok=pcall(function() player:LoadCharacterAsync() end)
        state.spawning=false
        if sessions[player]~=state or player.Parent~=Players then return end
        local char=player.Character
        if state.active then if char then char:Destroy() end;return end
        if ok and char then
            local dest=state.recovery and Layout.Recovery or Layout.Spawn
            char:PivotTo(CFrame.new(table.unpack(dest)))
            Wardrobe.apply(player,state.identity)
            local hum=char:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.WalkSpeed=Layout.CoursePhysics.walkSpeed
                hum.UseJumpPower=true;hum.JumpPower=Layout.CoursePhysics.jumpPower
                hum.Died:Connect(function() task.delay(2,function() if sessions[player]==state and not state.active then spawn(player,state) end end) end)
            end
        else task.delay(3,function() if sessions[player]==state then spawn(player,state) end end) end
    end)
end
local function updateTraffic()
    if not root then return end
    local docked,active=0,0
    for _,state in pairs(sessions) do if state.active then active+=1 else docked+=1 end end
    root:SetAttribute("DockedPilots",docked);root:SetAttribute("FlyingPilots",active)
    local gui=traffic and traffic:FindFirstChildOfClass("SurfaceGui")
    local sub=gui and gui:FindFirstChild("Subtitle",true)
    if sub then sub.Text=string.format("%d docked  •  %d in flight",docked,active) end
end
function Port.sync(player,active,recovery,shipId,identity)
    local state=sessions[player]
    if not state then state={active=false,recovery=false};sessions[player]=state;updateTraffic() end
    if identity then state.identity=identity end
    local changed=state.active~=active
    if active then
        state.active=true;state.recovery=true
        if changed and Campaign.Ships[shipId] then
            state.shipId=shipId
            if trafficEvent then trafficEvent:FireAllClients("depart",shipId,player.UserId) end
        end
        if player.Character and player.Character.Parent then player.Character:Destroy() end
    else
        if state.active then state.recovery=true elseif recovery then state.recovery=true end
        if changed and trafficEvent and Campaign.Ships[state.shipId] then trafficEvent:FireAllClients("arrive",state.shipId,player.UserId) end
        state.active=false
        if not player.Character or not player.Character.Parent then spawn(player,state)
        else Wardrobe.apply(player,state.identity) end
    end
    if changed then updateTraffic() end
end
function Port.emote(player)
    local state=sessions[player]
    if not state or state.active or (state.emoteAt and os.clock()-state.emoteAt<3) then return false end
    state.emoteAt=os.clock();return Wardrobe.emote(player,state.identity)
end
function Port.elevator(player,direction)
    local state=sessions[player];if not state or state.active or (state.liftAt and os.clock()-state.liftAt<1) then return false end
    local char=player.Character;local hrp=char and char:FindFirstChild("HumanoidRootPart")
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health<=0 then return false end
    local p=hrp.Position;local target=Layout.liftTarget(direction,p.X,p.Y,p.Z)
    if not target then return false end
    state.liftAt=os.clock();hrp.AssemblyLinearVelocity=Vector3.zero;hrp.AssemblyAngularVelocity=Vector3.zero
    char:PivotTo(CFrame.new(table.unpack(target)))
    return true
end
function Port.setBoard(kind,day,rows,err)
    local panel=root and root:FindFirstChild("Ranking_"..kind)
    local gui=panel and panel:FindFirstChildOfClass("SurfaceGui")
    local sub=gui and gui:FindFirstChild("Subtitle",true)
    if not sub then return end
    if err then sub.Text="Records temporarily unavailable";return end
    local lines={}
    for i=1,math.min(3,#(rows or {})) do local r=rows[i];local value=kind=="hop" and string.format("%.2fs",r.value/1000) or tostring(r.value);table.insert(lines,i.."  "..r.name.."  "..value) end
    sub.Text=(day and day.." UTC\n" or "")..(#lines>0 and table.concat(lines,"\n") or "No global records yet")
end
function Port.remove(player) sessions[player]=nil;updateTraffic() end
return Port
