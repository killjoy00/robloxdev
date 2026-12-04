-- Personal warm-up and physical discovery prompts. No official scores or XP.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Http=game:GetService("HttpService")
local R=require(RS.Shared.Rules)
local Prizes=require(RS.Shared.Prizes)
local Layout=require(RS.Shared.LobbyLayout)
local Analytics=require(script.Parent.SessionAnalytics)
local L={}
local remote=Instance.new("RemoteEvent");remote.Name="EZTriviaLobby";remote.Parent=RS
local sessions,rate={},{}
local catalog,canPlay,award,known,canQueue,setQueue,openStation
local C=Color3.fromRGB
local function send(p,data) if p.Parent==Players then remote:FireClient(p,data) end end
local function now() return workspace:GetServerTimeNow() end
local function close(p,reason)
    sessions[p]=nil
    send(p,{phase="closed",message=reason})
end
function L.busy(p) return sessions[p]~=nil end
function L.cancel(p) if sessions[p] then close(p,"The arena match is starting.") end end
local function admitted(p)
    return p.Parent==Players and canPlay(p)
end
local function question(p,s)
    if sessions[p]~=s or not admitted(p) then close(p);return end
    s.index+=1
    if s.index>#s.questions then
        sessions[p]=nil
        local perfect=s.correct==3
        if perfect then award(p,"practice",nil,3,3) end
        send(p,{phase="complete",correct=s.correct,total=3,perfect=perfect})
        return
    end
    s.phase="question";s.deadline=now()+18
    send(p,{phase="question",question=R.public(s.questions[s.index],false),index=s.index,token=s.token,deadline=s.deadline})
    local idx=s.index
    task.delay(18.1,function()
        if sessions[p]==s and s.phase=="question" and s.index==idx then
            if admitted(p) then L.answer(p,s.token,idx,nil,true) else close(p) end
        end
    end)
end
function L.answer(p,token,index,answer,timeout)
    local s=sessions[p]
    if not s or not admitted(p) or s.phase~="question" or s.token~=token or s.index~=index then return end
    if not timeout and (now()>=s.deadline or type(answer)~="number" or answer%1~=0 or answer<1 or answer>4) then return end
    s.phase="reveal"
    local q=s.questions[index];local correct=answer==q.correct
    if correct then s.correct+=1 end
    if not timeout then Analytics.answer(p,"practice") end
    send(p,{phase="reveal",question=R.public(q,true),index=index,selected=answer or 0,correct=s.correct})
    task.delay(2.4,function() if sessions[p]==s then question(p,s) end end)
end
local function start(p)
    if not admitted(p) then return end
    local old=sessions[p]
    if old then return end
    local qs={}
    -- The warm-up samples three text questions independently of the official match.
    for _,q in ipairs(R.match(catalog,Random.new())) do
        if not q.visualKey and #qs<3 then table.insert(qs,q) end
    end
    if #qs~=3 then return end
    local s={token=Http:GenerateGUID(false),questions=qs,index=0,correct=0}
    sessions[p]=s;question(p,s)
end
local function station(parent,name,pos,color,size,caption,trigger,admit,quiet)
    local anchor=Instance.new("Part");anchor.Name=name;anchor.Anchored=true;anchor.CanCollide=false;anchor.CanTouch=false;anchor.CanQuery=false
    anchor.Size=size;anchor.Position=pos;anchor.Material=Enum.Material.Neon;anchor.Color=color;anchor.CastShadow=false;anchor.Parent=parent
    if quiet then anchor.Transparency=1 end
    local prompt=Instance.new("ProximityPrompt");prompt.ActionText=caption;prompt.ObjectText=name;prompt.HoldDuration=.2;prompt.MaxActivationDistance=7;prompt.RequiresLineOfSight=false;prompt.Parent=anchor
    local billboard=Instance.new("BillboardGui");billboard.Size=UDim2.fromOffset(110,32);billboard.StudsOffset=Vector3.new(0,size.Y*.5+.5,0);billboard.MaxDistance=10;billboard.Enabled=not quiet;billboard.LightInfluence=0;billboard.Parent=anchor
    local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=.2;label.BackgroundColor3=C(20,32,56);label.TextColor3=C(242,247,255);label.TextScaled=true;label.Font=Enum.Font.GothamBold;label.Text=name;label.Parent=billboard
    prompt.Triggered:Connect(function(p)
        if not prompt.Enabled or not (admit or admitted)(p) then return end
        local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        local hum=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health<=0 or (root.Position-anchor.Position).Magnitude>9 then return end
        trigger(p)
    end)
    return anchor
end
function L.init(stage,groups,admit,reward,isKnown,queueAllowed,queueChanged,stationAllowed,isPrivate)
    catalog=groups;canPlay=admit;award=reward;known=isKnown;canQueue=queueAllowed;setQueue=queueChanged;openStation=stationAllowed
    local folder=Instance.new("Folder");folder.Name="Lobby Activities";folder.Parent=stage.lobby.model
    for _,s in ipairs(Layout.Stations) do
        if isPrivate and (s.id=="practice" or s.id=="daily" or s.id=="prizes") then continue end
        local side=s.x>0 and 1 or -1
        station(folder,s.name,Vector3.new(s.x-side*3.1,2.4,s.z),C(table.unpack(s.color)),Vector3.new(1,1,1),"Open",function(p)
            if s.id=="practice" then start(p)
            elseif s.id=="prizes" then send(p,{phase="prizes"})
            else send(p,{phase="station",station=s.id}) end
        end,function(p) return openStation(p,s.id) end,true)
    end
    if not isPrivate then
    station(folder,"Show entrance",Vector3.new(0,2.1,Layout.Gate.z+4),C(101,231,197),Vector3.new(1,1,1),"Join next show",function(p)
        setQueue(p,true)
    end,canQueue,true)
    local opt=station(folder,"Explore the studio",Vector3.new(12.5,1.3,124),C(174,132,255),Vector3.new(1.3,1.5,1.3),"Stay in lobby",function(p)
        setQueue(p,false)
    end,canQueue,false)
    opt.Shape=Enum.PartType.Ball
    for _,id in ipairs(Prizes.Stars) do
        local loc=assert(Layout.Stars[id])
        local star=station(folder,"Hidden star",Vector3.new(loc.x,1.4,loc.z),C(255,224,110),Vector3.new(.65,.65,.65),"Discover",function(p)
            if known(p,id) then send(p,{phase="notice",message="You already found this star."});return end
            award(p,"star",id)
        end)
        star.Shape=Enum.PartType.Ball;star:SetAttribute("TriviaStarId",id)
        local spark=Instance.new("Sparkles");spark.SparkleColor=C(255,225,120);spark.Parent=star
    end
    end
    remote.OnServerEvent:Connect(function(p,kind,a,b,c)
        if kind=="close" then if sessions[p] then close(p) end;return end
        if kind=="queue" then
            if type(a)=="boolean" and canQueue(p) then setQueue(p,a) end
            return
        end
        if not admitted(p) then return end
        if kind=="answer" then L.answer(p,a,b,c,false);return end
        if kind~="open" then return end
        if now()-(rate[p] or -1e9)<2 then return end;rate[p]=now();start(p)
    end)
    Players.PlayerRemoving:Connect(function(p) sessions[p]=nil;rate[p]=nil end)
end
function L.phase(_)
    -- The concourse remains available to waiting spectators while the arena is live.
    -- Every prompt still verifies proximity, player state and the requested activity.
end
function L.notice(p,message) send(p,{phase="notice",message=message}) end
return L
