local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local WS=game:GetService("Workspace")
local Http=game:GetService("HttpService")
local DataStores=game:GetService("DataStoreService")
local Physics=game:GetService("PhysicsService")
local R=require(RS.Shared.Rules)
local Career=require(RS.Shared.Career)
local Season=require(RS.Shared.Season)
local Show=require(RS.Shared.ShowFlow)
local Contestants=require(script.Parent.Contestants)
local Stage=require(script.Parent.Stage)
local Bots=require(script.Parent.Bots)
local Daily=require(script.Parent.Daily)
local Premium=require(script.Parent.Premium)
local ShopConfig=require(RS.Shared.ShopConfig)
local Badges=require(script.Parent.TriviaBadges)
local Party=require(script.Parent.PartyCredits)
local Host=require(script.Parent.Host)
local Club=require(RS.Shared.Club)
local Team=require(RS.Shared.TeamRules)
local Modes=require(RS.Shared.Modes)
local AnswerEffects=require(script.Parent.AnswerEffects)
local Prizes=require(RS.Shared.Prizes)
local SessionRules=require(RS.Shared.SessionRules)
local Analytics=require(script.Parent.SessionAnalytics)
local Lobby=require(script.Parent.Lobby)
local LobbyLayout=require(RS.Shared.LobbyLayout)
local Rooms=require(script.Parent.Rooms)
local RoomRules=require(RS.Shared.RoomRules)
local FlagPixels=require(script.Parent.FlagPixels)
local VisualPuzzles=require(script.Parent.VisualPuzzles)
local catalog={}
for _,m in ipairs(script.Parent.Questions:GetChildren()) do
    if m:IsA("ModuleScript") then table.insert(catalog,require(m)) end
end
for _,group in ipairs(VisualPuzzles.groups) do table.insert(catalog,group) end
table.sort(catalog,function(a,b) return a.name<b.name end)
assert(#catalog==23,"question import incomplete")
-- Preserve the deterministic existing Daily Showdown recipe across server versions.
-- New categories are in public matches, spotlights and practice, not the v1 Daily.
local dailyCatalog={}
local newCategories={["Roblox"]=true,["Gaming Culture"]=true,["Internet Culture"]=true}
for _,group in ipairs(catalog) do if not newCategories[group.name] then table.insert(dailyCatalog,group) end end
assert(#dailyCatalog==20,"daily catalog changed")
local rng=Random.new()
local store=DataStores:GetDataStore("EZTriviaProfiles_v1")
local pending=0
local closing=false
local stage=Stage.new()
local host=Host.new(stage.model)
Premium.init();Party.init()
pcall(function() Physics:RegisterCollisionGroup("TriviaContestants") end)
Physics:CollisionGroupSetCollidable("TriviaContestants","TriviaContestants",false)
local function noBodyBlock(char)
    local function set(p) if p:IsA("BasePart") then p.CollisionGroup="TriviaContestants" end end
    for _,p in ipairs(char:GetDescendants()) do set(p) end
    char.DescendantAdded:Connect(set)
end
local snapshot=Instance.new("StringValue");snapshot.Name="EZTriviaState";snapshot.Value="{}";snapshot.Parent=RS
local action=Instance.new("RemoteEvent");action.Name="EZTriviaAction";action.Parent=RS
local scores,participants,competing,botIds,flagCorrect={},{},{},{},{}
local lastAnswers,lastEarned,predictions,predictionStats,predictionResults={},{},{},{},{}
local tutorialLocks={}
local recent=R.recentQuestions(120)
local podiumHolds={}
local function releasePodium(p,expected)
    local hold=podiumHolds[p]
    if not hold or expected and hold~=expected then return end
    podiumHolds[p]=nil
    if hold.root.Parent then hold.root.Anchored=hold.wasAnchored end
end
local function releaseAllPodiums()
    for p in pairs(podiumHolds) do releasePodium(p) end
end
local matchId=""
local roundIndex=0
local matchNumber=0
local currentPhase="waiting"
local currentDeadline=0
local event=Season.Events[1]
local solo=false
local profileBusy,rate={},{}
local voteOptions,votes={},{}
local distribution,skipped={0,0,0,0},0
local savedCosmetics={}
local profileUnlocks={}
local categoryResults={}
local profileStars={}
local mode="classic"
local modeOptions,modeVotes={},{}
local lives={}
local playedRounds=0
local teams,teamSlots={}, {0,0}
local teamWinner,teamResult=0,"playing"
local lastTeamLead=0
local function unlocks(old) return type(old.club)=="table" and old.club.unlocks or {} end
local function cosmetics(p,old)
    savedCosmetics[p]=savedCosmetics[p] or {}
    for field,spec in pairs(Career.CosmeticFields) do
        local value=old[field] or spec.default
        savedCosmetics[p][field]=value
        p:SetAttribute(spec.attribute,Career.allowed(spec.list,value,Career.level(old.xp),Premium.owns(p),unlocks(old),Premium.entitlements(p)) and value or spec.default)
    end
end
local function lobbyPhase() return currentPhase=="lobby" or currentPhase=="results" or currentPhase=="waiting" end
local function activeParticipant(p)
    return participants[p.UserId]==p and not (mode=="survival" and lives[p.UserId]==0)
end
Rooms.init(function(p) return not Daily.busy(p) and not Lobby.busy(p) and (lobbyPhase() or not activeParticipant(p)) end)
Daily.init(dailyCatalog,function(key) return assert(FlagPixels[key] or VisualPuzzles.visuals[key]) end,function(p) return not Rooms.private() and not Rooms.departing(p) and not Rooms.holding(p) and not Lobby.busy(p) and (lobbyPhase() or not activeParticipant(p)) end)

local function currentTime() return WS:GetServerTimeNow() end
local function standings()
    local rows={}
    for _,p in ipairs(Players:GetPlayers()) do
        local id=p.UserId
        local active=participants[id]==p
        local s=active and scores[id] or R.newScore()
        local ps=predictionStats[p] or {correct=0,total=0}
        table.insert(rows,{id=id,name=p.DisplayName,points=s.points,correct=s.correct,attempts=s.attempts,streak=s.streak,bestStreak=s.bestStreak,guideLocks=Show.lockCount(tutorialLocks[p]),active=active,competing=competing[id]==true and active,predictionCorrect=ps.correct,predictionCount=ps.total,team=teams[id],lives=lives[id],eliminated=mode=="survival" and active and (lives[id] or 0)==0})
    end
    for _,bot in ipairs(Season.Bots) do
        if botIds[bot.id] then
            local s=scores[bot.id]
            table.insert(rows,{id=bot.id,name=bot.name.." (AI)",bot=true,points=s.points,correct=s.correct,attempts=s.attempts,streak=s.streak,active=true,competing=competing[bot.id]==true,lives=lives[bot.id],eliminated=mode=="survival" and (lives[bot.id] or 0)==0})
        end
    end
    table.sort(rows,function(a,b)
        if a.active~=b.active then return a.active end
        if a.points~=b.points then return a.points>b.points end
        return a.id<b.id
    end)
    return rows
end
local function publish(phase,deadline,index,q,reveal,winners)
    currentPhase=phase;currentDeadline=deadline;roundIndex=index or 0
    local rows=standings()
    local data={phase=phase,deadline=deadline,number=roundIndex,total=Modes.rounds(mode),played=playedRounds,standings=rows,winners=winners or {},matchId=matchId,format=R.ScoreFormat,event=event.name,theme=event.theme,solo=solo,private=Rooms.private(),mode=mode}
    if mode=="team" then
        local eligible={}
        for id,p in pairs(participants) do if p.Parent==Players then eligible[id]=true end end
        data.team=Team.summary(teams,teamSlots,scores,eligible);data.teamWinner=teamWinner;data.teamResult=teamResult
        if phase=="reveal" then
            local leader=Team.leader(data.team)
            if leader~=0 then
                if lastTeamLead~=0 and leader~=lastTeamLead then data.teamSwing=leader end
                lastTeamLead=leader
            end
        end
    end
    if index and index>0 then data.spec=Modes.spec(mode,index,R.roundSpec(index)) end
    if phase=="lobby" and not Rooms.private() then
        data.modeOptions={}
        for _,id in ipairs(modeOptions) do table.insert(data.modeOptions,{id=id,name=Modes.Names[id]}) end
        data.teamNext=false
        data.voteOptions={}
        for _,id in ipairs(voteOptions) do table.insert(data.voteOptions,{id=id,name=Season.Events[id].name}) end
    end
    if q then
        if phase=="intro" then data.question={category=q.category,tier=q.tier} else data.question=R.public(q,reveal) end
    end
    if reveal then
        data.results={}
        for id,earned in pairs(lastEarned) do data.results[tostring(id)]={selection=lastAnswers[id] or 0,earned=earned} end
        data.predictions=predictionResults
        data.distribution=distribution;data.skipped=skipped
    end
    stage:phase(phase,q,index,mode)
    if phase=="reveal" then stage:distribution(distribution,skipped,q.correct);AnswerEffects.reveal(stage.model,distribution,q.correct) else AnswerEffects.clear() end
    Lobby.phase(phase=="lobby" or phase=="waiting" or phase=="results")
    host:act(phase,q,index,phase=="reveal" and distribution or nil,skipped,Rooms.private(),mode,teamWinner,teamResult,data.teamSwing)
    stage:standings(rows,phase=="results" and (winners or {}) or nil,mode,playedRounds)
    if mode=="team" and data.team then stage:teamScore(data.team,phase,teamWinner,teamResult,data.teamSwing) end
    stage:showLobby(data)
    snapshot.Value=Http:JSONEncode(data)
end
local function moveToCenter(p,index)
    p:SetAttribute("TriviaInLobby",false)
    local char=p.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if root then
        local x=((index-1)%5-2)*1.4;local z=(math.floor((index-1)/5)%5-2)*1.4
        char:PivotTo(CFrame.lookAt(Vector3.new(x,4,z),Vector3.new(x,4,z-1)))
        root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
    end
end
local function moveToLobby(p,index)
    releasePodium(p)
    p:SetAttribute("TriviaInLobby",true)
    local char=p.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not root or LobbyLayout.contains(root.Position.X,root.Position.Z) and root.Position.Y>-2 then return end
    local x,z=LobbyLayout.spawn(index or 1)
    char:PivotTo(CFrame.lookAt(Vector3.new(x,3.5,z),Vector3.new(x,3.5,z-1)))
    root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
end
local function activeChoice(p)
    local char=p.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not hum or hum.Health<=0 or not root then return nil end
    local v=root.Position;return R.zone(v.X,v.Y,v.Z)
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
local function applyProfile(p,old)
    old=Career.profile(old)
    local prize=Prizes.profile(old);profileStars[p]=prize.stars
    p:SetAttribute("TriviaTeamWins",prize.teamWins)
    p:SetAttribute("TriviaStars",Prizes.starCount(prize.stars))
    p:SetAttribute("TriviaBest",tonumber(old.bestShowdown2) or 0)
    p:SetAttribute("TriviaGames",tonumber(old.games) or 0)
    p:SetAttribute("TriviaWins",tonumber(old.wins) or 0)
    p:SetAttribute("TriviaBotWins",old.botWins)
    profileUnlocks[p]=unlocks(old)
    p:SetAttribute("TriviaClub",Http:JSONEncode(Club.public(old,Club.day(os.time()))))
    p:SetAttribute("TriviaXP",old.xp)
    p:SetAttribute("TriviaLevel",Career.level(old.xp))
    p:SetAttribute("TriviaTitle",Career.title(Career.level(old.xp)))
    Badges.sync(p,old)
    cosmetics(p,old)
    p:SetAttribute("TriviaTutorialSeen",p:GetAttribute("TriviaTutorialSeen")==true or Show.profileTutorialSeen(old))
    local names={}
    for _,t in ipairs(Career.Trophies) do if old.trophies[t.id] then table.insert(names,t.id) end end
    p:SetAttribute("TriviaTrophies",table.concat(names,","))
end
local function record(p,s,won,id,wasSolo,flags,categories,matchEvent,matchMode,learned)
    pending+=1
    p:SetAttribute("TriviaSave","Saving…")
    p:SetAttribute("TriviaResultProgress",Http:JSONEncode({matchId=id,state="saving"}))
    task.spawn(function()
        local receiptProgress
        local ok,result=pcall(function()
            return store:UpdateAsync(tostring(p.UserId),function(old)
                receiptProgress=nil
                old=Career.profile(old)
                local receipts=type(old.receipts)=="table" and old.receipts or {}
                for _,receipt in ipairs(receipts) do if receipt==id then return old end end
                table.insert(receipts,id);while #receipts>24 do table.remove(receipts,1) end
                local before=Show.progressSnapshot(old)
                local graduated=Show.recordTutorial(old,learned)
                local function receipt(updated)
                    receiptProgress=Show.progressDelta(before,Show.progressSnapshot(updated))
                    receiptProgress.matchId=id;receiptProgress.state="saved";receiptProgress.graduated=graduated
                    receiptProgress.level=Career.level(updated.xp)
                    receiptProgress.levelUp=receiptProgress.level>Career.level(before.xp)
                    return updated
                end
                if Modes.special(matchMode) then
                    old.receipts=receipts
                    return receipt(Modes.record(Club.login(old,Club.day(os.time())),matchMode,s,won))
                end
                if matchMode=="classic" then old.bestShowdown2=math.max(tonumber(old.bestShowdown2) or 0,s.points) end
                old.games=(tonumber(old.games) or 0)+1
                old.correct=(tonumber(old.correct) or 0)+s.correct
                old.wins=(tonumber(old.wins) or 0)+(won and not wasSolo and matchMode=="classic" and 1 or 0)
                old.bestStreak=math.max(tonumber(old.bestStreak) or 0,s.bestStreak)
                old.receipts=receipts
                local day=Club.day(os.time())
                local updated=Career.award(Club.login(old,day),s,won and matchMode=="classic",wasSolo,flags)
                if matchMode=="team" and won then updated.xp+=35 end
                Club.match(updated,day,{score=s,categories=categories,event=matchEvent.name,featured=matchEvent.categories,won=won,solo=wasSolo,mode=matchMode})
                return receipt(Prizes.match(updated,{score=s,won=won,mode=matchMode}))
            end)
        end)
        if p.Parent==Players then
            if ok and type(result)=="table" then
                applyProfile(p,result);p:SetAttribute("TriviaSave","Saved")
                p:SetAttribute("TriviaResultProgress",Http:JSONEncode(receiptProgress or {matchId=id,state="alreadySaved"}))
            else
                p:SetAttribute("TriviaSave","Save unavailable")
                p:SetAttribute("TriviaResultProgress",Http:JSONEncode({matchId=id,state="failed"}))
            end
        end
        pending-=1
    end)
end
local function writeEnrollment(p,auto,once,skip)
    p:SetAttribute("TriviaAutoJoin",auto==true)
    p:SetAttribute("TriviaQueueOnce",once==true)
    p:SetAttribute("TriviaSkipNext",skip==true)
    p:SetAttribute("TriviaQueued",LobbyLayout.queued(auto,once,skip))
end
local function setupPlayer(p)
    if not Rooms.member(p) then return end
    local analyticsId=not Rooms.private() and Analytics.join(p) or nil
    p:SetAttribute("TriviaTeam",0);p:SetAttribute("TriviaInLobby",true)
    -- Keep the quick first-show onboarding, but never opt a new player into
    -- repeatedly joining. They may leave this one-time queue at any point.
    writeEnrollment(p,false,true,false)
    Contestants.bind(p)
    local function onCharacter(char)
        releasePodium(p)
        noBodyBlock(char)
        task.spawn(function()
            local root=char:WaitForChild("HumanoidRootPart",8)
            if not root or p.Character~=char or p.Parent~=Players then return end
            if participants[p.UserId]==p and competing[p.UserId] and (currentPhase=="intro" or currentPhase=="question") then moveToCenter(p,1)
            else moveToLobby(p,1) end
        end)
    end
    p.CharacterAdded:Connect(onCharacter)
    if p.Character then onCharacter(p.Character) end
    p:SetAttribute("TriviaSave","Loading…")
    local function ownershipChanged()
        local saved=savedCosmetics[p]
        if saved then
            for field,spec in pairs(Career.CosmeticFields) do
                p:SetAttribute(spec.attribute,Career.allowed(spec.list,saved[field],p:GetAttribute("TriviaLevel") or 1,Premium.owns(p),profileUnlocks[p],Premium.entitlements(p)) and saved[field] or spec.default)
            end
        end
    end
    p:GetAttributeChangedSignal("TriviaPremium"):Connect(ownershipChanged)
    for _,item in ipairs(ShopConfig.Passes) do p:GetAttributeChangedSignal(ShopConfig.attribute(item.key)):Connect(ownershipChanged) end
    task.spawn(Premium.refresh,p);task.spawn(Party.refresh,p)
    task.spawn(function()
        pending+=1
        local ok,data=pcall(function()
            return store:UpdateAsync(tostring(p.UserId),function(old)
                old=Career.profile(old)
                if analyticsId then SessionRules.classify(old,analyticsId) end
                return Prizes.match(Club.login(old,Club.day(os.time())),{})
            end)
        end)
        pending-=1
        if analyticsId then
            Analytics.classify(p,ok and type(data)=="table" and SessionRules.classify(data,analyticsId) or "unknown")
        end
        if p.Parent==Players and p:GetAttribute("TriviaSave")=="Loading…" then
            if ok then applyProfile(p,data);p:SetAttribute("TriviaSave","Ready")
            else p:SetAttribute("TriviaSave","Save unavailable") end
        end
    end)
end
Players.PlayerAdded:Connect(setupPlayer)
for _,p in ipairs(Players:GetPlayers()) do setupPlayer(p) end
Players.PlayerRemoving:Connect(function(p)
    releasePodium(p);tutorialLocks[p]=nil
    Analytics.remove(p);profileStars[p]=nil
    Contestants.unbind(p);rate[p]=nil;predictions[p]=nil;predictionStats[p]=nil;profileBusy[p]=nil;votes[p]=nil;modeVotes[p]=nil;savedCosmetics[p]=nil;profileUnlocks[p]=nil
end)
local function allowedRate(p,key,seconds)
    rate[p]=rate[p] or {}
    local now=currentTime()
    if now-(rate[p][key] or -1e9)<seconds then return false end
    rate[p][key]=now;return true
end
local function canQueue(p)
    return not closing and p.Parent==Players and not Rooms.private() and not Rooms.departing(p) and LobbyLayout.canQueue(currentPhase,activeParticipant(p))
end
local function setQueue(p,kind,value)
    if (kind~="queue" and kind~="autoJoin") or type(value)~="boolean" or not canQueue(p) or not allowedRate(p,kind,.4) then return end
    local auto,once,skip=LobbyLayout.enrollment(p:GetAttribute("TriviaAutoJoin"),p:GetAttribute("TriviaQueueOnce"),p:GetAttribute("TriviaSkipNext"),kind,value)
    writeEnrollment(p,auto,once,skip)
    if kind=="queue" then
        Lobby.notice(p,value and "Queued for one show. Auto-join unchanged." or auto and "Skipping the next show. Auto-join stays on." or "Left queue. Join a show whenever you like.")
    else
        Lobby.notice(p,value and "Auto-join on. Future shows join automatically." or once and "Auto-join off. Your one-show entry is still queued." or "Auto-join off. Join shows manually.")
    end
end
local function lobbyAdmission(p)
    return not closing and not Rooms.private() and not Rooms.departing(p) and not Rooms.holding(p) and not Daily.busy(p) and (lobbyPhase() or not activeParticipant(p))
end
local function prizeAward(p,kind,id,correct,attempts)
    if not lobbyAdmission(p) then return end
    if profileBusy[p] or not allowedRate(p,"prize",.6) then Lobby.notice(p,"Another save is in progress. Try again.");return end
    local save=p:GetAttribute("TriviaSave")
    if save~="Ready" and save~="Saved" then Lobby.notice(p,"Profile not ready; try again.");return end
    if kind=="star" and not table.find(Prizes.Stars,id) then return end
    if kind=="practice" and (correct~=3 or attempts~=3) then return end
    if kind=="arcade" and (not Prizes.Arcades[id] or correct~=Prizes.Arcades[id].total or attempts~=correct) then return end
    if kind=="secret" and (not Prizes.Secrets[id] or id=="vault" and Prizes.starCount(profileStars[p])<#Prizes.Stars) then return end
    profileBusy[p]=true;pending+=1
    task.spawn(function()
        local ok,result=pcall(function()
            return store:UpdateAsync(tostring(p.UserId),function(old)
                old=Career.profile(old)
                if kind=="star" then Prizes.discover(old,id)
                elseif kind=="practice" then Prizes.practice(old,correct,attempts)
                elseif kind=="arcade" then Prizes.arcade(old,id,correct,attempts)
                elseif kind=="secret" then Prizes.secret(old,id) end
                return old
            end)
        end)
        if p.Parent==Players then
            if ok and type(result)=="table" then
                applyProfile(p,result)
                if kind=="star" then Lobby.notice(p,"Star discovered! "..Prizes.starCount(result.club.stars).." / 5 collected.")
                elseif kind=="practice" then Lobby.notice(p,"Practice Chime unlocked! Equip it in Career.")
                elseif kind=="arcade" then Lobby.notice(p,result.club.unlocks[Prizes.Arcades[id].unlock] and "Arcade prize unlocked! Equip it in Career." or "Prize not saved. Try again.")
                elseif kind=="secret" then Lobby.notice(p,result.club.unlocks[Prizes.Secrets[id]] and "Secret prize discovered! Equip it in Career." or "Prize not saved. Try again.") end
            else Lobby.notice(p,"Could not save this prize. Please try again.") end
        end
        profileBusy[p]=nil;pending-=1
    end)
end
Lobby.init(stage,catalog,lobbyAdmission,prizeAward,function(p,id) return profileStars[p] and profileStars[p][id]==true end,canQueue,setQueue,function(p,id)
    if closing or p.Parent~=Players or Rooms.departing(p) or Rooms.holding(p) or Daily.busy(p) or not LobbyLayout.canQueue(currentPhase,activeParticipant(p)) then return false end
    if id=="daily" or id=="practice" or id=="prizes" then return lobbyAdmission(p) end
    return id=="career" or id=="club" or id=="friends"
end,Rooms.private(),function(key) return FlagPixels[key] or VisualPuzzles.visuals[key] end,function(p) return Prizes.starCount(profileStars[p])==#Prizes.Stars end)
action.OnServerEvent:Connect(function(p,kind,a,b)
    if closing or type(kind)~="string" then return end
    if kind=="skipCeremony" then
        if currentPhase=="results" and a==matchId then releasePodium(p) end
    elseif kind=="vote" then
        if not Rooms.private() and not Rooms.departing(p) and currentPhase=="lobby" and currentTime()<currentDeadline and a==matchId and type(b)=="number" and table.find(voteOptions,b) and not Daily.busy(p) and allowedRate(p,kind,.25) then
            votes[p]=b;p:SetAttribute("TriviaVoteMatch",matchId);p:SetAttribute("TriviaVote",b)
        end
    elseif kind=="modeVote" then
        if not Rooms.private() and not Rooms.departing(p) and not Rooms.holding(p) and currentPhase=="lobby" and currentTime()<currentDeadline and a==matchId and type(b)=="string" and table.find(modeOptions,b) and not Daily.busy(p) and allowedRate(p,kind,.25) then
            modeVotes[p]=b;p:SetAttribute("TriviaModeVoteMatch",matchId);p:SetAttribute("TriviaModeVote",b)
        end
    elseif kind=="premiumRefresh" then Premium.requestRefresh(p)
    elseif kind=="partyRedeem" and allowedRate(p,kind,2) then Party.redeem(p,stage.model,lobbyAdmission,Lobby.notice)
    elseif kind=="predict" then
        local live=participants[p.UserId]==p and competing[p.UserId]==true
        local token=matchId..":"..tostring(roundIndex)
        if not Daily.busy(p) and not Lobby.busy(p) and a==token and Season.validPrediction(currentPhase,live,currentTime(),currentDeadline,a,token,b) and allowedRate(p,kind,.22) then
            predictions[p]=b;Analytics.answer(p,"spectator")
            p:SetAttribute("TriviaPredictionRound",token);p:SetAttribute("TriviaPrediction",b)
        end
    elseif kind=="react" then
        if (currentPhase=="lobby" or currentPhase=="results" or currentPhase=="waiting") and type(a)=="string" and Career.allowed(Career.Reactions,a,p:GetAttribute("TriviaLevel") or 1) and allowedRate(p,kind,2.5) then Contestants.react(p,a) end
    elseif kind=="equip" or kind=="cosmetic" then
        local field=kind=="equip" and "outfit" or a
        local value=kind=="equip" and a or b
        local spec=type(field)=="string" and Career.CosmeticFields[field]
        local status=p:GetAttribute("TriviaSave")
        if not LobbyLayout.canQueue(currentPhase,activeParticipant(p)) or not spec or type(value)~="string" then return end
        if status~="Ready" and status~="Saved" then return end
        if not Career.allowed(spec.list,value,p:GetAttribute("TriviaLevel") or 1,Premium.owns(p),profileUnlocks[p],Premium.entitlements(p)) or profileBusy[p] or not allowedRate(p,kind,1) then return end
        profileBusy[p]=true;pending+=1
        task.spawn(function()
            local ok,result=pcall(function()
                return store:UpdateAsync(tostring(p.UserId),function(old)
                    old=Career.profile(old)
                    if Career.allowed(spec.list,value,Career.level(old.xp),Premium.owns(p),unlocks(old),Premium.entitlements(p)) then old[field]=value end
                    return old
                end)
            end)
            if p.Parent==Players and ok and type(result)=="table" then
                savedCosmetics[p]=savedCosmetics[p] or {}
                savedCosmetics[p][field]=result[field]
                p:SetAttribute(spec.attribute,Career.allowed(spec.list,result[field],Career.level(result.xp),Premium.owns(p),unlocks(result),Premium.entitlements(p)) and result[field] or spec.default)
            end
            profileBusy[p]=nil;pending-=1
        end)
    end
end)
game:BindToClose(function()
    closing=true;releaseAllPodiums();Bots.clear()
    Daily.shutdown()
    local limit=os.clock()+25
    while (pending>0 or Daily.pending()>0 or Party.pending()>0) and os.clock()<limit do task.wait(.1) end
end)
local function connectedIds(ids)
    local live={}
    for _,id in ipairs(ids) do
        local p=participants[id]
        if botIds[id] or (p and p.Parent==Players) then table.insert(live,id) end
    end
    return live
end
local function humanCount(ids)
    local n=0
    for _,id in ipairs(ids) do
        local p=participants[id]
        if p and p.Parent==Players then n+=1 end
    end
    return n
end
local function addVisual(q)
    if q.visualKey then q.visual=assert(FlagPixels[q.visualKey] or VisualPuzzles.visuals[q.visualKey],"missing visual artwork") end
end
local function runQuestion(q,index,ids)
    if not Rooms.private() then R.rememberQuestion(recent,q.id) end
    addVisual(q)
    lastAnswers={};lastEarned={};competing={};predictions={};predictionResults={}
    for n,id in ipairs(ids) do
        local p=participants[id]
        if botIds[id] or (p and p.Parent==Players) then competing[id]=true end
        if p and p.Parent==Players then
            Contestants.update(p,"idle",scores[id]);moveToCenter(p,n)
            if index==1 then Contestants.entrance(p) end
        end
    end
    Bots.reset(ids)
    local deadline=currentTime()+(mode=="rapid" and .9 or R.IntroSeconds)
    publish("intro",deadline,index,q,false);waitUntil(deadline)
    if closing or #Players:GetPlayers()==0 then return {} end
    local room=Rooms.config()
    local duration=mode=="rapid" and 9 or math.max(9,R.duration(q,index)+(room and RoomRules.Paces[room.settings.pace] or 0))
    deadline=currentTime()+duration
    publish("question",deadline,index,q,false)
    local botChoices=Bots.choose(q,ids,rng,duration)
    waitUntil(deadline)
    if closing then return {} end
    currentPhase="locking"
    local choices={}
    for _,id in ipairs(ids) do
        local p=participants[id]
        if botIds[id] or (p and p.Parent==Players) then
            local choice=botIds[id] and botChoices[id] or (p and activeChoice(p))
            choices[id]=choice;lastAnswers[id]=choice
            if p and not Rooms.private() and choice then
                Analytics.answer(p,mode=="classic" and "arena" or mode)
                if index<=Modes.rounds(mode) then
                    tutorialLocks[p]=tutorialLocks[p] or {};Show.noteLock(tutorialLocks[p],index,choice)
                end
            end
            if index<=Modes.rounds(mode) then
                lastEarned[id]=R.grade(scores[id],choice,q.correct,index)
                if mode=="survival" then Modes.lose(lives,id,choice,q.correct);if p then p:SetAttribute("TriviaLives",lives[id]) end end
                if p then
                    categoryResults[id]=categoryResults[id] or {}
                    local stats=categoryResults[id][q.category] or {attempted=0,correct=0}
                    stats.attempted+=1;if choice==q.correct then stats.correct+=1 end
                    categoryResults[id][q.category]=stats
                end
                if p and q.category=="World Flags" and choice==q.correct then flagCorrect[id]=(flagCorrect[id] or 0)+1 end
                if p then Contestants.update(p,lastEarned[id]>0 and "correct" or "miss",scores[id],lastEarned[id]) end
            else
                lastEarned[id]=0
                if p then Contestants.update(p,choice==q.correct and "tieCorrect" or "miss",scores[id],0) end
            end
        end
    end
    distribution,skipped=Season.distribution(choices,connectedIds(ids))
    Bots.reveal(botChoices,q.correct)
    for p,choice in pairs(predictions) do
        if p.Parent==Players and not (participants[p.UserId]==p and competing[p.UserId]) then
            local stats=predictionStats[p] or {correct=0,total=0}
            stats.total+=1;if choice==q.correct then stats.correct+=1 end
            predictionStats[p]=stats
            predictionResults[tostring(p.UserId)]={selection=choice,correct=choice==q.correct,total=stats.total,points=stats.correct}
        end
    end
    deadline=currentTime()+(mode=="rapid" and 2.1 or math.max(4.2,R.revealDuration(q)))
    publish("reveal",deadline,index,q,true);waitUntil(deadline)
    if mode=="survival" then
        for _,id in ipairs(ids) do if lives[id]==0 then
            competing[id]=nil
            if botIds[id] then Bots.eliminate(id) else local p=participants[id];if p and p.Parent==Players then moveToLobby(p,1);Lobby.notice(p,"Out of lives! Watch the show or explore the studio.") end end
        end end
    end
    return choices
end
while not closing do
    while #Players:GetPlayers()==0 and not closing do
        publish("waiting",0);task.wait(1)
    end
    if closing then break end
    releaseAllPodiums();Bots.clear()
    scores={};participants={};competing={};botIds={};flagCorrect={};lastAnswers={};lastEarned={};predictions={};predictionStats={};predictionResults={}
    tutorialLocks={}
    matchId=Http:GenerateGUID(false)
    matchNumber+=1;event=Season.event(matchNumber);solo=false
    categoryResults={}
    mode="classic";teams={};teamSlots={0,0};teamWinner=0;teamResult="playing";lastTeamLead=0;lives={};playedRounds=0
    local room=Rooms.config()
    if room then event=Season.Events[room.settings.event] end
    voteOptions=Season.voteOptions(matchNumber);votes={};modeOptions=Modes.options(matchNumber);modeVotes={}
    stage:theme(event.theme)
    for i,p in ipairs(Players:GetPlayers()) do p:SetAttribute("TriviaTeam",0);p:SetAttribute("TriviaLives",0);Contestants.update(p,"idle");moveToLobby(p,i) end
    local deadline=currentTime()+(Rooms.private() and R.Intermission or 16)
    publish("lobby",deadline);waitUntil(deadline)
    if #Players:GetPlayers()==0 or closing then continue end
    local selection=Season.voteWinner(voteOptions,votes)
    event=room and Season.Events[room.settings.event] or Season.Events[selection];stage:theme(event.theme)
    local ids={}
    for _,p in ipairs(Players:GetPlayers()) do
        if Rooms.member(p) and LobbyLayout.eligible(p:GetAttribute("TriviaAutoJoin"),p:GetAttribute("TriviaQueueOnce"),p:GetAttribute("TriviaSkipNext"),Rooms.departing(p),Rooms.holding(p),Daily.busy(p),Lobby.blocksArena(p),Rooms.private()) then participants[p.UserId]=p;scores[p.UserId]=R.newScore();table.insert(ids,p.UserId) end
    end
    if #ids==0 then
        -- No show ran, so a temporary skip expires at this attempted start;
        -- manual entries blocked by an activity stay queued for the next show.
        for _,p in ipairs(Players:GetPlayers()) do
            local once,skip=LobbyLayout.advance(p:GetAttribute("TriviaQueueOnce"),p:GetAttribute("TriviaSkipNext"),false)
            writeEnrollment(p,p:GetAttribute("TriviaAutoJoin"),once,skip)
        end
        matchNumber-=1;continue
    end
    for _,p in ipairs(Players:GetPlayers()) do
        local once,skip=LobbyLayout.advance(p:GetAttribute("TriviaQueueOnce"),p:GetAttribute("TriviaSkipNext"),participants[p.UserId]==p)
        writeEnrollment(p,p:GetAttribute("TriviaAutoJoin"),once,skip)
    end
    table.sort(ids)
    solo=#ids==1
    local eligibleVotes={}
    for _,id in ipairs(ids) do local p=participants[id];if modeVotes[p] then eligibleVotes[p]=modeVotes[p] end end
    mode=Modes.choose(modeOptions,eligibleVotes,#ids,Rooms.private())
    if mode=="team" then teams,teamSlots=Team.assign(ids,rng) end
    for _,id in ipairs(ids) do
        local p=participants[id]
        Lobby.cancel(p);p:SetAttribute("TriviaTeam",teams[id] or 0)
        if not Rooms.private() then Analytics.start(p,matchId,mode) end
    end
    if solo and (not room or room.settings.bots) then
        Bots.spawn()
        for _,bot in ipairs(Season.Bots) do botIds[bot.id]=true;scores[bot.id]=R.newScore();table.insert(ids,bot.id) end
    end
    if mode=="survival" then
        lives=Modes.initLives(ids)
        for _,id in ipairs(ids) do local p=participants[id];if p then p:SetAttribute("TriviaLives",lives[id]) end end
    end
    local questions
    local avoidance=not Rooms.private() and recent.set or nil
    if mode=="rapid" then questions=Modes.rapidQuestions(catalog,rng,event,avoidance) end
    -- The tested catalog supplies short questions; fail safely to Classic if the catalog changes.
    if not questions then if mode=="rapid" then mode="classic" end;questions=R.match(catalog,rng,event,avoidance) end
    local used={}
    local finalCohort={}
    for index,q in ipairs(questions) do
        if index>Modes.rounds(mode) then break end
        used[q.id]=true
        if humanCount(ids)==0 or closing then break end
        local roundIds=connectedIds(ids)
        if mode=="survival" then roundIds=Modes.survivors(roundIds,lives);if #roundIds<2 and playedRounds>0 then break end end
        if #roundIds==0 then break end
        finalCohort=roundIds;playedRounds=index
        runQuestion(q,index,roundIds)
        if mode=="survival" and #Modes.survivors(connectedIds(ids),lives)<=1 then break end
    end
    if closing then break end
    local eligible={}
    for _,id in ipairs(connectedIds(ids)) do eligible[id]=scores[id] end
    local winners
    if mode=="team" then
        local summary=Team.summary(teams,teamSlots,scores,eligible)
        teamWinner,teamResult=Team.result(summary)
        winners=Team.winners(teams,eligible,scores,teamWinner)
    elseif mode=="rapid" then winners=Modes.rapidWinners(eligible)
    elseif mode=="survival" then
        local surviving=Modes.survivors(connectedIds(ids),lives)
        winners=Modes.survivalWinners(#surviving>0 and surviving or connectedIds(finalCohort),lives,scores,#ids)
    else winners=R.winners(eligible) end
    for i=1,(mode=="classic" and R.MaxTiebreaks or 0) do
        winners=connectedIds(winners)
        if #winners<=1 or humanCount(ids)==0 or closing then break end
        local q=R.extraQuestion(catalog,used,rng,avoidance)
        if not q then break end
        local choices=runQuestion(q,R.Rounds+i,winners)
        winners=R.resolveTie(connectedIds(winners),choices,q.correct)
    end
    if closing then break end
    winners=connectedIds(winners);competing={}
    for _,p in ipairs(Players:GetPlayers()) do
        local s=eligible[p.UserId]
        local won=participants[p.UserId]==p and table.find(winners,p.UserId)~=nil
        Contestants.update(p,won and "champion" or "idle",s)
        if not Rooms.private() and participants[p.UserId]==p and s and Modes.finish(mode,s,lives,p.UserId,playedRounds) then
            -- Graduation is confirmed only by the successful profile receipt.
            Analytics.complete(p,matchId,mode)
            record(p,s,won,matchId,solo,flagCorrect[p.UserId] or 0,categoryResults[p.UserId] or {},event,mode,Show.learned(tutorialLocks[p]))
        end
    end
    local ranked=Season.podium(standings(),winners,mode,playedRounds)
    for rank,row in ipairs(ranked) do
        if rank>3 then break end
        local slot=Show.PodiumSlots[rank];local x,y=slot.x,slot.height
        if row.bot then Bots.podium(row.id,Vector3.new(x,y+2.65,33),table.find(winners,row.id)~=nil)
        else
            local p=participants[row.id];local char=p and p.Character;local root=char and char:FindFirstChild("HumanoidRootPart")
            if root then
                p:SetAttribute("TriviaInLobby",false)
                char:PivotTo(CFrame.lookAt(Vector3.new(x,y+3.2,33),Vector3.new(x,y+3.2,25)))
                root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
                -- Brief presentation hold, never a match-length movement lock.
                -- The same player's skip, respawn, disconnect and phase change
                -- release the exact captured root, preserving prior anchoring.
                local hold={root=root,wasAnchored=root.Anchored}
                podiumHolds[p]=hold;root.Anchored=true
                task.delay(Show.Ceremony.release,function() releasePodium(p,hold) end)
            end
            if p and table.find(winners,row.id) then Contestants.victory(p) end
        end
    end
    local podiumStyle=nil
    for _,id in ipairs(winners) do local p=participants[id];if p and p:GetAttribute("TriviaVictory")=="crownPodium" then podiumStyle="crownPodium";break end end
    stage:ceremony(#winners>0,teamWinner,podiumStyle,ranked,winners,mode)
    deadline=currentTime()+R.ResultsSeconds
    publish("results",deadline,playedRounds,nil,false,winners);waitUntil(deadline);releaseAllPodiums()
end
