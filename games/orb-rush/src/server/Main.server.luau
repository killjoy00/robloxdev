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
local Rush=require(RS.Shared:WaitForChild("RushRules"))
local RushFeatures=require(script.Parent:WaitForChild("RushFeatures"))
local Identity=require(RS.Shared:WaitForChild("IdentityRules"))
local ArenaIdentity=require(script.Parent:WaitForChild("ArenaIdentity"))
local Arena=require(script.Parent:WaitForChild("Arena"))
local Clarity=require(script.Parent:WaitForChild("ArenaClarity"))
local RoundLayout=require(script.Parent:WaitForChild("RoundLayout"))
local Queue=require(RS.Shared:WaitForChild("QueueRules"))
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
local coopBank,coopGoal=0,0
local players={}
local reconnects={}
local results={}
local winnerText=""
local eventPlan={}
local eventName=""
local eventPos=nil
local eventUntil=0
local eventPreview=nil
local finalRush=false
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
local careerStore=require(script.Parent:WaitForChild("CareerStore")).create(store,boards)
local profileView,saveWorker,reconcileBoards=careerStore.view,careerStore.save,careerStore.reconcileBoards
local Movement=require(script.Parent:WaitForChild("Movement"))
local function place(p,pos)
    local st=players[p]
    if not st then return end
    st.spawn=pos; Movement.reset(st,pos,clock())
    local root,hum=rootFor(p)
    if root and hum then
        local look=pos.Z>120 and Vector3.new(0,pos.Y,Arena.Lobby.Z+25) or Vector3.new(0,pos.Y,0)
        if (look-pos).Magnitude<.01 then look=pos+Vector3.new(0,0,-1) end
        p.Character:PivotTo(CFrame.lookAt(pos,look))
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
    RushFeatures.dropPower(map.rush,p.UserId)
    local dropped=Rules.lose(s); carryVisual(p,s)
    if dropped>0 then fx:FireClient(p,"lost",dropped,why) end
end
-- A relay uses the same accepted-position budget as pickup/deposit, never
-- a client-provided position. Neither handoff adds collected points or XP.
local function relayPosition(id,t)
    local p=participants[id]
    if p then
        local root=rootFor(p); local st=players[p]
        if root and st and st.accepted and t>=st.rejectUntil and t-st.sampleAt<.5
            and (root.Position-st.accepted).Magnitude<=8 then return root.Position end
    elseif bots[id] and bots[id].model.Parent then return bots[id].pos end
    return nil
end
local function relayRay(from,to)
    local params=RaycastParams.new(); params.FilterType=Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances={map.folder}; params.RespectCanCollide=true
    return workspace:Raycast(from,to-from,params)
end
local function relayTarget(id,t)
    local from=relayPosition(id,t)
    if not from or not Identity.relayMode(mode) then return nil end
    local positions={}
    for other in pairs(scores) do if other~=id then positions[other]=relayPosition(other,t) end end
    return ArenaIdentity.relayCandidate(map.identity,mode,teams,scores,id,from,positions,t,relayRay)
end
local function doRelay(from,to,t)
    if not Match.isActive(phase,t,endsAt) or not Identity.relayMode(mode) or type(to)~="number" or to~=to or to==from then return 0 end
    local a,b=relayPosition(from,t),relayPosition(to,t)
    if not a or not b then return 0 end
    local amount=ArenaIdentity.relay(map.identity,mode,teams,scores,from,to,a,b,t,relayRay)
    if amount>0 then
        for _,id in ipairs({from,to}) do
            local p=participants[id]; local bot=bots[id]
            if p then carryVisual(p,scores[id]); fx:FireClient(p,"teamPass",amount,id==from,a,b)
            elseif bot then bot.model:SetAttribute("OrbRushCarry",scores[id].carry) end
        end
    end
    return amount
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
    local power,powerUntil=RushFeatures.power(map.rush,p.UserId,nowTime)
    local teamGoal=map.rush and teams[p.UserId] and map.rush.teams[teams[p.UserId]]
    local inMatch=(phase=="PLAYING" or phase=="COUNTDOWN") and participants[p.UserId]==p
    local playing=phase=="PLAYING" and inMatch
    local currentEvent=clock()<eventUntil and eventName or ""
    local currentPos=currentEvent~="" and eventPos or nil
    local target=playing and relayTarget(p.UserId,nowTime) or nil
    local targetName=target and (participants[target] and participants[target].DisplayName or (bots[target] and bots[target].name))
    local identity=map.identity
    local leaders={}
    for i=1,math.min(#rows,5) do leaders[i]=rows[i] end
    stateEvent:FireClient(p,{
        phase=phase,playing=playing,inMatch=inMatch,wasParticipant=participants[p.UserId]==p,seconds=seconds,endsAt=endsAt,stage=playing and Rules.stage(seconds) or phase,
        carry=s.carry,bank=s.bank,objective=Arcade.objective(mode,s),fullHauls=s.fullHauls or 0,capacity=Rules.capacity(s),rank=rank,total=#rows,leaders=leaders,
        coopBank=coopBank,coopGoal=coopGoal,power=inMatch and power or nil,powerUntil=inMatch and powerUntil or 0,powerTargets=playing and RushFeatures.targets(map.rush) or nil,teamGoal=teamGoal and {hauls=teamGoal.hauls,count=teamGoal.count,complete=teamGoal.complete} or nil,
        profile=profile,careerReward=phase=="RESULTS" and st.reward or nil,queued=st.queued,autoJoin=st.autoJoin==true,saveStatus=not store and "LOCAL • NO SAVE" or not st.loaded and "LOADING" or (st.saveError and "SAVE RETRY" or (st.loadError and "LOAD UNAVAILABLE" or (st.saving and "SAVING" or (#st.pending>0 and "UNSAVED" or "SAVED")))),
        mapId=mapId,mapName=Arena.Maps[mapId].name,counts=counts,vote=votes[p.UserId],mode=mode,modeCounts=modeCounts,modeVote=modeVotes[p.UserId],rankings=publishProfile and boards:snapshot() or nil,team=teams[p.UserId],teamScores=teamScores,relayPos=relayPos,relayUntil=relayUntil,vaultPos=vaultPos,vaultLeg=vaultLeg,chargePos=chargePos,chargeUntil=chargeUntil,chargeUsed=chargeUsed[p.UserId]==true,activity=st.activity,activityTarget=st.activity and st.activity.start and lobby.activities[st.activity.kind].points[st.activity.order[st.activity.next]] or nil,trial=st.trial,trialTarget=lobby.checkpoints[st.trial.next],trialCount=#lobby.checkpoints,
        tutorial=tutorial,eventName=currentEvent,eventPos=currentPos,eventUntil=eventUntil,eventPreview=phase=="PLAYING" and eventPreview or nil,
        finalRush=playing and finalRush,identity=identity and {name=identity.config.name,final=identity.config.final,open=identity.open,eta=identity.eta,rings=#identity.rings,color=identity.config.color} or nil,
        vaultMoving=mode=="vault" and identity and identity.moving or false,vaultETA=identity and identity.seconds or 0,vaultNext=mode=="vault" and identity and identity.legs[identity.leg or 1] and identity.legs[identity.leg or 1][#identity.legs[identity.leg or 1]] or nil,
        passTarget=target,passName=targetName,passAmount=target and math.min(s.carry,Rules.capacity(scores[target])-scores[target].carry) or 0,
        dashReadyAt=st.nextDash or 0,round=round,results=phase=="RESULTS" and results or {},
        winnerText=winnerText,practiceOrb=Arena.PracticeOrb,practiceBank=Arena.PracticeBank,practiceDash=Arena.Lobby+Vector3.new(0,3,-9),landmarks=map.landmarks,mechanism=map.mechanism and {name=map.mechanism.config.label,active=map.mechanism.active,pos=map.mechanism.origin,seconds=map.mechanism.seconds,status=map.mechanism.displayStatus} or nil,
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
        lobby.live.Text=Arena.Maps[mapId].name.." • "..seconds.."s"..(mode=="teams" and ("\nCyan "..teamScore.cyan.." : "..teamScore.gold.." Gold") or (mode=="coop" and ("\nShared vault "..coopBank.." / "..coopGoal) or (leader and ("\n#1 "..leader.name.." • "..leader.points) or "")))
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
    local st={id=p.UserId,name=p.Name,activity=nil,activityBests={},committed=Profile.normalize(nil),legacyBest=0,pending={},loaded=false,saving=false,saveError=false,loadError=false,tutorial=0,nextDash=0,actionAt={},queued=false,autoJoin=false,queueTouched=false,reward=nil,trial={next=1,best=0,finished=0}}
    players[p]=st
    local resume=reconnects[p.UserId]
    if resume and resume.round==round and phase=="PLAYING" and clock()<resume.expires and next(participants)~=nil then
        reconnects[p.UserId]=nil
        participants[p.UserId]=p; scores[p.UserId]=resume.score; seats[p.UserId]=resume.seat; teams[p.UserId]=resume.team
        if resume.team then departed[resume.team]=math.max(0,departed[resume.team]-resume.score.bank) end
        st.roundSpawn=resume.spawn; st.nextDash=resume.nextDash; st.queued=false; st.autoJoin=resume.autoJoin==true; st.queueTouched=true; st.tutorial=3
    end
    p.CharacterAdded:Connect(function(c) onCharacter(p,c) end)
    if p.Character then task.spawn(onCharacter,p,p.Character) end
    task.spawn(function()
        local read=careerStore.read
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
        if st.committed.tutorialDone then st.tutorial=3 end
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
    RushFeatures.dropPower(map.rush,p.UserId)
    if phase~="RESULTS" and participants[p.UserId]==p then
        local id=p.UserId; local team=teams[id]
        if phase=="PLAYING" and st and scores[id] then
            Rules.lose(scores[id])
            reconnects[id]={round=round,score=table.clone(scores[id]),seat=seats[id],team=team,spawn=st.roundSpawn,nextDash=st.nextDash,autoJoin=st.autoJoin,expires=clock()+20}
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
    return Movement.eligible(players[p],p,root,t,lose,place)
end
actionEvent.OnServerEvent:Connect(function(p,action,arg)
    local st=players[p]
    if not st or type(action)~="string" or #action>20 then return end
    local t=clock()
    if t-(st.actionAt[action] or -100)<.15 then return end
    if action~="ready" and action~="vote" and action~="dash" and action~="equip" and action~="queue" and action~="autoJoin" and action~="mode" and action~="activity" and action~="settings" and action~="airJump" and action~="pass" then return end
    st.actionAt[action]=t
    if action=="ready" then
        st.profileRefreshAt=0
        local _,counts=Rules.mapVote(votes,mapId); stateFor(p,phase=="RESULTS" and results or ranking(),counts)
    elseif action=="queue" and not ((phase=="COUNTDOWN" or phase=="PLAYING") and participants[p.UserId]==p) and type(arg)=="boolean" then
        st.queueTouched=true; Queue.join(st,arg)
        if not arg then votes[p.UserId]=nil; modeVotes[p.UserId]=nil else
            st.activity=nil; st.activityContact=nil
            if st.tutorial<3 then
                st.tutorial=3; carryVisual(p,nil); st.profileRefreshAt=0
                table.insert(st.pending,{kind="tutorial"}); saveWorker(st)
            end
        end
        broadcast()
    elseif action=="autoJoin" and type(arg)=="boolean" then
        Queue.setAuto(st,arg,participants[p.UserId]==p)
        broadcast()
    elseif action=="settings" and st.loaded and not st.loadError then
        if type(arg)~="table" or type(arg.key)~="string" or Experience.Settings[arg.key]==nil or type(arg.value)~="boolean" then return end
        if profileView(st).settings[arg.key]~=arg.value then
            table.insert(st.pending,{kind="settings",key=arg.key,value=arg.value}); st.profileRefreshAt=0; saveWorker(st); broadcast()
        end
    elseif action=="activity" and st.tutorial>=3 and not st.queued and participants[p.UserId]~=p and type(arg)=="string" and Arcade.Activities[arg] then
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
    elseif action=="pass" and participants[p.UserId]==p then
        doRelay(p.UserId,arg,t)
    elseif action=="airJump" and Match.isActive(phase,t,endsAt) and participants[p.UserId]==p and Rush.powerMode(mode) then
        local root,hum=rootFor(p)
        if not root or not hum or not st.accepted or t<st.rejectUntil or planar(root.Position-st.accepted).Magnitude>10 then return end
        local power=map.rush and map.rush.powers[p.UserId]
        if Rush.consumeJump(power,t,hum.FloorMaterial==Enum.Material.Air,root.Position.Y,root.AssemblyLinearVelocity.Y) then
            local v=root.AssemblyLinearVelocity; root.AssemblyLinearVelocity=Vector3.new(v.X,48,v.Z)
            hum:ChangeState(Enum.HumanoidStateType.Jumping); pose(p,"jump"); fx:FireClient(p,"powerJump",root.Position,t)
        end
    elseif action=="dash" and ((Match.isActive(phase,t,endsAt) and participants[p.UserId]==p) or (participants[p.UserId]~=p and st.tutorial==2 and not st.queued)) then
        local root,hum=rootFor(p)
        local training=participants[p.UserId]~=p
        local direction=Movement.dash(st,root,hum,t,arg,training,Arena.Lobby)
        if not direction then return end
        if not training and RushFeatures.power(map.rush,p.UserId,t)=="dash" then st.nextDash=t+Rush.PowerDashCooldown end
        pose(p,"dash"); fx:FireClient(p,"dash",root.Position,direction,t)
        if training then
            st.tutorial=Experience.tutorial(st.tutorial,"dash"); st.queueTouched=true; st.queued=false; st.profileRefreshAt=0
            table.insert(st.pending,{kind="tutorial"}); saveWorker(st); fx:FireClient(p,"practice",3); broadcast()
        end
    end
end)
local field=require(script.Parent:WaitForChild("OrbField")).create(orbFolder,rng,function()
    local t=clock()
    return map,phase,Match.remaining(t,endsAt),Match.isActive(phase,t,endsAt)
end)
local function supplyLimit() return field.supply(scores) end
local spawnOrb=field.spawn
local function wave(spec,pos,count,turn)
    eventName=spec.name; eventPos=pos; eventUntil=clock()+8
    field.wave(spec,pos,count,turn)
    fx:FireAllClients("event",spec.name,pos)
end
local function updateVault(remaining,announce)
    if not map.identity then return end
    local old=map.identity.leg
    local wasMoving=map.identity.moving
    local pos=ArenaIdentity.step(map.identity,math.clamp(Rules.RoundSeconds-remaining,0,Rules.RoundSeconds))
    if mode=="vault" and pos then
        vaultPos=pos; vaultLeg=map.identity.leg or 1
        if announce and (old~=vaultLeg or (map.identity.moving and not wasMoving)) then fx:FireAllClients("vaultMove",vaultPos,map.identity.seconds) end
    end
end
local function deposit(id,s,pos,p,bot,bankTarget)
    local amount=Rules.deposit(s)
    if amount==0 then return end
    if mode=="coop" then
        local alreadyWon=Rush.coopWon(coopBank,coopGoal)
        coopBank+=amount
        if not alreadyWon and Rush.coopWon(coopBank,coopGoal) then
            for _,member in pairs(participants) do fx:FireClient(member,"coopGoal",bankTarget or pos) end
        end
    end
    if mode=="teams" and map.rush and teams[id] then
        local team=teams[id]
        if Rush.teamDeposit(map.rush.teams[team],id,amount,Rules.capacity(s)) then
            local t=clock()
            for member,side in pairs(teams) do if side==team then
                RushFeatures.grant(map.rush,member,"magnet",t)
                if participants[member] then fx:FireClient(participants[member],"teamGoal",bankTarget or pos) end
            end end
        end
    end
    local signature=p and players[p] and Career.equipped(profileView(players[p]),"deposit") or "pulse"
    if p then carryVisual(p,s); pose(p,"bank"); fx:FireClient(p,"bank",amount,pos,bankTarget,signature,Rules.capacity(s))
    else bot.model:SetAttribute("OrbRushCarry",0); Bots.pose(bot,"bank",clock()) end
    fx:FireAllClients("bankWorld",bankTarget or pos,amount,signature,id)
end
require(script.Parent:WaitForChild("MatchSimulation")).start({
    snapshot=function()
        return {phase=phase,endsAt=endsAt,map=map,participants=participants,bots=bots,players=players,
            scores=scores,seats=seats,claimSerial=claimSerial,slots=slots,mode=mode,vaultPos=vaultPos,teams=teams,
            relayPos=relayPos,relayUntil=relayUntil,chargePos=chargePos,chargeUntil=chargeUntil,chargeUsed=chargeUsed,round=round}
    end,
    setClaimSerial=function(value) claimSerial=value end,
    relayBot=function(id,t)
        local from=relayPosition(id,t); local target=relayTarget(id,t)
        local to=target and relayPosition(target,t)
        if from and to and planar(from-Arena.Bank).Magnitude>planar(to-Arena.Bank).Magnitude+5 then doRelay(id,target,t) end
    end,
    setStormCenter=function(pos) if eventName=="ORB STORM" and pos then eventPos=pos end end,
    clock=clock,rootFor=rootFor,scoreFor=scoreFor,eligible=eligible,place=place,lobbyPos=lobbyPos,fx=fx,pose=pose,
    lobby=lobby,orbFolder=orbFolder,field=field,updateVault=updateVault,carryVisual=carryVisual,supplyLimit=supplyLimit,spawnOrb=spawnOrb,deposit=deposit,
})
local function anyQueued()
    for _,st in pairs(players) do if st.queued then return true end end
    return false
end
local function intermission()
    RushFeatures.clearPickups(map.rush); RushFeatures.clearCapacity(map.rush)
    coopBank,coopGoal=0,0; finalRush=false
    phase="INTERMISSION"; reconnects={}; votes={}; modeVotes={}; scores={}; participants={}; bots={}; results={}; seats={}; teams={}; departed={cyan=0,gold=0}; claimSerial=0; relayPos=nil; relayUntil=0
    botFolder:ClearAllChildren(); field.clear()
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
    mapId=chosen; mode=Modes.choose(modeVotes)
    maps:ClearAllChildren()
    local valid
    local reason
    map,valid,reason=RoundLayout.build(maps,mapId,mode,rng)
    if not valid then
        warn("ORB_RUSH_LAYOUT_REJECTED",mapId,mode,reason)
        for p,st in pairs(players) do if st.queued then fx:FireClient(p,"layoutUnavailable") end end
        return false
    end
    ArenaIdentity.step(map.identity,0)
    updateVault(Rules.RoundSeconds,false)
    local roster={}
    for _,p in ipairs(Players:GetPlayers()) do if players[p] and players[p].queued then table.insert(roster,p) end end
    if #roster==0 then return false end
    for i=#roster,2,-1 do local j=rng:NextInteger(1,i); roster[i],roster[j]=roster[j],roster[i] end
    round+=1
    eventPlan=Experience.eventPlan(rng:NextInteger(1,2147483646)); eventPreview=nil
    if Rush.powerMode(mode) then eventPlan[65]={name="ORB STORM",pattern="storm"}; eventPlan[30]={name="ORB STORM",pattern="storm"} end
    local count=math.max(#roster,Rules.TargetPlayers); slots=count
    coopBank,coopGoal=0,mode=="coop" and Rush.coopGoal(count) or 0
    local function startPos(i)
        -- Use the actual positions verified by ArenaClarity.
        local index=count<=#map.spawns and math.floor((i-1)*#map.spawns/count)+1 or (i-1)%#map.spawns+1
        return map.spawns[index]
    end
    phase="COUNTDOWN"; seconds=3; endsAt=clock()+3
    for i,p in ipairs(roster) do
        local st=players[p]
        if st then
            Queue.nextRound(st)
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
    RushFeatures.spawnCapacity(map.rush,map,field,clock(),Rules.RoundSeconds)
    local initialSupply=supplyLimit(); local placed=0
    for _=1,initialSupply do if spawnOrb() then placed+=1 end end
    if placed<initialSupply then warn("ORB_INITIAL_SUPPLY_SHORT",mapId,mode,placed,initialSupply) end
    for _,node in ipairs(map.orbNodes) do spawnOrb("purple",node.pos,true) end
    fx:FireAllClients("start",mapId)
    local triggered={}; finalRush=false
    while clock()<endsAt and next(participants)~=nil do
        seconds=math.max(1,math.ceil(endsAt-clock()))
        if map.chargeSpot and clock()>=chargeUntil then map.chargeSpot=nil end
        if map.relaySpot and clock()>=relayUntil then map.relaySpot=nil end
        if seconds<=Identity.FinalSeconds and not finalRush then
            finalRush=true
            local spec=map.identity.config
            local pos=map.hotspots[(round-1)%#map.hotspots+1]
            -- A single authored formation at 15s; never spawn during the last 10s.
            if seconds>Identity.DepositSeconds then field.wave({pattern=spec.style},pos,8,round%4) end
            eventName=spec.final; eventPos=pos; eventUntil=math.min(endsAt-10,clock()+5)
            for _,p in pairs(participants) do fx:FireClient(p,"finalRush",spec.final,Color3.fromRGB(table.unpack(spec.color))) end
        end
        local upcoming=Match.previewEvent(triggered,seconds)
        if upcoming and (not eventPreview or eventPreview.at~=upcoming.at) then
            local spec=eventPlan[upcoming.at] or Arcade.Events[upcoming.at]
            eventPreview={at=upcoming.at,name=spec.name,pattern=spec.pattern,count=upcoming.count,pos=map.hotspots[rng:NextInteger(1,#map.hotspots)],turn=rng:NextInteger(0,3),untilAt=endsAt-upcoming.at}
            fx:FireAllClients("eventPreview",spec.name,eventPreview.pos)
        end
        local e=Match.nextEvent(triggered,seconds)
        if e and not finalRush then
            local preview=eventPreview and eventPreview.at==e.at and eventPreview or nil
            local pos=preview and preview.pos or map.hotspots[rng:NextInteger(1,#map.hotspots)]
            wave(eventPlan[e.at] or Arcade.Events[e.at],pos,e.count,preview and preview.turn)
            eventPreview=nil
            if (mode=="vault" or mode=="haul") and (e.at==65 or e.at==20) then
                chargePos=map.plan.charge
                chargeUntil=chargePos and clock()+10 or 0; chargeUsed={}
                map.chargeSpot=chargePos
                if chargePos then fx:FireAllClients("chargeOpen",chargePos,chargeUntil) end
            end
            if e.at==43 and mode~="vault" then
                local _,theme=Career.season(os.time())
                relayPos=map.plan.relay
                relayUntil=relayPos and clock()+12 or 0; map.relaySpot=relayPos
                if relayPos then fx:FireAllClients("relay",relayPos,relayUntil,theme.event) end
            end
        end
        if eventPreview and triggered[eventPreview.at] then eventPreview=nil end
        broadcast(); task.wait(.25)
    end
    eventPreview=nil
    return next(participants)~=nil
end
local function finish()
    phase="RESULTS"; finalRush=false; seconds=0; endsAt=clock()+Rules.ResultsSeconds
    results=ranking()
    local winners,best=Arcade.winners(mode,scores)
    local teamTotals,winningTeams
    if mode=="teams" then winners,best,teamTotals,winningTeams=Modes.winners(scores,teams,departed) end
    if mode=="coop" then
        winners={}; best=coopBank
        if Rush.coopWon(coopBank,coopGoal) then for id in pairs(scores) do table.insert(winners,id) end end
    end
    local names={}
    for _,id in ipairs(winners) do
        local p=participants[id]; local b=bots[id]
        table.insert(names,p and p.DisplayName or (b and b.name or "Player"))
    end
    if mode=="coop" then
        winnerText=(Rush.coopWon(coopBank,coopGoal) and "VAULT FILLED!" or "VAULT NOT FILLED").." • "..coopBank.." / "..coopGoal
    elseif mode=="teams" and best>0 then
        winnerText=(winningTeams.cyan and winningTeams.gold and "Team tie" or (winningTeams.cyan and "Cyan wins" or "Gold wins")).." • "..teamTotals.cyan.." : "..teamTotals.gold
    else
        local unit=mode=="haul" and " full hauls" or " points"
        winnerText=best>0 and (#names>1 and "Shared victory • "..best..unit or (names[1].." wins • "..best..unit)) or (mode=="haul" and "No full hauls completed" or "No points banked")
    end
    chargePos=nil; chargeUntil=0; relayPos=nil; relayUntil=0
    field.clear(); RushFeatures.clearPickups(map.rush); RushFeatures.clearCapacity(map.rush)
    if map.rush then table.clear(map.rush.powers) end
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
        if participants[p.UserId]==p then Queue.nextRound(st); carryVisual(p,nil); place(p,lobbyPos(p)) end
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
            elseif b then
                b.model:PivotTo(CFrame.new(lobby.podium[i])); if table.find(winners,row.id) then Bots.pose(b,"victory",clock()) end
            end
        end
    end
    -- Personal victory audio must not depend on snapshot/RemoteEvent ordering.
    for id,p in pairs(participants) do
        if players[p] then fx:FireClient(p,"finish",winnerText,mode=="coop" and #winners>0 or (mode~="coop" and best>0),Career.equipped(profileView(players[p]),"celebration"),table.find(winners,id)~=nil) end
    end
    local nextResultsBroadcast=0
    while clock()<endsAt and next(players)~=nil do
        local now=clock()
        -- Pose choreography needs a finer clock than network score snapshots.
        for _,bot in pairs(bots) do if bot.model.Parent then Bots.animateIdle(bot,now) end end
        if now>=nextResultsBroadcast then broadcast(); nextResultsBroadcast=now+.25 end
        task.wait(.05)
    end
end
task.spawn(function()
    while true do
        while not anyQueued() do
            if phase~="WAITING" then
                phase="WAITING"; reconnects={}; seconds=0; endsAt=0; scores={}; participants={}; bots={}; votes={}; modeVotes={}; teams={}; departed={cyan=0,gold=0}; relayPos=nil; relayUntil=0; results={}; botFolder:ClearAllChildren(); field.clear()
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
