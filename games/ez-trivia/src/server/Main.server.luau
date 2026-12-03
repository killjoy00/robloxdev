local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local Http = game:GetService("HttpService")
local DataStores = game:GetService("DataStoreService")
local R = require(RS.Shared.Rules)
local Contestants = require(script.Parent.Contestants)

local catalog = {}
for _, module in ipairs(script.Parent.Questions:GetChildren()) do
    if module:IsA("ModuleScript") then table.insert(catalog,require(module)) end
end
table.sort(catalog,function(a,b) return a.name<b.name end)
assert(#catalog==17,"question import incomplete")

local rng = Random.new()
local store = DataStores:GetDataStore("EZTriviaProfiles_v1")
local pending = 0
local closing = false
local colors = {Color3.fromRGB(55,135,255),Color3.fromRGB(230,75,147),Color3.fromRGB(29,190,160),Color3.fromRGB(255,165,62)}
local green = Color3.fromRGB(89,255,132)
local arena = Instance.new("Model")
arena.Name="TriviaShowdown"
arena.Parent=WS
local function part(name,size,position,color,material)
    local p=Instance.new("Part")
    p.Name=name;p.Size=size;p.Position=position;p.Color=color
    p.Material=material or Enum.Material.SmoothPlastic;p.Anchored=true
    p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
    p.Parent=arena
    return p
end
local function sign(parent,text,w,h,offset,color)
    local g=Instance.new("BillboardGui")
    g.Name="Sign";g.Size=UDim2.fromScale(w,h);g.StudsOffset=offset;g.AlwaysOnTop=true
    g.MaxDistance=120;g.Parent=parent
    local l=Instance.new("TextLabel")
    l.BackgroundTransparency=1;l.Size=UDim2.fromScale(1,1);l.Text=text
    l.Font=Enum.Font.GothamBold;l.TextScaled=true;l.TextColor3=color or Color3.new(1,1,1)
    l.TextStrokeTransparency=0.45;l.Parent=g
    return l
end
Lighting.ClockTime=18
Lighting.Brightness=2.5
Lighting.Ambient=Color3.fromRGB(115,115,150)
Lighting.OutdoorAmbient=Color3.fromRGB(115,115,150)
part("Stage base",Vector3.new(68,1,68),Vector3.new(0,-0.65,0),Color3.fromRGB(28,32,61))
part("Center runway",Vector3.new(8,0.2,60),Vector3.new(0,0,0),Color3.fromRGB(65,68,110))
part("Cross runway",Vector3.new(60,0.2,8),Vector3.new(0,0,0),Color3.fromRGB(65,68,110))
local pads={}
local labels={}
for i,c in ipairs(R.Zones) do
    local x,z=c[1],c[2]
    part("Neon edge "..R.Letters[i],Vector3.new(23,0.35,23),Vector3.new(x,0.04,z),colors[i],Enum.Material.Neon)
    pads[i]=part("Answer "..R.Letters[i],Vector3.new(22,0.45,22),Vector3.new(x,0.25,z),colors[i])
    local post=part("Answer marker "..i,Vector3.new(0.5,0.5,0.5),Vector3.new(x,6,z-8),colors[i])
    post.Transparency=1;post.CanCollide=false;post.CanQuery=false
    labels[i]=sign(post,R.Letters[i],14,6,Vector3.zero)
end
for _, z in ipairs({-34,34}) do
    part("Barrier",Vector3.new(68,5,1),Vector3.new(0,2,z),Color3.fromRGB(35,40,78))
    part("Light rail",Vector3.new(68,0.35,1),Vector3.new(0,4.7,z),Color3.fromRGB(133,115,255),Enum.Material.Neon)
end
for _, x in ipairs({-34,34}) do
    part("Barrier",Vector3.new(1,5,68),Vector3.new(x,2,0),Color3.fromRGB(35,40,78))
    part("Light rail",Vector3.new(1,0.35,68),Vector3.new(x,4.7,0),Color3.fromRGB(133,115,255),Enum.Material.Neon)
end
local marquee=part("Show marquee",Vector3.new(23,6,1),Vector3.new(0,8,-32),Color3.fromRGB(44,45,90))
local marqueeGui=Instance.new("SurfaceGui");marqueeGui.Face=Enum.NormalId.Back;marqueeGui.Parent=marquee
local marqueeText=Instance.new("TextLabel");marqueeText.Size=UDim2.fromScale(1,1);marqueeText.BackgroundTransparency=1
marqueeText.Font=Enum.Font.GothamBlack;marqueeText.TextScaled=true;marqueeText.TextColor3=Color3.fromRGB(255,223,110)
marqueeText.Text="EZ TRIVIA • SHOWDOWN";marqueeText.Parent=marqueeGui
local spawn=Instance.new("SpawnLocation")
spawn.Name="Show entrance";spawn.Size=Vector3.new(6,0.3,6);spawn.Position=Vector3.new(0,0.25,0)
spawn.Anchored=true;spawn.Neutral=true;spawn.Duration=0;spawn.Transparency=1;spawn.Parent=arena

local snapshot=Instance.new("StringValue")
snapshot.Name="EZTriviaState";snapshot.Value="{}";snapshot.Parent=RS
local scores={}
local roster={}
local lastAnswers={}
local lastEarned={}
local matchId=""
local function currentTime() return WS:GetServerTimeNow() end

local function standings()
    local rows={}
    for _,p in ipairs(Players:GetPlayers()) do
        local s=scores[p.UserId] or R.newScore()
        table.insert(rows,{id=p.UserId,name=p.DisplayName,points=s.points,correct=s.correct,attempts=s.attempts,streak=s.streak})
    end
    table.sort(rows,function(a,b) if a.points~=b.points then return a.points>b.points end;return a.id<b.id end)
    return rows
end

local function publish(phase,deadline,number,q,reveal,winners)
    local data={phase=phase,deadline=deadline,number=number or 0,total=R.Rounds,standings=standings(),winners=winners or {},matchId=matchId}
    if q then data.question=R.public(q,reveal) end
    if reveal then
        data.results={}
        for id,earned in pairs(lastEarned) do
            data.results[tostring(id)]={selection=lastAnswers[id] or 0,earned=earned}
        end
    end
    snapshot.Value=Http:JSONEncode(data)
end

local function moveToCenter(p,index)
    local char=p.Character
    if not char then return end
    local root=char:FindFirstChild("HumanoidRootPart")
    if root then
        local x=((index-1)%5-2)*1.1
        local z=(math.floor((index-1)/5)%5-2)*1.1
        char:PivotTo(CFrame.new(x,4,z))
        root.AssemblyLinearVelocity=Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero
    end
end
local function activeChoice(p)
    local char=p.Character
    if not char then return nil end
    local hum=char:FindFirstChildOfClass("Humanoid")
    local root=char:FindFirstChild("HumanoidRootPart")
    if not hum or hum.Health<=0 or not root then return nil end
    local v=root.Position
    return R.zone(v.X,v.Y,v.Z)
end
local function resetStage(q,reveal)
    for i,pad in ipairs(pads) do
        pad.Color=reveal and (i==q.correct and green or Color3.fromRGB(64,68,86)) or colors[i]
        pad.Material=reveal and i==q.correct and Enum.Material.Neon or Enum.Material.SmoothPlastic
        labels[i].Text=q and (R.Letters[i].."\n"..q.answers[i]) or R.Letters[i]
        labels[i].TextColor3=reveal and i==q.correct and green or Color3.new(1,1,1)
    end
end
local function waitUntil(deadline)
    while not closing and currentTime()<deadline do task.wait(math.min(0.15,math.max(0,deadline-currentTime()))) end
end

local function record(p,s,won,id)
    local points,correct,streak=s.points,s.correct,s.bestStreak
    pending+=1
    p:SetAttribute("TriviaSave","Saving…")
    task.spawn(function()
        local ok,result=pcall(function()
            return store:UpdateAsync(tostring(p.UserId),function(old)
                old=type(old)=="table" and old or {}
                local receipts=type(old.receipts)=="table" and old.receipts or {}
                for _,receipt in ipairs(receipts) do if receipt==id then return old end end
                table.insert(receipts,id)
                while #receipts>24 do table.remove(receipts,1) end
                return {best=math.max(tonumber(old.best) or 0,points),games=(tonumber(old.games) or 0)+1,
                    correct=(tonumber(old.correct) or 0)+correct,wins=(tonumber(old.wins) or 0)+(won and 1 or 0),
                    bestStreak=math.max(tonumber(old.bestStreak) or 0,streak),receipts=receipts}
            end)
        end)
        if p.Parent==Players then
            if ok and type(result)=="table" then
                p:SetAttribute("TriviaBest",result.best)
                p:SetAttribute("TriviaGames",result.games)
                p:SetAttribute("TriviaWins",result.wins)
                p:SetAttribute("TriviaSave","Saved")
            else p:SetAttribute("TriviaSave","Save unavailable") end
        end
        pending-=1
    end)
end

Players.PlayerAdded:Connect(function(p)
    Contestants.bind(p)
    p:SetAttribute("TriviaSave","Loading…")
    task.spawn(function()
        local ok,data=pcall(function() return store:GetAsync(tostring(p.UserId)) end)
        if p.Parent==Players and p:GetAttribute("TriviaSave")=="Loading…" then
            if ok then
                data=type(data)=="table" and data or {}
                p:SetAttribute("TriviaBest",tonumber(data.best) or 0)
                p:SetAttribute("TriviaGames",tonumber(data.games) or 0)
                p:SetAttribute("TriviaWins",tonumber(data.wins) or 0)
                p:SetAttribute("TriviaSave","Ready")
            else p:SetAttribute("TriviaSave","Save unavailable") end
        end
    end)
end)
for _,p in ipairs(Players:GetPlayers()) do Contestants.bind(p) end
Players.PlayerRemoving:Connect(Contestants.unbind)
game:BindToClose(function()
    closing=true
    local limit=os.clock()+25
    while pending>0 and os.clock()<limit do task.wait(0.1) end
end)

while not closing do
    while #Players:GetPlayers()==0 and not closing do
        publish("waiting",0);task.wait(1)
    end
    if closing then break end
    scores={};roster={};lastAnswers={};lastEarned={}
    matchId=Http:GenerateGUID(false)
    for _,p in ipairs(Players:GetPlayers()) do Contestants.update(p,"idle") end
    resetStage(nil,false)
    local deadline=currentTime()+R.Intermission
    publish("lobby",deadline)
    waitUntil(deadline)
    if #Players:GetPlayers()==0 or closing then continue end
    local questions=R.match(catalog,rng)
    for i,q in ipairs(questions) do
        if #Players:GetPlayers()==0 or closing then break end
        lastAnswers={};lastEarned={};roster={}
        for index,p in ipairs(Players:GetPlayers()) do
            roster[p.UserId]=p
            scores[p.UserId]=scores[p.UserId] or R.newScore()
            Contestants.update(p,"idle",scores[p.UserId])
            moveToCenter(p,index)
        end
        resetStage(q,false)
        deadline=currentTime()+R.duration(q)
        publish("question",deadline,i,q,false)
        waitUntil(deadline)
        if closing then break end
        for id,p in pairs(roster) do
            if p.Parent==Players then
                local choice=activeChoice(p)
                lastAnswers[id]=choice
                lastEarned[id]=R.grade(scores[id],choice,q.correct)
                Contestants.update(p,lastEarned[id]>0 and "correct" or "miss",scores[id],lastEarned[id])
            end
        end
        resetStage(q,true)
        deadline=currentTime()+R.RevealSeconds
        publish("reveal",deadline,i,q,true)
        waitUntil(deadline)
    end
    if closing then break end
    local eligible={}
    for _,p in ipairs(Players:GetPlayers()) do
        if scores[p.UserId] then eligible[p.UserId]=scores[p.UserId] end
    end
    local winners=R.winners(eligible)
    for _,p in ipairs(Players:GetPlayers()) do
        local s=eligible[p.UserId]
        local won=table.find(winners,p.UserId)~=nil
        Contestants.update(p,won and "champion" or "idle",s)
        if s and s.attempts==R.Rounds then record(p,s,won,matchId) end
    end
    resetStage(nil,false)
    deadline=currentTime()+R.ResultsSeconds
    publish("results",deadline,R.Rounds,nil,false,winners)
    waitUntil(deadline)
end
