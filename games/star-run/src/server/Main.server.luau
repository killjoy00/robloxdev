local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local DataStoreService=game:GetService("DataStoreService")
local HttpService=game:GetService("HttpService")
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
local function send(player,s)
    if player.Parent~=Players then return end
    Port.sync(player,s.run~=nil,s.suspended~=nil,s.run and s.run.shipId)
    if not s.ready then return end
    channel:FireClient(player,{profile={firstFlightSeen=s.profile.firstFlightSeen,firstFlightRewarded=s.profile.firstFlightRewarded,legacyCustodian=s.profile.legacyCustodian,cores=s.profile.cores,hangar=table.clone(s.profile.hangar),stats=table.clone(s.profile.stats),purchasedShips=table.clone(s.profile.purchasedShips),purchasedPilots=table.clone(s.profile.purchasedPilots),rivalActive=s.profile.rivalActive,rivalArchive=s.profile.rivalArchive},selectedShip=s.selectedShip,selectedPilot=s.selectedPilot,selectedArtifact=s.selectedArtifact,loading=s.loading,practice=s.practice,busy=s.busy,
        message=s.message,settled=s.settled,simulator=s.simulator==true,blocked=s.blocked,unsavedStart=s.unsavedStart,suspended=s.suspended and {mode=s.suspended.mode,stage=Run.stage(s.suspended).name,world=s.suspended.world,level=s.suspended.level,shipId=s.suspended.shipId,t=s.suspended.t,phase=s.suspended.phase,firstFlight=s.suspended.firstFlight} or nil,pendingPurchase=s.pendingPurchase~=nil,run=s.run and Run.snapshot(s.run) or nil})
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
            s.profile=clean(data)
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
            if operation=="reward" or operation=="firstFlight" then return FlightStore.settle(old,s.owner,operation,id,value)
            elseif operation=="firstFlightSkip" and s.run then return FlightStore.clearTraining(old,s.owner,s.runId,not s.profile.firstFlightSeen)
            else return FlightStore.mutate(old,s.owner,operation,id,value) end
        end)
        s.busy=false
        if ok and result then
            s.profile=clean(result)
            s.message=s.practice and "Practice balance only; not saved." or "Saved."
            if operation=="reward" or operation=="firstFlight" then
                s.settled=true
                if operation=="firstFlight" and s.run then s.run.cores=s.profile.firstFlightReceipt==id and 15 or 0 end
            elseif operation=="firstFlightSkip" then s.run=nil;s.settled=false;s.message="First Flight skipped. Replay it anytime from Fleet."
            else
                s.pendingPurchase=nil
                if operation=="shipPurchase" and Campaign.owned(s.profile,value) then s.selectedShip=value end
                if operation=="pilotPurchase" and Meta.pilotOwned(s.profile,value) then s.selectedPilot=value end
            end
        elseif not why and result==nil and (operation=="purchase" or operation=="shipPurchase" or operation=="pilotPurchase") then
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
        else transact(player,s,"reward",s.runId,Run.reward(s.run),synchronous) end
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
    Port.remove(player)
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
        s.selectedShip=value
    elseif action=="buyShip" and not s.run and not s.pendingPurchase and type(value)=="string" and Campaign.Ships[value] and Campaign.Ships[value].cost and not Campaign.owned(s.profile,value) then
        s.pendingPurchase={id=HttpService:GenerateGUID(false),value=value,operation="shipPurchase"}
        transact(player,s,"shipPurchase",s.pendingPurchase.id,value)
    elseif action=="selectPilot" and not s.run and not s.pendingPurchase and type(value)=="string" and Meta.pilotOwned(s.profile,value) then
        s.selectedPilot=value
    elseif action=="buyPilot" and not s.run and not s.pendingPurchase and type(value)=="string" and Meta.Pilots[value] and Meta.Pilots[value].purchase and not Meta.pilotOwned(s.profile,value) then
        s.pendingPurchase={id=HttpService:GenerateGUID(false),value=value,operation="pilotPurchase"}
        transact(player,s,"pilotPurchase",s.pendingPurchase.id,value)
    elseif action=="selectArtifact" and not s.run and not s.pendingPurchase and type(value)=="string" and Run.Choices.owned(s.profile,value) then
        s.selectedArtifact=value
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
        else run=Run.new(seed,s.profile.hangar,s.selectedShip,s.selectedPilot,Rival.launch(s.profile,seed),Run.Choices.owned(s.profile,s.selectedArtifact) and s.selectedArtifact or "standard",true);Run.enableExpeditions(run) end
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
local acc=0
RunService.Heartbeat:Connect(function(dt)
    acc=math.min(acc+dt,.3)
    if acc<.1 then return end
    local ticks=math.floor(acc/.1); acc-=ticks*.1
    for player,s in pairs(sessions) do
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
