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
local function label(p,title,subtitle,color,distance,width)
    local g=Instance.new("BillboardGui");g.Name="StationSign";g.Size=UDim2.fromOffset(width or 220,58);g.StudsOffset=Vector3.new(0,2.1,0);g.MaxDistance=math.min(distance or 42,28);g.AlwaysOnTop=false;g.LightInfluence=0;g.Parent=p
    local bg=Instance.new("Frame");bg.BackgroundColor3=dark;bg.BackgroundTransparency=.13;bg.Size=UDim2.fromScale(1,1);bg.BorderSizePixel=0;bg.Parent=g
    local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=bg
    local stroke=Instance.new("UIStroke");stroke.Color=color;stroke.Transparency=.25;stroke.Parent=bg
    for i,t in ipairs({title,subtitle}) do
        local l=Instance.new("TextLabel");l.Name=i==1 and "Title" or "Subtitle";l.Text=t;l.BackgroundTransparency=1;l.Font=i==1 and Enum.Font.GothamBold or Enum.Font.Gotham
        l.TextColor3=i==1 and color or ivory;l.TextScaled=true;l.Size=UDim2.fromScale(.94,i==1 and .53 or .35);l.Position=UDim2.fromScale(.03,i==1 and .05 or .61);l.Parent=bg
    end
end
local function prompt(p,id,name,verb)
    local q=Instance.new("ProximityPrompt");q.Name="StarportPrompt";q:SetAttribute("StarportId",id);q.ObjectText=name;q.ActionText=verb or "Inspect";q.MaxActivationDistance=10;q.RequiresLineOfSight=false;q.HoldDuration=0;q.Exclusivity=Enum.ProximityPromptExclusivity.OnePerButton;q.Parent=p
    return q
end
local function beacon(name,x,y,z,color)
    local p=block(name,.4,2,.4,x,y,z,color,N,false)
    local light=Instance.new("PointLight");light.Color=color;light.Brightness=.7;light.Range=11;light.Shadows=false;light.Parent=p
    return p
end
local function ring(x,y,z,r,color,count)
    for i=1,count or 12 do
        local a=i*math.pi*2/(count or 12)
        part(root,"Ring",Vector3.new(.32,.18,r*.48),CFrame.new(x+math.cos(a)*r,y,z+math.sin(a)*r)*CFrame.Angles(0,-a,0),color,N,false)
    end
end
local function console(x,z,c)
    block("Console base",5,2.8,2.6,x,1.4,z,dark,nil,true)
    block("Console trim",5.4,.24,2.9,x,2.8,z,c,N,false)
    part(root,"Screen",Vector3.new(4.3,1.7,.16),CFrame.new(x,3.7,z-.15)*CFrame.Angles(-.27,0,0),c,N,false)
    for i=1,3 do block("Key",.65,.18,.58,x+(i-2)*1.05,2.99,z+.7,ivory,N,false) end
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
    if id then label(head,name,hint,c,24,155);prompt(head,id,name,"Meet pilot") end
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
    Lighting.Ambient=Color3.fromRGB(133,150,179);Lighting.OutdoorAmbient=Color3.fromRGB(115,135,166);Lighting.Brightness=2.2
    Lighting.ClockTime=0;Lighting.EnvironmentDiffuseScale=.65;Lighting.EnvironmentSpecularScale=.65;Lighting.ExposureCompensation=.12
    block("Station deck",Layout.Floor[1],1,Layout.Floor[2],0,-.5,0,dark,Enum.Material.Metal,true)
    for x=-75,75,15 do for z=-66,66,12 do
        block("Deck tile",14.7,.08,11.7,x,.02,z,((math.floor(x/15)+math.floor(z/12))%2==0) and Color3.fromRGB(62,80,101) or Color3.fromRGB(51,66,87),nil,false)
    end end
    -- Clear central spine and color-coded paths; no tall dividers across circulation.
    block("Central walkway",12,.09,113,0,.08,3,Color3.fromRGB(77,99,123))
    for _,x in ipairs({-6,6}) do block("Path lights",.24,.12,112,x,.14,3,cyan,N) end
    for _,z in ipairs({-15,29}) do
        block("Cross aisle",145,.12,8,0,.09,z,Color3.fromRGB(66,84,104))
        for _,off in ipairs({-4,4}) do block("Guide rail",145,.14,.2,0,.13,z+off,cyan,N) end
    end
    for _,side in ipairs({-1,1}) do
        block("Side bulkhead",1.5,22,144,side*81,11,0,trim,nil,true)
        block("Side stripe",1.55,.55,143,side*80.9,5.5,0,cyan,N)
        for z=-65,65,13 do block("Wall rib",2.2,21,1.5,side*80,10.5,z,dark,nil,true) end
    end
    block("Arrival bulkhead",164,20,1.4,0,10,71,trim,nil,true)
    local safety=block("Invisible safety barrier",164,18,1.5,0,9,-59,trim,nil,true);safety.Transparency=1
    local glass=block("Panoramic observation window",164,12,.6,0,15,-59,Color3.fromRGB(75,145,185),Enum.Material.Glass,true);glass.Transparency=.84
    block("Window header",164,1.5,2,0,21.4,-59,dark,nil,true)
    for x=-80,80,20 do
        block("Window mullion",1.1,20,1.7,x,10,-59,trim,nil,true)
        block("Window light",.25,14,.3,x+.85,9,-58.2,cyan,N)
    end
    block("Outer space",450,210,2,0,55,-144,Color3.fromRGB(8,14,35))
    local planet=part(root,"Azure planet",Vector3.new(72,72,72),Vector3.new(35,35,-116),Color3.fromRGB(77,134,186),nil,false,Enum.PartType.Ball)
    part(root,"Moon",Vector3.new(19,19,19),Vector3.new(-52,49,-110),Color3.fromRGB(178,167,201),nil,false,Enum.PartType.Ball)
    local rng=Random.new(1701)
    for i=1,100 do
        local size=rng:NextNumber(.13,.52);part(root,"Star",Vector3.new(size,size,size),Vector3.new(rng:NextNumber(-150,150),rng:NextNumber(-3,100),-140),ivory,N)
    end
    for i=1,5 do
        local m=Art.ship(root,i%2==0 and "escort" or "player",Campaign.ShipOrder[i],1);m.Name="Passing fleet";m:ScaleTo(1.4);m:PivotTo(CFrame.new(-70+i*24,13+i*3,-86-i*3)*CFrame.Angles(0,math.pi*.5,0));m:SetAttribute("PortAnimation","fleet");m:SetAttribute("Phase",i)
    end
    for i,id in ipairs(Campaign.ShipOrder) do
        local s=Campaign.Ships[id];local b=Layout.ship(i,id);local x,z=b.x,b.z;local color=rgb(s.color)
        block("Flight berth "..i,19,.65,23,x,.32,z,trim,nil,true)
        block("Berth inset",17,.12,21,x,.71,z,dark)
        for _,side in ipairs({-1,1}) do
            block("Berth rail",.38,.23,21,x+side*8.6,.85,z,color,N)
            for a=1,4 do block("Landing marker",2,.13,.48,x+side*6,.84,z-9+a*4,color,N) end
        end
        local m=Art.ship(root,"player",id,1);m.Name="Berth_"..id;m:ScaleTo(3.0);m:PivotTo(CFrame.new(x,3.9,z));m:SetAttribute("ShipId",id)
        local gate=Instance.new("Model");gate.Name="Gate_"..id;gate.Parent=root
        local slab=part(gate,"Launch shutter",Vector3.new(17.8,9,1.1),Vector3.new(x,4.5,-57.5),dark,Enum.Material.Metal,false);gate.PrimaryPart=slab
        for j=1,5 do part(gate,"Shutter rib",Vector3.new(17.3,.12,.15),Vector3.new(x,j*1.4,-56.89),trim,Enum.Material.Metal,false) end
        part(gate,"Gate indicator",Vector3.new(15,.22,.2),Vector3.new(x,8.7,-56.85),color,N)
        for _,dx in ipairs({-9.25,9.25}) do block("Launch gate jamb",.75,10,2,x+dx,5,-57.5,trim,nil,true);block("Gate light",.17,8,.2,x+dx,5,-56.3,color,N) end
        for _,side in ipairs({-1,1}) do block("Landing support",1.1,2.1,1.6,x+side*2.1,1.8,z+1.4,trim) end
        local panel=block("Berth terminal",3.4,2.4,1.25,x,1.2,b.promptZ,dark,nil,true);block("Berth terminal light",3.1,.2,1.1,x,2.5,b.promptZ,color,N)
        label(panel,string.format("%02d  %s",i,string.upper(s.name)),s.role,color,43,172)
        prompt(panel,b.id,s.name,"Board / inspect")
        Decor.berth(root,i,id,s,b)
    end
    -- Main concourse and stations. Prompts use the same validated UI and transactions.
    for _,s in ipairs(Layout.Stations) do
        local c=rgb(s.color);local x,z=s.x,s.z
        if s.id=="mission" then
            block("Mission plinth",8,.65,8,x,.33,z,dark,nil,true);ring(x,.8,z,4,c,16)
            local h=part(root,"Mission hologram",Vector3.new(4,4,4),Vector3.new(x,5,z),c,N,false,Enum.PartType.Ball);h.Transparency=.36;h:SetAttribute("PortAnimation","hologram")
            for i=1,4 do local a=i*math.pi*.5;local p=part(root,"Sector hologram",Vector3.new(1.4,1.4,1.4),Vector3.new(x+math.cos(a)*3.8,4.4,z+math.sin(a)*3.8),rgb(Campaign.Worlds[i].color),N,false,Enum.PartType.Ball);p.Transparency=.13 end
            label(h,s.name,s.hint,c,42);prompt(h,s.id,s.name,"Briefing")
        else
            block(s.name.." platform",12,.15,9,x,.10,z,Color3.fromRGB(52,68,87))
            for _,dx in ipairs({-5.7,5.7}) do block("Station border",.28,.2,8.7,x+dx,.21,z,c,N) end
            console(x,z,c);local p=beacon(s.name,x,4.6,z,c);label(p,s.name,s.hint,c,38,186);prompt(p,s.id,s.name,s.id=="arcade" and "Play" or "Open")
        end
        Decor.station(root,s)
    end
    local crewColors={cyan,mint,amber,Color3.fromRGB(255,126,115),Color3.fromRGB(238,171,91),purple,Color3.fromRGB(255,130,214)}
    for i,id in ipairs(Meta.PilotOrder) do local p=Meta.Pilots[id];npc(43+(i%2)*5,-8+math.floor((i-1)/2)*6,crewColors[i],"pilot:"..id,p.name,p.trait) end
    local reactor=part(root,"Engineering reactor",Vector3.new(3.1,3.1,3.1),Vector3.new(-68,4,-5),amber,N,false,Enum.PartType.Ball);reactor:SetAttribute("PortAnimation","hologram")
    block("Reactor base",5,1,5,-68,.5,-5,dark,nil,true);ring(-68,1.2,-5,2.6,amber,12)
    for i=1,4 do block("Tool cabinet",2.2,3.4,1.8,-76,1.7,-6+i*3,ivory,nil,true);block("Tool light",.25,1.3,.15,-76,2,-5+i*3,amber,N) end
    for _,x in ipairs({-23,23}) do
        block("Lounge bench",11,.55,2.3,x,1.45,13,ivory,nil,true)
        block("Lounge backrest",11,1.8,.45,x,2.3,14.1,trim,nil,true)
        for _,dx in ipairs({-4,4}) do block("Bench support",.6,1.3,.7,x+dx,.65,13,dark,nil,true) end
    end
    for i,id in ipairs(Choices.ArtifactOrder) do
        local x=38+(i-1)*6;local z=25
        block("Artifact pedestal",2.6,1.6,2.6,x,.8,z,dark,nil,true)
        local gem=part(root,"Artifact",Vector3.new(1.4,1.8,1.4),CFrame.new(x,2.8,z)*CFrame.Angles(.4,.3,.4),mint,N,false);gem:SetAttribute("PortAnimation","gem");gem:SetAttribute("Phase",i)
        label(gem,Choices.Artifacts[id].name,"Inspect",mint,19,142);prompt(gem,"artifact:"..id,Choices.Artifacts[id].name,"Inspect")
    end
    npc(-69,5,amber,nil);npc(-54,5,cyan,nil);npc(-33,44,mint,nil)
    for i,p in ipairs({{-53,-18},{-47,9},{22,12},{43,-17},{-15,39},{57,36}}) do droid(p[1],p[2],i%2==0 and amber or cyan,i) end
    Decor.shell(root,Layout)
    Decor.course(root,Layout)
    Decor.upper(root,Layout)
    local lower=block("Observation lift terminal",1,2,1,39,3,54,cyan,N,false);label(lower,"OBSERVATION LIFT","Upper deck",cyan,24,170);prompt(lower,"liftUp","Observation lift","Ascend")
    local upper=block("Concourse lift terminal",1,2,1,39,14.5,54,cyan,N,false);label(upper,"CONCOURSE LIFT","Lower deck",cyan,24,170);prompt(upper,"liftDown","Concourse lift","Descend")
    local obs=block("Observatory terminal",.6,1.5,.6,5,14.8,56.5,mint,N,false);label(obs,"OBSERVATORY","Traffic and records",mint,23,175);prompt(obs,"observatory","Observation deck","Explore")
    local hidden=block("Hidden observation signal",.6,.6,.6,-24,14.1,65,purple,N,false);prompt(hidden,"observatorySecret","Uncharted beacon","Decode")
    traffic=root:FindFirstChild("TrafficBoard")
    trafficEvent=Instance.new("RemoteEvent");trafficEvent.Name="StarportTraffic";trafficEvent.Parent=RS
    -- Ceiling above the tallest avatar/camera; open center skylight strips and warm panels.
    for _,x in ipairs({-54,54}) do
        block("Ceiling panel",52,.65,141,x,23.2,0,Color3.fromRGB(52,69,93),Enum.Material.Metal,false)
        block("Ceiling trim",1.0,.18,138,x,22.8,0,Color3.fromRGB(156,195,222),N,false)
    end
    local sign=block("Jump course sign",1,1,1,-63,3,58,purple,N);label(sign,"GRAVITY HOP","Start pad → 9 checkpoints",purple,25,180)
    local spawn=Instance.new("SpawnLocation");spawn.Name="Arrival";spawn.Size=Vector3.new(9,.2,8);spawn.Position=Vector3.new(0,.15,43);spawn.Anchored=true;spawn.Neutral=true;spawn.Duration=0;spawn.Color=cyan;spawn.Material=N;spawn.Transparency=.32;spawn.Parent=root
    local arrival=block("Arrival sign",.5,.5,.5,0,5,47,cyan,N);label(arrival,"STARPORT ONE","Flight deck ahead",cyan,24,200)
    ring(-25,.24,43,5,mint,12)
    local pod=Art.escapePod(root);pod:ScaleTo(2.3);pod:PivotTo(CFrame.new(-25,1.7,48));pod.Name="Recovery capsule"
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
            char:PivotTo(CFrame.new(table.unpack(dest))*CFrame.Angles(0,math.pi,0))
            Wardrobe.apply(player,state.identity)
            local hum=char:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.WalkSpeed=18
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
    char:PivotTo(CFrame.new(table.unpack(target))*CFrame.Angles(0,math.pi,0))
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
