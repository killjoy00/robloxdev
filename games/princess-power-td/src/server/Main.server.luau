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
local Cuddle=require(S.Cuddle)
local FirstVisit=require(S.FirstVisit)
local JoinSource=require(S.JoinSource)
local world=require(script.Parent:WaitForChild("World")).build()
local Princess=require(script.Parent:WaitForChild("Princess"))
local Referral=require(script.Parent:WaitForChild("Referral"))
local Analytics=require(script.Parent:WaitForChild("Analytics"))
local Badges=require(script.Parent:WaitForChild("Badges"))
require(script.Parent:WaitForChild("PetMeshes"))
local Board=require(script.Parent:WaitForChild("Board"))
local Passes=require(script.Parent:WaitForChild("Passes"))
local FashionShow=require(script.Parent:WaitForChild("FashionShow"))
-- Studio and unregistered local copies are intentionally isolated from persistent data.
local persistence=not Run:IsStudio() and game.PlaceId>0
local store=if persistence then game:GetService("DataStoreService"):GetDataStore(C.namespace) else nil
local states={}
-- Battles running on the field. Up to C.teamSize princesses share one (see Match).
local battles={}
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
local boardView=Instance.new("RemoteFunction")
boardView.Name="Board"
boardView.Parent=remotes
Players.CharacterAutoLoads=false
-- The princess walks Moonrose Castle during a run; the lobby has no character yet.
local function walkSpeed(p)
	local speed=C.heroes[p.hero].walk or 16
	if p.equip.shoes=="glass" then speed+=2+(if p.gear.glass and p.gear.glass.level>1 then 1 else 0) end
	if p.pet=="bunny" then speed+=if (p.pets.bunny or 1)>1 then 3 else 2 end -- Hoppy
	return speed
end
-- Princess.dress puts on her outfit; between runs she stays in the Royal Dressing Room.
local function placePrincess(char,where)
	local spot=if where=="castle" then L.spawn else L.lobby
	-- Co-op: princesses arrive side by side, not inside each other.
	local player=Players:GetPlayerFromCharacter(char)
	local slot=if player then (table.find(Players:GetPlayers(),player) or 1)-1 else 0
	local side=({0,3.5,-3.5,7})[slot%4+1]
	local at=Vector3.new(spot.x,L.groundY+4,spot.z)+Vector3.new(-spot.fz,0,spot.fx).Unit*side
	char:PivotTo(CFrame.lookAt(at,at+Vector3.new(spot.fx,0,spot.fz)))
end
-- What she is seen wearing: her save, with boutique looks only while she holds the pass or
-- is trying one on.
local function worn(e) return P.worn(e.p,e.passes,e.trying) end
-- First visit: her own avatar in each ready-made look, for the cards she picks from. Sent
-- to her alone; the cards work before these arrive.
local function showLooks(player,e)
	local cutoff=os.clock()+4
	while player.Parent==Players and not player:HasAppearanceLoaded() and os.clock()<cutoff do task.wait(.1) end
	local gui=player:FindFirstChildOfClass("PlayerGui")
	if not gui then return end
	local folder=Instance.new("Folder")
	folder.Name="FirstLooks"
	e.looks=folder
	folder.Parent=gui
	for _,id in ipairs(C.firstLookOrder) do
		local char=player.Character
		if not char or e.match or not P.isNew(e.p) then return end
		local model=Princess.preview(char,P.firstLook(e.p,id))
		if model then
			model.Name=id
			model.Parent=folder
		end
		task.wait()
	end
end
local spawnPrincess
spawnPrincess=function(player,e)
	-- One at a time: she can tap a first look while her avatar is still loading, and the
	-- load under way already puts her where she belongs.
	if not e.p or player.Parent~=Players or e.spawning then return end
	e.spawning=true
	pcall(function() player:LoadCharacter() end)
	e.spawning=false
	local char=player.Character
	if not char or not e.p then return end
	local hum=char:WaitForChild("Humanoid",5)
	local root=char:WaitForChild("HumanoidRootPart",5)
	if not hum or not root then return end
	placePrincess(char,if e.match then "castle" else "lobby")
	hum.WalkSpeed=walkSpeed(e.p)
	Princess.dress(char,worn(e))
	if P.isNew(e.p) and not e.looks then task.spawn(showLooks,player,e) end
	hum.Died:Connect(function()
		task.delay(2,function() if player.Character==char then spawnPrincess(player,e) end end)
	end)
end
-- Victory poses: every client plays the pose named by these attributes (see PoseDriver).
-- She stands still while posing; `hold` is how long the last key lasts.
local function strikePose(player,id,hold)
	local char=player.Character
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	if not hum or not Poses.has(id) then return end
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
		Princess.dress(char,worn(e))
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
-- A battle a princess walking through the Mirror Portal would join, if any.
local function openBattle()
	for _,b in ipairs(battles) do
		if M.isLive(b) and not b.endless and M.count(b)<C.teamSize then return b end
	end
	return nil
end
local function partySize()
	local b=openBattle()
	return if b then M.count(b) else 0
end
local function snapshot(e)
	local match=if e.match then M.view(e.match,e.key) else nil
	if match then match.away=e.away==true end
	return {profile=if e.p then P.view(P.worn(e.p,e.passes)) else nil,first=P.isNew(e.p),passes=e.passes,trying=e.trying,match=match,busy=e.busy or e.saving,
		message=e.message,rewarded=e.rewarded,settleBlocked=e.settleBlocked==true,
		lastReward=e.lastReward,isStudio=not persistence,party=if e.match then nil else partySize(),daily=e.daily}
end
local function sync(player,e)
	if player.Parent==Players then update:FireClient(player,snapshot(e)) end
end
local transact -- defined below; loadPlayer saves the daily reward with it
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
		e.newcomer=Referral.newcomer(e.p) -- only ever set from a save that loaded
		e.passes=Passes.owned(player)
		Analytics.onboarding(player,1)
		Board.record(player,P.score(e.p))
		FashionShow.tell(player)
		task.spawn(spawnPrincess,player,e)
		e.message=if persistence then "" else "Studio test: progress isn't saved."
	else e.message="Couldn't load your saved progress. Try again in a moment." end
	sync(player,e)
	if ok then
		Badges.award(player,"welcome")
		-- Today's daily reward (UTC day), saved before it's shown.
		local today=math.floor(DateTime.now().UnixTimestamp/86400)
		local claimed,_,reward=transact(player,e,function(p) return P.claimDaily(p,today) end)
		if claimed and reward then
			e.daily=reward
			Analytics.earned(player,"Stitchstones",reward.stones,e.p.stones)
			Analytics.earned(player,"Blueprints",reward.plans,e.p.plans)
			Analytics.event(player,"DailyReward",reward.streak)
			if reward.streak>=7 then Badges.award(player,"streak") end
			sync(player,e)
		end
	end
end
function transact(player,e,operation)
	local reason=nil
	local meta=nil
	if not store then
		local p,why,extra=operation(e.p)
		if p then e.p=p; return true,nil,extra end
		if extra and extra.alreadySettled then return true,nil,extra end
		return false,why,extra
	end
	activeSaves+=1
	-- One save at a time per player: today's reward can still be saving when a new player
	-- taps a look, and the older answer must not land on top of the newer one.
	while e.storing do task.wait() end
	e.storing=true
	local okFinal,whyFinal,metaFinal=false,"Couldn't save just now. Try again in a moment.",nil
	for attempt=1,2 do
		reason=nil
		meta=nil
		local ok,value=pcall(function()
			return store:UpdateAsync("p:"..player.UserId,function(raw)
				local next,why,extra=operation(P.normalize(raw),raw==nil)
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
	e.storing=false
	activeSaves-=1
	return okFinal,whyFinal,metaFinal
end
-- Saves the invite reward for one princess: in this server, on another one, or offline (it's
-- there the next time her save is read). P.giveCirclet pays once however often this runs.
-- `known` is her entry when we already have it, so leaving early doesn't lose the reward.
local function giveCirclet(userId,known)
	for attempt=1,4 do
		local player=Players:GetPlayerByUserId(userId)
		local e=known or (player and states[player])
		local cutoff=os.clock()+10
		while e and not e.p and os.clock()<cutoff do task.wait(.25) end
		if not (e and e.p) then e=nil end
		if not e and not store then return end
		local ok,_,meta=transact(player or {UserId=userId},e or {},P.giveCirclet)
		if ok or (meta and meta.missing) then
			if ok and player and e and not meta.alreadySettled then
				if e.match then e.message="You and your friend both earned the Forget-Me-Not Circlet! It's with your tiaras." end
				sync(player,e)
			end
			return
		end
		if attempt<4 then task.wait(8) end
	end
end
-- Her battle is over for her: it ended, or she left it.
local function finished(e)
	local m=e.match
	if not m then return false end
	local pr=m.princesses[e.key]
	return m.phase=="won" or m.phase=="lost" or (pr~=nil and pr.left==true)
end
local function settle(player,e)
	if e.saving or not e.match or e.rewarded or e.settleBlocked or not finished(e) then return end
	e.saving=true
	local m=e.match
	local seq=e.seq
	-- Rewards count the waves cleared while she was there.
	local pr=m.princesses[e.key]
	local won=m.phase=="won" and not pr.left
	local cleared=M.clearedBy(m,e.key)
	local perfect=won and m.gate==m.maxGate
	local hero=pr.profile.hero
	-- Endless Night is paid separately, on top of the campaign win saved before it began.
	local endless=e.endless==true
	local reached=M.reached(m,e.key)
	task.spawn(function()
		local ok,why,meta=transact(player,e,function(p)
			if p.runs~=seq then
				return nil,"You started a newer battle somewhere else, so this one wasn't saved.",{conflict=true,profile=p}
			end
			if (if endless then p.endlessSettled else p.settled)>=seq then
				return nil,nil,{alreadySettled=true,profile=p}
			end
			if endless then
				local next,_,breakdown=P.rewardEndless(p,seq,reached)
				return next,nil,{breakdown=breakdown}
			end
			local next,_,breakdown=P.reward(p,seq,cleared,perfect,hero)
			return next,nil,{breakdown=breakdown}
		end)
		e.saving=false
		if ok then
			e.rewarded=true
			e.settleBlocked=false
			local breakdown=meta and meta.breakdown
			local earned=if breakdown then breakdown.stones elseif endless then 0 else cleared+(if won then 2 else 0)
			local blueprints=if breakdown then breakdown.plans else 0
			local milestones=if breakdown then breakdown.milestones else {}
			e.lastReward={stones=earned,plans=blueprints,milestones=milestones,cleared=cleared,won=won,gate=m.gate,maxGate=m.maxGate,
				endless=endless,wave=reached,record=breakdown~=nil and breakdown.record==true}
			Board.record(player,P.score(e.p))
			Analytics.earned(player,"Stitchstones",earned,e.p.stones)
			Analytics.earned(player,"Blueprints",blueprints,e.p.plans)
			if endless then Analytics.event(player,"EndlessEnded",reached,C.heroes[hero].name,"Team of "..#m.order)
			else Analytics.event(player,"RunEnded",cleared,if won then "Won" elseif pr.left then "Left" else "Lost",C.heroes[hero].name,"Team of "..#m.order) end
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
	task.spawn(function()
		e.invitedBy=Referral.find(function()
			if states[player]~=e then return false end
			local ok,data=pcall(function() return player:GetJoinData() end)
			return if ok then data else nil
		end,player.UserId,function() task.wait(1) end)
	end)
	-- Which link or invite she came from: one event per session, never in Studio.
	if persistence then
		task.spawn(JoinSource.track,function()
			if states[player]~=e then return false end
			local ok,data=pcall(function() return player:GetJoinData() end)
			return if ok and type(data)=="table" then data.LaunchData else nil
		end,function(tag) Analytics.event(player,"JoinSource",1,tag) end,function() task.wait(1) end)
	end
end
Players.PlayerAdded:Connect(playerAdded)
Players.PlayerRemoving:Connect(function(player)
	local e=states[player]
	FashionShow.leave(player)
	if e and e.match then
		-- She leaves her battle; the others fight on. Waves she helped clear still count.
		local m=e.match
		local over=finished(e)
		if not over then M.leave(m,e.key) end
		if not e.rewarded and not e.settleBlocked and not e.saving and (over or M.clearedBy(m,e.key)>0) then settle(player,e) end
	end
	states[player]=nil
	Board.forget(player)
end)
for _,player in ipairs(Players:GetPlayers()) do playerAdded(player) end
current.OnServerInvoke=function(player)
	local e=states[player]
	if not e then return nil end
	return snapshot(e)
end
-- Start a run: the Mirror Portal's prompt, the panel button, walking through the mirror, or
-- a first look (`look`), which goes on in the same save.
local function beginRun(player,e,look)
	if not FirstVisit.canBegin(e) then return end
	e.busy=true
	e.message="Heading to the castle…"
	sync(player,e)
	local token=e.startToken or HTTP:GenerateGUID(false)
	e.startToken=token
	local ok,why=transact(player,e,function(p) return P.begin(p,token,look) end)
	e.busy=false
	e.message=why or ""
	if ok then
		FashionShow.leave(player)
		if e.trying or look then e.trying=nil; redress(player,e) end
		if look then Analytics.event(player,"FirstLook",1,look) end
		if e.looks then e.looks:Destroy() end
		e.endless=false
		e.seq=e.p.runs
		e.startToken=nil
		-- Join the battle other princesses are fighting, or start a new one.
		local key=tostring(player.UserId)
		local battle=openBattle()
		if battle and M.join(battle,e.p,key,player.DisplayName) then
			local names={}
			for _,other in ipairs(M.view(battle,key).team) do if not other.me then table.insert(names,other.name) end end
			e.message="You joined "..table.concat(names," and ").." to defend the castle."
		else
			battle=M.new(e.p,140,key,player.DisplayName)
			table.insert(battles,battle)
		end
		if e.invitedBy and e.newcomer then
			e.message=(if e.message~="" then e.message.." " else "").."Clear a wave and you and your friend both get a new tiara."
		end
		e.match=battle
		e.key=key
		e.runId=tostring(player.UserId)..":"..tostring(e.seq)
		e.built,e.loggedCleared,e.loggedWin=false,0,false
		Analytics.onboarding(player,2)
		Analytics.battle(player,e.runId,1)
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
-- Royal Fashion Show: on the runway in the hall, for anyone in the Dressing Room.
FashionShow.start(remotes,{
	outfit=function(player)
		local e=states[player]
		if not e or not e.p or e.match then return nil end
		-- Try-ons go back on the rack before she's judged.
		if e.trying then e.trying=nil; sync(player,e) end
		endPose(player)
		redress(player,e)
		local char=player.Character
		local hum=char and char:FindFirstChildOfClass("Humanoid")
		if hum then hum.WalkSpeed=8.4 end
		return worn(e)
	end,
	pose=function(player,hold)
		local e=states[player]
		local char=player.Character
		local hum=char and char:FindFirstChildOfClass("Humanoid")
		if not e or not e.p or not hum then return end
		hum.WalkSpeed=walkSpeed(e.p)
		strikePose(player,e.p.pose,math.max(.5,hold-Poses.length(e.p.pose)))
	end,
	stop=function(player)
		local e=states[player]
		local char=player.Character
		local hum=char and char:FindFirstChildOfClass("Humanoid")
		endPose(player)
		if e and e.p and hum then hum.WalkSpeed=walkSpeed(e.p) end
	end,
	finish=function(player,crown,entrants,theme)
		local e=states[player]
		local cutoff=os.clock()+8
		while e and (e.busy or e.saving) and os.clock()<cutoff do task.wait(.2) end
		if not e or not e.p or states[player]~=e or e.busy or e.saving then return nil end
		e.busy=true
		local today=math.floor(DateTime.now().UnixTimestamp/86400)
		local ok,_,pay=transact(player,e,function(p) return P.finishShow(p,today,crown) end)
		e.busy=false
		Analytics.event(player,"FashionShow",entrants,theme,if crown then "Crown" else "No crown")
		if ok and pay then Analytics.earned(player,"Stitchstones",pay.stones,e.p.stones) end
		sync(player,e)
		return if ok and pay then pay.stones else nil
	end,
})
local showActions={showJoin=FashionShow.join,showReady=FashionShow.ready,showLeave=FashionShow.leave,showVote=FashionShow.vote}
-- A boutique purchase goes straight on (looks only), once Roblox confirms the pass.
Passes.onBought(function(player,key)
	local e=states[player]
	if not e then return end
	e.passes=Passes.owned(player)
	if not e.p or not e.passes[key] then sync(player,e); return end
	e.trying=nil
	local pass=C.passes[key]
	local cutoff=os.clock()+8
	while (e.busy or e.saving) and os.clock()<cutoff do task.wait(.2) end
	if states[player]~=e or e.busy or e.saving then return end
	e.busy=true
	transact(player,e,function(p)
		if pass.gear then return P.action(p,"look",pass.gear,C.gear[pass.gear].slot) end
		return P.action(p,"petOutfit",pass.outfits[1])
	end)
	e.busy=false
	e.message="Thank you! "..pass.name.." is yours."
	if not FashionShow.onStage(player) then redress(player,e) end
	sync(player,e)
end)
boardView.OnServerInvoke=function(player) return Board.view(player) end
local boardRows=world.DressingRoom:FindFirstChild("BoardRows",true)
if boardRows then Board.show(boardRows) end
local profileActions={petOutfit=true,hero=true,buy=true,equip=true,look=true,level=true,style=true,tint=true,loadout=true,pose=true,hair=true,hairColor=true,pet=true,petLevel=true,seen=true}
request.OnServerEvent:Connect(function(player,action,id,arg)
	local e=states[player]
	if not e or type(action)~="string" or #action>16 then return end
	local now=os.clock()
	e.tokens=math.min(12,e.tokens+(now-e.last)*6)
	e.last=now
	if e.tokens<1 then return end
	e.tokens-=1
	if showActions[action] then
		if not e.p or e.match then return end
		local ok,why=showActions[action](player,id)
		if ok==false or why then e.message=why or ""; sync(player,e) end
		return
	end
	if e.busy or e.saving then return end
	if not e.p then if action=="load" then loadPlayer(player,e) end; return end
	if type(id)=="string" and #id>32 or type(arg)=="string" and #arg>32 then return end
	if action=="begin" then
		beginRun(player,e)
	elseif action=="firstLook" then
		if not P.isNew(e.p) or type(id)~="string" or not C.firstLooks[id] then return end
		beginRun(player,e,id)
	elseif action=="return" then
		if e.match and (e.rewarded or e.settleBlocked) then
			e.endless=false
			M.leave(e.match,e.key)
			e.match=nil
			e.key=nil
			movePrincess(player,e,"lobby")
			e.settleBlocked=false
			e.lastReward=nil
			e.message=""
		end
	elseif e.match then
		local m=e.match
		local ok,why
		local key=e.key
		local pr=m.princesses[key]
		if action=="place" then
			ok,why=M.place(m,id,arg,key)
			if ok then
				Analytics.event(player,"TowerBuilt",1,arg)
				if not e.built then
					e.built=true
					Analytics.onboarding(player,3)
					Analytics.battle(player,e.runId,2)
				end
			end
		elseif action=="upgrade" then ok,why=M.upgrade(m,id,arg,key)
		elseif action=="sell" then ok,why=M.sell(m,id,key)
		elseif action=="move" then ok,why=M.move(m,id,key)
		elseif action=="cast" then
			-- She must stand near her post to cast there.
			local at=princessPosition(player)
			local px,pz=L.pad(pr.post)
			if not at or math.sqrt((at.X-px)^2+(at.Z-pz)^2)>L.castReach then ok,why=false,"Stand on a rose pad to cast your tiara there."
			else ok,why=M.cast(m,id,key) end
		elseif action=="wave" then ok,why=M.startWave(m)
		elseif action=="speed" then ok,why=M.setSpeed(m,tonumber(id))
		elseif action=="auto" then ok,why=M.setAuto(m,id=="on")
		elseif action=="target" then ok,why=M.setTarget(m,id,arg)
		elseif action=="endless" then
			-- Everyone still there goes on together, once each win has been saved.
			local team={}
			for other,o in pairs(states) do
				local opr=o.match==m and m.princesses[o.key]
				if opr and not opr.left then table.insert(team,{player=other,e=o}) end
			end
			for _,t in ipairs(team) do
				if t.e.saving or not (t.e.rewarded or t.e.settleBlocked) then ok,why=false,"Saving your win first. Try again in a moment." end
			end
			if ok==nil then ok,why=M.goEndless(m,key) end
			if ok then
				for _,t in ipairs(team) do
					t.e.endless=true
					t.e.rewarded=false
					t.e.lastReward=nil
					t.e.rewardRetry=nil
					t.e.message=if t.e==e then "" else player.DisplayName.." started Endless Night!"
					endPose(t.player)
				end
				Analytics.event(player,"EndlessStarted",#team)
			end
		elseif action=="retreat" and not finished(e) then
			-- Retreating leaves the battle; the others fight on without her.
			ok,why=M.leave(m,key)
		else return end
		e.message=if ok then "" else (why or "")
		if finished(e) then settle(player,e) end
	elseif action=="try" then
		-- Try a boutique look on in the Dressing Room, without buying or saving it.
		if FashionShow.onStage(player) then return end
		local piece=type(id)=="string" and (C.gear[id] or C.petOutfits[id])
		e.trying=if piece and piece.pass and (C.passes[piece.pass].id>0 or not persistence) then id else nil
		e.message=""
		redress(player,e)
	elseif action=="cuddle" then
		-- Cuddle a pet in the Dressing Room, hers or a friend's: `id` is the user ID of the
		-- princess it belongs to. Nothing is saved or earned; every client draws it from
		-- these attributes (see Cuddle and PetDriver).
		local friend=if type(id)=="string" then Players:GetPlayerByUserId(tonumber(id) or 0) else nil
		local other=friend and states[friend]
		local from,to=player.Character,friend and friend.Character
		if not other or other.match or not from or not to or not C.pets[to:GetAttribute("Pet") or ""] then return end
		if FashionShow.onStage(player) or FashionShow.onStage(friend) then return end
		local a,b=from:FindFirstChild("HumanoidRootPart"),to:FindFirstChild("HumanoidRootPart")
		if not a or not b or not Cuddle.can(now,e.cuddledAt,other.petBusyUntil,(a.Position-b.Position).Magnitude) then return end
		e.cuddledAt=now
		other.petBusyUntil=now+Cuddle.length
		strikePose(player,"cuddle",.2)
		to:SetAttribute("CuddleBy",player.UserId)
		to:SetAttribute("CuddleAt",workspace:GetServerTimeNow())
		Analytics.event(player,"PetCuddle",1,to:GetAttribute("Pet"))
		return
	elseif action=="strike" then
		if FashionShow.onStage(player) then return end
		-- Preview a pose in the Dressing Room: any unlocked pose (or the chosen victory
		-- pose), starting over if she's already posing.
		local pose=if type(id)=="string" and C.poses[id] and C.poses[id].best<=e.p.best then id else e.p.pose
		strikePose(player,pose,1.6)
		return
	elseif profileActions[action] then
		if FashionShow.onStage(player) then e.message="Finish your walk first!"; sync(player,e); return end
		local piece=if action=="look" then C.gear[id] elseif action=="petOutfit" then C.petOutfits[id] else nil
		if piece and piece.pass then
			e.busy=true
			e.passes=Passes.owned(player)
			e.busy=false
			if not e.passes[piece.pass] then e.message=piece.name.." is in the Royal Boutique."; sync(player,e); return end
		end
		if action=="look" or action=="petOutfit" then e.trying=nil end
		local _,why=P.action(e.p,action,id,arg)
		if why then e.message=why; sync(player,e); return end
		local op=HTTP:GenerateGUID(false)
		e.busy=true
		local stones,plans=e.p.stones,e.p.plans
		local ok
		ok,why=transact(player,e,function(p) return P.action(p,action,id,arg,op) end)
		e.busy=false
		e.message=if ok then "" else why
		if ok then
			if action=="level" then Analytics.spent(player,"Stitchstones",stones-e.p.stones,e.p.stones,id) end
			if action=="petOutfit" and id~="none" then Analytics.event(player,"PetOutfit",1,id) end
			if action=="hair" or action=="hairColor" then Badges.award(player,"stylist") end
			if action=="petLevel" then Analytics.spent(player,"Stitchstones",stones-e.p.stones,e.p.stones,"pet:"..id) end
			if action=="buy" then Analytics.spent(player,"Blueprints",plans-e.p.plans,e.p.plans,id) end
			redress(player,e)
		end
	else return end
	sync(player,e)
end)
local elapsed,publish,lobbyCheck=0,0,0
Run.Heartbeat:Connect(function(dt)
	elapsed=math.min(.5,elapsed+dt)
	publish+=dt
	lobbyCheck+=dt
	while elapsed>=.1 do
		elapsed-=.1
		-- Standing on a rose pad makes it her post.
		for p,e in pairs(states) do
			local m=e.match
			if m then
				local at=princessPosition(p)
				local post=if at then L.postAt(at.X,at.Z) else nil
				e.away=post==nil
				local pr=m.princesses[e.key]
				if post and pr and not pr.left then M.arrive(m,post,e.key) end
			end
		end
		-- Each battle runs once per step, however many princesses share it.
		for _,b in ipairs(battles) do
			for _=1,(b.speed or 1) do M.tick(b,.1) end
		end
		for p,e in pairs(states) do
			local m=e.match
			if m then
				local pr=m.princesses[e.key]
				-- Analytics: how far this run got.
				local mine=M.clearedBy(m,e.key)
				local inviter=pr and Referral.claim(e,mine)
				if inviter then
					-- An invited friend's first wave: a circlet each.
					Analytics.event(p,"InviteReward",1)
					task.spawn(giveCirclet,p.UserId,e)
					task.spawn(giveCirclet,inviter)
				end
				if e.runId and pr and not pr.left and mine>(e.loggedCleared or 0) then
					for w=(e.loggedCleared or 0)+1,mine do
						if w==1 then Analytics.onboarding(p,4); Analytics.battle(p,e.runId,3)
						elseif w==5 then Analytics.onboarding(p,5); Analytics.battle(p,e.runId,4)
						elseif w==10 then Analytics.battle(p,e.runId,5) end
						if w==8 then Badges.award(p,"halfway") end
					end
					e.loggedCleared=mine
				end
				if e.runId and m.phase=="won" and pr and not pr.left and not e.loggedWin then
					e.loggedWin=true
					Analytics.onboarding(p,6)
					Analytics.battle(p,e.runId,6)
					Badges.award(p,"victory")
				end
				if m.phase=="won" and not e.posed and pr and not pr.left then
					-- The gate holds: she strikes her victory pose until she leaves.
					e.posed=true
					strikePose(p,e.p.pose,600)
				end
				if not e.rewarded and not e.settleBlocked and (not e.rewardRetry or e.rewardRetry<=os.clock()) then settle(p,e) end
			end
		end
		-- Drop battles no princess is in any more.
		for i=#battles,1,-1 do
			local used=false
			for _,e in pairs(states) do if e.match==battles[i] then used=true; break end end
			if not used then table.remove(battles,i) end
		end
	end
	FashionShow.step()
	if publish>=.18 then
		publish=0
		for p,e in pairs(states) do if e.match then sync(p,e) end end
	end
	-- Princesses in the Dressing Room hear when a battle they could join starts or fills.
	if lobbyCheck>=1 then
		lobbyCheck=0
		local party=partySize()
		for p,e in pairs(states) do
			if not e.match and e.p and e.party~=party then
				e.party=party
				sync(p,e)
			end
		end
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
