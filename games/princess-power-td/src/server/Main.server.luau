--!nonstrict
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local HTTP=game:GetService("HttpService")
local S=RS:WaitForChild("PrincessShared")
local C=require(S.Content)
local P=require(S.Profile)
local M=require(S.Match)
-- Studio and unregistered local copies are intentionally isolated from persistent data.
local persistence=not Run:IsStudio() and game.PlaceId>0
local store=if persistence then game:GetService("DataStoreService"):GetDataStore(C.namespace) else nil
local states={}
local remotes=Instance.new("Folder")
remotes.Name="PrincessRemotes"
remotes.Parent=RS
local request=Instance.new("RemoteEvent")
request.Name="Request"
request.Parent=remotes
local update=Instance.new("RemoteEvent")
update.Name="Update"
update.Parent=remotes
local current=Instance.new("RemoteFunction")
current.Name="Current"
current.Parent=remotes
Players.CharacterAutoLoads=false
local function snapshot(e)
	local match=if e.match then M.view(e.match) else nil
	return {profile=if e.p then P.view(e.p) else nil,match=match,busy=e.busy or e.saving,
		message=e.message,rewarded=e.rewarded,isStudio=not persistence}
end
local function sync(player,e)
	if player.Parent==Players then update:FireClient(player,snapshot(e)) end
end
local function loadPlayer(player,e)
	if e.busy or e.p then return end
	e.busy=true
	e.message="Opening the wardrobe…"
	sync(player,e)
	local ok,raw=true,nil
	if store then ok,raw=pcall(function() return store:GetAsync("p:"..player.UserId) end) end
	e.busy=false
	if ok then
		e.p=P.normalize(raw)
		e.message=if persistence then "" else "Studio practice. Progress lasts for this session."
	else e.message="Couldn’t load the wardrobe. Try again without resetting your save." end
	sync(player,e)
end
local function transact(player,e,operation)
	local reason=nil
	if not store then
		local p,why=operation(e.p)
		if p then e.p=p; return true end
		return false,why
	end
	for attempt=1,2 do
		local ok,value=pcall(function()
			return store:UpdateAsync("p:"..player.UserId,function(raw)
				local next,why=operation(P.normalize(raw))
				reason=why
				return next
			end)
		end)
		if ok then
			if value then e.p=P.normalize(value); return true end
			return false,reason or "No change was made."
		end
		if attempt==1 then task.wait(1.25) end
	end
	return false,"Couldn’t confirm the save. Try again shortly."
end
local function settle(player,e)
	if e.saving or not e.match or e.rewarded or (e.match.phase~="won" and e.match.phase~="lost") then return end
	e.saving=true
	local m=e.match
	local previous=P.view(e.p)
	task.spawn(function()
		local ok,why=transact(player,e,function(p)
			if p.runs~=e.seq then return nil,"This run was replaced by a newer session." end
			local next=P.reward(p,e.seq,m.cleared,m.gate==m.maxGate,m.profile.hero)
			return next
		end)
		e.saving=false
		e.rewarded=ok
		if ok then
			local new=P.view(e.p)
			local expected=m.cleared + (if m.phase=="won" then 2 else 0)
			local earned=math.max(expected,new.stones-previous.stones)
			local blueprints=math.max(0,new.plans-previous.plans)
			e.message=string.format("Run saved. Earned %d Stitchstones%s.",earned,if blueprints>0 then " and "..blueprints.." Blueprints" else "")
		else e.message=why end
		e.rewardRetry=os.clock()+8
		sync(player,e)
	end)
end
local function playerAdded(player)
	if states[player] then return end
	local e={tokens=12,last=os.clock(),rewarded=true,message=""}
	states[player]=e
	task.spawn(loadPlayer,player,e)
end
Players.PlayerAdded:Connect(playerAdded)
Players.PlayerRemoving:Connect(function(player) states[player]=nil end)
for _,player in ipairs(Players:GetPlayers()) do playerAdded(player) end
current.OnServerInvoke=function(player)
	local e=states[player]
	if not e then return nil end
	return snapshot(e)
end
local profileActions={hero=true,buy=true,equip=true,look=true,level=true,style=true}
request.OnServerEvent:Connect(function(player,action,id,arg)
	local e=states[player]
	if not e or type(action)~="string" or #action>16 then return end
	local now=os.clock()
	e.tokens=math.min(12,e.tokens+(now-e.last)*6)
	e.last=now
	if e.tokens<1 then return end
	e.tokens-=1
	if e.busy or e.saving then return end
	if not e.p then if action=="load" then loadPlayer(player,e) end; return end
	if type(id)=="string" and #id>32 or type(arg)=="string" and #arg>32 then return end
	if action=="begin" then
		if e.match then return end
		e.busy=true
		e.message="Preparing Moonrose Castle…"
		sync(player,e)
		local token=e.startToken or HTTP:GenerateGUID(false)
		e.startToken=token
		local ok,why=transact(player,e,function(p) return P.begin(p,token) end)
		e.busy=false
		e.message=why or ""
		if ok then
			e.seq=e.p.runs
			e.startToken=nil
			e.match=M.new(e.p,140)
			e.rewarded=false
			e.rewardRetry=nil
		end
	elseif action=="return" then
		if e.match and e.rewarded then e.match=nil; e.message="" end
	elseif e.match then
		local m=e.match
		local ok,why
		if action=="place" then ok,why=M.place(m,id,arg)
		elseif action=="move" then ok,why=M.move(m,id)
		elseif action=="cast" then ok,why=M.cast(m,id)
		elseif action=="wave" then ok,why=M.startWave(m)
		elseif action=="retreat" and m.phase~="won" and m.phase~="lost" then m.phase="lost"; ok=true
		else return end
		e.message=if ok then "" else (why or "")
		if m.phase=="won" or m.phase=="lost" then settle(player,e) end
	elseif profileActions[action] then
		local _,why=P.action(e.p,action,id,arg)
		if why then e.message=why; sync(player,e); return end
		local op=HTTP:GenerateGUID(false)
		e.busy=true
		local ok
		ok,why=transact(player,e,function(p) return P.action(p,action,id,arg,op) end)
		e.busy=false
		e.message=if ok then "" else why
	else return end
	sync(player,e)
end)
local elapsed,publish=0,0
Run.Heartbeat:Connect(function(dt)
	elapsed=math.min(.5,elapsed+dt)
	publish+=dt
	while elapsed>=.1 do
		elapsed-=.1
		for p,e in pairs(states) do
			local m=e.match
			if m then
				M.tick(m,.1)
				if not e.rewarded and (not e.rewardRetry or e.rewardRetry<=os.clock()) then settle(p,e) end
			end
		end
	end
	if publish>=.18 then
		publish=0
		for p,e in pairs(states) do if e.match then sync(p,e) end end
	end
end)
game:BindToClose(function()
	-- Let already-started result receipts finish; never write default data on shutdown.
	local cutoff=os.clock()+12
	repeat
		local pending=false
		for _,e in pairs(states) do if e.saving then pending=true; break end end
		if not pending then break end
		task.wait(.15)
	until os.clock()>=cutoff
end)
