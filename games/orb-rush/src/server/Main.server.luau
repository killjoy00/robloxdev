local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local DS=game:GetService("DataStoreService")
local Lighting=game:GetService("Lighting")
local Rules=require(RS:WaitForChild("Shared"):WaitForChild("Rules"))
local bestStore=DS:GetDataStore("OrbRushProfiles_v1")
local remote=Instance.new("RemoteEvent"); remote.Name="OrbRushState"; remote.Parent=RS
local arena=Instance.new("Folder"); arena.Name="Orb Rush Arena"; arena.Parent=workspace
local rng=Random.new()
local colors={cyan=Color3.fromRGB(47,227,255),gold=Color3.fromRGB(255,204,62),purple=Color3.fromRGB(193,108,255)}
local function part(name,size,position,color,material,parent)
    local p=Instance.new("Part"); p.Name=name; p.Size=size; p.Position=position; p.Color=color; p.Material=material or Enum.Material.SmoothPlastic; p.Anchored=true; p.TopSurface=Enum.SurfaceType.Smooth; p.BottomSurface=Enum.SurfaceType.Smooth; p.Parent=parent or arena; return p
end
Lighting.ClockTime=19; Lighting.Brightness=2.5; Lighting.Ambient=Color3.fromRGB(89,104,153); Lighting.OutdoorAmbient=Color3.fromRGB(122,134,179)
local floor=part("Arena",Vector3.new(112,2,112),Vector3.new(0,-1,0),Color3.fromRGB(28,35,58),Enum.Material.Slate)
for _,side in ipairs({-1,1}) do
    part("Boundary",Vector3.new(112,5,2),Vector3.new(0,2,side*56),Color3.fromRGB(49,69,100),Enum.Material.Metal)
    part("Boundary",Vector3.new(2,5,112),Vector3.new(side*56,2,0),Color3.fromRGB(49,69,100),Enum.Material.Metal)
    part("Neon rail",Vector3.new(110,.24,.32),Vector3.new(0,4.6,side*54.9),colors.cyan,Enum.Material.Neon).CanCollide=false
    part("Neon rail",Vector3.new(.32,.24,110),Vector3.new(side*54.9,4.6,0),colors.cyan,Enum.Material.Neon).CanCollide=false
end
for i=1,16 do
    local a=i*math.pi/8
    local x,z=math.cos(a)*43,math.sin(a)*43
    local pillar=part("Light tower",Vector3.new(2.6,7,2.6),Vector3.new(x,3.5,z),Color3.fromRGB(63,78,117),Enum.Material.Metal)
    part("Beacon",Vector3.new(2.8,.4,2.8),Vector3.new(x,7.2,z),colors.purple,Enum.Material.Neon).CanCollide=false
end
for i=-4,4 do
    local stripe=part("Floor stripe",Vector3.new(108,.035,.12),Vector3.new(0,.025,i*12),Color3.fromRGB(48,66,97),Enum.Material.Neon)
    stripe.CanCollide=false; stripe.CanTouch=false
    stripe=part("Floor stripe",Vector3.new(.12,.035,108),Vector3.new(i*12,.025,0),Color3.fromRGB(48,66,97),Enum.Material.Neon)
    stripe.CanCollide=false; stripe.CanTouch=false
end
local bank=part("BANK ORBS",Vector3.new(1,22,22),Vector3.new(0,.55,0),colors.gold,Enum.Material.Neon)
bank.Shape=Enum.PartType.Cylinder; bank.CFrame=CFrame.new(0,.55,0)*CFrame.Angles(0,0,math.pi/2)
local bankLabel=Instance.new("BillboardGui"); bankLabel.Size=UDim2.fromOffset(220,55); bankLabel.StudsOffset=Vector3.new(0,5,0); bankLabel.AlwaysOnTop=true; bankLabel.Parent=bank
local label=Instance.new("TextLabel"); label.Size=UDim2.fromScale(1,1); label.BackgroundTransparency=1; label.Font=Enum.Font.GothamBold; label.TextScaled=true; label.TextColor3=colors.gold; label.TextStrokeTransparency=.25; label.Text="DEPOSIT HERE"; label.Parent=bankLabel
for i=1,4 do
    local a=i*math.pi/2
    local spawn=Instance.new("SpawnLocation"); spawn.Name="Spawn "..i; spawn.Anchored=true; spawn.Neutral=true; spawn.Duration=0; spawn.Size=Vector3.new(5,1,5); spawn.Position=Vector3.new(math.cos(a)*23,.5,math.sin(a)*23); spawn.Color=colors.cyan; spawn.Material=Enum.Material.Neon; spawn.Parent=arena
end
local orbFolder=Instance.new("Folder"); orbFolder.Name="Orbs"; orbFolder.Parent=arena
local scores,bests={},{}
local active=false; local phase="NEXT ROUND"; local seconds=Rules.Intermission; local result="Collect orbs and deposit them in the center."
local round=0
local function rootFor(player)
    local c=player.Character
    local h=c and c:FindFirstChildOfClass("Humanoid")
    return h and h.Health>0 and c:FindFirstChild("HumanoidRootPart") or nil
end
local function send(player)
    local s=scores[player.UserId] or Rules.new()
    local leaders={}
    for _,other in ipairs(Players:GetPlayers()) do
        local score=scores[other.UserId]
        if score then table.insert(leaders,{name=other.DisplayName,points=score.bank,id=other.UserId}) end
    end
    table.sort(leaders,function(a,b) return a.points==b.points and a.id<b.id or a.points>b.points end)
    while #leaders>5 do table.remove(leaders) end
    remote:FireClient(player,{phase=phase,seconds=seconds,carry=s.carry,bank=s.bank,best=bests[player] or 0,result=result,leaders=leaders})
end
local function broadcast() for _,player in ipairs(Players:GetPlayers()) do send(player) end end
local function onPlayer(player)
    scores[player.UserId]=Rules.new(); bests[player]=0
    task.spawn(function()
        local ok,v=pcall(function() return bestStore:GetAsync("p:"..player.UserId) end)
        if player.Parent==Players and ok and type(v)=="number" and v>=0 then bests[player]=math.max(bests[player] or 0,math.floor(v)); send(player) end
    end)
    send(player)
end
Players.PlayerAdded:Connect(onPlayer)
for _,player in ipairs(Players:GetPlayers()) do onPlayer(player) end
Players.PlayerRemoving:Connect(function(player) scores[player.UserId]=nil; bests[player]=nil end)
local function spawnOrb()
    if not active then return end
    local x,z
    repeat x,z=rng:NextNumber(-49,49),rng:NextNumber(-49,49) until x*x+z*z>225
    local roll=rng:NextNumber()
    local kind=roll<.75 and "cyan" or (roll<.95 and "gold" or "purple")
    local size=kind=="purple" and 2.3 or (kind=="gold" and 2 or 1.6)
    local orb=part(kind.." orb",Vector3.new(size,size,size),Vector3.new(x,2.2,z),colors[kind],Enum.Material.Neon,orbFolder)
    orb.Shape=Enum.PartType.Ball; orb.CanCollide=false
    local light=Instance.new("PointLight"); light.Color=colors[kind]; light.Range=7; light.Brightness=.7; light.Parent=orb
    local claimed=false; local currentRound=round
    orb.Touched:Connect(function(hit)
        if claimed or not active or round~=currentRound then return end
        local character=hit:FindFirstAncestorOfClass("Model")
        if not character then return end
        local player=Players:GetPlayerFromCharacter(character)
        local root=player and rootFor(player)
        local s=player and scores[player.UserId]
        if not root or not s or (root.Position-orb.Position).Magnitude>5 or not Rules.collect(s,kind) then return end
        claimed=true; orb:Destroy(); send(player)
        task.delay(1.25,function() if active and currentRound==round then spawnOrb() end end)
    end)
end
local function saveBest(player,score)
    if score<=(bests[player] or 0) then return end
    bests[player]=score
    task.spawn(function()
        pcall(function() bestStore:UpdateAsync("p:"..player.UserId,function(old) return math.max(type(old)=="number" and old or 0,score) end) end)
    end)
end
-- Deposits are checked server-side from actual avatar position. No remote
-- request can directly award points, claim pickups, or submit a score.
task.spawn(function()
    while true do
        task.wait(.2)
        if active then
            for _,player in ipairs(Players:GetPlayers()) do
                local root=rootFor(player); local s=scores[player.UserId]
                if root and s and s.carry>0 and Vector2.new(root.Position.X,root.Position.Z).Magnitude<=10 and math.abs(root.Position.Y-3)<=7 then
                    Rules.deposit(s); send(player)
                end
            end
        end
    end
end)
task.spawn(function()
    while true do
        active=false; phase="NEXT ROUND"
        for n=Rules.Intermission,1,-1 do seconds=n; broadcast(); task.wait(1) end
        round+=1
        for _,player in ipairs(Players:GetPlayers()) do scores[player.UserId]=Rules.new() end
        orbFolder:ClearAllChildren(); phase="ORB RUSH"; active=true
        result="Collect • Bank at center • Repeat"
        for _=1,64 do spawnOrb() end
        for n=Rules.RoundSeconds,1,-1 do seconds=n; broadcast(); task.wait(1) end
        active=false; orbFolder:ClearAllChildren()
        local winners,best=Rules.winners(scores)
        local names={}
        for _,id in ipairs(winners) do local player=Players:GetPlayerByUserId(id); if player then table.insert(names,player.DisplayName) end end
        result=#names>0 and (table.concat(names,", ").." wins with "..best.." points!") or "No points banked. Try again!"
        for _,player in ipairs(Players:GetPlayers()) do saveBest(player,(scores[player.UserId] or Rules.new()).bank) end
        seconds=0; phase="RESULTS"; broadcast(); task.wait(5)
    end
end)
