-- Reserved friends-only games. Client teleport data is never trusted.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Teleport=game:GetService("TeleportService")
local Http=game:GetService("HttpService")
local Services=require(script.Parent.SessionServices)
local Season=require(RS.Shared.Season)
local Rules=require(RS.Shared.RoomRules)
local R={}
local map=not Services.studio and game:GetService("MemoryStoreService"):GetHashMap("EZTriviaFriendRooms_v1") or nil
local remote=Instance.new("RemoteEvent");remote.Name="EZTriviaRooms";remote.Parent=RS
local reserved=not Services.studio and game.PrivateServerId~="" and game.PrivateServerOwnerId==0
-- Native paid/private servers are also unranked; Roblox owns their membership.
local nativePrivate=not Services.studio and game.PrivateServerId~="" and game.PrivateServerOwnerId~=0
local private=reserved or nativePrivate
local config=nil
local invitations,parties,departing,rate,holds={},{},{},{},{}
local canLeave
local function send(p,s) if p.Parent==Players then remote:FireClient(p,s) end end
local function notice(p,message) send(p,{kind="notice",message=message}) end
function R.private() return private end
function R.config() return config end
function R.departing(p) return departing[p]==true end
function R.holding(p) return (holds[p] or 0)>os.time() end
local function release(p)
    holds[p]=nil
    if p.Parent==Players then p:SetAttribute("TriviaRoomSetup",false) end
    for _,party in pairs(parties) do party.accepted[p]=nil end
end
local function hold(p)
    if private then return end
    local expires=os.time()+120;holds[p]=expires;p:SetAttribute("TriviaRoomSetup",true)
    task.delay(121,function() if holds[p]==expires then release(p) end end)
end
function R.member(p) return not reserved or Rules.member(config,p.UserId) end
local function remove(p)
    invitations[p]=nil;departing[p]=nil;rate[p]=nil;holds[p]=nil
    parties[p]=nil
    for _,party in pairs(parties) do party.accepted[p]=nil end
    for guest,invite in pairs(invitations) do if invite.host==p then invitations[guest]=nil end end
end
local function admission(p)
    return p.Parent==Players and not departing[p] and canLeave(p)
end
local function refresh(p)
    if private then
        send(p,{kind="room",private=true,settings=config and config.settings,host=config and config.host==p.UserId});return
    end
    local list={}
    for _,other in ipairs(Players:GetPlayers()) do
        if other~=p and #list<40 then table.insert(list,{id=other.UserId,name=other.DisplayName}) end
    end
    local party=parties[p]
    local accepted={}
    if party then for member in pairs(party.accepted) do if member.Parent==Players then table.insert(accepted,member.DisplayName) end end end
    send(p,{kind="room",private=false,players=list,accepted=accepted,settings=party and party.settings})
end
local function teleport(group,options)
    if Services.studio then return end
    for _,p in ipairs(group) do departing[p]=true;notice(p,"Joining your private room…") end
    local ok=pcall(function() Teleport:TeleportAsync(game.PlaceId,group,options) end)
    for _,p in ipairs(group) do
        if not ok then departing[p]=nil;notice(p,"Teleport unavailable. Try again from the lobby.")
        else task.delay(30,function() if p.Parent==Players then departing[p]=nil;notice(p,"Teleport did not finish. Try again.") end end) end
    end
end
function R.init(admit)
    canLeave=admit
    if reserved then
        for attempt=1,3 do
            local ok,value=pcall(function() return map:GetAsync(game.PrivateServerId) end)
            if ok and type(value)=="table" then
                local s=value.settings
                if type(s)=="table" and Rules.settings(s.event,s.pace,s.bots,#Season.Events) and type(value.members)=="table" then config=value;break end
            end
            task.wait(attempt)
        end
        local function check(p)
            if not R.member(p) then p:Kick("This is a private EZ Trivia room. Join a public server instead.") end
        end
        Players.PlayerAdded:Connect(check);for _,p in ipairs(Players:GetPlayers()) do check(p) end
    end
    Players.PlayerRemoving:Connect(remove)
    Teleport.TeleportInitFailed:Connect(function(p)
        if departing[p] then departing[p]=nil;notice(p,"Teleport failed. You can try again.") end
    end)
    remote.OnServerEvent:Connect(function(p,kind,a,b,c)
        if type(kind)~="string" then return end
        local t=os.clock()
        rate[p]=rate[p] or {}
        if t-(rate[p][kind] or -1e9)<1 then return end
        rate[p][kind]=t
        if not R.member(p) then return end
        if kind=="open" then
            if private or admission(p) then hold(p);refresh(p) else notice(p,"Open Friends between matches.") end
            return
        end
        if kind=="close" then
            release(p);parties[p]=nil
            for guest,invite in pairs(invitations) do if invite.host==p then invitations[guest]=nil end end
            return
        end
        if private then
            if kind=="leave" and admission(p) then
                local options=Instance.new("TeleportOptions")
                teleport({p},options)
            end
            return
        end
        if kind=="configure" and admission(p) then
            local s=Rules.settings(a,b,c,#Season.Events)
            if not s then return end
            hold(p);parties[p]=parties[p] or {accepted={}};parties[p].settings=s;refresh(p)
        elseif kind=="invite" and admission(p) and type(a)=="number" then
            local other=Players:GetPlayerByUserId(a)
            local party=parties[p]
            if not other or other==p or not party or not party.settings or not admission(other) then return end
            local ok,friend=pcall(function() return p:IsFriendsWithAsync(other.UserId) end)
            if not ok or not friend then notice(p,"Only Roblox friends can be invited.");return end
            if not admission(p) or not admission(other) then return end
            hold(p);invitations[other]={host=p,expires=os.time()+45}
            send(other,{kind="invite",host=p.DisplayName,id=p.UserId,message="A friend invited you to a private match."})
            notice(p,"Invitation sent to "..other.DisplayName)
        elseif kind=="accept" and admission(p) then
            local invite=invitations[p];invitations[p]=nil
            if not invite or invite.expires<os.time() or invite.host.UserId~=a or not admission(invite.host) then notice(p,"Invitation expired.");return end
            local party=parties[invite.host]
            if not party then return end
            hold(p);party.accepted[p]=true;notice(p,"Accepted. Your friend can start the room.");refresh(invite.host)
        elseif kind=="decline" then
            invitations[p]=nil
        elseif kind=="start" and admission(p) then
            if Services.studio then notice(p,"Private servers are unavailable in local Studio tests.");return end
            local party=parties[p]
            if not party or not party.settings or not R.holding(p) then notice(p,"Set your room options first.");return end
            local group={p}
            for guest in pairs(party.accepted) do
                if #group>=Rules.MaxPlayers then break end
                if admission(guest) and R.holding(guest) then table.insert(group,guest) end
            end
            if #group<2 then notice(p,"Invite at least one friend and have them accept.");return end
            local members={}
            for _,guest in ipairs(group) do departing[guest]=true;members[tostring(guest.UserId)]=true end
            local reservedOk,accessCode,serverId=pcall(function() return Teleport:ReserveServerAsync(game.PlaceId) end)
            local info={host=p.UserId,members=members,settings=party.settings}
            local ok=reservedOk and type(accessCode)=="string" and type(serverId)=="string" and pcall(function() map:SetAsync(serverId,info,21600) end)
            if not ok then
                for _,guest in ipairs(group) do departing[guest]=nil;notice(guest,"Private rooms unavailable. Try again.") end
                return
            end
            local options=Instance.new("TeleportOptions");options.ReservedServerAccessCode=accessCode
            teleport(group,options)
        end
    end)
end
return R
