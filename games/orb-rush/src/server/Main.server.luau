-- Orb Rush: server-authoritative match, pickup and career orchestration.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local ModeRegistry=require(RS.Shared.ModeRegistry)
local DS=game:GetService("DataStoreService")
local Http=game:GetService("HttpService")
local Run=game:GetService("RunService")
local Analytics=game:GetService("AnalyticsService")
local TelemetryPolicy=require(RS:WaitForChild("Shared"):WaitForChild("TelemetryPolicy"))
local JoinSource=require(RS:WaitForChild("Shared"):WaitForChild("JoinSource"))
local telemetry=TelemetryPolicy.new(function(p,event,value,mode,humanBucket,detail)
    if Run:IsStudio() then return end
    Analytics:LogCustomEvent(p,event,value,{
        [Enum.AnalyticsCustomFieldKeys.CustomField01.Name]=mode,
        [Enum.AnalyticsCustomFieldKeys.CustomField02.Name]=humanBucket,
        [Enum.AnalyticsCustomFieldKeys.CustomField03.Name]=detail,
    })
end,function(event,mode,humanBucket,arena,detail,value)
    warn("ORB_TELEMETRY",event,mode,humanBucket,arena,detail,value)
end,function(p,step,name)
    if Run:IsStudio() then return end
    Analytics:LogOnboardingFunnelStepEvent(p,step,name)
end)
local Rules=require(RS:WaitForChild("Shared"):WaitForChild("Rules"))
local Profile=require(RS.Shared:WaitForChild("Profile"))
local Marketplace=game:GetService("MarketplaceService")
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
local Scoring=require(RS.Shared:WaitForChild("RoundScoring"))
local RoundEvents=require(script.Parent:WaitForChild("RoundEvents"))
local RoundRoster=require(RS.Shared:WaitForChild("RoundRoster"))
local RoundLayout=require(script.Parent:WaitForChild("RoundLayout"))
local Queue=require(RS.Shared:WaitForChild("QueueRules"))
local Bots=require(script.Parent:WaitForChild("Bots"))
local BadgeAwards=require(script.Parent:WaitForChild("BadgeAwards"))
local ReferralReward=require(script.Parent:WaitForChild("ReferralReward"))
local Boards=require(script.Parent:WaitForChild("Leaderboards"))
local boards=Boards.new()
local StorageEpoch=require(RS.Shared:WaitForChild("StorageEpoch"))
-- Local Studio playtests never touch the real profile store.
local badges=BadgeAwards.new(BadgeAwards.List,function(userId,badgeId)
    return game:GetService("BadgeService"):AwardBadgeAsync(userId,badgeId)
end,task.spawn,task.wait,warn)
local function earnBadges(p,st,keys)
    for _,key in ipairs(keys) do
        -- Studio never awards; it reports what a live server would have.
        if Run:IsStudio() then print("ORB_QA_BADGE",key) else badges.earn(st,p.UserId,key) end
    end
end
local store=not Run:IsStudio() and DS:GetDataStore(StorageEpoch.profileNamespace) or nil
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
-- The top three stay on the lobby podium, still celebrating, until the next
-- round starts. Robots stand there themselves; a human finisher is shown by
-- an animated copy of their avatar while the player stays free in the lobby.
local podiumFolder=Instance.new("Folder"); podiumFolder.Name="Podium finishers"; podiumFolder.Parent=rootFolder
local podiumBots={}
local podiumGeneration=0
local function clearPodium() podiumGeneration+=1; podiumFolder:ClearAllChildren(); table.clear(podiumBots) end
-- Standard Roblox avatar emotes: cheer for the winner, wave for the others.
local PodiumEmote={winner="rbxassetid://507770677",finisher="rbxassetid://507770239"}
local function podiumDouble(p,slot,winner)
    local generation=podiumGeneration
    local hum=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
    local name=p.DisplayName
    task.spawn(function()
        local ok,description=pcall(function()
            return hum and hum:GetAppliedDescription() or Players:GetHumanoidDescriptionFromUserId(math.max(1,p.UserId))
        end)
        if not ok or not description then return end
        local built,model=pcall(function() return Players:CreateHumanoidModelFromDescription(description,Enum.HumanoidRigType.R15) end)
        if not built or not model then return end
        if generation~=podiumGeneration then model:Destroy(); return end
        model.Name=name.." podium"
        local double=model:FindFirstChildOfClass("Humanoid")
        local root=model:FindFirstChild("HumanoidRootPart")
        if not double or not root then model:Destroy(); return end
        double.DisplayName=name; double.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOff
        double.NameDisplayDistance=45; double.BreakJointsOnDeath=false
        for _,part in ipairs(model:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide=false; part.CanQuery=false; part.CanTouch=false end
        end
        root.Anchored=true
        model:PivotTo(CFrame.new(lobby.podium[slot]))
        model.Parent=podiumFolder
        local animator=double:FindFirstChildOfClass("Animator") or Instance.new("Animator")
        animator.Parent=double
        local emote=Instance.new("Animation"); emote.AnimationId=winner and PodiumEmote.winner or PodiumEmote.finisher
        local okTrack,track=pcall(function() return animator:LoadAnimation(emote) end)
        if okTrack and track then track.Looped=true; track:Play() end
    end)
end
local rng=Random.new()
local session=Http:GenerateGUID(false)
local mapId="stadium"
local previousPlayedMap=nil
local mapChoices,mapVoteEndsAt,lockedMap={},0,nil
local voteOpensAt=0 -- intermission breather: no ballot before this
local map=Arena.build(maps,mapId)
local phase="WAITING"
local seconds=0
local round=0
local endsAt=0
local scores,participants,bots,votes={}, {}, {}, {}
local seats,claimSerial,slots={},0,0
local seatSpawns={} -- seat number -> starting position this round
local mode,modeVotes,teams,departed="solo",{}, {}, {cyan=0,gold=0}
local eventMode=Arcade.eventMode(os.time())
local relayPos,relayUntil=nil,0
local chargePos,chargeUntil,chargeUsed=nil,0,{}
local vaultLeg,vaultPos=-1,Arena.Bank
local coopBank,coopGoal=0,0
local players={}
local reconnects={}
local results={}
local winnerText=""
local lastChampion=nil
local lastChampionId=nil
local eventName=""
local eventPos=nil
local eventUntil=0
local eventPreview=nil
local finalRush=false
local now=workspace.GetServerTimeNow
local function clock() return now(workspace) end
local function lockArena(t)
    if phase=="INTERMISSION" and t>=mapVoteEndsAt and not lockedMap then
        lockedMap=Rules.mapBallotVote(votes,mapChoices)
    end
end
local function humanCount(queued)
    local count=0
    if queued then
        for _,st in pairs(players) do if st.queued then count+=1 end end
    else
        for _ in pairs(participants) do count+=1 end
    end
    return count
end
local function diag(event,detail,value,queued)
    telemetry.diagnostic(event,clock(),mode,humanCount(queued),mapId,detail,value)
end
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
local saveWorker,reconcileBoards=careerStore.save,careerStore.reconcileBoards
local function profileView(st)
    return Career.withAccess(careerStore.view(st),st.premium)
end
local function verifiedAccess(p)
    local access={}
    -- Permanent Roblox game-pass ownership. No client-provided grant.
    -- Studio never grants a paid item or performs a real purchase.
    if Run:IsStudio() then return access end
    local remaining=#Career.Offers
    for _,offer in ipairs(Career.Offers) do
        task.spawn(function()
            if type(offer.passId)=="number" and offer.passId>0 then
                local ok,owned=pcall(function() return Marketplace:UserOwnsGamePassAsync(p.UserId,offer.passId) end)
                if ok and owned==true then access[offer.id]=true end
            end
            remaining-=1
        end)
    end
    -- Concurrent requests use MarketplaceService's transparent batching.
    while remaining>0 do task.wait() end
    return access
end
local Movement=require(script.Parent:WaitForChild("Movement"))
local function place(p,pos)
    local st=players[p]
    if not st then return end
    telemetry.exit(p,st,clock(),"cancelled")
    st.telemetryOnShuttle=false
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
    char:SetAttribute("OrbRushOutfit",Career.equipped(data,"outfit"))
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
    if players[p] then telemetry.exit(p,players[p],clock(),"cancelled") end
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
    local _,modeCounts=Arcade.chooseBallot(modeVotes,eventMode)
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
        canJumpIn=RoundRoster.canTakeOver(phase,endsAt-nowTime,scores[p.UserId]~=nil,bots),activeHumans=humanCount(false),activeRobots=(function() local n=0; for _ in pairs(bots) do n+=1 end; return n end)(),queuedHumans=humanCount(true),
        profile=profile,careerReward=phase=="RESULTS" and st.reward or nil,queued=st.queued,autoJoin=st.autoJoin==true,saveStatus=not store and "LOCAL • NO SAVE" or not st.loaded and "LOADING" or (st.saveError and "SAVE RETRY" or (st.loadError and "LOAD UNAVAILABLE" or (st.saving and "SAVING" or (#st.pending>0 and "UNSAVED" or "SAVED")))),
        mapId=mapId,mapName=Arena.Maps[mapId].name,voteStage=phase=="INTERMISSION" and Rules.voteStage(nowTime,mapVoteEndsAt,endsAt,voteOpensAt) or nil,mapChoices=phase=="INTERMISSION" and mapChoices or nil,mapVoteEndsAt=mapVoteEndsAt,lockedMap=lockedMap,counts=counts,vote=votes[p.UserId],mode=mode,modeCounts=modeCounts,modeVote=modeVotes[p.UserId],eventMode=eventMode,rankings=publishProfile and boards:snapshot() or nil,team=teams[p.UserId],teamScores=teamScores,relayPos=relayPos,relayUntil=relayUntil,vaultPos=vaultPos,vaultLeg=vaultLeg,chargePos=chargePos,chargeUntil=chargeUntil,chargeUsed=chargeUsed[p.UserId]==true,activity=st.activity,activityTarget=st.activity and st.activity.start and lobby.activities[st.activity.kind].points[st.activity.order[st.activity.next]] or nil,trial=st.trial,trialTarget=lobby.checkpoints[st.trial.next],trialCount=#lobby.checkpoints,
        tutorial=tutorial,eventName=currentEvent,eventPos=currentPos,eventUntil=eventUntil,eventPreview=phase=="PLAYING" and eventPreview or nil,
        finalRush=playing and finalRush,identity=identity and {name=identity.config.name,final=identity.config.final,open=identity.open,eta=identity.eta,rings=#identity.rings,color=identity.config.color} or nil,
        vaultMoving=(ModeRegistry.get(mode).movingVault) and identity and identity.moving or false,vaultETA=identity and identity.seconds or 0,vaultNext=(ModeRegistry.get(mode).movingVault) and identity and identity.legs[identity.leg or 1] and identity.legs[identity.leg or 1][#identity.legs[identity.leg or 1]] or nil,
        passTarget=target,passName=targetName,passAmount=target and math.min(s.carry,Rules.capacity(scores[target])-scores[target].carry) or 0,
        dashReadyAt=st.nextDash or 0,round=round,results=phase=="RESULTS" and results or {},
        winnerText=winnerText,practiceOrb=Arena.PracticeOrb,practiceBank=Arena.PracticeBank,practiceBoost=Arena.PracticeBoost,landmarks=map.landmarks,bankCut=map.bankCut and {entry=map.bankCut.entry,runup=map.bankCut.seed,outward=map.bankCut.outward,right=map.bankCut.right} or nil,mechanism=map.mechanism and not map.mechanism.retired and {name=map.mechanism.config.label,active=map.mechanism.active,pos=map.mechanism.origin,seconds=map.mechanism.seconds,status=map.mechanism.displayStatus} or nil,
    })
end
local function broadcast()
    lockArena(clock())
    local rows=phase=="RESULTS" and results or ranking()
    local _,counts=Rules.mapBallotVote(votes,mapChoices)
    local bests={}
    for p,st in pairs(players) do
        local points=st.publicProfile and st.publicProfile.soloBest or st.committed.soloBest
        if points>0 then table.insert(bests,{name=p.DisplayName,points=points}) end
        stateFor(p,rows,counts)
    end
    table.sort(bests,function(a,b) return a.points==b.points and a.name<b.name or a.points>b.points end)
    local lines={}
    for i=1,math.min(3,#bests) do table.insert(lines,i..". "..bests[i].name.."  "..bests[i].points) end
    local hasWinner=lastChampion~=nil
    lobby.board.Text=#lines>0 and table.concat(lines,"\n") or "No solo scores yet"
    lobby.board.Size=UDim2.fromScale(.9,hasWinner and .46 or .72)
    lobby.champion.Visible=hasWinner
    lobby.championDivider.Visible=hasWinner
    lobby.champion.Text=hasWinner and ("LAST ROUND  |  "..lastChampion) or ""
    lobby.championAvatar.Visible=hasWinner and lastChampionId~=nil
    lobby.championAvatar.Image=lastChampionId and ("rbxthumb://type=AvatarHeadShot&id="..lastChampionId.."&w=150&h=150") or ""
    lobby.champion.Position=UDim2.fromScale(lastChampionId and .19 or .05,.74)
    lobby.champion.Size=UDim2.fromScale(lastChampionId and .76 or .9,.22)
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
    if participants[p.UserId]~=p then c:SetAttribute("OrbRushCarry",Experience.practiceCarry(st.tutorial)) end
    hum.Died:Connect(function()
        if phase=="PLAYING" and participants[p.UserId]==p then lose(p,"Respawn") end
    end)
end
local function refreshPremium(p,st)
    if st.premiumBusy or not st.loaded or players[p]~=st then return end
    st.premiumBusy=true
    local access=verifiedAccess(p)
    st.premiumBusy=false
    if players[p]~=st then return end
    st.premium=access; st.profileRefreshAt=0; syncCosmetics(p,st); broadcast()
end
local function onPlayer(p)
    if players[p] then return end
    local st={id=p.UserId,name=p.Name,premium={},activity=nil,activityBests={},committed=Profile.normalize(nil),pending={},loaded=false,saving=false,saveError=false,loadError=false,tutorial=3,nextDash=0,actionAt={},queued=false,autoJoin=false,queueTouched=false,browsing=false,reward=nil,trial={next=1,best=0,finished=0}}
    Queue.fresh(st) -- auto-join: queued for the next round until they sit out
    players[p]=st
    -- PlayerAdded fires while the device is still loading or showing an ad.
    -- Rounds wait for Connected, so nobody's first round runs behind one.
    st.joinedAt=clock()
    st.present=p.Presence==Enum.PlayerPresence.Connected
    if not st.present then
        local connection
        connection=p:GetPropertyChangedSignal("Presence"):Connect(function()
            if p.Presence~=Enum.PlayerPresence.Connected then return end
            connection:Disconnect(); st.present=true
        end)
    end
    telemetry.onboard(p,st,1)
    -- Launch data can arrive a few seconds after join (invite notifications),
    -- so poll briefly, as Roblox's invite-prompt guide recommends.
    task.spawn(function()
        for _=1,10 do
            if players[p]~=st then return end
            local ok,data=pcall(function() return p:GetJoinData() end)
            st.invitedBy=st.invitedBy or ReferralReward.inviter(ok and data,p.UserId) or nil
            local source=ok and type(data)=="table" and JoinSource.parse(data.LaunchData) or nil
            if source then telemetry.joinSource(p,st,source,humanCount(false)); return end
            task.wait(1)
        end
    end)
    local resume=RoundRoster.rejoin(scores,seats,teams,departed,reconnects,p.UserId,round,phase,clock(),next(participants)~=nil)
    if resume then
        participants[p.UserId]=p
        st.roundSpawn=resume.spawn; st.nextDash=resume.nextDash; st.queued=false; st.autoJoin=resume.autoJoin==true; st.queueTouched=true; st.tutorial=3
    end
    p.CharacterAdded:Connect(function(c) onCharacter(p,c) end)
    if p.Character then task.spawn(onCharacter,p,p.Character) end
    task.spawn(function()
        local read=careerStore.read
        local ok,value=read(StorageEpoch.careerKey(p.UserId))
        st.committed=Profile.normalize(ok and value or nil)
        local saved=profileView(st).arcadeBests
        if saved then
            local parkour=(saved.parkour or 0)/1000
            local sprint=(saved.sprint or 0)/1000
            if parkour>0 then st.trial.best=st.trial.best>0 and math.min(st.trial.best,parkour) or parkour end
            if sprint>0 then
                local current=st.activityBests.sprint or 0
                st.activityBests.sprint=current>0 and math.min(current,sprint) or sprint
            end
        end
        if ok then
            local _,week=Career.periods(os.time())
            reconcileBoards(st,week)
            for key in pairs(st.committed.soloWeeks) do if tonumber(key)~=week then reconcileBoards(st,tonumber(key)) end end
        end
        if not ok then st.loadError=true; warn("Orb Rush career load failed for",p.UserId) end
        st.newcomer=ok and ReferralReward.newcomer(st.committed)
        st.loaded=true; st.loadedAt=clock()
        if st.committed.tutorialDone then
            st.tutorial=3
            if participants[p.UserId]~=p then carryVisual(p,nil) end
        end
        saveWorker(st)
        if players[p]==st then syncCosmetics(p,st); broadcast(); refreshPremium(p,st) end
    end)
    broadcast()
end
local retired={}
Players.PlayerAdded:Connect(onPlayer)
for _,p in ipairs(Players:GetPlayers()) do onPlayer(p) end
-- Native purchase-finished signal is not an ownership grant. Recheck Roblox.
Marketplace.PromptGamePassPurchaseFinished:Connect(function(p,id,purchased)
    if not purchased or not players[p] then return end
    for _,offer in ipairs(Career.Offers) do if offer.passId>0 and offer.passId==id then
        task.spawn(refreshPremium,p,players[p]); break
    end end
end)
task.spawn(function()
    while true do
        task.wait(60)
        local enabled=false; for _,offer in ipairs(Career.Offers) do if offer.passId>0 then enabled=true; break end end
        if enabled then for p,st in pairs(players) do task.spawn(refreshPremium,p,st) end end
    end
end)
Players.PlayerRemoving:Connect(function(p)
    lockArena(clock())
    local st=players[p]
    if st then
        telemetry.exit(p,st,clock(),"cancelled")
        if #st.pending>0 then retired[st]=true; saveWorker(st) end
        players[p]=nil
    end
    RushFeatures.dropPower(map.rush,p.UserId)
    if phase~="RESULTS" and participants[p.UserId]==p then
        local id=p.UserId
        RoundRoster.leave(scores,seats,teams,departed,reconnects,id,round,phase,clock(),st and {spawn=st.roundSpawn,nextDash=st.nextDash,autoJoin=st.autoJoin})
        participants[id]=nil
    end
    if not lockedMap then votes[p.UserId]=nil end; modeVotes[p.UserId]=nil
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
-- Everything about a player's own state when they take a seat, at the start or late.
local function takeSeat(p,st,spawn)
    Queue.nextRound(st)
    participants[p.UserId]=p
    telemetry.onboard(p,st,2) -- auto-join: step 2 is entering the first round
    if st.finishedMatch or (st.loaded and profileView(st).rounds>0) then telemetry.onboard(p,st,6) end
    st.roundSpawn=spawn; st.nextDash=0; st.trial={next=1,best=st.trial.best,finished=0}; st.trialContact=nil; st.activity=nil; st.activityContact=nil
    place(p,spawn); carryVisual(p,scores[p.UserId]); syncCosmetics(p,st)
end
local function modeObjective(s) return Arcade.objective(mode,s) end
-- Late arrival takes over a robot. Nothing here yields before the swap is complete.
local function jumpIn(p,st,t)
    local taken=table.clone(bots)
    local robot=RoundRoster.takeOver(scores,seats,teams,departed,bots,p.UserId,phase,endsAt-t,modeObjective)
    if not robot then return false end
    reconnects[p.UserId]=nil
    RushFeatures.dropPower(map.rush,robot)
    taken[robot].model:Destroy()
    takeSeat(p,st,seatSpawns[seats[p.UserId]])
    st.profileRefreshAt=0
    return true
end
actionEvent.OnServerEvent:Connect(function(p,action,arg)
    local st=players[p]
    if not st or type(action)~="string" or #action>20 then return end
    local t=clock()
    if t-(st.actionAt[action] or -100)<.15 then return end
    if action~="ready" and action~="vote" and action~="dash" and action~="equip" and action~="queue" and action~="autoJoin" and action~="mode" and action~="activity" and action~="settings" and action~="airJump" and action~="pass" and action~="browsing" and action~="jumpIn" then return end
    st.actionAt[action]=t
    lockArena(t)
    if action=="ready" then
        st.profileRefreshAt=0
        local _,counts=Rules.mapBallotVote(votes,mapChoices); stateFor(p,phase=="RESULTS" and results or ranking(),counts)
    elseif action=="queue" and not ((phase=="COUNTDOWN" or phase=="PLAYING") and participants[p.UserId]==p) and type(arg)=="boolean" then
        st.queueTouched=true; Queue.join(st,arg)
        if not arg then if not lockedMap then votes[p.UserId]=nil end; modeVotes[p.UserId]=nil else
            if st.tutorial<3 then
                st.tutorial=3; carryVisual(p,nil); st.profileRefreshAt=0
                table.insert(st.pending,{kind="tutorial"}); saveWorker(st)
            end
        end
        broadcast()
    elseif action=="jumpIn" then
        if jumpIn(p,st,t) then broadcast() end
    elseif action=="autoJoin" and type(arg)=="boolean" then
        Queue.setAuto(st,arg,participants[p.UserId]==p)
        broadcast()
    elseif action=="browsing" and type(arg)=="boolean" then
        st.browsing=arg -- locker/shop open: the next round starts without them
    elseif action=="settings" and st.loaded and not st.loadError then
        if type(arg)~="table" or type(arg.key)~="string" or Experience.Settings[arg.key]==nil or type(arg.value)~="boolean" then return end
        if profileView(st).settings[arg.key]~=arg.value then
            table.insert(st.pending,{kind="settings",key=arg.key,value=arg.value}); st.profileRefreshAt=0; saveWorker(st); broadcast()
        end
    elseif action=="activity" and participants[p.UserId]~=p and type(arg)=="string" and Arcade.Activities[arg] and lobby.activities[arg] then
        if t-(st.activityStartedAt or -100)<1 then return end
        local root=rootFor(p); local station=lobby.activities[arg]
        if not root or (root.Position-station.start).Magnitude>12 then return end
        st.activityStartedAt=t; st.activity=Arcade.activityStart(arg,t,rng:NextInteger(1,2147483646),st.activityBests[arg]); st.activityContact=nil
        st.trial={next=1,best=st.trial.best,finished=0}; st.trialContact=nil
        fx:FireClient(p,"activityStart",Arcade.Activities[arg].name); broadcast()
    elseif action=="mode" and phase=="INTERMISSION" and st.queued and lockedMap and Rules.voteStage(t,mapVoteEndsAt,endsAt,voteOpensAt)=="mode" and type(arg)=="string" and table.find(Arcade.ballotOrder(eventMode),arg) then
        modeVotes[p.UserId]=arg; broadcast()
    elseif action=="equip" and not (phase=="PLAYING" and participants[p.UserId]==p) and phase~="COUNTDOWN" and st.loaded and not st.loadError then
        if type(arg)~="table" or type(arg.slot)~="string" or type(arg.item)~="string" or #arg.slot>12 or #arg.item>24 then return end
        local item=Career.item(arg.slot,arg.item)
        if not item then return end
        if item.premium then
            -- Ownership may have changed since the cached locker snapshot.
            refreshPremium(p,st)
            if players[p]~=st or st.premiumBusy or not st.loaded or st.loadError or phase=="COUNTDOWN" or (phase=="PLAYING" and participants[p.UserId]==p) then return end
        end
        local data=profileView(st)
        if Career.canEquip(data,arg.slot,arg.item) and Career.equipped(data,arg.slot)~=arg.item then
            table.insert(st.pending,{kind=item.premium and "premium_choice" or "equip",id=session..":equip:"..Http:GenerateGUID(false),slot=arg.slot,item=arg.item})
            st.profileRefreshAt=0; syncCosmetics(p,st); saveWorker(st); broadcast()
        end
    elseif action=="vote" and phase=="INTERMISSION" and st.queued and Rules.voteStage(t,mapVoteEndsAt,endsAt,voteOpensAt)=="arena" and type(arg)=="string" and table.find(mapChoices,arg) then
        votes[p.UserId]=arg; broadcast()
    elseif action=="pass" and participants[p.UserId]==p then
        doRelay(p.UserId,arg,t)
    elseif action=="airJump" and Match.isActive(phase,t,endsAt) and participants[p.UserId]==p and Rush.powerMode(mode) then
        local root,hum=rootFor(p)
        if not root or not hum or not st.accepted or t<st.rejectUntil or planar(root.Position-st.accepted).Magnitude>10 then return end
        local power=map.rush and map.rush.powers[p.UserId]
        if Rush.consumeJump(power,t,hum.FloorMaterial==Enum.Material.Air,root.Position.Y,root.AssemblyLinearVelocity.Y) then
            local v=root.AssemblyLinearVelocity; root.AssemblyLinearVelocity=Vector3.new(v.X,48,v.Z); st.airUntil=t+.30
            hum:ChangeState(Enum.HumanoidStateType.Jumping); pose(p,"jump"); fx:FireClient(p,"powerJump",root.Position,t)
        end
    elseif action=="dash" and ((Match.isActive(phase,t,endsAt) and participants[p.UserId]==p) or (participants[p.UserId]~=p and st.tutorial==2 and not st.queued)) then
        local root,hum=rootFor(p)
        local training=participants[p.UserId]~=p
        local direction=Movement.dash(st,root,hum,t,arg,training,Arena.Lobby)
        if not direction then return end
        if not training and RushFeatures.power(map.rush,p.UserId,t)=="dash" then st.nextDash=t+Rush.PowerDashCooldown end
        pose(p,"dash"); fx:FireClient(p,"dash",root.Position,direction,t)

    end
end)
local field=require(script.Parent:WaitForChild("OrbField")).create(orbFolder,rng,function()
    local t=clock()
    return map,phase,Match.remaining(t,endsAt),Match.isActive(phase,t,endsAt)
end,clock)
local function supplyLimit() return field.supply(scores) end
local function spawnOrb(...)
    local spawned=field.spawn(...)
    if not spawned and Match.isActive(phase,clock(),endsAt) and Rules.canSpawn(Match.remaining(clock(),endsAt)) then
        diag("supply_shortfall","refill",1,false)
    end
    return spawned
end
local function wave(spec,pos,count,turn)
    local placed,actualCenter=field.wave(spec,pos,count,turn)
    if placed<count then warn("ORB_EVENT_SUPPLY_SHORT",mapId,mode,spec.name,placed,count); diag("supply_shortfall","event",count-placed,false) end
    if placed>0 then
        eventName=spec.name; eventPos=actualCenter or pos; eventUntil=clock()+8
        fx:FireAllClients("event",spec.name,eventPos)
    end
end
local function updateVault(remaining,announce)
    if not map.identity then return end
    local old=map.identity.leg
    local wasMoving=map.identity.moving
    local pos=ArenaIdentity.step(map.identity,math.clamp(Rules.RoundSeconds-remaining,0,Rules.RoundSeconds))
    if (ModeRegistry.get(mode).movingVault) and pos then
        vaultPos=pos; vaultLeg=map.identity.leg or 1
        if announce and (old~=vaultLeg or (map.identity.moving and not wasMoving)) then fx:FireAllClients("vaultMove",vaultPos,map.identity.seconds) end
    end
end
-- An invited newcomer just banked: give both friends the Duo Comet trail.
local function grantDuo(p,st)
    local inviterId=ReferralReward.claim(st)
    if not inviterId then return end
    local inviter=Players:GetPlayerByUserId(inviterId)
    local both={{p,st},{inviter,inviter and players[inviter]}}
    for i=1,2 do
        local who,record=both[i][1],both[i][2]
        if who and record then
            if not careerStore.view(record).duo then
                table.insert(record.pending,table.clone(ReferralReward.Entry)); record.profileRefreshAt=0
                saveWorker(record); fx:FireClient(who,"duo")
            end
        elseif store then
            local absent=ReferralReward.absent(inviterId,Profile.normalize(nil))
            retired[absent]=true; saveWorker(absent)
        end
    end
end
local function deposit(id,s,pos,p,bot,bankTarget,targetKind)
    local team=(ModeRegistry.get(mode).teamPlay) and teams[id]
    local teamGoal=team and map.rush and map.rush.teams[team]
    local at=clock()
    local amount,shared,coopCompleted,teamCompleted,hot,raw=Scoring.depositAt(mode,s,id,teamGoal,coopBank,coopGoal,phase,at,endsAt,targetKind)
    if amount==0 then return end
    if p and players[p] then earnBadges(p,players[p],BadgeAwards.deposit(amount,hot,endsAt-at)) end
    if p and players[p] then telemetry.first(p,players[p],"first_bank",mode,humanCount(false),mapId); telemetry.onboard(p,players[p],4) end
    coopBank=shared
    if coopCompleted then
        for _,member in pairs(participants) do fx:FireClient(member,"coopGoal",bankTarget or pos) end
    end
    if teamCompleted then
        local t=clock()
        for member,side in pairs(teams) do if side==team then
            RushFeatures.grant(map.rush,member,"magnet",t)
            if participants[member] then fx:FireClient(participants[member],"teamGoal",bankTarget or pos) end
        end end
    end
    local signature=p and players[p] and Career.equipped(profileView(players[p]),"deposit") or "pulse"
    if p then carryVisual(p,s); pose(p,"bank"); fx:FireClient(p,"bank",amount,pos,bankTarget,signature,Rules.capacity(s),hot,raw)
    else bot.model:SetAttribute("OrbRushCarry",0); Bots.pose(bot,"bank",clock()) end
    fx:FireAllClients("bankWorld",bankTarget or pos,amount,signature,id)
    if p and players[p] then grantDuo(p,players[p]) end
end
require(script.Parent:WaitForChild("MatchSimulation")).start({
    snapshot=function()
        return {phase=phase,endsAt=endsAt,map=map,participants=participants,bots=bots,players=players,
            scores=scores,seats=seats,claimSerial=claimSerial,slots=slots,mode=mode,vaultPos=vaultPos,teams=teams,
            relayPos=relayPos,relayUntil=relayUntil,chargePos=chargePos,chargeUntil=chargeUntil,chargeUsed=chargeUsed,round=round,
            eventPreview=eventPreview,eventPos=eventPos,eventUntil=eventUntil,coopBank=coopBank,coopGoal=coopGoal}
    end,
    setClaimSerial=function(value) claimSerial=value end,
    onArcadeBest=function(p,kind,elapsed)
        local st=players[p]
        if not st or (kind~="sprint" and kind~="parkour") or type(elapsed)~="number" then return end
        local ms=math.max(1,math.floor(elapsed*1000+.5))
        local old=profileView(st).arcadeBests[kind] or 0
        if old==0 or ms<old then
            table.insert(st.pending,{kind="arcade_best",activity=kind,ms=ms})
            st.profileRefreshAt=0; saveWorker(st)
        end
    end,
    onPractice=function(p,step)
        local st=players[p]
        if not st then return end
        if step==1 then telemetry.first(p,st,"practice_pickup","practice",#Players:GetPlayers(),"lobby") end
        if step==3 then
            telemetry.first(p,st,"practice_bank","practice",#Players:GetPlayers(),"lobby")
            st.profileRefreshAt=0
            table.insert(st.pending,{kind="tutorial"}); saveWorker(st)
        end
    end,
    onCollect=function(contender)
        if contender.p and players[contender.p] then telemetry.first(contender.p,players[contender.p],"first_pickup",mode,humanCount(false),mapId); telemetry.onboard(contender.p,players[contender.p],3) end
    end,
    onDevice=function(p,kind,detail,t)
        local st=players[p]; if not st then return end
        if kind=="railEnd" then telemetry.exit(p,st,t,detail=="finish" and "finished" or "cancelled"); return end
        local route=kind=="rail" and (detail and "shortcut" or "grind") or kind
        telemetry.enter(p,st,route,round,t,mode,humanCount(false),mapId)
    end,
    onShuttle=function(p,onDeck,t,valid)
        local st=players[p]; if not st then return end
        if not valid then
            st.telemetryOnShuttle=false
            if st.telemetryRoute and st.telemetryRoute.kind=="shuttle" then telemetry.exit(p,st,t,"cancelled") end
            return
        end
        if st.telemetryOnShuttle==onDeck then return end
        st.telemetryOnShuttle=onDeck
        if onDeck then telemetry.enter(p,st,"shuttle",round,t,mode,humanCount(false),mapId)
        elseif st.telemetryRoute and st.telemetryRoute.kind=="shuttle" then telemetry.exit(p,st,t,"finished") end
    end,
    onRouteTick=function(p,hum,t,valid)
        local st=players[p]; local route=st and st.telemetryRoute
        if not route then return end
        if not valid or route.round~=round then st.telemetryOnShuttle=false; telemetry.exit(p,st,t,"cancelled")
        elseif route.kind=="shuttle" then return -- observed deck contact owns exit
        elseif route.kind=="grind" or route.kind=="shortcut" then
            if not st.railRide then telemetry.exit(p,st,t,"cancelled") end
        elseif route.kind=="speed" then
            if t>=st.boostUntil then telemetry.exit(p,st,t,"window") end
        elseif t-route.at>=.35 and hum.FloorMaterial~=Enum.Material.Air then
            telemetry.exit(p,st,t,"landed")
        elseif t-route.at>4 then telemetry.exit(p,st,t,"timeout") end
    end,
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
    for _,st in pairs(players) do if Queue.waiting(st) then return true end end
    return false
end
-- Returns true for a voted round, "first" for a fast first round (no ballot),
-- false when nobody is left to play. skipFirst: the last fast start could not
-- build its arena, so vote normally instead of retrying in a loop.
local function intermission(skipFirst)
    local afterResults=phase=="RESULTS"
    RushFeatures.clearPickups(map.rush); RushFeatures.clearCapacity(map.rush)
    if map.rush then table.clear(map.rush.powers) end
    map.chargeSpot=nil; map.relaySpot=nil
    coopBank,coopGoal=0,0; finalRush=false
    eventMode=Arcade.eventMode(os.time())
    phase="INTERMISSION"; reconnects={}; votes={}; modeVotes={}; scores={}; participants={}; bots={}; results={}; seats={}; teams={}; departed={cyan=0,gold=0}; claimSerial=0; relayPos=nil; relayUntil=0
    botFolder:ClearAllChildren(); field.clear()
    eventName=""; eventUntil=0; winnerText=""; chargePos=nil; chargeUntil=0; chargeUsed={}; vaultLeg=-1; vaultPos=Arena.Bank
    for p,st in pairs(players) do
        st.nextDash=0; st.reward=nil; carryVisual(p,nil); syncCosmetics(p,st)
        if p.Character then p.Character:SetAttribute("OrbRushCarry",Experience.practiceCarry(st.tutorial)) end
    end
    local start=clock()
    mapChoices=Rules.ballotMaps(previousPlayedMap,function(n) return rng:NextInteger(1,n) end)
    -- Breather first, so the ballot doesn't pop up the moment results close.
    voteOpensAt=start+Rules.VoteBreather
    lockedMap=nil; mapVoteEndsAt=voteOpensAt+Rules.MapVoteSeconds
    local ballotEndsAt=voteOpensAt+Rules.Intermission; endsAt=ballotEndsAt
    while clock()<ballotEndsAt do
        -- Only new players: straight to the countdown. After someone else's
        -- round the breather still runs. Once a ballot opens, it finishes.
        local first=not skipFirst and clock()<voteOpensAt and Queue.firstRound(players)
        if first and (not afterResults or clock()>=voteOpensAt-.3) then return "first" end
        endsAt=first and voteOpensAt or ballotEndsAt
        seconds=math.max(1,math.ceil(endsAt-clock())); broadcast(); task.wait(.25)
        if next(players)==nil or not anyQueued() then return false end
    end
    lockArena(clock())
    return anyQueued()
end
local function begin(first)
    -- Roster first: with nobody ready (all browsing), keep the podium and arena.
    local roster={}
    for _,p in ipairs(Players:GetPlayers()) do if players[p] and Queue.ready(players[p]) then table.insert(roster,p) end end
    if #roster==0 then return false end
    if first then mapId,mode=Rules.FirstArena,"solo"
    else mapId=assert(lockedMap,"map ballot must be locked"); mode=Arcade.chooseBallot(modeVotes,eventMode) end
    maps:ClearAllChildren(); clearPodium()
    local valid
    local reason
    map,valid,reason=RoundLayout.build(maps,mapId,mode,rng)
    if not valid then
        warn("ORB_RUSH_LAYOUT_REJECTED",mapId,mode,reason)
        diag("layout_invalid","placement",1,true)
        for p,st in pairs(players) do if st.queued then fx:FireClient(p,"layoutUnavailable") end end
        return false,"layout"
    end
    ArenaIdentity.step(map.identity,0)
    updateVault(Rules.RoundSeconds,false)
    for i=#roster,2,-1 do local j=rng:NextInteger(1,i); roster[i],roster[j]=roster[j],roster[i] end
    round+=1; previousPlayedMap=mapId
    local events=RoundEvents.new(mode,rng:NextInteger(1,2147483646)); eventPreview=nil
    local count=math.max(#roster,Rules.TargetPlayers); slots=count
    field.setContestants(count)
    coopBank,coopGoal=0,ModeRegistry.get(mode).roundGoal(count)
    local function startPos(i)
        -- Use the actual positions verified by ArenaClarity. With more
        -- contestants than spawn points, later laps start a few studs inside
        -- the same spawn (toward the bank) instead of on top of another runner.
        local n=#map.spawns
        if count<=n then return map.spawns[math.floor((i-1)*n/count)+1] end
        local base=map.spawns[(i-1)%n+1]
        local lap=math.floor((i-1)/n)
        local inward=Vector3.new(-base.X,0,-base.Z)
        if lap==0 or inward.Magnitude<1 then return base end
        return base+inward.Unit*(4*lap)
    end
    table.clear(seatSpawns); for i=1,count do seatSpawns[i]=startPos(i) end
    phase="COUNTDOWN"; seconds=Rules.CountdownSeconds; endsAt=clock()+Rules.CountdownSeconds
    for i,p in ipairs(roster) do
        local st=players[p]
        if st then
            scores[p.UserId]=Rules.new(); seats[p.UserId]=i
            if (ModeRegistry.get(mode).teamPlay) then teams[p.UserId]=Modes.team(i) end
            takeSeat(p,st,startPos(i))
        end
    end
    for i=1,math.max(0,Rules.TargetPlayers-#roster) do
        local b=Bots.create(botFolder,i,startPos(#roster+i))
        bots[b.id]=b; scores[b.id]=Rules.new(); seats[b.id]=#roster+i
        if (ModeRegistry.get(mode).teamPlay) then teams[b.id]=Modes.team(#roster+i); b.model:SetAttribute("OrbRushTeam",teams[b.id]) end
    end
    while clock()<endsAt and next(participants)~=nil do
        seconds=math.max(1,math.ceil(endsAt-clock())); broadcast(); task.wait(.25)
    end
    if next(participants)==nil then return false end
    phase="PLAYING"; seconds=Rules.RoundSeconds; endsAt=clock()+Rules.RoundSeconds
    for _,p in pairs(participants) do
        local st=players[p]; if st then place(p,st.roundSpawn) end
        if Run:IsStudio() and st and not st.firstPlayAt and st.loadedAt then
            st.firstPlayAt=clock()
            print(string.format("ORB_QA_FIRST_PLAY user=%d ballot=%s join_to_play=%.2f profile_to_play=%.2f",p.UserId,tostring(not first),st.firstPlayAt-st.joinedAt,st.firstPlayAt-st.loadedAt))
        end
    end
    RushFeatures.spawnCapacity(map.rush,map,field,clock(),Rules.RoundSeconds)
    local initialSupply=supplyLimit(); local placed,required=field.seed(initialSupply)
    if placed<initialSupply or required<#map.orbNodes+2 then warn("ORB_INITIAL_SUPPLY_SHORT",mapId,mode,placed,initialSupply,required,#map.orbNodes+2); diag("supply_shortfall","initial",math.max(initialSupply-placed,#map.orbNodes+2-required),false) end
    fx:FireAllClients("start",mapId)
    finalRush=false
    while clock()<endsAt and next(participants)~=nil do
        seconds=math.max(1,math.ceil(endsAt-clock()))
        if map.chargeSpot and clock()>=chargeUntil then map.chargeSpot=nil end
        if map.relaySpot and clock()>=relayUntil then map.relaySpot=nil end
        RoundEvents.step(events,seconds,round,map,rng,function(kind,spec,pos,count,turn)
            if kind=="final" then
                finalRush=true
                if count>0 then
                    local placed,center=field.wave({pattern=spec.style},pos,count,turn)
                    if placed<count then warn("ORB_FINAL_SUPPLY_SHORT",mapId,mode,placed,count); diag("supply_shortfall","final",count-placed,false) end
                    pos=center or pos
                end
                eventName=spec.final; eventPos=pos; eventUntil=math.min(endsAt-10,clock()+5)
                for _,p in pairs(participants) do fx:FireClient(p,"finalRush",spec.final,Color3.fromRGB(table.unpack(spec.color))) end
            elseif kind=="preview" then
                spec.untilAt=endsAt-spec.at
                fx:FireAllClients("eventPreview",spec.name,spec.pos)
            elseif kind=="wave" then wave(spec,pos,count,turn)
            elseif kind=="charge" then
                chargePos=spec; chargeUntil=chargePos and clock()+pos or 0; chargeUsed={}
                map.chargeSpot=chargePos
                if chargePos then fx:FireAllClients("chargeOpen",chargePos,chargeUntil) end
            elseif kind=="relay" then
                local _,theme=Career.season(os.time())
                relayPos=spec; relayUntil=relayPos and clock()+pos or 0; map.relaySpot=relayPos
                if relayPos then fx:FireAllClients("relay",relayPos,relayUntil,theme.event) end
            end
        end)
        eventPreview=events.preview
        broadcast(); task.wait(.25)
    end
    eventPreview=nil
    return next(participants)~=nil
end
local function finish()
    phase="RESULTS"; finalRush=false; seconds=0; endsAt=clock()+Rules.ResultsSeconds
    results=ranking()
    local winners,best,teamTotals,winningTeams=Scoring.winners(mode,scores,teams,departed,coopBank,coopGoal)
    local names={}
    for _,id in ipairs(winners) do
        local p=participants[id]; local b=bots[id]
        table.insert(names,p and p.DisplayName or (b and b.name or "Player"))
    end
    winnerText=ModeRegistry.get(mode).resultText(best,names,teamTotals,winningTeams,coopBank,coopGoal)
    lastChampion=winnerText
    lastChampionId=nil
    if #winners==1 and best>0 and participants[winners[1]] and winners[1]>0 then lastChampionId=winners[1] end
    chargePos=nil; chargeUntil=0; relayPos=nil; relayUntil=0
    field.clear(); RushFeatures.clearPickups(map.rush); RushFeatures.clearCapacity(map.rush)
    if map.rush then table.clear(map.rush.powers) end
    for id,p in pairs(participants) do
        local st=players[p]; local s=scores[id]
        if st and s then
            telemetry.first(p,st,"first_round",mode,humanCount(false),mapId)
            local late=s.late==true
            if not late then telemetry.onboard(p,st,5); st.finishedMatch=true end
            local before=profileView(st)
            local day,week=Career.periods(os.time())
            local season=Career.season(os.time())
            local entry={kind="round",id=session..":"..round,score=table.clone(s),won=not late and table.find(winners,id)~=nil,late=late or nil,day=day,week=week,season=season,mode=mode,map=mapId}
            local after=Profile.applyOperation(before,entry)
            table.insert(st.pending,entry)
            earnBadges(p,st,BadgeAwards.finish(entry.won,after))
            st.profileRefreshAt=0
            st.reward={xp=Career.xp(after)-Career.xp(before),missionXP=after.challengeXP-before.challengeXP,level=Career.progress(after).level,leveled=Career.progress(after).level>Career.progress(before).level,unlocks=Career.unlockedBetween(before,after),won=entry.won,late=late,score=s.bank}
            syncCosmetics(p,st); saveWorker(st)
        end
    end
    for p,st in pairs(players) do
        if participants[p.UserId]==p then
            Queue.nextRound(st)
            local root=rootFor(p)
            local travel=root and st.roundSpawn and (root.Position-st.roundSpawn).Magnitude or nil
            local s=scores[p.UserId]
            if not (s and s.late) and Queue.idle(st,s,travel) then fx:FireClient(p,"satOut") end
            carryVisual(p,nil); place(p,lobbyPos(p))
        end
    end
    for i=1,math.min(3,#results) do
        local podiumRows=results
        if (ModeRegistry.get(mode).teamPlay) and best>0 then
            podiumRows={}; for _,r in ipairs(results) do if table.find(winners,r.id) then table.insert(podiumRows,r) end end
        end
        local row=podiumRows[i]
        if row and row.objective>0 then
            local p=participants[row.id]; local b=bots[row.id]
            if p and players[p] then
                podiumDouble(p,i,table.find(winners,row.id)~=nil)
                if table.find(winners,row.id) then pose(p,"victory") end
            elseif b then
                b.model:PivotTo(CFrame.new(lobby.podium[i])); if table.find(winners,row.id) then Bots.pose(b,"victory",clock()) end
                b.model.Parent=podiumFolder
                table.insert(podiumBots,{bot=b,winner=table.find(winners,row.id)~=nil,cheerAt=clock()+6})
            end
        end
    end
    -- The highest-ranked winning human's celebration is visible to every
    -- participant; audio and winner status remain personal.
    local winningCelebration="burst"
    for _,row in ipairs(results) do
        local p=participants[row.id]
        if p and players[p] and table.find(winners,row.id) then winningCelebration=Career.equipped(profileView(players[p]),"celebration"); break end
    end
    for id,p in pairs(participants) do
        if players[p] then fx:FireClient(p,"finish",winnerText,ModeRegistry.get(mode).finishSuccess(winners,best),winningCelebration,table.find(winners,id)~=nil) end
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
local podiumFrameAt=0
Run.Heartbeat:Connect(function()
    if phase=="RESULTS" or #podiumBots==0 then return end
    local now=clock()
    if now<podiumFrameAt then return end
    podiumFrameAt=now+.05
    for _,entry in ipairs(podiumBots) do
        local b=entry.bot
        if b.model.Parent then
            if entry.winner and now>=entry.cheerAt then Bots.pose(b,"victory",now); entry.cheerAt=now+6 end
            Bots.animateIdle(b,now)
        end
    end
end)
task.spawn(function()
    local skipFirst=false
    while true do
        while not anyQueued() do
            if phase~="WAITING" then
                phase="WAITING"; mapChoices={}; lockedMap=nil; mapVoteEndsAt=0; voteOpensAt=0; reconnects={}; seconds=0; endsAt=0; scores={}; participants={}; bots={}; votes={}; modeVotes={}; teams={}; departed={cyan=0,gold=0}; relayPos=nil; relayUntil=0; results={}; botFolder:ClearAllChildren(); field.clear()
                RushFeatures.clearPickups(map.rush); RushFeatures.clearCapacity(map.rush)
                if map.rush then table.clear(map.rush.powers) end
                map.chargeSpot=nil; map.relaySpot=nil; chargePos=nil; chargeUntil=0; chargeUsed={}; eventPreview=nil; eventName=""; eventUntil=0; finalRush=false; coopBank=0; coopGoal=0
                for p,st in pairs(players) do
                    local root=rootFor(p)
                    if st.queued or (root and math.abs((root.Position-Arena.Lobby).Z)>76) then place(p,lobbyPos(p)); carryVisual(p,nil); if p.Character then p.Character:SetAttribute("OrbRushCarry",Experience.practiceCarry(st.tutorial)) end end
                    st.reward=nil; syncCosmetics(p,st)
                end
            end
            if next(players)~=nil then broadcast() end
            task.wait(.25)
        end
        local start=intermission(skipFirst)
        skipFirst=false
        if start and next(players)~=nil then
            local played,why=begin(start=="first")
            if played then finish() end
            skipFirst=why=="layout"
        end
    end
end)
