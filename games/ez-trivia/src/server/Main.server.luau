local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local Http = game:GetService("HttpService")
local DataStores = game:GetService("DataStoreService")
local R = require(RS.Shared.Rules)
local Contestants = require(script.Parent.Contestants)
local Stage = require(script.Parent.Stage)
local Physics = game:GetService("PhysicsService")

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
local stage=Stage.new()
-- Players should never be able to body-block a narrow runway.
pcall(function() Physics:RegisterCollisionGroup("TriviaContestants") end)
Physics:CollisionGroupSetCollidable("TriviaContestants","TriviaContestants",false)
local function noBodyBlock(char)
    local function set(p) if p:IsA("BasePart") then p.CollisionGroup="TriviaContestants" end end
    for _,p in ipairs(char:GetDescendants()) do set(p) end
    char.DescendantAdded:Connect(set)
end
local snapshot=Instance.new("StringValue")
snapshot.Name="EZTriviaState";snapshot.Value="{}";snapshot.Parent=RS
local scores={}
local roster={}
local participants={}
local competing={}
local lastAnswers={}
local lastEarned={}
local matchId=""
local function currentTime() return WS:GetServerTimeNow() end

local function standings()
    local rows={}
    for _,p in ipairs(Players:GetPlayers()) do
        local s=scores[p.UserId] or R.newScore()
        table.insert(rows,{id=p.UserId,name=p.DisplayName,points=s.points,correct=s.correct,attempts=s.attempts,streak=s.streak,active=participants[p.UserId]==p,competing=competing[p.UserId]==p})
    end
    table.sort(rows,function(a,b) if a.active~=b.active then return a.active end;if a.points~=b.points then return a.points>b.points end;return a.id<b.id end)
    return rows
end

local function publish(phase,deadline,number,q,reveal,winners)
    local rows=standings()
    local data={phase=phase,deadline=deadline,number=number or 0,total=R.Rounds,standings=rows,winners=winners or {},matchId=matchId,format=R.ScoreFormat}
    if number and number>0 then data.spec=R.roundSpec(number) end
    if q then
        if phase=="intro" then data.question={category=q.category,tier=q.tier}
        else data.question=R.public(q,reveal) end
    end
    stage:phase(phase,q,number)
    stage:standings(rows,phase=="results" and (winners or {}) or nil)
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
        char:PivotTo(CFrame.lookAt(Vector3.new(x,4,z),Vector3.new(x,4,z-1)))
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
local function waitUntil(deadline)
    local last=-1
    while not closing and currentTime()<deadline do
        local left=math.max(0,deadline-currentTime())
        if math.ceil(left)~=last then last=math.ceil(left);stage:clock(left) end
        if #Players:GetPlayers()==0 then break end
        task.wait(math.min(.12,left))
    end
    stage:clock(0)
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
                -- Preserve the original best, since multipliers change the scoring scale.
                old.bestShowdown2=math.max(tonumber(old.bestShowdown2) or 0,points)
                old.games=(tonumber(old.games) or 0)+1
                old.correct=(tonumber(old.correct) or 0)+correct
                old.wins=(tonumber(old.wins) or 0)+(won and 1 or 0)
                old.bestStreak=math.max(tonumber(old.bestStreak) or 0,streak)
                old.receipts=receipts
                return old
            end)
        end)
        if p.Parent==Players then
            if ok and type(result)=="table" then
                p:SetAttribute("TriviaBest",result.bestShowdown2 or 0)
                p:SetAttribute("TriviaGames",result.games)
                p:SetAttribute("TriviaWins",result.wins)
                p:SetAttribute("TriviaSave","Saved")
            else p:SetAttribute("TriviaSave","Save unavailable") end
        end
        pending-=1
    end)
end

local function setupPlayer(p)
    Contestants.bind(p)
    p.CharacterAdded:Connect(noBodyBlock)
    if p.Character then noBodyBlock(p.Character) end
    p:SetAttribute("TriviaSave","Loading…")
    task.spawn(function()
        local ok,data=pcall(function() return store:GetAsync(tostring(p.UserId)) end)
        if p.Parent==Players and p:GetAttribute("TriviaSave")=="Loading…" then
            if ok then
                data=type(data)=="table" and data or {}
                p:SetAttribute("TriviaBest",tonumber(data.bestShowdown2) or 0)
                p:SetAttribute("TriviaGames",tonumber(data.games) or 0)
                p:SetAttribute("TriviaWins",tonumber(data.wins) or 0)
                p:SetAttribute("TriviaSave","Ready")
            else p:SetAttribute("TriviaSave","Save unavailable") end
        end
    end)
end
Players.PlayerAdded:Connect(setupPlayer)
for _,p in ipairs(Players:GetPlayers()) do setupPlayer(p) end
Players.PlayerRemoving:Connect(Contestants.unbind)
game:BindToClose(function()
    closing=true
    local limit=os.clock()+25
    while pending>0 and os.clock()<limit do task.wait(0.1) end
end)

local function connectedIds(ids)
    local live={}
    for _,id in ipairs(ids) do
        local p=participants[id]
        if p and p.Parent==Players then table.insert(live,id) end
    end
    return live
end
local function runQuestion(q,index,ids)
    lastAnswers={};lastEarned={};roster={};competing={}
    for n,id in ipairs(ids) do
        local p=participants[id]
        if p and p.Parent==Players then
            roster[id]=p;competing[id]=p
            Contestants.update(p,"idle",scores[id]);moveToCenter(p,n)
        end
    end
    local deadline=currentTime()+R.IntroSeconds
    publish("intro",deadline,index,q,false)
    waitUntil(deadline)
    if closing or #connectedIds(ids)==0 then return {} end
    deadline=currentTime()+R.duration(q,index)
    publish("question",deadline,index,q,false)
    waitUntil(deadline)
    if closing then return {} end
    local choices={}
    for id,p in pairs(roster) do
        if p.Parent==Players then
            local choice=activeChoice(p)
            choices[id]=choice;lastAnswers[id]=choice
            if index<=R.Rounds then
                lastEarned[id]=R.grade(scores[id],choice,q.correct,index)
                Contestants.update(p,lastEarned[id]>0 and "correct" or "miss",scores[id],lastEarned[id])
            else
                -- Tie-break answers do not inflate the ten-question career score.
                lastEarned[id]=0
                Contestants.update(p,choice==q.correct and "correct" or "miss",scores[id],0)
            end
        end
    end
    deadline=currentTime()+R.revealDuration(q)
    publish("reveal",deadline,index,q,true)
    waitUntil(deadline)
    return choices
end

while not closing do
    while #Players:GetPlayers()==0 and not closing do
        publish("waiting",0);task.wait(1)
    end
    if closing then break end
    scores={};roster={};participants={};competing={};lastAnswers={};lastEarned={}
    matchId=Http:GenerateGUID(false)
    for _,p in ipairs(Players:GetPlayers()) do Contestants.update(p,"idle") end
    local deadline=currentTime()+R.Intermission
    publish("lobby",deadline)
    waitUntil(deadline)
    if #Players:GetPlayers()==0 or closing then continue end
    local ids={}
    for _,p in ipairs(Players:GetPlayers()) do
        participants[p.UserId]=p;scores[p.UserId]=R.newScore();table.insert(ids,p.UserId)
    end
    table.sort(ids)
    local questions=R.match(catalog,rng)
    local used={}
    for i,q in ipairs(questions) do
        used[q.id]=true
        local live=connectedIds(ids)
        if #live==0 or closing then break end
        runQuestion(q,i,live)
    end
    if closing then break end
    local eligible={}
    for _,id in ipairs(connectedIds(ids)) do eligible[id]=scores[id] end
    local winners=R.winners(eligible)
    for i=1,R.MaxTiebreaks do
        winners=connectedIds(winners)
        if #winners<=1 or closing then break end
        local q=R.extraQuestion(catalog,used,rng)
        if not q then break end
        local choices=runQuestion(q,R.Rounds+i,winners)
        winners=R.resolveTie(connectedIds(winners),choices,q.correct)
    end
    if closing then break end
    winners=connectedIds(winners)
    competing={}
    for _,p in ipairs(Players:GetPlayers()) do
        local s=eligible[p.UserId]
        local won=participants[p.UserId]==p and table.find(winners,p.UserId)~=nil
        Contestants.update(p,won and "champion" or "idle",s)
        if participants[p.UserId]==p and s and s.attempts==R.Rounds then record(p,s,won,matchId) end
    end
    deadline=currentTime()+R.ResultsSeconds
    publish("results",deadline,R.Rounds,nil,false,winners)
    waitUntil(deadline)
end
