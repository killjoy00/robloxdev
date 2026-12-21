--!nonstrict
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local HTTP=game:GetService("HttpService")
local S=RS:WaitForChild("PrincessShared")
local C=require(S.Content)
local P=require(S.Profile)
local M=require(S.Match)
local L=require(S.Layout)
local Poses=require(S.Poses)
local world=require(script.Parent:WaitForChild("World")).build()
local Princess=require(script.Parent:WaitForChild("Princess"))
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
-- The princess walks Moonrose Castle during a run; the lobby has no character yet.
local function walkSpeed(p)
	local speed=C.heroes[p.hero].walk or 16
	if p.equip.shoes=="glass" then speed+=2+(if p.gear.glass and p.gear.glass.level>1 then 1 else 0) end
	return speed
end
-- Princess.dress puts on her outfit; between runs she stays in the Royal Dressing Room.
local function placePrincess(char,where)
	local spot=if where=="castle" then L.spawn else L.lobby
	local at=Vector3.new(spot.x,L.groundY+4,spot.z)
	char:PivotTo(CFrame.lookAt(at,at+Vector3.new(spot.fx,0,spot.fz)))
end
local spawnPrincess
spawnPrincess=function(player,e)
	if not e.p or player.Parent~=Players then return end
	player:LoadCharacter()
	local char=player.Character
	if not char or not e.p then return end
	local hum=char:WaitForChild("Humanoid",5)
	local root=char:WaitForChild("HumanoidRootPart",5)
	if not hum or not root then return end
	placePrincess(char,if e.match then "castle" else "lobby")
	hum.WalkSpeed=walkSpeed(e.p)
	Princess.dress(char,e.p)
	hum.Died:Connect(function()
		task.delay(2,function() if player.Character==char then spawnPrincess(player,e) end end)
	end)
end
-- Victory poses: every client plays the pose named by these attributes (see PoseDriver).
-- She stands still while posing; `hold` is how long the last key lasts.
local function strikePose(player,id,hold)
	local char=player.Character
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	if not hum or not C.poses[id] then return end
	local token=(char:GetAttribute("PoseToken") or 0)+1
	char:SetAttribute("PoseToken",token)
	char:SetAttribute("Pose",id)
	char:SetAttribute("PoseHold",hold)
	char:SetAttribute("PoseAt",workspace:GetServerTimeNow())
	if char:GetAttribute("PoseSpeed")==nil then char:SetAttribute("PoseSpeed",hum.WalkSpeed) end
	hum.WalkSpeed=0
	hum.JumpHeight=0
	hum.JumpPower=0
	task.delay(Poses.length(id)+hold+.5,function()
		if char:GetAttribute("PoseToken")==token then
			char:SetAttribute("Pose",nil)
			hum.WalkSpeed=char:GetAttribute("PoseSpeed") or hum.WalkSpeed
			char:SetAttribute("PoseSpeed",nil)
			hum.JumpHeight=7.2
			hum.JumpPower=50
		end
	end)
end
local function endPose(player)
	local char=player.Character
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	if not char or char:GetAttribute("Pose")==nil then return end
	char:SetAttribute("PoseToken",(char:GetAttribute("PoseToken") or 0)+1)
	char:SetAttribute("Pose",nil)
	if hum then
		hum.WalkSpeed=char:GetAttribute("PoseSpeed") or hum.WalkSpeed
		hum.JumpHeight=7.2
		hum.JumpPower=50
	end
	char:SetAttribute("PoseSpeed",nil)
end
local function redress(player,e)
	local char=player.Character
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	if hum and e.p then
		hum.WalkSpeed=walkSpeed(e.p)
		Princess.dress(char,e.p)
	end
end
local function movePrincess(player,e,where)
	local char=player.Character
	endPose(player)
	if char and char:FindFirstChild("HumanoidRootPart") then placePrincess(char,where)
	else task.spawn(spawnPrincess,player,e) end
end
local function princessPosition(player)
	local char=player.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	return if root then root.Position else nil
end
local activeSaves=0
local function snapshot(e)
	local match=if e.match then M.view(e.match) else nil
	if match then match.away=e.away==true end
	return {profile=if e.p then P.view(e.p) else nil,match=match,busy=e.busy or e.saving,
		message=e.message,rewarded=e.rewarded,settleBlocked=e.settleBlocked==true,
		lastReward=e.lastReward,isStudio=not persistence}
end
local function sync(player,e)
	if player.Parent==Players then update:FireClient(player,snapshot(e)) end
end
local function loadPlayer(player,e)
	if e.busy or e.p then return end
	e.busy=true
	e.message="Loading your wardrobe…"
	sync(player,e)
	local ok,raw=true,nil
	if store then ok,raw=pcall(function() return store:GetAsync("p:"..player.UserId) end) end
	e.busy=false
	if ok then
		e.p=P.normalize(raw)
		task.spawn(spawnPrincess,player,e)
		e.message=if persistence then "" else "Studio test: progress isn't saved."
	else e.message="Couldn't load your saved progress. Try again in a moment." end
	sync(player,e)
end
local function transact(player,e,operation)
	local reason=nil
	local meta=nil
	if not store then
		local p,why,extra=operation(e.p)
		if p then e.p=p; return true,nil,extra end
		if extra and extra.alreadySettled then return true,nil,extra end
		return false,why,extra
	end
	activeSaves+=1
	local okFinal,whyFinal,metaFinal=false,"Couldn't save just now. Try again in a moment.",nil
	for attempt=1,2 do
		reason=nil
		meta=nil
		local ok,value=pcall(function()
			return store:UpdateAsync("p:"..player.UserId,function(raw)
				local next,why,extra=operation(P.normalize(raw))
				reason=why
				meta=extra
				return next
			end)
		end)
		if ok then
			if value then
				e.p=P.normalize(value)
				okFinal,whyFinal,metaFinal=true,nil,meta
			elseif meta and meta.alreadySettled and meta.profile then
				e.p=meta.profile
				okFinal,whyFinal,metaFinal=true,nil,meta
			else
				if meta and meta.profile then e.p=meta.profile end
				okFinal,whyFinal,metaFinal=false,reason or "No change was made.",meta
			end
			break
		end
		if attempt==1 then task.wait(1.25) end
	end
	activeSaves-=1
	return okFinal,whyFinal,metaFinal
end
local function settle(player,e)
	if e.saving or not e.match or e.rewarded or e.settleBlocked or (e.match.phase~="won" and e.match.phase~="lost") then return end
	e.saving=true
	local m=e.match
	local seq=e.seq
	task.spawn(function()
		local ok,why,meta=transact(player,e,function(p)
			if p.runs~=seq then
				return nil,"You started a newer battle somewhere else, so this one wasn't saved.",{conflict=true,profile=p}
			end
			if p.settled>=seq then
				return nil,nil,{alreadySettled=true,profile=p}
			end
			local next,_,breakdown=P.reward(p,seq,m.cleared,m.gate==m.maxGate,m.profile.hero)
			return next,nil,{breakdown=breakdown}
		end)
		e.saving=false
		if ok then
			e.rewarded=true
			e.settleBlocked=false
			local breakdown=meta and meta.breakdown
			local earned=if breakdown then breakdown.stones else m.cleared+(if m.phase=="won" then 2 else 0)
			local blueprints=if breakdown then breakdown.plans else 0
			local milestones=if breakdown then breakdown.milestones else {}
			e.lastReward={stones=earned,plans=blueprints,milestones=milestones,cleared=m.cleared,won=m.phase=="won",gate=m.gate,maxGate=m.maxGate}
			e.message=string.format("Saved. You earned %d Stitchstone%s%s.",earned,if earned==1 then "" else "s",
				if blueprints>0 then " and "..blueprints.." Blueprint"..(if blueprints==1 then "" else "s") else "")
		elseif meta and meta.conflict then
			e.settleBlocked=true
			e.rewarded=false
			e.lastReward=nil
			e.message=why or "You started a newer battle somewhere else, so this one wasn't saved."
		else
			e.rewarded=false
			e.message=why
			e.rewardRetry=os.clock()+8
		end
		sync(player,e)
	end)
end
local function playerAdded(player)
	if states[player] then return end
	local e={tokens=12,last=os.clock(),rewarded=true,settleBlocked=false,message=""}
	states[player]=e
	task.spawn(loadPlayer,player,e)
end
Players.PlayerAdded:Connect(playerAdded)
Players.PlayerRemoving:Connect(function(player)
	local e=states[player]
	if e and e.match and not e.rewarded and not e.settleBlocked and not e.saving then
		local m=e.match
		if m.phase=="won" or m.phase=="lost" or m.cleared>0 then
			if m.phase~="won" then m.phase="lost" end
			settle(player,e)
		end
	end
	states[player]=nil
end)
for _,player in ipairs(Players:GetPlayers()) do playerAdded(player) end
current.OnServerInvoke=function(player)
	local e=states[player]
	if not e then return nil end
	return snapshot(e)
end
-- Start a run: the Mirror Portal's prompt, the panel button, or walking through the mirror.
local function beginRun(player,e)
	if e.match or e.busy or e.saving or not e.p then return end
	e.busy=true
	e.message="Heading to the castle…"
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
		e.settleBlocked=false
		e.lastReward=nil
		e.rewardRetry=nil
		e.away=true
		e.posed=false
		movePrincess(player,e,"castle")
	end
	sync(player,e)
end
local mirror=world:FindFirstChild("DressingRoom") and world.DressingRoom:FindFirstChild("PortalMirror")
if mirror then
	mirror.Touched:Connect(function(hit)
		local player=Players:GetPlayerFromCharacter(hit.Parent)
		local e=player and states[player]
		if e and not e.match and not e.busy then task.spawn(beginRun,player,e) end
	end)
end
local profileActions={hero=true,buy=true,equip=true,look=true,level=true,style=true,tint=true,loadout=true,pose=true}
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
		beginRun(player,e)
	elseif action=="return" then
		if e.match and (e.rewarded or e.settleBlocked) then
			e.match=nil
			movePrincess(player,e,"lobby")
			e.settleBlocked=false
			e.lastReward=nil
			e.message=""
		end
	elseif e.match then
		local m=e.match
		local ok,why
		if action=="place" then ok,why=M.place(m,id,arg)
		elseif action=="upgrade" then ok,why=M.upgrade(m,id,arg)
		elseif action=="sell" then ok,why=M.sell(m,id)
		elseif action=="move" then ok,why=M.move(m,id)
		elseif action=="cast" then
			-- She must stand near her post to cast there.
			local at=princessPosition(player)
			local px,pz=L.pad(m.post)
			if not at or math.sqrt((at.X-px)^2+(at.Z-pz)^2)>L.castReach then ok,why=false,"Stand on a rose pad to cast your tiara there."
			else ok,why=M.cast(m,id) end
		elseif action=="wave" then ok,why=M.startWave(m)
		elseif action=="speed" then ok,why=M.setSpeed(m,tonumber(id))
		elseif action=="auto" then ok,why=M.setAuto(m,id=="on")
		elseif action=="target" then ok,why=M.setTarget(m,id,arg)
		elseif action=="retreat" and m.phase~="won" and m.phase~="lost" then m.phase="lost"; ok=true
		else return end
		e.message=if ok then "" else (why or "")
		if m.phase=="won" or m.phase=="lost" then settle(player,e) end
	elseif action=="strike" then
		-- Runway preview of the chosen victory pose.
		local char=player.Character
		if char and char:GetAttribute("Pose")==nil then strikePose(player,e.p.pose,1.6) end
		return
	elseif profileActions[action] then
		local _,why=P.action(e.p,action,id,arg)
		if why then e.message=why; sync(player,e); return end
		local op=HTTP:GenerateGUID(false)
		e.busy=true
		local ok
		ok,why=transact(player,e,function(p) return P.action(p,action,id,arg,op) end)
		e.busy=false
		e.message=if ok then "" else why
		if ok then redress(player,e) end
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
				local at=princessPosition(p)
				local post=if at then L.postAt(at.X,at.Z) else nil
				e.away=post==nil
				if post then M.arrive(m,post) end
				for _=1,(m.speed or 1) do M.tick(m,.1) end
				if m.phase=="won" and not e.posed then
					-- The gate holds: she strikes her victory pose until she leaves.
					e.posed=true
					strikePose(p,e.p.pose,600)
				end
				if not e.rewarded and not e.settleBlocked and (not e.rewardRetry or e.rewardRetry<=os.clock()) then settle(p,e) end
			end
		end
	end
	if publish>=.18 then
		publish=0
		for p,e in pairs(states) do if e.match then sync(p,e) end end
	end
end)
game:BindToClose(function()
	-- Let already-started DataStore transactions finish; never write default data on shutdown.
	local cutoff=os.clock()+12
	repeat
		local pending=activeSaves>0
		if not pending then
			for _,e in pairs(states) do if e.saving then pending=true; break end end
		end
		if not pending then break end
		task.wait(.15)
	until os.clock()>=cutoff
end)
