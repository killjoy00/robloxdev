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
local Product=require(shared:WaitForChild("CosmeticProduct"))
local Boards=require(script.Parent:WaitForChild("Boards"))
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
local function verifyPass(player,s)
    if Product.passId<=0 then s.premium=false;return end
    local ok,owned=pcall(function() return MarketplaceService:UserOwnsGamePassAsync(player.UserId,Product.passId) end)
    if ok then s.premium=owned==true end
end
local function send(player,s)
    if player.Parent~=Players then return end
    Port.sync(player,s.run~=nil,s.suspended~=nil,s.run and s.run.shipId)
    if not s.ready then return end
    local d=daily();local inLobby=not s.run or s.run.phase=="ended"
    local ownRecord=s.profile.dailyRecords[d.day]
    local profile={settings=table.clone(s.profile.settings),styles=table.clone(s.profile.styles),dailyDays=s.profile.dailyDays,legacyScavenger=s.profile.legacyScavenger,bestCampaign=s.profile.bestCampaign,bestCoop=s.profile.bestCoop,bestHop=s.profile.bestHop,difficultyBest=table.clone(s.profile.difficultyBest),history=inLobby and s.profile.history or nil,discovery=inLobby and s.profile.discovery or nil,firstFlightSeen=s.profile.firstFlightSeen,firstFlightRewarded=s.profile.firstFlightRewarded,legacyCustodian=s.profile.legacyCustodian,cores=s.profile.cores,hangar=table.clone(s.profile.hangar),stats=table.clone(s.profile.stats),purchasedShips=table.clone(s.profile.purchasedShips),purchasedPilots=table.clone(s.profile.purchasedPilots),rivalActive=s.profile.rivalActive,rivalArchive=s.profile.rivalArchive}
    channel:FireClient(player,{profile=profile,daily={day=d.day,ship=d.ship,pilot=d.pilot,grade=d.grade,share=d.share,best=ownRecord and ownRecord.best or 0,paid=ownRecord and ownRecord.paid or false},premium=s.premium==true,passId=Product.passId,selectedShip=s.selectedShip,selectedPilot=s.selectedPilot,selectedArtifact=s.selectedArtifact,loading=s.loading,practice=s.practice,busy=s.busy,
        message=s.message,settled=s.settled,simulator=s.simulator==true,blocked=s.blocked,unsavedStart=s.unsavedStart,suspended=s.suspended and {mode=s.suspended.mode,stage=Run.stage(s.suspended).name,world=s.suspended.world,level=s.suspended.level,shipId=s.suspended.shipId,t=s.suspended.t,phase=s.suspended.phase,firstFlight=s.suspended.firstFlight,dailyDay=s.suspended.dailyDay,difficulty=s.suspended.difficulty} or nil,pendingPurchase=s.pendingPurchase~=nil,run=s.run and Run.snapshot(s.run) or nil})
end
local function write(player,s,transform)
    local reason
    local function change(old)
        local next,why=transform(old);reason=why
        return next
    end
    if s.practice then local next=change(s.profile);return next~=nil,next,reason,true end
    local ok,result
    for attempt=1,3 do
        ok,result=pcall(function() return store:UpdateAsync("p:"..player.UserId,change) end)
        if ok then break end
        if attempt<3 then task.wait(attempt) end
    end
    return ok and result~=nil,result,ok and reason or nil,ok
end
local function failed(s,reason)
    if reason=="stale" or reason=="another flight" or reason=="missing flight" or reason=="settled" then
        s.blocked=true;s.message="A newer session owns this flight. Rejoin to recover your saved state."
    else s.message="Save failed. Retry; the last confirmed checkpoint is preserved." end
end
local function load(player)
    if sessions[player] then return end
    local s={loading=true,profile=clean(nil),owner=HttpService:GenerateGUID(false),ready=false,busy=false,practice=false,last=0,lastSave=0,sequence=0,message="",settled=false,selectedShip="vanguard",selectedPilot="rookie",selectedArtifact="standard"}
    sessions[player]=s
    Port.sync(player,false,false)
    task.spawn(function()
        -- Claim and read atomically. A departing server can no longer mutate this profile.
        local at=DateTime.now().UnixTimestampMillis
        local ok,data=pcall(function() return store:UpdateAsync("p:"..player.UserId,function(old) return FlightStore.claim(old,s.owner,at) end) end)
        if sessions[player]~=s then return end
        s.loading=false
        if ok and data then
            s.profile=clean(data);selected(s)
            verifyPass(player,s)
            Boards.sync(player.UserId,s.profile)
            if s.profile.flight then
                local restored,run,id,sequence,tick=pcall(Checkpoint.restore,s.profile.flight)
                if restored and Campaign.Ships[run.shipId] and Meta.Pilots[run.pilotId] and Run.Choices.Artifacts[run.artifactId] then
                    s.suspended=run;s.runId=id;s.sequence=sequence;s.tickRemainder=tick
                    s.selectedShip=run.shipId;s.selectedPilot=run.pilotId;s.selectedArtifact=run.artifactId
                    s.message="Saved flight recovered. Resume when ready."
                else
                    s.blocked=true;s.message="Saved flight cannot be opened by this version. The checkpoint has been retained."
                end
            end
        elseif ok then s.blocked=true;s.message="A newer session has already opened your profile. Rejoin to resume."
        else
            s.practice=true;s.profile=FlightStore.claim(s.profile,s.owner,at);s.message="Save unavailable. Practice only this session."
        end
        send(player,s)
    end)
end
Players.PlayerAdded:Connect(load)
for _,player in ipairs(Players:GetPlayers()) do load(player) end
local function checkpoint(player,s,kind,synchronous)
    if not Layout.persistent(s) or s.busy or s.loading or s.blocked or not s.run or s.settled then return end
    local sequence=s.sequence+1
    local encoded,record=pcall(function()
        local data=Checkpoint.pack(s.runId,sequence,s.run,s.tickRemainder)
        assert(#HttpService:JSONEncode(data)<=1500000,"checkpoint size budget")
        return data
    end)
    if not encoded then
        s.lastSave=os.clock();s.message="Checkpoint cannot be encoded. Last confirmed save retained."
        if kind=="start" then s.unsavedStart=true end
        send(player,s);return
    end
    s.busy=true;s.lastSave=os.clock()
    if kind=="start" then s.unsavedStart=true end
    if kind=="suspend" or kind=="start" then s.message="Saving flight...";send(player,s) end
    local function perform()
        local ok,result,why=write(player,s,function(old) return FlightStore.save(old,s.owner,record,kind=="start") end)
        s.busy=false
        if ok then
            s.profile=clean(result);s.sequence=sequence;s.unsavedStart=false
            if kind=="suspend" then
                s.suspended=s.run;s.run=nil;s.message="Flight suspended. Safe to leave."
            elseif kind=="start" then s.message=s.practice and "Practice flight; no persistent save." or ""
            elseif s.message:find("Save failed",1,true) then s.message="Flight saved." end
        else failed(s,why) end
        send(player,s)
    end
    if synchronous then perform() else task.spawn(perform) end
end
local function start(player,s,run)
    s.simulator=false;s.run=run;s.runId=HttpService:GenerateGUID(false);s.sequence=0;s.tickRemainder=0;s.settled=false;s.unsavedStart=true;s.message=""
    checkpoint(player,s,"start")
end
local function transact(player,s,operation,id,value,synchronous)
    if s.busy or s.loading or s.blocked then return end
    s.busy=true;s.message="Saving..."
    send(player,s)
    local function perform()
        local ok,result,why,transportOK=write(player,s,function(old)
            if operation=="reward" or operation=="dailyReward" or operation=="firstFlight" then return FlightStore.settle(old,s.owner,operation,id,value)
            elseif operation=="firstFlightSkip" and s.run then return FlightStore.clearTraining(old,s.owner,s.runId,not s.profile.firstFlightSeen)
            else return FlightStore.mutate(old,s.owner,operation,id,value) end
        end)
        s.busy=false
        if ok and result then
            s.profile=clean(result)
            s.message=s.practice and "Practice balance only; not saved." or "Saved."
            if operation=="reward" or operation=="dailyReward" or operation=="firstFlight" then
                s.settled=true
                if operation=="dailyReward" and s.run then
                    local row=s.profile.dailyRecords[s.run.dailyDay]
                    s.run.cores=row and row.paidReceipt==id and value.cores or 0
                    s.message="Daily score "..tostring(value.record.score)..(s.run.cores>0 and " / first completion payout" or " / replay, no additional Cores")
                end
                if not s.practice then Boards.sync(player.UserId,s.profile,s.run and s.run.dailyDay) end
                if operation=="firstFlight" and s.run then s.run.cores=s.profile.firstFlightReceipt==id and 15 or 0 end
            elseif operation=="firstFlightSkip" then s.run=nil;s.settled=false;s.message="First Flight skipped. Replay it anytime from Fleet."
            else
                s.pendingPurchase=nil
                if operation=="shipPurchase" and Campaign.owned(s.profile,value) then s.selectedShip=value end
                if operation=="pilotPurchase" and Meta.pilotOwned(s.profile,value) then s.selectedPilot=value end
                if operation=="preference" then selected(s) end
                if operation=="hopRecord" and not s.practice then Boards.sync(player.UserId,s.profile) end
            end
        elseif not why and result==nil and (operation=="purchase" or operation=="shipPurchase" or operation=="pilotPurchase" or operation=="preference" or operation=="style" or operation=="hopRecord") then
            if transportOK then s.pendingPurchase=nil;s.message="Purchase unavailable."
            else s.message="Purchase not confirmed. Retry the same receipt." end
        else failed(s,why) end
        send(player,s)
    end
    if synchronous then perform() else task.spawn(perform) end
end
local function settle(player,s,synchronous)
    if not Layout.persistent(s) and s.run and s.run.phase=="ended" then
        s.run.cores=0;s.settled=true;s.message="Simulator flight complete. No Cores, statistics or unlocks saved."
        return
    end
    if s.run and s.run.phase=="ended" and not s.settled and not s.busy and not s.unsavedStart and not s.blocked then
        if s.run.firstFlight then transact(player,s,"firstFlight",s.runId,true,synchronous)
        else
            local value=Run.reward(s.run);value.record=Career.summary(s.run,s.runId,Modes.day());value.seen=s.run.seenEnemies
            transact(player,s,s.run.dailyDay and "dailyReward" or "reward",s.runId,value,synchronous)
        end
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
    while (s.busy or s.loading) and os.clock()<deadline do task.wait(.1) end
    if not s.simulator and not s.practice and not s.busy and not s.loading and not s.blocked and s.run and not s.settled then
        if s.unsavedStart then checkpoint(player,s,"start",true)
        elseif s.run.phase=="ended" then
            -- Persist ended state first, then settle; a reconnect can recover an unconfirmed result.
            checkpoint(player,s,"exit",true)
            if not s.blocked then settle(player,s,true) end
        else checkpoint(player,s,"exit",true) end
    end
    s.flushed=true
end
Players.PlayerRemoving:Connect(function(player)
    Port.remove(player);Hop.remove(player)
    local s=sessions[player];if not s then return end
    flush(player,s)
    if sessions[player]==s then sessions[player]=nil end
end)
game:BindToClose(function()
    local pending=0
    for player,s in pairs(sessions) do
        pending+=1
        task.spawn(function() flush(player,s);pending-=1 end)
    end
    local deadline=os.clock()+25
    while pending>0 and os.clock()<deadline do task.wait(.1) end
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
    if s.suspended then
        if action=="resumeFlight" then s.run=s.suspended;s.suspended=nil;s.message="Flight resumed.";settle(player,s);send(player,s) end
        return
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
    elseif action=="equipStyle" and not s.run and not s.pendingPurchase and type(value)=="table" then
        local candidate={ship=value.ship,style=value.style,verifiedPremium=s.premium==true}
        if Career.equip(clean(s.profile),candidate) then transact(player,s,"style",HttpService:GenerateGUID(false),candidate) end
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
    elseif action=="guide" and s.run and type(value)=="string" then Run.guide(s.run,value); settle(player,s)
    elseif action=="simulate" and not s.run and not s.pendingPurchase and type(value)=="string" and Campaign.Ships[value] then
        -- Explicit nonpersistent flight: no ownership grants, rival mutations, checkpoint or payout.
        local seed=Random.new():NextInteger(1,2147483645)
        s.run=Run.new(seed,s.profile.hangar,value,s.selectedPilot,nil,"standard",true)
        s.simulator=true;s.settled=false;s.unsavedStart=false;s.tickRemainder=0;s.message="SIMULATION / no persistent rewards"
    elseif (action=="launch" or action=="launchShip") then
        local ship=Layout.launchSelection(s,action,value,Campaign,Meta)
        if not ship then return end
        s.selectedShip=ship
        local seed=Random.new():NextInteger(1,2147483645)
        local run
        if not s.profile.firstFlightSeen then run=Run.newFirstFlight(seed,not s.profile.firstFlightRewarded)
        else run=Run.new(seed,s.profile.hangar,s.selectedShip,s.selectedPilot,Rival.launch(s.profile,seed),Run.Choices.owned(s.profile,s.selectedArtifact) and s.selectedArtifact or "standard",true);Run.setDifficulty(run,s.profile.settings.difficulty);Run.enableExpeditions(run) end
        start(player,s,run)
    elseif action=="buy" and not s.run and not s.pendingPurchase and type(value)=="string" and s.profile.hangar[value]~=nil then
        s.pendingPurchase={id=HttpService:GenerateGUID(false),value=value}
        transact(player,s,"purchase",s.pendingPurchase.id,value)
    elseif action=="simExit" and s.simulator and s.run then s.run=nil;s.simulator=false;s.settled=false;s.message="Simulator closed. No progress changed."
    elseif action=="pause" and s.run then Run.pause(s.run,value)
    elseif action=="speed" and s.run then Run.setSpeed(s.run,value)
    elseif action=="signal" and s.run then Run.signal(s.run,value)
    elseif action=="continueCampaign" and s.run then Run.continueCampaign(s.run,value);settle(player,s)
    elseif action=="destination" and s.run then Run.chooseDestination(s.run,value)
    elseif action=="skipMutation" and s.run then Run.skipMutation(s.run)
    elseif action=="cast" and s.run and type(value)=="string" and #value<=32 then
        Run.cast(s.run,value); settle(player,s)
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
    elseif action=="hangar" and s.run and s.run.phase=="ended" and s.settled then s.run=nil;s.simulator=false; s.message=""
    else return end
    if s.run and not s.simulator and not s.busy and not s.settled and not s.unsavedStart and (s.run.phase~=prior or checkpointActions[action]) and s.run.phase~="ended" and action~="pause" and action~="speed" then
        checkpoint(player,s,"transition")
    end
    send(player,s)
end)
boardChannel.OnServerEvent:Connect(function(player,kind)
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
    local s=sessions[player]
    if not s or not purchased or Product.passId<=0 or passId~=Product.passId then return end
    task.spawn(function() verifyPass(player,s);send(player,s) end)
end)
local acc=0
RunService.Heartbeat:Connect(function(dt)
    acc=math.min(acc+dt,.3)
    if acc<.1 then return end
    local ticks=math.floor(acc/.1); acc-=ticks*.1
    for player,s in pairs(sessions) do
        if not s.run and not s.suspended and not s.practice and not s.busy and not s.loading and not s.blocked and not s.pendingPurchase then
            local ms=Hop.sample(player,os.clock())
            if ms and (s.profile.bestHop==0 or ms<s.profile.bestHop) then transact(player,s,"hopRecord",HttpService:GenerateGUID(false),ms) end
        else Hop.remove(player) end
        if s.run and not s.busy and not s.closing and not s.blocked and not s.unsavedStart and not s.settled and (s.run.phase=="combat" or s.run.phase=="ejection") then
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
        elseif s.run and not s.simulator and not s.busy and not s.closing and not s.blocked and not s.unsavedStart and not s.settled and s.run.phase~="ended" and os.clock()-s.lastSave>=30 then
            checkpoint(player,s,"auto")
        end
    end
end)
