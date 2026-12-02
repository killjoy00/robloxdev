local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local DataStoreService=game:GetService("DataStoreService")
local HttpService=game:GetService("HttpService")
local Run=require(RS:WaitForChild("Shared"):WaitForChild("Run"))
local store=DataStoreService:GetDataStore("StarRunProfiles_v1")
Players.CharacterAutoLoads=false
local channel=Instance.new("RemoteEvent")
channel.Name="StarRunChannel"; channel.Parent=RS
local sessions={}
local function clean(v)
    local p={cores=0,hangar={damage=0,hull=0,shield=0},receipts={}}
    if type(v)~="table" then return p end
    if type(v.cores)=="number" and v.cores==v.cores then p.cores=math.clamp(math.floor(v.cores),0,10000000) end
    if type(v.hangar)=="table" then
        for k in pairs(p.hangar) do local n=v.hangar[k]; if type(n)=="number" and n==n then p.hangar[k]=math.clamp(math.floor(n),0,10) end end
    end
    if type(v.receipts)=="table" then
        for _,id in ipairs(v.receipts) do if type(id)=="string" and #id<100 then table.insert(p.receipts,id) end end
        while #p.receipts>48 do table.remove(p.receipts,1) end
    end
    return p
end
local function send(player,s)
    if player.Parent~=Players or not s.ready then return end
    channel:FireClient(player,{profile={cores=s.profile.cores,hangar=table.clone(s.profile.hangar)},loading=s.loading,practice=s.practice,busy=s.busy,
        message=s.message,settled=s.settled,run=s.run and Run.snapshot(s.run) or nil})
end
local function load(player)
    if sessions[player] then return end
    local s={loading=true,profile=clean(nil),ready=false,busy=false,practice=false,last=0,message="",settled=false}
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
            local p=clean(old)
            if table.find(p.receipts,id) then return p end
            if operation=="reward" then
                p.cores=math.min(10000000,p.cores+value)
            else
                local rank=p.hangar[value]
                if rank==nil or rank>=10 or p.cores<Run.cost(rank) then return nil end
                p.cores-=Run.cost(rank); p.hangar[value]+=1
            end
            table.insert(p.receipts,id)
            while #p.receipts>48 do table.remove(p.receipts,1) end
            return p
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
            if operation=="reward" then s.settled=true end
        elseif ok then s.message="Purchase unavailable."
        else s.message="Save failed. Retry; no reward has been confirmed." end
        send(player,s)
    end)
end
local function settle(player,s)
    if s.run and s.run.phase=="ended" and not s.settled and not s.busy then
        transact(player,s,"reward",s.runId,s.run.cores)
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
    if action=="launch" and not s.run then
        s.run=Run.new(Random.new():NextInteger(1,2147483646),s.profile.hangar)
        s.runId=HttpService:GenerateGUID(false); s.settled=false; s.message=""
    elseif action=="buy" and not s.run and type(value)=="string" and s.profile.hangar[value]~=nil then
        transact(player,s,"purchase",HttpService:GenerateGUID(false),value)
    elseif action=="cast" and s.run and (value=="aegis" or value=="nova") then
        Run.cast(s.run,value); settle(player,s)
    elseif action=="choose" and s.run and type(value)=="string" then
        Run.choose(s.run,value); settle(player,s)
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
        if s.run and s.run.phase=="combat" then
            for _=1,ticks do Run.step(s.run,.1) end
            settle(player,s)
            send(player,s)
        end
    end
end)
