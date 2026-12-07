-- Orb Rush: server-authoritative match, pickup and career orchestration.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local DS=game:GetService("DataStoreService")
local Http=game:GetService("HttpService")
local Run=game:GetService("RunService")
local Rules=require(RS:WaitForChild("Shared"):WaitForChild("Rules"))
local Profile=require(RS.Shared:WaitForChild("Profile"))
local Match=require(RS.Shared:WaitForChild("Match"))
local Career=require(RS.Shared:WaitForChild("Career"))
local Modes=require(RS.Shared:WaitForChild("Modes"))
local Arcade=require(RS.Shared:WaitForChild("Arcade"))
local Experience=require(RS.Shared:WaitForChild("Experience"))
local StageMechanics=require(script.Parent:WaitForChild("StageMechanics"))
local Arena=require(script.Parent:WaitForChild("Arena"))
local Bots=require(script.Parent:WaitForChild("Bots"))
local Boards=require(script.Parent:WaitForChild("Leaderboards"))
local boards=Boards.new()
-- Local Studio playtests never touch the real profile store.
local store=not Run:IsStudio() and DS:GetDataStore("OrbRushProfiles_v1") or nil
local function remote(name)
    local r=Instance.new("RemoteEvent"); r.Name=name; r.Parent=RS; return r
end
local stateEvent=remote("OrbRushState")
local actionEvent=remote("OrbRushAction")
local fx=remote("OrbRushFX")
local rootFolder=Instance.new("Folder"); rootFolder.Name="Orb Rush World"; rootFolder.Parent=workspace
local lobby=Arena.lobby(rootFolder)
local maps=Instance.new("Folder"); maps.Name="Maps"; maps.Parent=rootFolder
local orbFolder=Instance.new("Folder"); orbFolder.Name="Orbs"; orbFolder.Parent=rootFolder
local botFolder=Instance.new("Folder"); botFolder.Name="Bots"; botFolder.Parent=rootFolder
local rng=Random.new()
local session=Http:GenerateGUID(false)
local mapId="stadium"
local map=Arena.build(maps,mapId)
local phase="WAITING"
local seconds=0
local round=0
local endsAt=0
local scores,participants,bots,votes={}, {}, {}, {}
local seats,claimSerial,slots={},0,0
local mode,modeVotes,teams,departed="solo",{}, {}, {cyan=0,gold=0}
local relayPos,relayUntil=nil,0
local chargePos,chargeUntil,chargeUsed=nil,0,{}
local vaultLeg,vaultPos=-1,Arena.Bank
local players={}
local reconnects={}
local results={}
local winnerText=""
local eventPlan={}
local eventName=""
local eventPos=nil
local eventUntil=0
local now=workspace.GetServerTimeNow
local function clock() return now(workspace) end
local function pose(p,name)
    local char=p.Character
    if char then char:SetAttribute("OrbRushPose",name); char:SetAttribute("OrbRushPoseAt",clock()) end
end
local function planar(v) return Vector3.new(v.X,0,v.Z) end
local function rootFor(p)
    local c=p.Character
    local h=c and c:FindFirstChildOfClass("Humanoid")
    local r=c and c:FindFirstChild("HumanoidRootPart")
    if h and r and h.Health>0 then return r,h end
    return nil,nil
end
local function profileView(st)
    local p=st.committed
    for _,receipt in ipairs(st.pending) do p=Profile.applyOperation(p,receipt) end
    return p
end
local function reconcileBoards(st,week)
    local data=st.committed
    boards:record(st.id,st.name,data.soloBest,week,data.soloWeeks[tostring(week)] or 0)
end
local saveWorker
saveWorker=function(st)
    if st.saving or not st.loaded or #st.pending==0 then return end
    if not store then
        for _,entry in ipairs(st.pending) do
            st.committed=Profile.applyOperation(st.committed,entry)
            if entry.mode=="solo" then reconcileBoards(st,entry.week) end
        end
        table.clear(st.pending); return
    end
    st.saving=true
    task.spawn(function()
        local failures=0
        while #st.pending>0 do
            local entry=st.pending[1]
            local ok,p=pcall(function()
                return store:UpdateAsync("career:p:"..st.id,function(old)
                    return Profile.applyOperation(Profile.withLegacy(old,st.legacyBest),entry)
                end)
            end)
            if ok and type(p)=="table" then
                st.committed=Profile.normalize(p); table.remove(st.pending,1); failures=0; st.saveError=false; st.loadError=false
                if entry.mode=="solo" then reconcileBoards(st,entry.week) end
            else
                failures+=1; st.saveError=true
                warn("Orb Rush career save failed for",st.id,"attempt",failures)
                if failures>=4 then break end
                task.wait(2^failures)
            end
        end
        st.saving=false
    end)
end
local function resetMotion(st,position)
    st.accepted=position; st.sampleAt=clock(); st.windowPos=position; st.windowAt=st.sampleAt
    st.dashUntil=0; st.dashStart=0; st.boostUntil=0; st.boostStart=0; st.padAt=0; st.mechanicAt=0; st.rejectUntil=0
end
local function place(p,pos)
    local st=players[p]
    if not st then return end
    st.spawn=pos; resetMotion(st,pos)
    local root,hum=rootFor(p)
    if root and hum then
        p.Character:PivotTo(CFrame.new(pos,Vector3.new(0,pos.Y,0)==pos and pos+Vector3.new(0,0,-1) or Vector3.new(0,pos.Y,0)))
        root.AssemblyLinearVelocity=Vector3.zero
        local countdown=phase=="COUNTDOWN" and participants[p.UserId]==p
        p.Character:SetAttribute("OrbRushActive",phase=="PLAYING" and participants[p.UserId]==p)
        p.Character:SetAttribute("OrbRushPose",""); p.Character:SetAttribute("OrbRushPoseAt",0)
        hum.WalkSpeed=countdown and 0 or Rules.BaseSpeed; hum.UseJumpPower=true; hum.JumpPower=countdown and 0 or 48
    end
end
local function lobbyPos(p)
    local i=p.UserId%9
    return Arena.Lobby+Vector3.new((i%3-1)*5,3,(math.floor(i/3)-1)*5)
end
local function scoreFor(p)
    return participants[p.UserId]==p and scores[p.UserId] or nil
end
local function syncCosmetics(p,st)
    local char=p.Character
    if not char then return end
    local data=profileView(st)
    char:SetAttribute("OrbRushTrail",Career.equipped(data,"trail"))
    char:SetAttribute("OrbRushTitle",Career.equipped(data,"title"))
    char:SetAttribute("OrbRushLevel",Career.progress(data).level)
    char:SetAttribute("OrbRushTeam",teams[p.UserId] or "")
    char:SetAttribute("OrbRushCelebration",Career.equipped(data,"celebration"))
    char:SetAttribute("OrbRushAura",Career.equipped(data,"aura"))
end
local function carryVisual(p,s)
    if p.Character then p.Character:SetAttribute("OrbRushCarry",s and s.carry or 0) end
end
local function lose(p,why)
    local s=scoreFor(p)
    if not s then return end
    local dropped=Rules.lose(s); carryVisual(p,s)
    if dropped>0 then fx:FireClient(p,"lost",dropped,why) end
end
local function ranking()
    local rows={}
    for _,r in ipairs(Arcade.rank(mode,scores)) do
        local bot=bots[r.id]
        local p=participants[r.id]
        if p or bot then
            local prev=rows[#rows]
            local rank=prev and prev.objective==r.objective and prev.rank or #rows+1
            table.insert(rows,{id=r.id,name=p and p.DisplayName or bot.name,bot=bot~=nil,rank=rank,points=r.bank,objective=r.objective,fullHauls=r.fullHauls,collected=r.collected,largest=r.largest,team=teams[r.id]})
        end
    end
    return rows
end
local function stateFor(p,rows,counts)
    local st=players[p]; if not st then return end
    local s=scoreFor(p) or Rules.new()
    local rank=0
    for i,r in ipairs(rows) do if r.id==p.UserId then rank=r.rank; break end end
    local day,week=Career.periods(os.time())
    local season=Career.season(os.time())
    local profile
    local nowTime=clock()
    local publishProfile=not st.publicProfile or nowTime>=(st.profileRefreshAt or 0) or st.lastProfilePhase~=phase
    if publishProfile then
        st.publicProfile=Profile.public(profileView(st),day,week,season); st.profileRefreshAt=nowTime+1; st.lastProfilePhase=phase
    end
    profile=publishProfile and st.publicProfile or nil
    local tutorial=st.tutorial
    local _,modeCounts=Modes.choose(modeVotes)
    local teamScores=Modes.totals(scores,teams,departed)
    local inMatch=(phase=="PLAYING" or phase=="COUNTDOWN") and participants[p.UserId]==p
    local playing=phase=="PLAYING" and inMatch
    local currentEvent=clock()<eventUntil and eventName or ""
    local currentPos=currentEvent~="" and eventPos or nil
    local leaders={}
    for i=1,math.min(#rows,5) do leaders[i]=rows[i] end
    stateEvent:FireClient(p,{
        phase=phase,playing=playing,inMatch=inMatch,wasParticipant=participants[p.UserId]==p,seconds=seconds,endsAt=endsAt,stage=playing and Rules.stage(seconds) or phase,
        carry=s.carry,bank=s.bank,objective=Arcade.objective(mode,s),fullHauls=s.fullHauls or 0,capacity=Rules.Capacity,rank=rank,total=#rows,leaders=leaders,
        profile=profile,careerReward=phase=="RESULTS" and st.reward or nil,queued=st.queued,saveStatus=not store and "LOCAL • NO SAVE" or not st.loaded and "LOADING" or (st.saveError and "SAVE RETRY" or (st.loadError and "LOAD UNAVAILABLE" or (st.saving and "SAVING" or (#st.pending>0 and "UNSAVED" or "SAVED")))),
        mapId=mapId,mapName=Arena.Maps[mapId].name,counts=counts,vote=votes[p.UserId],mode=mode,modeCounts=modeCounts,modeVote=modeVotes[p.UserId],rankings=publishProfile and boards:snapshot() or nil,team=teams[p.UserId],teamScores=teamScores,relayPos=relayPos,relayUntil=relayUntil,vaultPos=vaultPos,vaultLeg=vaultLeg,chargePos=chargePos,chargeUntil=chargeUntil,chargeUsed=chargeUsed[p.UserId]==true,activity=st.activity,activityTarget=st.activity and st.activity.start and lobby.activities[st.activity.kind].points[st.activity.order[st.activity.next]] or nil,trial=st.trial,trialTarget=lobby.checkpoints[st.trial.next],trialCount=#lobby.checkpoints,
        tutorial=tutorial,eventName=currentEvent,eventPos=currentPos,eventUntil=eventUntil,
        dashReadyAt=st.nextDash or 0,round=round,results=phase=="RESULTS" and results or {},
        winnerText=winnerText,practiceOrb=Arena.PracticeOrb,practiceBank=Arena.PracticeBank,practiceDash=Arena.Lobby+Vector3.new(0,3,-9),landmarks=map.landmarks,mechanism=map.mechanism and {name=map.mechanism.config.label,active=map.mechanism.active,pos=map.mechanism.origin} or nil,
    })
end
local function broadcast()
    local _,theme=Career.season(os.time()); lobby.seasonal.Text=theme.name.." • bank "..theme.goal.." this season"
    local rows=phase=="RESULTS" and results or ranking()
    local _,counts=Rules.mapVote(votes,mapId)
    local bests={}
    for p,st in pairs(players) do
        table.insert(bests,{name=p.DisplayName,points=st.publicProfile and st.publicProfile.best or st.committed.best})
        stateFor(p,rows,counts)
    end
    table.sort(bests,function(a,b) return a.points==b.points and a.name<b.name or a.points>b.points end)
    local lines={}
    for i=1,math.min(3,#bests) do table.insert(lines,i..". "..bests[i].name.."  "..bests[i].points) end
    lobby.board.Text=#lines>0 and table.concat(lines,"  |  ") or "Waiting for players"
    if phase=="PLAYING" or phase=="COUNTDOWN" then
        local leader=rows[1]
        local teamScore=Modes.totals(scores,teams,departed)
        lobby.live.Text=Arena.Maps[mapId].name.." • "..seconds.."s"..(mode=="teams" and ("\nCyan "..teamScore.cyan.." : "..teamScore.gold.." Gold") or (leader and ("\n#1 "..leader.name.." • "..leader.points) or ""))
    elseif phase=="RESULTS" then
        lobby.live.Text=winnerText
    elseif phase=="INTERMISSION" then
        lobby.live.Text="Next match in "..seconds.."s • vote for an arena"
    else
        lobby.live.Text="Practice mode • join when ready"
    end
end
local function onCharacter(p,c)
    local st=players[p]
    if not st then return end
    local root=c:WaitForChild("HumanoidRootPart",10)
    local hum=c:WaitForChild("Humanoid",10)
    if not root or not hum or p.Character~=c or players[p]~=st then return end
    local destination=((phase=="PLAYING" or phase=="COUNTDOWN") and participants[p.UserId]==p) and st.roundSpawn or lobbyPos(p)
    place(p,destination); carryVisual(p,scoreFor(p)); syncCosmetics(p,st)
    st.trial={next=1,best=st.trial.best or 0,finished=0}; st.trialContact=nil; st.activity=nil; st.activityContact=nil
    if participants[p.UserId]~=p and st.tutorial==1 then c:SetAttribute("OrbRushCarry",1) end
    hum.Died:Connect(function()
        if phase=="PLAYING" and participants[p.UserId]==p then lose(p,"Respawn") end
    end)
end
local function onPlayer(p)
    if players[p] then return end
    local st={id=p.UserId,name=p.Name,activity=nil,activityBests={},committed=Profile.normalize(nil),legacyBest=0,pending={},loaded=false,saving=false,saveError=false,loadError=false,tutorial=0,nextDash=0,actionAt={},queued=false,queueTouched=false,reward=nil,trial={next=1,best=0,finished=0}}
    players[p]=st
    local resume=reconnects[p.UserId]
    if resume and resume.round==round and phase=="PLAYING" and clock()<resume.expires and next(participants)~=nil then
        reconnects[p.UserId]=nil
        participants[p.UserId]=p; scores[p.UserId]=resume.score; seats[p.UserId]=resume.seat; teams[p.UserId]=resume.team
        if resume.team then departed[resume.team]=math.max(0,departed[resume.team]-resume.score.bank) end
        st.roundSpawn=resume.spawn; st.nextDash=resume.nextDash; st.queued=true; st.queueTouched=true; st.tutorial=3
    end
    p.CharacterAdded:Connect(function(c) onCharacter(p,c) end)
    if p.Character then task.spawn(onCharacter,p,p.Character) end
    task.spawn(function()
        local function read(key)
            if not store then return true,nil end
            local ok,value
            for attempt=1,3 do
                ok,value=pcall(function() return store:GetAsync(key) end)
                if ok then return ok,value end
                if attempt<3 then task.wait(attempt) end
            end
            return ok,value
        end
        local ok,value=read("career:p:"..p.UserId)
        local legacyOK,legacy=read("p:"..p.UserId)
        st.legacyBest=legacyOK and Profile.normalize(legacy).best or 0
        st.committed=Profile.withLegacy(ok and value or nil,st.legacyBest)
        if ok then
            local _,week=Career.periods(os.time())
            reconcileBoards(st,week)
            for key in pairs(st.committed.soloWeeks) do if tonumber(key)~=week then reconcileBoards(st,tonumber(key)) end end
        end
        if not ok or not legacyOK then st.loadError=true; warn("Orb Rush career or legacy best load failed for",p.UserId) end
        st.loaded=true
        if st.committed.tutorialDone then st.tutorial=3; if not st.queueTouched then st.queued=true end end
        saveWorker(st)
        if players[p]==st then syncCosmetics(p,st); broadcast() end
    end)
    broadcast()
end
local retired={}
Players.PlayerAdded:Connect(onPlayer)
for _,p in ipairs(Players:GetPlayers()) do onPlayer(p) end
Players.PlayerRemoving:Connect(function(p)
    local st=players[p]
    if st then
        if #st.pending>0 then retired[st]=true; saveWorker(st) end
        players[p]=nil
    end
    if phase~="RESULTS" and participants[p.UserId]==p then
        local id=p.UserId; local team=teams[id]
        if phase=="PLAYING" and st and scores[id] then
            Rules.lose(scores[id])
            reconnects[id]={round=round,score=table.clone(scores[id]),seat=seats[id],team=team,spawn=st.roundSpawn,nextDash=st.nextDash,expires=clock()+20}
        end
        if mode=="teams" and team and scores[id] then departed[team]+=scores[id].bank end
        scores[id]=nil; participants[id]=nil; seats[id]=nil; teams[id]=nil
    end
    votes[p.UserId]=nil; modeVotes[p.UserId]=nil
end)
task.spawn(function()
    while true do
        task.wait(15)
        for _,st in pairs(players) do saveWorker(st) end
        for st in pairs(retired) do
            if #st.pending==0 then retired[st]=nil else saveWorker(st) end
        end
    end
end)
game:BindToClose(function()
    local deadline=clock()+25
    while clock()<deadline do
        local pending=false
        for _,st in pairs(players) do if #st.pending>0 then pending=true; saveWorker(st) end end
        for st in pairs(retired) do if #st.pending>0 then pending=true; saveWorker(st) end end
        if not pending then break end
        task.wait(.5)
    end
end)
local function eligible(p,root,t)
    local st=players[p]
    if not st or not root or not st.accepted then return false end
    local pos=root.Position
    if math.abs(pos.X)>61 or math.abs(pos.Z)>61 or pos.Y< -8 or pos.Y>35 then
        lose(p,"Out of bounds"); place(p,st.roundSpawn); st.rejectUntil=t+.5; return false
    end
    local dt=math.clamp(t-st.sampleAt,.05,.65)
    local limit=Experience.speed(t,st.dashUntil,st.boostUntil)
    local delta=planar(pos-st.accepted).Magnitude
    local windowDt=t-st.windowAt
    local tooFast=delta>Experience.travelBudget(t-dt,t,st.dashUntil,st.boostUntil,st.dashStart,st.boostStart)+5
    if windowDt>=.6 then
        tooFast=tooFast or planar(pos-st.windowPos).Magnitude>math.max(34*windowDt,Experience.travelBudget(st.windowAt,t,st.dashUntil,st.boostUntil,st.dashStart,st.boostStart))+8
        st.windowPos=pos; st.windowAt=t
    end
    if tooFast then
        local corrected=st.accepted
        p.Character:PivotTo(CFrame.new(corrected)); root.AssemblyLinearVelocity=Vector3.zero
        resetMotion(st,corrected); st.rejectUntil=t+.7
        return false
    end
    st.accepted=pos; st.sampleAt=t
    return t>=st.rejectUntil
end
actionEvent.OnServerEvent:Connect(function(p,action,arg)
    local st=players[p]
    if not st or type(action)~="string" or #action>20 then return end
    local t=clock()
    if t-(st.actionAt[action] or -100)<.15 then return end
    if action~="ready" and action~="vote" and action~="dash" and action~="equip" and action~="queue" and action~="mode" and action~="activity" and action~="settings" then return end
    st.actionAt[action]=t
    if action=="ready" then
        st.profileRefreshAt=0
        local _,counts=Rules.mapVote(votes,mapId); stateFor(p,phase=="RESULTS" and results or ranking(),counts)
    elseif action=="queue" and not ((phase=="COUNTDOWN" or phase=="PLAYING") and participants[p.UserId]==p) and type(arg)=="boolean" then
        st.queueTouched=true; st.queued=arg; if not arg then votes[p.UserId]=nil; modeVotes[p.UserId]=nil else st.activity=nil; st.activityContact=nil end; broadcast()
    elseif action=="settings" and st.loaded and not st.loadError then
        if type(arg)~="table" or type(arg.key)~="string" or Experience.Settings[arg.key]==nil or type(arg.value)~="boolean" then return end
        if profileView(st).settings[arg.key]~=arg.value then
            table.insert(st.pending,{kind="settings",key=arg.key,value=arg.value}); st.profileRefreshAt=0; saveWorker(st); broadcast()
        end
    elseif action=="activity" and not st.queued and participants[p.UserId]~=p and type(arg)=="string" and Arcade.Activities[arg] then
        if t-(st.activityStartedAt or -100)<1 then return end
        local root=rootFor(p); local station=lobby.activities[arg]
        if not root or (root.Position-station.start).Magnitude>12 then return end
        st.activityStartedAt=t; st.activity=Arcade.activityStart(arg,t,rng:NextInteger(1,2147483646),st.activityBests[arg]); st.activityContact=nil
        st.trial={next=1,best=st.trial.best,finished=0}; st.trialContact=nil
        fx:FireClient(p,"activityStart",Arcade.Activities[arg].name); broadcast()
    elseif action=="mode" and phase=="INTERMISSION" and st.queued and type(arg)=="string" and Arcade.ModeInfo[arg] then
        modeVotes[p.UserId]=arg; broadcast()
    elseif action=="equip" and not (phase=="PLAYING" and participants[p.UserId]==p) and phase~="COUNTDOWN" and st.loaded and not st.loadError then
        if type(arg)~="table" or type(arg.slot)~="string" or type(arg.item)~="string" or #arg.slot>12 or #arg.item>24 then return end
        local data=profileView(st)
        if Career.canEquip(data,arg.slot,arg.item) and Career.equipped(data,arg.slot)~=arg.item then
            table.insert(st.pending,{kind="equip",id=session..":equip:"..Http:GenerateGUID(false),slot=arg.slot,item=arg.item})
            st.profileRefreshAt=0; syncCosmetics(p,st); saveWorker(st); broadcast()
        end
    elseif action=="vote" and phase=="INTERMISSION" and st.queued and type(arg)=="string" and Arena.Maps[arg] then
        votes[p.UserId]=arg; broadcast()
    elseif action=="dash" and ((Match.isActive(phase,t,endsAt) and participants[p.UserId]==p) or (participants[p.UserId]~=p and st.tutorial==2 and not st.queued)) then
        local root,hum=rootFor(p)
        if not root or not hum or not st.accepted or not Rules.dashReady(t,st.nextDash,t>=st.rejectUntil) then return end
        local training=participants[p.UserId]~=p
        if not training and planar(root.Position-st.accepted).Magnitude>10 then return end
        if training and (root.Position-Arena.Lobby).Magnitude>32 then return end
        -- The native MoveDirection is client-side; accept only a finite unit intent, not position or speed.
        local d=planar(root.CFrame.LookVector)
        if typeof(arg)=="Vector3" and arg.X==arg.X and arg.Z==arg.Z and math.abs(arg.X)<=1.01 and math.abs(arg.Z)<=1.01 then
            local proposed=planar(arg); if proposed.Magnitude>.1 and proposed.Magnitude<=1.05 then d=proposed.Unit end
        end
        if d.Magnitude<.1 then return end
        st.nextDash=t+Rules.DashCooldown; st.dashUntil=t+Rules.DashDuration; st.dashStart=t
        hum.WalkSpeed=Rules.DashSpeed
        root.AssemblyLinearVelocity=d.Unit*Rules.DashSpeed+Vector3.new(0,root.AssemblyLinearVelocity.Y,0)
        pose(p,"dash"); fx:FireClient(p,"dash",root.Position,d.Unit)
        if training then
            st.tutorial=Experience.tutorial(st.tutorial,"dash"); st.queueTouched=true; st.queued=true; st.profileRefreshAt=0
            table.insert(st.pending,{kind="tutorial"}); saveWorker(st); fx:FireClient(p,"practice",3); broadcast()
        end
    end
end)
local function supplyLimit()
    local count=0; for _ in pairs(scores) do count+=1 end
    return Match.supply(count)
end
local function clearSpot(pos,elevated)
    if math.abs(pos.X)>52 or math.abs(pos.Z)>52 or planar(pos).Magnitude<13 then return false end
    if not elevated then
        local params=RaycastParams.new(); params.FilterType=Enum.RaycastFilterType.Include
        params.FilterDescendantsInstances={map.folder}; params.RespectCanCollide=true
        local hit=workspace:Raycast(Vector3.new(pos.X,18,pos.Z),Vector3.new(0,-30,0),params)
        if not hit or math.abs(hit.Position.Y)>.6 then return false end
    end
    for _,orb in ipairs(orbFolder:GetChildren()) do if (orb.Position-pos).Magnitude<3 then return false end end
    return true
end
local function spawnOrb(kind,spot,elevated)
    if not Match.isActive(phase,clock(),endsAt) or not Rules.canSpawn(Match.remaining(clock(),endsAt)) or #orbFolder:GetChildren()>=90 then return nil end
    local pos=spot
    if not pos then
        for _=1,24 do
            local x,z=rng:NextNumber(-51,51),rng:NextNumber(-51,51)
            local candidate=Vector3.new(x,2.1,z)
            if math.abs(x)<35 or math.abs(x)>49 then
                if clearSpot(candidate) then pos=candidate; break end
            end
        end
    end
    if not pos or not clearSpot(pos,elevated) then return nil end
    local orb=Arena.orb(orbFolder,kind or Rules.kind(rng:NextNumber(),Match.remaining(clock(),endsAt)),pos)
    orb:SetAttribute("Elevated",elevated==true)
    return orb
end
local function wave(spec,pos,count)
    eventName=spec.name; eventPos=pos; eventUntil=clock()+8
    local turn=rng:NextInteger(0,3)
    for i=1,count do
        local x,z=Experience.eventOffset(spec.pattern,i,count)
        if x==nil then x,z=Arcade.formation(spec.pattern,i,count,turn) else
            local a=turn*math.pi/2; x,z=x*math.cos(a)-z*math.sin(a),x*math.sin(a)+z*math.cos(a)
        end
        local kind=i%3==0 and "purple" or "gold"
        local candidate=pos+Vector3.new(x,2.1,z)
        local placed=spawnOrb(kind,candidate,false)
        -- The intended formation can intersect a ramp or occupied point. Retry
        -- nearby clear spots rather than silently dropping most of the event.
        if not placed then
            for j=1,6 do
                local angle=(j-1)*math.pi/3+i*.7
                if spawnOrb(kind,candidate+Vector3.new(math.cos(angle)*3.3,0,math.sin(angle)*3.3),false) then break end
            end
        end
    end
    fx:FireAllClients("event",spec.name,pos)
end
local function updateVault(remaining,announce)
    if mode~="vault" then return end
    local leg=Arcade.vaultLeg(remaining)
    if leg~=vaultLeg then
        vaultLeg=leg; vaultPos=leg==0 and Arena.Bank or map.vaults[leg]
        Arena.setVault(map,vaultPos)
        if announce then fx:FireAllClients("vaultMove",vaultPos,Arcade.vaultSeconds(remaining)) end
    end
end
local function deposit(id,s,pos,p,bot,bankTarget)
    local amount=Rules.deposit(s)
    if amount==0 then return end
    if p then carryVisual(p,s); pose(p,"bank"); fx:FireClient(p,"bank",amount,pos,bankTarget) else bot.model:SetAttribute("OrbRushCarry",0) end
    fx:FireAllClients("bankWorld",bankTarget or pos,amount)
end
local function practice(p,st,root)
    local relative=root.Position-Arena.Lobby
    if root.Position.Y< -8 or relative.Y>26 or math.abs(relative.X)>48 or relative.Z< -30 or relative.Z>76 then
        st.trial={next=1,best=st.trial.best,finished=0}; st.trialContact=nil; st.activity=nil; st.activityContact=nil; place(p,lobbyPos(p)); return
    end
    if not st.queued then
        local activity=st.activity
        if activity and activity.start then
            local station=lobby.activities[activity.kind]
            if clock()>=activity.deadline then
                st.activity=nil; st.activityContact=nil; fx:FireClient(p,"activityTimeout",Arcade.Activities[activity.kind].name)
            else
                local contact=nil
                for i,point in ipairs(station.points) do if (root.Position-point).Magnitude<=3 then contact=i; break end end
                if contact and contact~=st.activityContact then
                    local nextRun,finished=Arcade.activityHit(activity,contact,clock())
                    st.activity=nextRun
                    if finished then
                        st.activityBests[activity.kind]=nextRun.best
                        fx:FireClient(p,"activityFinish",nextRun.finished,nextRun.best)
                    elseif nextRun~=activity then fx:FireClient(p,"activityStep",nextRun.next-1,#nextRun.order) end
                end
                st.activityContact=contact
            end
            return
        end
        if st.trial.start and clock()-st.trial.start>120 then st.trial={next=1,best=st.trial.best,finished=0}; st.trialContact=nil end
        local contact=nil
        for i,point in ipairs(lobby.checkpoints) do
            if (point-root.Position).Magnitude<2.6 then contact=i; break end
        end
        if contact and st.trialContact~=contact then
            local old=st.trial
            local nextRun,finished=Modes.checkpoint(old,contact,#lobby.checkpoints,clock())
            st.trial=nextRun
            if finished then fx:FireClient(p,"trialFinish",nextRun.finished,nextRun.best)
            elseif nextRun~=old then fx:FireClient(p,"trialStep",contact,#lobby.checkpoints) end
        end
        st.trialContact=contact
    end
    local step=st.tutorial
    if (root.Position-Arena.PracticeOrb).Magnitude<5 then step=Experience.tutorial(step,"pickup") end
    if planar(root.Position-Arena.PracticeBank).Magnitude<8 and math.abs(root.Position.Y)<8 then step=Experience.tutorial(step,"bank") end
    if step~=st.tutorial then
        st.tutorial=step; if p.Character then p.Character:SetAttribute("OrbRushCarry",step==1 and 1 or 0) end; fx:FireClient(p,"practice",step)
    end
end
task.spawn(function()
    local last=clock()
    while true do
        task.wait(.1)
        local t=clock(); local dt=math.clamp(t-last,.05,.2); last=t
        local contenders={}
        local active=Match.isActive(phase,t,endsAt)
        if active then
            updateVault(Match.remaining(t,endsAt),true)
            local roots={}
            for _,p in pairs(participants) do local root=rootFor(p); if root then table.insert(roots,root) end end
            for _,bot in pairs(bots) do if bot.root and bot.root.Parent then table.insert(roots,bot.root) end end
            StageMechanics.step(map.mechanism,math.max(0,Rules.RoundSeconds-(endsAt-t)),roots)
        end
        for p,st in pairs(players) do
            local root,hum=rootFor(p)
            if root and hum then
                if active and participants[p.UserId]==p then
                    local s=scoreFor(p)
                    StageMechanics.carry(map.mechanism,root,st)
                    if s and eligible(p,root,t) then
                        local speed=Experience.speed(t,st.dashUntil,st.boostUntil)
                        if hum.WalkSpeed~=speed then hum.WalkSpeed=speed end
                        if StageMechanics.boost(map.mechanism,root,hum,st,t) then fx:FireClient(p,"speed",root.Position) end
                        if t>=st.padAt then
                            for _,pad in ipairs(map.pads) do
                                if planar(root.Position-pad.pos).Magnitude<3.6 and math.abs(root.Position.Y-(pad.pos.Y+3))<3 then
                                    st.padAt=t+2
                                    if pad.kind=="jump" then
                                        root.AssemblyLinearVelocity=Vector3.new(root.AssemblyLinearVelocity.X,66,root.AssemblyLinearVelocity.Z)
                                        hum:ChangeState(Enum.HumanoidStateType.Jumping); pose(p,"jump")
                                    else
                                        st.boostUntil=t+1.25; st.boostStart=t; hum.WalkSpeed=34
                                        local direction=planar(root.AssemblyLinearVelocity)
                                        if direction.Magnitude>.5 then root.AssemblyLinearVelocity=direction.Unit*34+Vector3.new(0,root.AssemblyLinearVelocity.Y,0) end
                                    end
                                    fx:FireClient(p,pad.kind,root.Position); break
                                end
                            end
                        end
                        if chargePos and Arcade.canCharge(chargeUsed[p.UserId],t,chargeUntil,planar(root.Position-chargePos).Magnitude,root.Position.Y-chargePos.Y,st.nextDash) then
                            chargeUsed[p.UserId]=true; st.nextDash=t; fx:FireClient(p,"recharged",chargePos)
                        end
                        table.insert(contenders,{id=p.UserId,p=p,pos=root.Position,s=s,slot=seats[p.UserId]})
                    end
                elseif phase=="COUNTDOWN" and participants[p.UserId]==p then
                    if (root.Position-st.roundSpawn).Magnitude>4 then place(p,st.roundSpawn) end
                elseif participants[p.UserId]~=p then
                    hum.WalkSpeed=Experience.speed(t,st.dashUntil,st.boostUntil)
                    practice(p,st,root)
                end
            end
        end
        if active then
            for id,bot in pairs(bots) do
                local s=scores[id]
                local bankTarget=mode=="vault" and vaultPos or Arena.Bank
                if mode~="vault" and relayPos and t<relayUntil and planar(bot.pos-relayPos).Magnitude<planar(bot.pos-Arena.Bank).Magnitude then bankTarget=relayPos end
                Bots.step(bot,s,orbFolder,bankTarget,Match.remaining(t,endsAt),t,dt,map.folder,mode)
                if chargePos and Arcade.canCharge(chargeUsed[id],t,chargeUntil,planar(bot.pos-chargePos).Magnitude,bot.pos.Y-chargePos.Y,bot.nextDash) then chargeUsed[id]=true; bot.nextDash=t end
                table.insert(contenders,{id=id,bot=bot,pos=bot.pos,s=s,slot=seats[id]})
            end
            for _,orb in ipairs(orbFolder:GetChildren()) do
                local kind=orb:GetAttribute("Kind")
                local value=Rules.Orbs[kind]
                for _,c in ipairs(contenders) do
                    c.distance=(c.pos-orb.Position).Magnitude
                    if c.p and value and c.distance<3.4 and c.s.carry+value>Rules.Capacity then
                        local st=players[c.p]
                        if st and t>=(st.capacityHintAt or 0) then st.capacityHintAt=t+1.1; fx:FireClient(c.p,"capacity",value,Rules.Capacity-c.s.carry) end
                    end
                end
                local closest=Match.claim(contenders,kind,claimSerial,slots)
                if closest and Rules.collect(closest.s,kind) then
                    claimSerial+=1
                    local pos=orb.Position; orb:Destroy()
                    if closest.p then
                        carryVisual(closest.p,closest.s); fx:FireClient(closest.p,"pickup",kind,pos,value)
                    else closest.bot.model:SetAttribute("OrbRushCarry",closest.s.carry) end
                    local thisRound=round
                    task.delay(.8,function()
                        if Match.isActive(phase,clock(),endsAt) and round==thisRound and #orbFolder:GetChildren()<supplyLimit() then spawnOrb() end
                    end)
                end
            end
            for _,c in ipairs(contenders) do
                if c.s.carry>0 then
                    local primary=mode=="vault" and vaultPos or Arena.Bank
                    local relayOpen=mode~="vault" and relayPos~=nil and t<relayUntil
                    local distance=planar(c.pos-primary).Magnitude
                    local relayDistance=relayOpen and planar(c.pos-relayPos).Magnitude or nil
                    local target=Arcade.bankTarget(mode,c.s.carry,Match.remaining(t,endsAt),distance,c.pos.Y,relayDistance,relayOpen)
                    if target then deposit(c.id,c.s,c.pos,c.p,c.bot,target=="primary" and primary or relayPos) end
                end
            end
        end
    end
end)
local function anyQueued()
    for _,st in pairs(players) do if st.queued then return true end end
    return false
end
local function intermission()
    phase="INTERMISSION"; reconnects={}; votes={}; modeVotes={}; scores={}; participants={}; bots={}; results={}; seats={}; teams={}; departed={cyan=0,gold=0}; claimSerial=0; relayPos=nil; relayUntil=0
    botFolder:ClearAllChildren(); orbFolder:ClearAllChildren()
    eventName=""; eventUntil=0; winnerText=""; chargePos=nil; chargeUntil=0; chargeUsed={}; vaultLeg=-1; vaultPos=Arena.Bank
    for p,st in pairs(players) do
        if st.queued then place(p,lobbyPos(p)); st.activity=nil; st.activityContact=nil end; st.nextDash=0; st.reward=nil; carryVisual(p,nil); syncCosmetics(p,st)
        if p.Character and st.tutorial==1 then p.Character:SetAttribute("OrbRushCarry",1) end
    end
    endsAt=clock()+Rules.Intermission
    while clock()<endsAt do
        seconds=math.max(1,math.ceil(endsAt-clock())); broadcast(); task.wait(.25)
        if next(players)==nil or not anyQueued() then return false end
    end
    return anyQueued()
end
local function begin()
    local chosen
    if round==0 and next(votes)==nil then chosen=mapId else chosen=Rules.mapVote(votes,mapId) end
    mapId=chosen; mode=Modes.choose(modeVotes); maps:ClearAllChildren(); map=Arena.build(maps,mapId)
    if mode=="vault" then updateVault(Rules.RoundSeconds,false) end
    local roster={}
    for _,p in ipairs(Players:GetPlayers()) do if players[p] and players[p].queued then table.insert(roster,p) end end
    if #roster==0 then return false end
    for i=#roster,2,-1 do local j=rng:NextInteger(1,i); roster[i],roster[j]=roster[j],roster[i] end
    round+=1
    eventPlan=Experience.eventPlan(rng:NextInteger(1,2147483646))
    local count=math.max(#roster,Rules.TargetPlayers); slots=count
    local function startPos(i)
        local a=(i-1)*2*math.pi/count
        return Vector3.new(math.cos(a)*27,3,math.sin(a)*27)
    end
    phase="COUNTDOWN"; seconds=3; endsAt=clock()+3
    for i,p in ipairs(roster) do
        local st=players[p]
        if st then
            participants[p.UserId]=p; scores[p.UserId]=Rules.new(); seats[p.UserId]=i
            if mode=="teams" then teams[p.UserId]=Modes.team(i) end
            st.roundSpawn=startPos(i); st.nextDash=0; st.trial={next=1,best=st.trial.best,finished=0}; st.trialContact=nil; st.activity=nil; st.activityContact=nil
            place(p,st.roundSpawn); carryVisual(p,scores[p.UserId]); syncCosmetics(p,st)
        end
    end
    for i=1,math.max(0,Rules.TargetPlayers-#roster) do
        local b=Bots.create(botFolder,i,startPos(#roster+i))
        bots[b.id]=b; scores[b.id]=Rules.new(); seats[b.id]=#roster+i
        if mode=="teams" then teams[b.id]=Modes.team(#roster+i); b.model:SetAttribute("OrbRushTeam",teams[b.id]) end
    end
    while clock()<endsAt and next(participants)~=nil do
        seconds=math.max(1,math.ceil(endsAt-clock())); broadcast(); task.wait(.25)
    end
    if next(participants)==nil then return false end
    phase="PLAYING"; seconds=Rules.RoundSeconds; endsAt=clock()+Rules.RoundSeconds
    for _,p in pairs(participants) do
        local st=players[p]; if st then place(p,st.roundSpawn) end
    end
    for _=1,supplyLimit() do spawnOrb() end
    for _,node in ipairs(map.orbNodes) do spawnOrb("purple",node.pos,true) end
    fx:FireAllClients("start",mapId)
    local triggered={}
    while clock()<endsAt and next(participants)~=nil do
        seconds=math.max(1,math.ceil(endsAt-clock()))
        local e=Match.nextEvent(triggered,seconds)
        if e then
            local pos=map.hotspots[rng:NextInteger(1,#map.hotspots)]
            wave(eventPlan[e.at] or Arcade.Events[e.at],pos,e.count)
            if (mode=="vault" or mode=="haul") and (e.at==65 or e.at==20) then
                chargePos=map.vaults[rng:NextInteger(1,#map.vaults)]; chargeUntil=clock()+10; chargeUsed={}
                fx:FireAllClients("chargeOpen",chargePos,chargeUntil)
            end
            if e.at==43 and mode~="vault" then
                local _,theme=Career.season(os.time()); relayPos=pos; relayUntil=clock()+12
                fx:FireAllClients("relay",pos,relayUntil,theme.event)
            end
        end
        broadcast(); task.wait(.25)
    end
    return next(participants)~=nil
end
local function finish()
    phase="RESULTS"; seconds=0; endsAt=clock()+Rules.ResultsSeconds
    results=ranking()
    local winners,best=Arcade.winners(mode,scores)
    local teamTotals,winningTeams
    if mode=="teams" then winners,best,teamTotals,winningTeams=Modes.winners(scores,teams,departed) end
    local names={}
    for _,id in ipairs(winners) do
        local p=participants[id]; local b=bots[id]
        table.insert(names,p and p.DisplayName or (b and b.name or "Player"))
    end
    if mode=="teams" and best>0 then
        winnerText=(winningTeams.cyan and winningTeams.gold and "Team tie" or (winningTeams.cyan and "Cyan wins" or "Gold wins")).." • "..teamTotals.cyan.." : "..teamTotals.gold
    else
        local unit=mode=="haul" and " full hauls" or " points"
        winnerText=best>0 and (#names>1 and "Shared victory • "..best..unit or (names[1].." wins • "..best..unit)) or (mode=="haul" and "No full hauls completed" or "No points banked")
    end
    chargePos=nil; chargeUntil=0; relayPos=nil; relayUntil=0
    orbFolder:ClearAllChildren()
    for id,p in pairs(participants) do
        local st=players[p]; local s=scores[id]
        if st and s then
            local before=profileView(st)
            local day,week=Career.periods(os.time())
            local season=Career.season(os.time())
            local entry={kind="round",id=session..":"..round,score=table.clone(s),won=table.find(winners,id)~=nil,day=day,week=week,season=season,mode=mode}
            local after=Profile.applyOperation(before,entry)
            table.insert(st.pending,entry)
            st.profileRefreshAt=0
            st.reward={xp=Career.xp(after)-Career.xp(before),missionXP=after.challengeXP-before.challengeXP,level=Career.progress(after).level,leveled=Career.progress(after).level>Career.progress(before).level,unlocks=Career.unlockedBetween(before,after),won=entry.won,score=s.bank}
            syncCosmetics(p,st); saveWorker(st)
        end
    end
    for p,st in pairs(players) do
        if participants[p.UserId]==p then carryVisual(p,nil); place(p,lobbyPos(p)) end
    end
    for i=1,math.min(3,#results) do
        local podiumRows=results
        if mode=="teams" and best>0 then
            podiumRows={}; for _,r in ipairs(results) do if table.find(winners,r.id) then table.insert(podiumRows,r) end end
        end
        local row=podiumRows[i]
        if row and row.objective>0 then
            local p=participants[row.id]; local b=bots[row.id]
            if p and players[p] then
                place(p,lobby.podium[i]); if table.find(winners,row.id) then pose(p,"victory") end
            elseif b then b.model:PivotTo(CFrame.new(lobby.podium[i])) end
        end
    end
    local celebration="burst"
    for _,row in ipairs(results) do
        local p=participants[row.id]
        if p and players[p] and table.find(winners,row.id) then celebration=Career.equipped(profileView(players[p]),"celebration"); break end
    end
    fx:FireAllClients("finish",winnerText,best>0,celebration)
    while clock()<endsAt and next(players)~=nil do broadcast(); task.wait(.25) end
end
task.spawn(function()
    while true do
        while not anyQueued() do
            if phase~="WAITING" then
                phase="WAITING"; reconnects={}; seconds=0; endsAt=0; scores={}; participants={}; bots={}; votes={}; modeVotes={}; teams={}; departed={cyan=0,gold=0}; relayPos=nil; relayUntil=0; results={}; botFolder:ClearAllChildren(); orbFolder:ClearAllChildren()
                for p,st in pairs(players) do
                    local root=rootFor(p)
                    if st.queued or (root and math.abs((root.Position-Arena.Lobby).Z)>76) then place(p,lobbyPos(p)); carryVisual(p,nil) end
                    st.reward=nil; syncCosmetics(p,st)
                end
            end
            if next(players)~=nil then broadcast() end
            task.wait(.5)
        end
        if intermission() and next(players)~=nil then
            if begin() then finish() end
        end
    end
end)
