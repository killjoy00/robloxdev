local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local DataStoreService=game:GetService("DataStoreService")
local HttpService=game:GetService("HttpService")
local shared=RS:WaitForChild("Shared")
local Run=require(shared:WaitForChild("Run"))
local Profile=require(shared:WaitForChild("Profile"))
local store=DataStoreService:GetDataStore("StarRunProfiles_v1")
Players.CharacterAutoLoads=false
local channel=Instance.new("RemoteEvent")
channel.Name="StarRunChannel"; channel.Parent=RS
local sessions={}
local clean=Profile.clean
local Campaign=Run.Campaign
local Meta=Run.Meta
local Rival=Run.Rival
local function send(player,s)
    if player.Parent~=Players or not s.ready then return end
    channel:FireClient(player,{profile={firstFlightSeen=s.profile.firstFlightSeen,firstFlightRewarded=s.profile.firstFlightRewarded,cores=s.profile.cores,hangar=table.clone(s.profile.hangar),stats=table.clone(s.profile.stats),purchasedShips=table.clone(s.profile.purchasedShips),purchasedPilots=table.clone(s.profile.purchasedPilots),rivalActive=s.profile.rivalActive,rivalArchive=s.profile.rivalArchive},selectedShip=s.selectedShip,selectedPilot=s.selectedPilot,selectedArtifact=s.selectedArtifact,loading=s.loading,practice=s.practice,busy=s.busy,
        message=s.message,settled=s.settled,pendingPurchase=s.pendingPurchase~=nil,run=s.run and Run.snapshot(s.run) or nil})
end
local function load(player)
    if sessions[player] then return end
    local s={loading=true,profile=clean(nil),ready=false,busy=false,practice=false,last=0,message="",settled=false,selectedShip="vanguard",selectedPilot="rookie",selectedArtifact="standard"}
    sessions[player]=s
    task.spawn(function()
        local ok,data=pcall(function() return store:GetAsync("p:"..player.UserId) end)
        if sessions[player]~=s then return end
        s.loading=false
        if ok then s.profile=clean(data)
        else s.practice=true; s.message="Save unavailable. Practice only this session." end
        send(player,s)
    end)
end
Players.PlayerAdded:Connect(load)
for _,player in ipairs(Players:GetPlayers()) do load(player) end
Players.PlayerRemoving:Connect(function(player) sessions[player]=nil end)
local function transact(player,s,operation,id,value)
    if s.busy or s.loading then return end
    s.busy=true; s.message="Saving..."
    send(player,s)
    task.spawn(function()
        local function change(old)
            return Profile.apply(old,operation,id,value)
        end
        local ok,result
        if s.practice then ok=true; result=change(s.profile)
        else
            for attempt=1,3 do
                ok,result=pcall(function() return store:UpdateAsync("p:"..player.UserId,change) end)
                if ok then break end
                if attempt<3 then task.wait(attempt) end
            end
        end
        if sessions[player]~=s then return end
        s.busy=false
        if ok and result then
            s.profile=clean(result)
            s.message=s.practice and "Practice balance only; not saved." or "Saved."
            if operation=="reward" or operation=="firstFlight" then
                s.settled=true
                if operation=="firstFlight" and s.run then s.run.cores=s.profile.firstFlightReceipt==id and 15 or 0 end
            elseif operation=="firstFlightSkip" then s.run=nil; s.settled=false; s.message="First Flight skipped. Replay it anytime from Fleet."
            else
                s.pendingPurchase=nil
                if operation=="shipPurchase" and Campaign.owned(s.profile,value) then s.selectedShip=value end
                if operation=="pilotPurchase" and Meta.pilotOwned(s.profile,value) then s.selectedPilot=value end
            end
        elseif ok then s.pendingPurchase=nil; s.message="Purchase unavailable."
        else s.message="Save failed. Retry; no reward has been confirmed." end
        send(player,s)
    end)
end
local function settle(player,s)
    if s.run and s.run.phase=="ended" and not s.settled and not s.busy then
        if s.run.firstFlight then transact(player,s,"firstFlight",s.runId,true)
        else transact(player,s,"reward",s.runId,Run.reward(s.run)) end
    end
end
channel.OnServerEvent:Connect(function(player,action,value)
    local s=sessions[player]
    if not s or type(action)~="string" or #action>20 then return end
    local now=os.clock()
    if now-s.last<.12 then return end
    s.last=now
    if action=="ready" then s.ready=true; send(player,s); return end
    if s.loading or s.busy or not s.ready then return end
    if action=="retryPurchase" and not s.run and s.pendingPurchase then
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
        if s.profile.firstFlightSeen then
            if not s.run then return end
            s.run=nil;s.settled=false;s.message="Training stopped."
        else transact(player,s,"firstFlightSkip",HttpService:GenerateGUID(false),true) end
    elseif action=="firstFlight" and not s.run and not s.pendingPurchase then
        local seed=Random.new():NextInteger(1,2147483645)
        s.run=Run.newFirstFlight(seed,not s.profile.firstFlightRewarded); s.runId=HttpService:GenerateGUID(false); s.settled=false; s.message=""
    elseif action=="guide" and s.run and type(value)=="string" then Run.guide(s.run,value); settle(player,s)
    elseif action=="launch" and not s.run and not s.pendingPurchase and Campaign.owned(s.profile,s.selectedShip) and Meta.pilotOwned(s.profile,s.selectedPilot) then
        local seed=Random.new():NextInteger(1,2147483645)
        if not s.profile.firstFlightSeen then s.run=Run.newFirstFlight(seed,not s.profile.firstFlightRewarded)
        else s.run=Run.new(seed,s.profile.hangar,s.selectedShip,s.selectedPilot,Rival.launch(s.profile,seed),Run.Choices.owned(s.profile,s.selectedArtifact) and s.selectedArtifact or "standard",true);Run.enableExpeditions(s.run) end
        s.runId=HttpService:GenerateGUID(false);s.tickRemainder=0; s.settled=false; s.message=""
    elseif action=="buy" and not s.run and not s.pendingPurchase and type(value)=="string" and s.profile.hangar[value]~=nil then
        s.pendingPurchase={id=HttpService:GenerateGUID(false),value=value}
        transact(player,s,"purchase",s.pendingPurchase.id,value)
    elseif action=="pause" and s.run then Run.pause(s.run,value)
    elseif action=="speed" and s.run then Run.setSpeed(s.run,value)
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
    elseif action=="hangar" and s.run and s.run.phase=="ended" and s.settled then s.run=nil; s.message=""
    else return end
    send(player,s)
end)
local acc=0
RunService.Heartbeat:Connect(function(dt)
    acc=math.min(acc+dt,.3)
    if acc<.1 then return end
    local ticks=math.floor(acc/.1); acc-=ticks*.1
    for player,s in pairs(sessions) do
        if s.run and (s.run.phase=="combat" or s.run.phase=="ejection") then
            local budget=(s.tickRemainder or 0)+ticks*(s.run.speed or 1)
            local steps=math.floor(budget);s.tickRemainder=budget-steps
            for _=1,steps do
                if s.run.phase~="combat" and s.run.phase~="ejection" then break end
                Run.step(s.run,.1)
            end
            settle(player,s)
            send(player,s)
        end
    end
end)
