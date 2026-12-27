local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local DataStoreService=game:GetService("DataStoreService")
local HttpService=game:GetService("HttpService")
local MarketplaceService=game:GetService("MarketplaceService")
local shared=RS:WaitForChild("Shared")
local Run=require(shared:WaitForChild("Run"))
local Profile=require(shared:WaitForChild("Profile"))
local Checkpoint=require(shared:WaitForChild("Checkpoint"))
local FlightStore=require(shared:WaitForChild("FlightStore"))
local Arrival=require(shared:WaitForChild("Arrival"))
local Referral=require(shared:WaitForChild("Referral"))
local JoinSource=require(shared:WaitForChild("JoinSource"))
local store=DataStoreService:GetDataStore("StarRunProfiles_v1")
Players.CharacterAutoLoads=false
local Port=require(script.Parent:WaitForChild("Starport"))
local Layout=require(shared:WaitForChild("StarportLayout"))
Port.build()
local channel=Instance.new("RemoteEvent")
channel.Name="StarRunChannel"; channel.Parent=RS
local sessions={}
local clean=Profile.clean
local Campaign=Run.Campaign
local Meta=Run.Meta
local Rival=Run.Rival
local Modes=Run.Modes
local Career=Profile.Career
local Identity=Career.Identity
local Convoy=Run.Convoy
local Telemetry=require(script.Parent:WaitForChild("Telemetry"))
local queue,groups={},{}
local Product=require(shared:WaitForChild("CosmeticProduct"))
local Boards=require(script.Parent:WaitForChild("Boards"))
local Achievements=require(script.Parent:WaitForChild("AwardAchievements"))
local Hop=require(script.Parent:WaitForChild("Hop"))
local boardChannel=Instance.new("RemoteEvent");boardChannel.Name="StarRunBoards";boardChannel.Parent=RS
local dailySetup
local function daily()
    local day=Modes.day()
    if not dailySetup or dailySetup.day~=day then dailySetup=Modes.daily(day,Meta) end
    return dailySetup
end
local function selected(s)
    s.selectedShip=s.profile.settings.ship;s.selectedPilot=s.profile.settings.pilot;s.selectedArtifact=s.profile.settings.artifact
end
-- s.premium lists the packs Roblox says this player owns. A failed check keeps the last answer.
local function verifyPass(player,s)
    local owned=table.clone(s.premium or {})
    for _,id in ipairs(Product.Order) do
        local passId=Product.Packs[id].passId
        if passId>0 then
            local ok,has=pcall(function() return MarketplaceService:UserOwnsGamePassAsync(player.UserId,passId) end)
            if ok then owned[id]=has==true or nil end
        end
    end
    s.premium=owned
end
-- In Studio nothing is for sale, so every pass reads as missing.
local function passes()
    local list={}
    for _,id in ipairs(Product.Order) do list[id]=RunService:IsStudio() and 0 or Product.Packs[id].passId end
    return list
end
local function send(player,s,sharedSnapshot)
    if player.Parent~=Players or s.closing then return end
    local member=s.coop and Convoy.member(s.run.convoy,player.UserId)
    local identity=Identity.effective(s.profile,s.premium)
    Port.sync(player,s.run~=nil,s.suspended~=nil,member and member.shipId or s.run and s.run.shipId,identity)
    if not s.ready then return end
    local d=daily();s.lastDailyDay=d.day;local inLobby=not s.run or s.run.phase=="ended"
    local ownRecord=s.profile.dailyRecords[d.day]
    local profile={wingmate=s.profile.wingmate,identity=identity,settings=table.clone(s.profile.settings),styles=table.clone(s.profile.styles),dailyDays=s.profile.dailyDays,looks=table.clone(s.profile.looks),mastery=s.profile.mastery,legacyScavenger=s.profile.legacyScavenger,bestCampaign=s.profile.bestCampaign,bestCoop=s.profile.bestCoop,bestHop=s.profile.bestHop,difficultyBest=table.clone(s.profile.difficultyBest),history=inLobby and s.profile.history or nil,discovery=inLobby and s.profile.discovery or nil,firstFlightSeen=s.profile.firstFlightSeen,firstFlightRewarded=s.profile.firstFlightRewarded,legacyCustodian=s.profile.legacyCustodian,cores=s.profile.cores,hangar=table.clone(s.profile.hangar),stats=table.clone(s.profile.stats),purchasedShips=table.clone(s.profile.purchasedShips),purchasedPilots=table.clone(s.profile.purchasedPilots),rivalActive=s.profile.rivalActive,rivalArchive=s.profile.rivalArchive}
    local snapshot=sharedSnapshot and table.clone(sharedSnapshot) or s.run and Run.snapshot(s.run) or nil
    if member and snapshot then
        local captain=Convoy.command(s.run)
        snapshot.identity=captain and captain.identity or identity;snapshot.personalIdentity=member.identity or identity
        snapshot.paint=captain and captain.paint or s.run.paint or "standard"
        snapshot.shipId=captain and captain.shipId or s.run.shipId
        snapshot.coop=true;snapshot.coopCaptain=member.captain;snapshot.coopRole=member.role;snapshot.coopSize=s.run.coopSize;snapshot.coopMember=member.id
        snapshot.coopDepartureRemaining=s.run.departureRemaining;snapshot.coopDowned=member.downed;snapshot.hull=member.hull;snapshot.maxHull=member.maxHull;snapshot.shield=member.shield;snapshot.maxShield=member.maxShield
        if not member.captain then snapshot.hitId=member.hitId;snapshot.lastHit=member.lastHit;snapshot.shieldBreakId=member.shieldBreakId or 0;snapshot.guard=member.guard;snapshot.statuses=table.clone(member.statuses) end
        snapshot.cores=s.run.phase=="ended" and Convoy.reward(s.run) or 0
        snapshot.personalShipId=member.shipId;snapshot.personalPilotId=member.pilotId
        -- Keep command-build snapshots consistent for shared draft and route modals.
        if not member.captain and (s.run.phase=="combat" or s.run.phase=="ended") then
            snapshot.weaponRanks=table.clone(member.weaponRanks);snapshot.evolutions={};snapshot.synergies={};snapshot.links={};snapshot.engineTiers={}
            snapshot.slots={};snapshot.abilityRanks={};snapshot.cooldowns={}
            if not member.downed or s.run.phase=="ended" then
                for _,id in ipairs(Convoy.AbilityOrder) do if member.abilityRanks[id] then
                    table.insert(snapshot.slots,id);snapshot.abilityRanks[id]=member.abilityRanks[id];snapshot.cooldowns[id]=Convoy.cooldown(member,id)
                end end
            end
        end
    end
    Telemetry.observe(player,s)
    channel:FireClient(player,{invited=s.invited,convoyOffer=s.convoyOffer,wingmateNews=s.wingmateNews,profile=profile,squad={roster=not s.run and table.clone(queue) or nil,count=#queue,joined=table.find(queue,player.UserId)~=nil,captain=queue[1]==player.UserId},daily={day=d.day,ship=d.ship,pilot=d.pilot,grade=d.grade,share=d.share,best=ownRecord and ownRecord.best or 0,paid=ownRecord and ownRecord.paid or false,streak=inLobby and Career.streak(s.profile,d.day) or 0},premium=s.premium,passes=passes(),selectedShip=s.selectedShip,selectedPilot=s.selectedPilot,selectedArtifact=s.selectedArtifact,loading=s.loading or Arrival.waiting(s),practice=s.practice,busy=s.busy,
        message=s.message,settled=s.settled,simulator=s.simulator==true,blocked=s.blocked,unsavedStart=s.unsavedStart,suspended=s.suspended and {mode=s.suspended.mode,stage=Run.stage(s.suspended).name,world=s.suspended.world,level=s.suspended.level,shipId=s.suspended.shipId,t=s.suspended.t,phase=s.suspended.phase,firstFlight=s.suspended.firstFlight,dailyDay=s.suspended.dailyDay,difficulty=s.suspended.difficulty} or nil,pendingPurchase=s.pendingPurchase~=nil,run=snapshot})
end
local function notifyQueue()
    for player,s in pairs(sessions) do if not s.run and not s.loading and not s.closing then send(player,s) end end
end
local function unqueue(player)
    if Convoy.leave(queue,player.UserId) then notifyQueue() end
end
local function sendGroup(g)
    local snapshot=Run.snapshot(g.run)
    for p,session in pairs(g.members) do send(p,session,snapshot) end
end
local function exitGroup(player,s,disconnected)
    local g=s.coop;if not g then return end
    if disconnected and g.run.phase~="ended" then
        g.disconnected=g.disconnected or {}
        g.disconnected[player.UserId]=os.clock()+75
    elseif g.run.phase~="ended" then Telemetry.event(player,"ConvoyAbandoned") end
    Run.convoyLeave(g.run,player.UserId);g.members[player]=nil
    s.run=nil;s.coop=nil;s.settled=false;s.simulator=false;s.message="You left the Convoy."
    if not next(g.members) then groups[g.id]=nil else sendGroup(g) end
    send(player,s)
end
local function eligible(s)
    return Layout.available(s) and s.ready and not s.practice and not s.closing and s.profile.firstFlightSeen and Campaign.owned(s.profile,s.selectedShip) and Meta.pilotOwned(s.profile,s.selectedPilot)
end
local function launchGroup(player,s)
    if not Convoy.canLaunch(queue,player.UserId) then return false end
    local roster,members={},{}
    for _,id in ipairs(queue) do
        local p=Players:GetPlayerByUserId(id);local q=p and sessions[p]
        if not p or not eligible(q) then s.message="Someone isn't ready yet. Try again in a moment.";send(player,s);return false end
        local paint=q.profile.styles[q.selectedShip] or "standard"
        if not Career.styleOwned(q.profile,paint,q.premium,q.selectedShip) then paint="standard" end
        table.insert(roster,{id=id,shipId=q.selectedShip,pilotId=q.selectedPilot,name=p.Name,paint=paint,identity=Identity.effective(q.profile,q.premium)})
        members[p]=q
    end
    -- Standardized co-op Hangar. No paid or stored permanent upgrade power.
    local hangar=Meta.defaults();hangar.hull=4;hangar.shield=4;hangar.damage=4;hangar.fire_rate=3;hangar.ability_power=3;hangar.rerolls=2
    local run=Run.new(Random.new():NextInteger(1,2147483645),hangar,s.selectedShip,s.selectedPilot,nil,"standard",true)
    if not Run.configureConvoy(run,roster) then return false end
    Run.enableCourse(run)
    assert(Run.configureReleaseFlow(run))
    run.paint=roster[1].paint
    local g={id=HttpService:GenerateGUID(false),run=run,members=members,disconnected={},startAt=os.clock()+3.8}
    run.phase="coopDeparture";run.departureRemaining=3.8
    groups[g.id]=g
    table.clear(queue)
    for p,q in pairs(members) do
        q.coop=g;q.run=run;q.runId=g.id..":"..p.UserId;q.simulator=false;q.settled=false;q.unsavedStart=false;q.message=""
    end
    for p,q in pairs(members) do Telemetry.start(p,q) end
    notifyQueue();sendGroup(g);return true
end
local function write(player,s,transform)
    local reason
    local t=s.telemetry
    local revision=t and t.revision
    local facts=t and table.clone(t.metrics)
    local function change(old)
        local next,why=transform(old);reason=why
        if next and facts then next.metrics=facts end
        return next
    end
    if s.practice then local next=change(s.profile);return next~=nil,next,reason,true end
    local ok,result
    for attempt=1,3 do
        ok,result=pcall(function() return store:UpdateAsync("p:"..player.UserId,change) end)
        if ok then break end
        if attempt<3 then task.wait(attempt) end
    end
    if ok and result and t then t.saved=revision end
    return ok and result~=nil,result,ok and reason or nil,ok
end
local function failed(s,reason)
    if reason=="stale" or reason=="another flight" or reason=="missing flight" or reason=="settled" then
        s.blocked=true;s.message="This run is open somewhere else. Rejoin to get your latest save."
    else s.message="Save failed. Try again. Your last save is safe." end
end
local function tryRejoin(player,s)
    if s.blocked or s.practice or s.suspended or s.profile.flight then return false end
    for _,g in pairs(groups) do
        local expiry=g.disconnected and g.disconnected[player.UserId]
        if expiry and os.clock()<=expiry and g.run.phase~="ended" and not g.members[player] and Convoy.rejoin(g.run,player.UserId) then
            g.disconnected[player.UserId]=nil;g.members[player]=s
            s.coop=g;s.run=g.run;s.runId=g.id..":"..player.UserId;s.simulator=false;s.settled=false;s.unsavedStart=false
            s.message="You're back in the Convoy."
            Telemetry.event(player,"ConvoyRejoined");sendGroup(g)
            return true
        end
    end
    return false
end
-- Where this player came from. LaunchData is untrusted: it can only open the
-- Convoy panel or name a marketing link, never join or launch anything.
local function readJoin(player,s)
    local ok,join=pcall(function() return player:GetJoinData() end)
    local data=ok and type(join)=="table" and join.LaunchData or nil
    s.invitedBy=s.invitedBy or ok and Referral.inviter(join,player.UserId) or nil
    s.source=JoinSource.parse(data)
    if not s.source then return end
    s.invited=data==Arrival.ConvoyInvite
    Telemetry.joinSource(player,s.source)
end
local launch,offerNews
-- Waits for the save, the player's device and any link, then picks the first scene.
local function settleIn(player,s)
    while sessions[player]==s and not s.closing do
        if not s.source then
            readJoin(player,s)
            -- A late invite still opens the Convoy panel, after First Flight if need be.
            if s.arrived and s.invited then send(player,s) end
        end
        s.present=player.Presence==Enum.PlayerPresence.Connected
        local scene=Arrival.step(s,os.clock())
        if scene=="fight" then launch(player,s)
        elseif scene=="port" then if not offerNews(player,s) then send(player,s) end end
        if s.arrived and (s.source or os.clock()-s.joinedAt>Arrival.LinkLimit) then return end
        task.wait(s.arrived and 1 or .1)
    end
end
local function load(player)
    if sessions[player] then return end
    local s={loading=true,profile=clean(nil),owner=HttpService:GenerateGUID(false),ready=false,joinedAt=os.clock(),invited=false,busy=false,practice=false,last=0,lastSave=0,sequence=0,message="",settled=false,selectedShip="vanguard",selectedPilot="rookie",selectedArtifact="standard"}
    sessions[player]=s
    Port.sync(player,false,false)
    task.defer(settleIn,player,s)
    if RunService:IsStudio() then
        -- Studio starts as a new pilot. This attribute starts as a returning one.
        if workspace:GetAttribute("ReturningPilot")==true then s.profile.firstFlightSeen=true end
        -- And this one starts as an invited pilot. Practice never rewards the inviter.
        s.invitedBy=Referral.inviter({ReferredByPlayerId=workspace:GetAttribute("InvitedBy")},player.UserId)
        s.practice=true;s.loading=false;s.profile=FlightStore.claim(s.profile,s.owner,DateTime.now().UnixTimestampMillis);selected(s)
        s.message="Studio practice. Production saves disabled.";send(player,s);return
    end
    task.spawn(function()
        -- Claim and read atomically. A departing server can no longer mutate this profile.
        local at=DateTime.now().UnixTimestampMillis
        local ok,data=pcall(function() return store:UpdateAsync("p:"..player.UserId,function(old) return FlightStore.claim(old,s.owner,at) end) end)
        if sessions[player]~=s then return end
        s.loading=false
        if ok and data then
            s.profile=clean(data);selected(s)
            Boards.sync(player.UserId,s.profile)
            Achievements.sync(player,s.profile)
            if s.profile.flight then
                local restored,run,id,sequence,tick=pcall(Checkpoint.restore,s.profile.flight)
                if restored and Campaign.Ships[run.shipId] and Meta.Pilots[run.pilotId] and Run.Choices.Artifacts[run.artifactId] then
                    s.suspended=run;s.runId=id;s.sequence=sequence;s.tickRemainder=tick
                    if not run.dailyDay then s.selectedShip=run.shipId;s.selectedPilot=run.pilotId;s.selectedArtifact=run.artifactId end
                    s.message="You have a saved run."
                else
                    s.blocked=true;s.message="We couldn't open your saved run. It's still safe. Rejoin to try again."
                end
            end
            tryRejoin(player,s)
        elseif ok then s.blocked=true;s.message="Your game is open somewhere else. Rejoin to play here."
        else
            s.loadFailed=true;s.practice=true;s.profile=FlightStore.claim(s.profile,s.owner,at);s.message="We couldn't load your save. You can play, but nothing will be saved."
        end
        send(player,s)
        if ok and data and not s.blocked then task.spawn(function() verifyPass(player,s);if sessions[player]==s then send(player,s) end end) end
    end)
end
Players.PlayerAdded:Connect(load)
for _,player in ipairs(Players:GetPlayers()) do load(player) end
-- "auto" and "transition" saves run behind the fight, one at a time. Anything
-- that needs the stored result waits here first, with input already held.
local function saved(s)
    while s.saving do task.wait() end
    return not s.blocked
end
local function checkpoint(player,s,kind,synchronous)
    if not Layout.persistent(s) or s.busy or s.loading or s.blocked or not s.run or s.settled then return end
    local background=kind=="auto" or kind=="transition"
    if s.saving then
        if background then s.saveAgain=true;return end
        s.busy=true
        local ready=saved(s);s.busy=false
        if not ready then return end
    end
    local sequence=s.sequence+1
    local encoded,record=pcall(function()
        local data=Checkpoint.pack(s.runId,sequence,s.run,s.tickRemainder)
        assert(#HttpService:JSONEncode(data)<=1500000,"checkpoint size budget")
        return data
    end)
    if not encoded then
        s.lastSave=os.clock();s.message="Save failed. Your last save is safe."
        if kind=="start" then s.unsavedStart=true end
        send(player,s);return
    end
    s.lastSave=os.clock()
    if background then s.saving=true;s.saveAgain=nil else s.busy=true end
    if kind=="start" then s.unsavedStart=true end
    if kind=="suspend" or kind=="start" then s.message="Saving...";send(player,s) end
    local function perform()
        local ok,result,why=write(player,s,function(old) return FlightStore.save(old,s.owner,record,kind=="start",kind=="start" and not s.run.dailyDay and not s.run.firstFlight and {ship=s.selectedShip,pilot=s.selectedPilot,artifact=s.selectedArtifact} or nil) end)
        if background then s.saving=nil else s.busy=false end
        if ok then
            s.profile=clean(result);s.sequence=sequence;s.unsavedStart=false
            if kind=="start" then Telemetry.start(player,s) end
            if kind=="suspend" then
                s.suspended=s.run;s.run=nil;s.message="Run saved. You can leave now."
            elseif kind=="start" then s.message=s.practice and "Practice: this run won't be saved." or ""
            elseif s.message:find("Save failed",1,true) then s.message="Saved." end
        else
            failed(s,why)
            if background and not s.blocked then s.message="Save failed. We'll keep trying." end
        end
        send(player,s)
        if background and s.saveAgain then
            s.saveAgain=nil
            if s.run and s.run.phase~="ended" and not s.closing then checkpoint(player,s,"transition") end
        end
    end
    if synchronous then perform() else task.spawn(perform) end
end
local function start(player,s,run)
    unqueue(player)
    Run.enableCourse(run)
    s.simulator=false;s.run=run;s.runId=HttpService:GenerateGUID(false);s.sequence=0;s.tickRemainder=0;s.settled=false;s.unsavedStart=true;s.message=""
    checkpoint(player,s,"start")
end
-- A run from the lobby, with the ship, pilot and artifact this player picked.
function launch(player,s)
    local seed=Random.new():NextInteger(1,2147483645)
    local run
    if not s.profile.firstFlightSeen then run=Run.newFirstFlight(seed,not s.profile.firstFlightRewarded)
    else
        run=Run.new(seed,s.profile.hangar,s.selectedShip,s.selectedPilot,Rival.launch(s.profile,seed),Run.Choices.owned(s.profile,s.selectedArtifact) and s.selectedArtifact or "standard",true)
        Run.setDifficulty(run,s.profile.settings.difficulty);Run.enableExpeditions(run);assert(Run.configureCurve(run))
    end
    start(player,s,run)
end
-- The inviter may be here, on another server or offline. Their save is updated
-- directly, and they are told the next time they're in the Starport.
local giving=0
local function giveWingmate(id)
    giving+=1
    task.spawn(function()
        local added=Referral.give(store,id,task.wait)
        giving-=1
        local player=Players:GetPlayerByUserId(id)
        local s=player and sessions[player]
        if not added or not s then return end
        while sessions[player]==s and (s.busy or s.saving or s.loading) do task.wait(.1) end
        if sessions[player]~=s or s.practice or s.blocked or s.closing then return end
        s.profile.wingmate=s.profile.wingmate or "new"
        if not offerNews(player,s) then send(player,s) end
    end)
end
-- Saves the player didn't ask for, so they aren't shown "Saving...".
local quietly={convoyOffer="convoyOffer",wingmateSeen="wingmateNews"}
local function transact(player,s,operation,id,value,synchronous)
    if s.busy or s.loading or s.blocked then return end
    local quiet=quietly[operation]
    s.busy=true;s.message=quiet and "" or "Saving..."
    send(player,s)
    local function perform()
        if not saved(s) then s.busy=false;send(player,s);return end
        local ok,result,why,transportOK=write(player,s,function(old)
            if operation=="reward" or operation=="dailyReward" or operation=="firstFlight" then return FlightStore.settle(old,s.owner,operation,id,value)
            elseif operation=="firstFlightSkip" and s.run then return FlightStore.clearTraining(old,s.owner,s.runId,not s.profile.firstFlightSeen)
            else return FlightStore.mutate(old,s.owner,operation,id,value) end
        end)
        s.busy=false
        if ok and result then
            local alreadySeen=s.profile.firstFlightSeen
            local hadWingmate=s.profile.wingmate~=nil
            s.profile=clean(result)
            if s.invitedBy and not hadWingmate and s.profile.wingmate and type(value)=="table" and value.invited then
                if not s.practice then giveWingmate(s.invitedBy) end
                s.invitedBy=nil
            end
            Telemetry.confirmed(player,s,operation,alreadySeen)
            if not s.practice then Achievements.sync(player,s.profile) end
            s.message=s.practice and "Practice: not saved." or "Saved."
            if operation=="reward" or operation=="dailyReward" or operation=="coopReward" or operation=="firstFlight" then
                s.settled=true
                if operation=="dailyReward" and s.run then
                    local row=s.profile.dailyRecords[s.run.dailyDay]
                    local days=Career.streak(s.profile,s.run.dailyDay)
                    local bonus=Career.streakCores(days)
                    local paid=row and row.paidReceipt==id
                    s.run.cores=paid and math.min(10000,value.cores+bonus) or 0
                    s.message=paid and "Day "..days.." bonus: +"..bonus.." Cores" or "You already earned today's Cores."
                end
                if operation=="dailyReward" then selected(s) end
                if operation=="coopReward" then s.message="Saved." end
                if not s.practice then Boards.sync(player.UserId,s.profile,s.run and s.run.dailyDay) end
                if operation=="firstFlight" and s.run then s.run.cores=s.profile.firstFlightReceipt==id and 15 or 0 end
            elseif quiet then s[quiet]=true;s.message=""
            elseif operation=="firstFlightSkip" then
                -- Skipping from inside training goes straight to a real run.
                local flying=s.run~=nil
                s.run=nil;s.settled=false;s.message="You can play First Flight later from the Lounge."
                if flying and not s.closing and not s.suspended then launch(player,s) end
            else
                s.pendingPurchase=nil
                if operation=="shipPurchase" and Campaign.owned(s.profile,value) then s.selectedShip=value end
                if operation=="pilotPurchase" and Meta.pilotOwned(s.profile,value) then s.selectedPilot=value end
                if operation=="preference" then selected(s) end
                if operation=="hopRecord" and not s.practice then Boards.sync(player.UserId,s.profile) end
            end
        elseif not why and result==nil and (operation=="preference" or operation=="style" or operation=="identity" or operation=="hopRecord") then
            s.message=transportOK and "You can't pick that yet." or "Couldn't save that. Try again."
        elseif not why and result==nil and (operation=="purchase" or operation=="shipPurchase" or operation=="pilotPurchase" or operation=="lookPurchase") then
            if transportOK then s.pendingPurchase=nil;s.message="You can't buy that right now."
            else s.message="We couldn't save that purchase. Try again. You won't be charged twice." end
        else
            failed(s,why)
            if quiet and not s.blocked then s.message="" end
        end
        send(player,s)
    end
    if synchronous then perform() else task.spawn(perform) end
end
-- One piece of news per visit to the Starport. It is saved as shown before it
-- appears, so a pilot can never see it twice.
function offerNews(player,s)
    if Arrival.tellWingmate(s) then
        s.told=true
        transact(player,s,"wingmateSeen",HttpService:GenerateGUID(false),true)
        return true
    end
    if not Arrival.offerConvoy(s) then return false end
    s.offered=true
    transact(player,s,"convoyOffer",HttpService:GenerateGUID(false),true)
    return true
end
local function settle(player,s,synchronous)
    if s.coop then
        if s.run and s.run.phase=="ended" and not s.settled and not s.busy and not s.blocked then
            local m=Convoy.member(s.run.convoy,player.UserId)
            if m then
                local row=Career.summary(s.run,s.runId,Modes.day());row.mode="coop";row.role=m.role;row.ship=m.shipId;row.pilot=m.pilotId
                row.rescues=m.rescued;row.downed=m.downed;row.wingPerks=table.clone(m.perks)
                if not m.captain then row.weapons=table.clone(m.weaponRanks);row.abilities=table.clone(m.abilityRanks) end
                transact(player,s,"coopReward",s.runId,{record=row,seen=s.run.seenEnemies,cores=Convoy.reward(s.run),invited=s.invitedBy~=nil},synchronous)
            end
        end
        return
    end
    if not Layout.persistent(s) and s.run and s.run.phase=="ended" then
        s.run.cores=0;s.settled=true;s.message="Nothing from the simulator is saved."
        return
    end
    if s.run and s.run.phase=="ended" and not s.settled and not s.busy and not s.unsavedStart and not s.blocked then
        if s.run.firstFlight then transact(player,s,"firstFlight",s.runId,true,synchronous)
        else
            local value=Run.reward(s.run);value.record=Career.summary(s.run,s.runId,Modes.day());value.seen=s.run.seenEnemies;value.invited=s.invitedBy~=nil
            transact(player,s,s.run.dailyDay and "dailyReward" or "reward",s.runId,value,synchronous)
        end
    end
end
-- Reuse the existing profile lease. Only write on exit if no later gameplay
-- save has already carried the latest facts. Never replace another owner's data.
local function flushMetrics(player,s)
    Telemetry.disconnect(player,s)
    local t=s.telemetry
    if t and t.saved<t.revision and not s.blocked and not s.practice and not s.busy and not s.saving then
        write(player,s,function(old)
            if old and old.flightOwner==s.owner then return old end
            return nil,"stale"
        end)
    end
end
local function flush(player,s)
    if s.closing then
        local deadline=os.clock()+10
        while not s.flushed and os.clock()<deadline do task.wait(.1) end
        return
    end
    s.closing=true
    local deadline=os.clock()+10
    while (s.busy or s.saving or s.loading) and os.clock()<deadline do task.wait(.1) end
    if s.coop then
        if not s.busy and not s.settled and s.run.phase=="ended" then settle(player,s,true) end
        flushMetrics(player,s)
        s.flushed=true;return
    end
    if not s.simulator and not s.practice and not s.busy and not s.saving and not s.loading and not s.blocked and s.run and not s.settled then
        if s.unsavedStart then checkpoint(player,s,"start",true)
        elseif s.run.phase=="ended" then
            -- Persist ended state first, then settle; a reconnect can recover an unconfirmed result.
            checkpoint(player,s,"exit",true)
            if not s.blocked then settle(player,s,true) end
        else checkpoint(player,s,"exit",true) end
    end
    flushMetrics(player,s)
    s.flushed=true
end
Players.PlayerRemoving:Connect(function(player)
    Port.remove(player);Hop.remove(player);Achievements.remove(player)
    local s=sessions[player];if not s then return end
    unqueue(player)
    Telemetry.disconnect(player,s)
    if s.coop and s.run.phase~="ended" then exitGroup(player,s,true) end
    flush(player,s)
    if s.coop then exitGroup(player,s,true) end
    if sessions[player]==s then sessions[player]=nil end
end)
game:BindToClose(function()
    local pending=0
    for player,s in pairs(sessions) do
        pending+=1
        task.spawn(function() flush(player,s);pending-=1 end)
    end
    local deadline=os.clock()+25
    while (pending>0 or giving>0) and os.clock()<deadline do task.wait(.1) end
end)
local checkpointActions={destination=true,skipMutation=true,choose=true,resolveSwap=true,resolveFusion=true,continueRival=true,evolve=true,prototype=true,skipPrototype=true,merchant=true,mutate=true,reroll=true,banish=true,skip=true,advance=true,signal=true,continueCampaign=true,guide=true}
channel.OnServerEvent:Connect(function(player,action,value)
    local s=sessions[player]
    if not s or type(action)~="string" or #action>20 then return end
    local now=os.clock()
    if now-s.last<.12 then return end
    s.last=now
    if action=="ready" then s.ready=true; send(player,s); return end
    if s.loading or s.busy or not s.ready or s.blocked or s.closing then return end
    if s.unsavedStart then if action=="retryCheckpoint" then checkpoint(player,s,"start") end;return end
    if action=="elevator" and not s.run then Port.elevator(player,value);return end
    if action=="pilotEmote" and not s.run then Port.emote(player);return end
    if s.suspended then
        if action=="resumeFlight" then
            s.run=s.suspended;s.suspended=nil;s.message=""
            -- Training saved before it launched itself was waiting on a start button.
            if s.run.guideBeat=="autopilot" then Run.guide(s.run,"continue") end
            settle(player,s);send(player,s) end
        return
    end
    if action=="coopJoin" then
        if eligible(s) and Convoy.join(queue,player.UserId) then s.message="You joined the Convoy.";notifyQueue()
        elseif not s.run then
            s.message=#queue>=4 and "This Convoy is full. Wait for the next one." or "You can't join yet. Finish or skip First Flight, and let any saves finish."
            send(player,s)
        end
        return
    elseif action=="coopLeave" then unqueue(player);return
    elseif action=="coopLaunch" then launchGroup(player,s);return end
    if s.coop then
        if action=="coopExit" and s.run.phase~="ended" then exitGroup(player,s);return end
        if action=="hangar" and s.run.phase=="ended" and s.settled then exitGroup(player,s);return end
        if action=="settle" then settle(player,s);return end
        if action=="coopRescue" then if Run.convoyRescue(s.run,player.UserId,value) then sendGroup(s.coop) end;return end
        if action=="coopUpgrade" then if Run.convoyUpgrade(s.run,player.UserId,value) then sendGroup(s.coop) end;return end
        if action=="coopDraft" then
            if Convoy.draft(s.run,player.UserId,value) then Telemetry.event(player,"PersonalDraft");sendGroup(s.coop) end;return
        end
        if action=="cast" and not Convoy.captain(s.run.convoy,player.UserId) then
            if Run.convoyCast(s.run,player.UserId,value) then Telemetry.cast(player,s);sendGroup(s.coop) end;return
        end
        if not Convoy.captain(s.run.convoy,player.UserId) then return end
        if not table.find({"cast","choose","resolveSwap","resolveFusion","evolve","prototype","skipPrototype","merchantPreview","merchant","mutate","skipMutation","reroll","banish","skip","destination","advance","retreat"},action) then return end
    end
    -- Current clients bind a draft action to the hand they actually saw.
    -- Keep legacy string requests compatible; their normal legality checks
    -- still apply. No client is allowed to select outside the server's offers.
    if (action=="choose" or action=="reroll" or action=="banish" or action=="skip") and type(value)=="table" then
        if not Run.DraftFlow.request(s.run,value) then send(player,s);return end
        value=value.id
    end
    if action=="again" then
        -- Straight from the results into another run of the same kind.
        local last=s.run
        if not last or last.phase~="ended" or not s.settled or s.coop or last.firstFlight then return end
        s.run=nil
        if s.simulator then action="simulate";value=last.shipId elseif last.dailyDay then action="daily" else action="launch" end
        s.simulator=false;s.settled=false
    end
    local prior=s.run and s.run.phase
    if action=="suspend" and s.run and s.run.phase=="paused" and not s.practice and not s.simulator then checkpoint(player,s,"suspend");return
    elseif action=="retryPurchase" and not s.run and s.pendingPurchase then
        local pending=s.pendingPurchase
        transact(player,s,pending.operation or "purchase",pending.id,pending.value)
    elseif action=="selectShip" and not s.run and not s.pendingPurchase and type(value)=="string" and Campaign.owned(s.profile,value) then
        transact(player,s,"preference",HttpService:GenerateGUID(false),{key="ship",value=value})
    elseif action=="buyShip" and not s.run and not s.pendingPurchase and type(value)=="string" and Campaign.Ships[value] and Campaign.Ships[value].cost and not Campaign.owned(s.profile,value) then
        s.pendingPurchase={id=HttpService:GenerateGUID(false),value=value,operation="shipPurchase"}
        transact(player,s,"shipPurchase",s.pendingPurchase.id,value)
    elseif action=="selectPilot" and not s.run and not s.pendingPurchase and type(value)=="string" and Meta.pilotOwned(s.profile,value) then
        transact(player,s,"preference",HttpService:GenerateGUID(false),{key="pilot",value=value})
    elseif action=="buyPilot" and not s.run and not s.pendingPurchase and type(value)=="string" and Meta.Pilots[value] and Meta.Pilots[value].purchase and not Meta.pilotOwned(s.profile,value) then
        s.pendingPurchase={id=HttpService:GenerateGUID(false),value=value,operation="pilotPurchase"}
        transact(player,s,"pilotPurchase",s.pendingPurchase.id,value)
    elseif action=="selectArtifact" and not s.run and not s.pendingPurchase and type(value)=="string" and Run.Choices.owned(s.profile,value) then
        transact(player,s,"preference",HttpService:GenerateGUID(false),{key="artifact",value=value})
    elseif action=="preference" and not s.run and not s.pendingPurchase and type(value)=="table" then
        local candidate=clean(s.profile)
        if Career.preference(candidate,value) then transact(player,s,"preference",HttpService:GenerateGUID(false),{key=value.key,value=value.value}) end
    elseif action=="equipIdentity" and not s.run and not s.pendingPurchase and type(value)=="table" then
        local candidate={slot=value.slot,id=value.id,verifiedPremium=s.premium}
        if Identity.equip(clean(s.profile),candidate) then transact(player,s,"identity",HttpService:GenerateGUID(false),candidate) end
    elseif action=="equipStyle" and not s.run and not s.pendingPurchase and type(value)=="table" then
        local candidate={ship=value.ship,style=value.style,verifiedPremium=s.premium}
        if Career.equip(clean(s.profile),candidate) then transact(player,s,"style",HttpService:GenerateGUID(false),candidate) end
    elseif action=="buyLook" and not s.run and not s.pendingPurchase and type(value)=="table" and type(value.key)=="string" then
        local wanted={key=value.key,ship=type(value.ship)=="string" and value.ship or nil}
        if Career.buyLook(clean(s.profile),wanted) then
            s.pendingPurchase={id=HttpService:GenerateGUID(false),value=wanted,operation="lookPurchase"}
            transact(player,s,"lookPurchase",s.pendingPurchase.id,wanted)
        end
    elseif action=="refreshPremium" and not s.run then
        if not s.lastPremium or now-s.lastPremium>4 then s.lastPremium=now;task.spawn(function() verifyPass(player,s);send(player,s) end) end
    elseif action=="daily" and not s.run and not s.pendingPurchase and s.profile.firstFlightSeen then
        local d=daily();start(player,s,Run.newDaily(d.day,d))
    elseif action=="skipFirstFlight" and not s.pendingPurchase and (not s.run or (s.run.firstFlight and s.run.phase~="ended")) then
        if s.profile.firstFlightSeen and not s.run then return end
        transact(player,s,"firstFlightSkip",s.run and s.runId or HttpService:GenerateGUID(false),true)
    elseif action=="firstFlight" and not s.run and not s.pendingPurchase then
        local seed=Random.new():NextInteger(1,2147483645)
        start(player,s,Run.newFirstFlight(seed,not s.profile.firstFlightRewarded))
    elseif action=="guide" and s.run and type(value)=="string" then
        if Run.guide(s.run,value) and value=="aegis" then Telemetry.cast(player,s) end
        settle(player,s)
    elseif action=="simulate" and not s.run and not s.pendingPurchase and type(value)=="string" and Campaign.Ships[value] then
        -- Explicit nonpersistent flight: no ownership grants, rival mutations, checkpoint or payout.
        local seed=Random.new():NextInteger(1,2147483645)
        unqueue(player)
        s.run=Run.new(seed,s.profile.hangar,value,s.selectedPilot,nil,"standard",true)
        assert(Run.configureCurve(s.run));Run.enableCourse(s.run)
        s.simulator=true;s.settled=false;s.unsavedStart=false;s.tickRemainder=0;s.message=""
    elseif (action=="launch" or action=="launchShip") then
        local ship=Layout.launchSelection(s,action,value,Campaign,Meta)
        if not ship then return end
        s.selectedShip=ship
        launch(player,s)
    elseif action=="buy" and not s.run and not s.pendingPurchase and type(value)=="string" and s.profile.hangar[value]~=nil then
        s.pendingPurchase={id=HttpService:GenerateGUID(false),value=value}
        transact(player,s,"purchase",s.pendingPurchase.id,value)
    elseif action=="simExit" and s.simulator and s.run then s.run=nil;s.simulator=false;s.settled=false;s.message=""
    elseif action=="pause" and s.run then Run.pause(s.run,value)
    elseif action=="speed" and s.run then Run.setSpeed(s.run,value)
    elseif action=="signal" and s.run then Run.signal(s.run,value)
    elseif action=="continueCampaign" and s.run then Run.continueCampaign(s.run,value);settle(player,s)
    elseif action=="destination" and s.run then Run.chooseDestination(s.run,value)
    elseif action=="skipMutation" and s.run then Run.skipMutation(s.run)
    elseif action=="cast" and s.run and type(value)=="string" and #value<=32 then
        if Run.cast(s.run,value) then Telemetry.cast(player,s) end
        settle(player,s)
    elseif action=="choose" and s.run and type(value)=="string" then
        Run.choose(s.run,value); settle(player,s)
    elseif action=="resolveSwap" and s.run and type(value)=="string" then Run.resolveSwap(s.run,value); settle(player,s)
    elseif action=="resolveFusion" and s.run and type(value)=="string" then Run.resolveFusion(s.run,value); settle(player,s)
    elseif action=="continueRival" and s.run then Run.continueRival(s.run); settle(player,s)
    elseif action=="evolve" and s.run and type(value)=="string" then Run.evolve(s.run,value); settle(player,s)
    elseif action=="prototype" and s.run and type(value)=="string" then Run.prototype(s.run,value)
    elseif action=="skipPrototype" and s.run then Run.skipPrototype(s.run)
    elseif action=="merchantPreview" and s.run and type(value)=="string" then Run.merchant(s.run,"preview",value)
    elseif action=="merchant" and s.run and type(value)=="string" then Run.merchant(s.run,value); settle(player,s)
    elseif action=="mutate" and s.run and type(value)=="string" then Run.mutate(s.run,value)
    elseif action=="reroll" and s.run then Run.reroll(s.run)
    elseif action=="banish" and s.run and type(value)=="string" then Run.banish(s.run,value)
    elseif action=="skip" and s.run then Run.skip(s.run); settle(player,s)
    elseif action=="advance" and s.run then Run.advance(s.run); settle(player,s)
    elseif action=="retreat" and s.run then Run.retreat(s.run); settle(player,s)
    elseif action=="settle" then settle(player,s)
    elseif action=="hangar" and s.run and s.run.phase=="ended" and s.settled then
        s.run=nil;s.simulator=false; s.message=""
        if offerNews(player,s) then return end
    else return end
    if s.run and not s.coop and not s.simulator and not s.busy and not s.settled and not s.unsavedStart and (s.run.phase~=prior or checkpointActions[action]) and s.run.phase~="ended" and action~="pause" and action~="speed" then
        checkpoint(player,s,"transition")
    end
    if s.coop then sendGroup(s.coop) else send(player,s) end
end)
boardChannel.OnServerEvent:Connect(function(player,kind)
    if RunService:IsStudio() then return end
    local s=sessions[player]
    if not s or not s.ready or s.loading or s.blocked or s.run or not table.find({"daily","campaign","endless","hop","coop"},kind) then return end
    if s.boardBusy or (s.boardAt and os.clock()-s.boardAt<2) then return end
    s.boardAt=os.clock();s.boardBusy=true
    local day=kind=="daily" and daily().day or nil
    task.spawn(function()
        local rows,err=Boards.read(kind,day)
        s.boardBusy=false
        if sessions[player]==s and player.Parent==Players then boardChannel:FireClient(player,kind,day,rows,err) end
    end)
end)
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player,passId,purchased)
    if RunService:IsStudio() then return end
    local s=sessions[player]
    local pack=Product.fromPass(passId)
    if not s or not purchased or not pack then return end
    task.spawn(function()
        -- Roblox can take a moment to report a new pass as owned.
        for _,delay in ipairs({0,2,4,8,15,30}) do
            task.wait(delay)
            if sessions[player]~=s then return end
            verifyPass(player,s)
            if s.premium[pack] then break end
        end
        send(player,s)
    end)
end)
task.spawn(function()
    if RunService:IsStudio() then return end
    while true do
        for _,kind in ipairs({"daily","campaign","endless","hop"}) do
            local day=kind=="daily" and daily().day or nil
            local rows,err=Boards.read(kind,day);Port.setBoard(kind,day,rows,err)
            task.wait(1)
        end
        task.wait(100)
    end
end)
local acc=0
RunService.Heartbeat:Connect(function(dt)
    acc=math.min(acc+dt,.3)
    if acc<.1 then return end
    local ticks=math.floor(acc/.1); acc-=ticks*.1
    for _,g in pairs(groups) do
        local r=g.run
        if r.phase=="coopDeparture" then
            r.departureRemaining=math.max(0,g.startAt-os.clock())
            if r.departureRemaining<=0 then r.phase="combat" end
            sendGroup(g)
        elseif r.phase=="combat" then
            for _=1,ticks do if r.phase~="combat" then break end;Run.step(r,.1) end
            sendGroup(g)
        end
        for id,expiry in pairs(g.disconnected) do if os.clock()>expiry or r.phase=="ended" then g.disconnected[id]=nil end end
        if r.phase=="ended" then
            local now=os.clock()
            if not g.endProcessed or now>=(g.nextSettlementRetry or 0) then
                g.endProcessed=true;g.nextSettlementRetry=now+12
                for p,q in pairs(g.members) do
                    if not q.settled and not q.busy and not q.blocked and not q.closing then settle(p,q) end
                end
                sendGroup(g)
            end
        end
    end
    for player,s in pairs(sessions) do
        if not s.run and s.ready and not s.loading and s.lastDailyDay~=Modes.day() then send(player,s) end
        if not s.run and not s.suspended and not s.practice and not s.busy and not s.loading and not s.blocked and not s.pendingPurchase then
            local ms=Hop.sample(player,os.clock())
            if ms and (s.profile.bestHop==0 or ms<s.profile.bestHop) then transact(player,s,"hopRecord",HttpService:GenerateGUID(false),ms) end
        else Hop.remove(player) end
        if s.run and not s.coop and not s.busy and not s.closing and not s.blocked and not s.unsavedStart and not s.settled and (s.run.phase=="combat" or s.run.phase=="ejection") then
            local prior=s.run.phase
            local budget=(s.tickRemainder or 0)+ticks*(s.run.speed or 1)
            local steps=math.floor(budget);s.tickRemainder=budget-steps
            for _=1,steps do
                if s.run.phase~="combat" and s.run.phase~="ejection" then break end
                Run.step(s.run,.1)
            end
            settle(player,s)
            if not s.simulator and not s.busy and s.run.phase~="ended" and (s.run.phase~=prior or os.clock()-s.lastSave>=30) then checkpoint(player,s,"auto") end
            send(player,s)
        elseif s.run and not s.coop and not s.simulator and not s.busy and not s.closing and not s.blocked and not s.unsavedStart and not s.settled and s.run.phase~="ended" and os.clock()-s.lastSave>=30 then
            checkpoint(player,s,"auto")
        end
    end
end)
