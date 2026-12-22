-- Shared, walkable Starport One. All cosmetic geometry is anchored; flight state remains private.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local shared=RS:WaitForChild("Shared")
local Layout=require(shared:WaitForChild("StarportLayout"))
local Campaign=require(shared:WaitForChild("Campaign"))
local Art=require(shared:WaitForChild("ShipArt"))
local Kit=require(script.Parent:WaitForChild("StarportKit"))
local Decor=require(script.Parent:WaitForChild("StarportDecor"))
local Scenery=require(script.Parent:WaitForChild("StarportScenery"))
local Wardrobe=require(script.Parent:WaitForChild("PilotWardrobe"))
local Port={}
local sessions={}
local root,traffic,trafficEvent
local function prompt(p,id,name,verb)
    local q=Instance.new("ProximityPrompt");q.Name="StarportPrompt";q:SetAttribute("StarportId",id);q.ObjectText=name;q.ActionText=verb or "Inspect";q.MaxActivationDistance=10;q.RequiresLineOfSight=false;q.HoldDuration=0;q.Exclusivity=Enum.ProximityPromptExclusivity.OnePerButton;q.Parent=p
    return q
end
function Port.build()
    if root then return end
    local old=workspace:FindFirstChild("StarportOne");if old then old:Destroy() end
    root=Instance.new("Folder");root.Name="StarportOne";root.Parent=workspace
    -- Static scenery sits in its own folder; named, animated and interactive
    -- pieces stay directly under the root, where the client looks for them.
    local fabric=Instance.new("Folder");fabric.Name="Structure"
    Scenery.light()
    Scenery.space(fabric)
    Scenery.exterior(root,fabric)
    Decor.shell(root,fabric,Layout)
    Decor.facade(root,fabric,Layout)
    Decor.launchBay(root,fabric,Layout)
    Decor.gate(root,fabric,Layout)
    local palette=Kit.Palette
    for _,s in ipairs(Layout.Zones) do
        local terminal
        if s.id=="launch" then terminal=Decor.boarding(root,fabric,Layout)
        elseif s.id=="secret" then
            terminal=Kit.block(root,"Maintenance terminal",1.9,2,1.5,s.x,1,s.z,palette.coal,Kit.Metal,true)
            Kit.block(fabric,"Maintenance screen",1.3,.7,.08,s.x,1.5,s.z+.78,palette.mint,Kit.Neon)
        else terminal=Decor.station(root,fabric,s) end
        local q=prompt(terminal,s.id,s.name,s.id=="launch" and "Start run" or s.id=="secret" and "Decode" or "Open")
        q.MaxActivationDistance=s.id=="launch" and 13 or 10
        q.KeyboardKeyCode=Enum.KeyCode.E
        q.GamepadKeyCode=Enum.KeyCode.ButtonX
        q.ClickablePrompt=true
    end
    -- Ambient crew stay at the edges. They have no labels or prompts.
    Scenery.crew(root,fabric,-33.5,-3,-.9,palette.amber,"work")
    Scenery.crew(root,fabric,33,-1.5,.7,palette.cyan,"work")
    Scenery.crew(root,fabric,28.6,34.6,.3,palette.mint)
    Scenery.crew(root,fabric,-59,-17,.8,palette.rust,"carry")
    Scenery.crew(root,fabric,-24.8,21,1.2,palette.mint,"work")
    Scenery.droid(root,-66,-10,palette.cyan,1);Scenery.droid(root,66,28,palette.mint,2)
    Scenery.cargo(fabric,Decor)
    Decor.course(root,fabric,Layout)
    Decor.upper(root,fabric,Layout)
    local function post(name,x,y,z,sy,tint,id,label,verb)
        local o=Kit.block(root,name,1,sy,.7,x,y,z,palette.coal,Kit.Metal,false)
        Kit.block(fabric,name.." screen",.76,.5,.1,x,y+sy/2-.4,z+.36,tint,Kit.Neon)
        Kit.slope(fabric,name.." foot",1.4,.7,1.3,Vector3.new(x,y-sy/2+.35,z),Vector3.new(0,0,-1),palette.silver,Kit.Metal)
        prompt(o,id,label,verb)
    end
    post("Observation lift terminal",39,1.35,51.6,2.6,palette.cyan,"liftUp","Observation deck","Ascend")
    post("Concourse lift terminal",39,13.3,51.6,2.6,palette.cyan,"liftDown","Main lobby","Descend")
    post("Observatory terminal",7.6,13.2,53.4,2.3,palette.mint,"observatory","Observation deck","Explore")
    local hidden=Kit.block(root,"Hidden observation signal",.6,.6,.6,-24,14.1,65,palette.purple,Kit.Neon,false);prompt(hidden,"observatorySecret","Uncharted beacon","Decode")
    traffic=root:FindFirstChild("TrafficBoard")
    trafficEvent=Instance.new("RemoteEvent");trafficEvent.Name="StarportTraffic";trafficEvent.Parent=RS
    local spawn=Instance.new("SpawnLocation");spawn.Name="Arrival";spawn.Size=Vector3.new(9,.2,6);spawn.Position=Vector3.new(0,.22,Layout.Spawn[3]);spawn.Anchored=true;spawn.Neutral=true;spawn.Duration=0;spawn.Transparency=1;spawn.Parent=root
    -- Recovery scene remains away from the launch lane.
    local recovery=Layout.RecoveryBay
    Scenery.recovery(fabric,recovery.x,recovery.z)
    local pod=Art.escapePod(root);pod:ScaleTo(2.3);pod:PivotTo(CFrame.new(recovery.x,recovery.y,recovery.z)*CFrame.Angles(0,math.pi,0));pod.Name="Recovery capsule"
    fabric.Parent=root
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
