--!nonstrict
-- Server-authoritative match rules. Lanes are 0..1 progress lines; pads, ranges and
-- troop rally points are positions along them. The client only renders M.view.
--
-- Co-op: up to C.teamSize princesses defend one gate together. They share the road, the
-- foes, the gate hearts and the wave controls; each keeps her own crowns, post, outfit
-- powers and towers. Only a tower's owner upgrades or sells it (anyone may once its owner
-- has left). Outfit powers and crown perks near a post help every tower there, whoever
-- built it; tech-tree perks (Rose Steel, Knight Captains) follow the tower's owner.
local C = if script then require(script.Parent.Content) else require("./Content")
local P = if script then require(script.Parent.Profile) else require("./Profile")
local M = {}
local function validPad(p)
	return type(p)=="number" and p>=1 and p<=C.padCount and p%1==0
end
local function pick(s,n)
	s.rng = (48271*s.rng) % 2147483647
	return s.rng%n+1
end
local function live(s) return s.phase=="first" or s.phase=="wave" or s.phase=="build" end
local function crown(pr) return C.heroes[pr.profile.hero] end
-- Princesses still in the battle, in the order they joined.
local function present(s)
	local out={}
	for _,key in ipairs(s.order) do
		local pr=s.princesses[key]
		if not pr.left then table.insert(out,pr) end
	end
	return out
end
-- The princess acting: `key`, or the first to join when none is given (solo play).
local function me(s,key)
	local pr=s.princesses[key or s.host]
	if pr and not pr.left then return pr end
	return nil
end
local function anyNode(s,id)
	for _,pr in ipairs(present(s)) do if pr.profile.nodes[id] then return true end end
	return false
end
-- Whose tech-tree perks a tower uses: its owner's, even after she has left.
local function owner(s,t) return t.owner and s.princesses[t.owner] end
local function nodes(s,t)
	local pr=owner(s,t)
	return if pr then pr.profile.nodes else {}
end
-- Her pet and its level (see C.pets).
local function petOf(pr)
	local id=pr.profile.pet or "bunny"
	return id,(pr.profile.pets and pr.profile.pets[id]) or 1
end
local function troopPower(s,t)
	local pr=owner(s,t)
	if not pr then return 1 end
	local pet,level=petOf(pr)
	return (crown(pr).troops or 1)*(if pet=="puppy" then (if level>1 then 1.18 else 1.1) else 1)
end
local function canManage(s,t,key)
	local pr=owner(s,t)
	return t.owner==(key or s.host) or not pr or pr.left==true
end
-- Solo code (and the tests) can read and write the first princess's own fields straight
-- off the match: s.crowns is her purse, s.post her post, and so on.
local personal={profile=true,crowns=true,post=true,lastPost=true,enteredPost=true,castReady=true,moveReady=true,
	pulse=true,lastWaveBonus=true,lastIncome=true}
local Shared={}
Shared.__index=function(s,k)
	if personal[k] then
		local pr=rawget(s,"princesses")[rawget(s,"host")]
		return if pr then pr[k] else nil
	end
	return nil
end
Shared.__newindex=function(s,k,v)
	if personal[k] then
		local pr=rawget(s,"princesses")[rawget(s,"host")]
		if pr then pr[k]=v; return end
	end
	rawset(s,k,v)
end

-- Join a battle that is still running. A princess who arrives after some waves starts
-- with extra crowns to catch up; a princess who comes back takes her towers back, and
-- her rewards count from her return.
function M.join(s,profile,key,name)
	key=key or "solo"
	local old=s.princesses[key]
	if old and not old.left then return false,"You're already in this battle." end
	if not live(s) then return false,"This battle is over." end
	if s.endless then return false,"This battle has gone on into Endless Night." end
	if #present(s)>=C.teamSize then return false,"This battle already has "..C.teamSize.." princesses." end
	local p=P.normalize(profile)
	local hero=C.heroes[p.hero]
	s.princesses[key]={key=key,name=name or "Princess",profile=p,
		crowns=112+(hero.startCrowns or 0)+s.cleared*C.lateCrowns,
		post=2,lastPost=2,enteredPost=s.now,castReady=0,moveReady=0,lastWaveBonus=0,lastIncome=0,
		joinedAt=s.cleared}
	if not table.find(s.order,key) then table.insert(s.order,key) end
	if not s.host then s.host=key end
	if p.nodes.bastion and s.maxGate<15 then
		s.maxGate=15
		s.gate+=3
	end
	return true
end
-- She leaves (retreat or disconnect). Her towers stay to help the others; the battle is
-- lost when the last princess leaves.
function M.leave(s,key)
	local pr=me(s,key)
	if not pr then return false,"You're not in this battle." end
	pr.left=true
	pr.leftAt=s.cleared
	if live(s) and #present(s)==0 then s.phase="lost" end
	return true
end
function M.count(s) return #present(s) end
function M.isLive(s) return live(s) end
-- Waves cleared while she was in the battle: what her rewards count.
function M.clearedBy(s,key)
	local pr=s.princesses[key or s.host]
	return if pr then math.max(0,(pr.leftAt or s.cleared)-pr.joinedAt) else 0
end
-- The last wave cleared before she left: how far she got into Endless Night.
function M.reached(s,key)
	local pr=s.princesses[key or s.host]
	return if pr then pr.leftAt or s.cleared else 0
end

function M.new(profile, seed, key, name)
	local s=setmetatable({
		phase="first", wave=0, cleared=0, now=0,
		rng=(seed or 140)%2147483646+1, nextId=0, enemies={}, towers={}, squads={}, charges={},
		gate=12, maxGate=12, speed=1, auto=false, earlyCrowns=0, waveLeak=0,
		prettyHits=0, clones=0, losses=0, princesses={}, order={},
	},Shared)
	M.join(s,profile,key,name)
	return s
end
local function gear(pr,slot)
	local id=pr.profile.equip[slot]
	local g=pr.profile.gear[id]
	if not g then return nil,0,nil end
	return id,g.level,g.style
end
local function stats(t) return C.towerStats(t.kind,t.tier,t.path) end
-- Foes are tougher when more princesses defend.
local function teamScale(s) return 1+C.teamHp*math.max(0,#present(s)-1) end
-- Each slot of the wave's mix sends a pack of that foe down one lane, close together.
local function rollWave(s,row)
	local out={}
	local firstLane=pick(s,2)
	for i=1,row.n do
		local kind=row.mix[(i-1)%#row.mix+1]
		if s.wave>=3 and i>2 and i<row.n and pick(s,5)==1 then kind=row.mix[pick(s,#row.mix)] end
		if C.isWitch(s.wave,i) then kind="witch" end
		local lane=if i%4==1 or i%4==2 then firstLane else 3-firstLane
		if s.wave==1 and i==1 then lane=1 end
		if s.wave==1 and i==2 then lane=2 end
		local size=if kind=="witch" then 1 else (C.enemy[kind].pack or 1)
		for j=1,size do
			table.insert(out,{lane=lane,kind=kind,time=(i-1)*row.gap+(j-1)*C.packGap})
		end
	end
	table.sort(out,function(a,b) return a.time<b.time end)
	return out
end
local function launch(s)
	s.wave+=1
	local row=C.waveRow(s.wave)
	s.phase="wave"
	s.queue=rollWave(s,row)
	s.spawnIndex=1
	s.waveStart=s.now
	s.waveLeak=0
	for _,pr in pairs(s.princesses) do
		pr.lastWaveBonus=0
		pr.lastIncome=0
	end
end
-- Start the next wave now. In the break, every second skipped pays a crown; during a
-- wave, once all its foes are on the road, calling the next one early pays a bonus.
-- Every princess gets the bonus, whoever calls.
function M.startWave(s)
	if s.phase=="build" then
		local bonus=math.max(0,math.ceil(s.buildUntil-s.now))
		for _,pr in ipairs(present(s)) do pr.crowns+=bonus end
		s.earlyCrowns=bonus
		launch(s)
		return true
	end
	if s.phase=="wave" and s.spawnIndex>#s.queue and (s.endless or s.wave<#C.waves) then
		for _,pr in ipairs(present(s)) do pr.crowns+=C.earlyCallBonus end
		s.earlyCrowns=C.earlyCallBonus
		launch(s)
		return true
	end
	return false,"The next wave isn't ready yet."
end
function M.setSpeed(s,speed)
	if not live(s) or not table.find(C.speeds,speed) then return false,"Choose a game speed." end
	s.speed=speed
	return true
end
function M.setAuto(s,on)
	if not live(s) or type(on)~="boolean" then return false,"Choose auto-start on or off." end
	s.auto=on
	if on and s.phase=="build" then s.buildUntil=math.min(s.buildUntil,s.now+C.autoBreak) end
	return true
end
function M.setTarget(s,pad,mode)
	if not live(s) or not validPad(pad) then return false,"Pick a rose pad." end
	local t=s.towers[pad]
	if not t then return false,"There's no tower on that rose pad." end
	if not table.find(C.targetModes,mode) then return false,"Pick First, Last, Strongest or Closest." end
	t.mode=mode
	return true
end

-- Troops ---------------------------------------------------------------------------
local function squadSize(s,t,st) return st.knights+(if nodes(s,t).captains then 1 else 0) end
local function makeSquad(s,pad)
	local t=s.towers[pad]
	local st=stats(t)
	local lane,pos=C.pad(pad)
	local sq={lane=lane,rally=pos,knights={}}
	local hp=st.knightHp*troopPower(s,t)
	for i=1,squadSize(s,t,st) do sq.knights[i]={hp=hp,maxHp=hp,back=0} end
	s.squads[pad]=sq
end
local function refreshSquad(s,pad)
	local sq=s.squads[pad]
	if not sq then return end
	local t=s.towers[pad]
	local st=stats(t)
	local hp=st.knightHp*troopPower(s,t)
	for i=1,squadSize(s,t,st) do
		local k=sq.knights[i]
		if not k then sq.knights[i]={hp=hp,maxHp=hp,back=0}
		else
			k.maxHp=hp
			if k.hp>0 then k.hp=k.maxHp end
		end
	end
end
local function release(s,pad)
	for _,e in ipairs(s.enemies) do if e.blockedBy==pad then e.blockedBy=nil end end
end

-- Placement ------------------------------------------------------------------------
function M.place(s,pad,id,key)
	if not live(s) then return false,"This run is over." end
	local pr=me(s,key)
	if not pr then return false,"Join the battle first." end
	if not validPad(pad) or type(id)~="string" or #id>20 or not C.towers[id] then return false,"Pick a rose pad and a tower." end
	if s.towers[pad] then return false,"There's already a tower on that rose pad." end
	local def=C.towers[id]
	if def.unlock and not pr.profile.nodes[def.unlock] then return false,"Unlock "..def.name.." in the Royal Workshop." end
	if not table.find(pr.profile.loadout,id) then return false,"Add the "..def.name.." to your towers at the War Table first." end
	local count=0
	for _,t in pairs(s.towers) do if t.kind==id and t.owner==pr.key then count+=1 end end
	if count>=def.limit then return false,"You can place up to "..def.limit.." "..def.name.."s." end
	if pr.crowns<def.cost then return false,"You need "..(def.cost-pr.crowns).." more crowns for a "..def.name.."." end
	pr.crowns-=def.cost
	s.towers[pad]={kind=id,tier=1,ready=s.now,flash=-1,target=0,mode="first",owner=pr.key}
	if def.knights then makeSquad(s,pad) end
	if def.charge then s.towers[pad].nextCharge=s.now+3 end
	if s.phase=="first" then launch(s) end
	return true
end
local function notYours(s,t)
	local pr=owner(s,t)
	return "That's "..(if pr then pr.name else "another princess").."'s tower."
end
function M.upgrade(s,pad,path,key)
	if not live(s) then return false,"This run is over." end
	local pr=me(s,key)
	if not pr then return false,"Join the battle first." end
	if not validPad(pad) then return false,"Pick a rose pad." end
	local t=s.towers[pad]
	if not t then return false,"There's no tower on that rose pad." end
	if not canManage(s,t,pr.key) then return false,notYours(s,t) end
	local tier=t.tier or 1
	if tier>=3 then return false,"That tower is fully upgraded." end
	if tier==2 and path~="a" and path~="b" then return false,"Pick one of the two upgrades." end
	local cost=C.towers[t.kind].upgrade[tier]
	if pr.crowns<cost then return false,"You need "..(cost-pr.crowns).." more crowns to upgrade." end
	pr.crowns-=cost
	t.tier=tier+1
	if t.tier==3 then t.path=path end
	refreshSquad(s,pad)
	return true
end
function M.sell(s,pad,key)
	if not live(s) then return false,"This run is over." end
	local pr=me(s,key)
	if not pr then return false,"Join the battle first." end
	if not validPad(pad) then return false,"Pick a rose pad." end
	local t=s.towers[pad]
	if not t then return false,"There's no tower on that rose pad." end
	if not canManage(s,t,pr.key) then return false,notYours(s,t) end
	pr.crowns+=C.sellRefund(t.kind,t.tier)
	s.towers[pad]=nil
	if s.squads[pad] then release(s,pad); s.squads[pad]=nil end
	return true
end

-- The princess ---------------------------------------------------------------------
function M.move(s,pad,key)
	local pr=me(s,key)
	if not live(s) or not pr or not validPad(pad) then return false,"Pick a rose pad." end
	if pad==pr.post then return false,"You're already on that rose pad." end
	if s.now<pr.moveReady then return false,"You're still walking there." end
	local id,level,style=gear(pr,"shoes")
	local relief=if id=="glass" then 2+(if level>1 then 1 else 0)+(if style=="reach" then 1 else 0) else 0
	pr.moveReady=s.now+math.max(1.6,crown(pr).move-relief)
	pr.lastPost=pr.post
	pr.post=pad
	pr.enteredPost=s.now
	return true
end
-- In the 3D castle the princess walks between posts; travel time replaces the
-- move cooldown, so arriving at a pad makes it her post at once.
function M.arrive(s,pad,key)
	local pr=me(s,key)
	if not live(s) or not pr or not validPad(pad) then return false,"Pick a rose pad." end
	if pad==pr.post then return false,"You're already on that rose pad." end
	pr.lastPost=pr.post
	pr.post=pad
	pr.enteredPost=s.now
	return true
end
-- How far her tiara reaches along the road.
local function castRadius(pr)
	local _,_,style=gear(pr,"tiara")
	local shoes,_,shoeStyle=gear(pr,"shoes")
	return (if style=="reach" then .27 else .19)+(crown(pr).reach or 0)+(if shoes=="cloud" and shoeStyle=="reach" then .04 else 0)
end
function M.cast(s,pad,key)
	local pr=me(s,key)
	if s.phase~="wave" or not pr or pad~=pr.post then return false,"Cast your tiara during a wave, standing on a rose pad." end
	local id,level,style=gear(pr,"tiara")
	if not id then return false,"Equip a tiara with a power at the Tiara Vanity." end
	if s.now<pr.castReady then return false,"Your tiara is still recharging." end
	local lane,pos=C.pad(pad)
	local radius=castRadius(pr)
	local targets={}
	for _,e in ipairs(s.enemies) do
		if e.lane==lane and math.abs(e.pos-pos)<=radius then table.insert(targets,e) end
	end
	if #targets==0 then return false,"No foes are close enough yet. Wait until they reach the glowing stretch of road." end
	local shoe,shoeLevel,shoeStyle=gear(pr,"shoes")
	local cloud=if shoe=="cloud" then 3+(if shoeLevel>1 then 2 else 0)+(if shoeStyle=="focus" then 2 else 0) else 0
	local pet,petLevel=petOf(pr)
	local fox=if pet=="fox" then (if petLevel>1 then 3 else 2) else 0
	pr.castReady=s.now+20-(crown(pr).recharge or 0)-(if style=="focus" then 5 else 0)-cloud-fox
	local duration=(if id=="frost" then 5 else 3)+crown(pr).cast+(if level>1 then (if id=="frost" then 1 else .6) else 0)
	for _,e in ipairs(targets) do
		if id=="starburst" then
			-- Falling stars strike every foe in reach.
			e.hp-=C.starburst*C.hpScale(s.wave)*(if level>1 then 1.4 else 1)
			e.flash=s.now+.22
			s.prettyHits+=1
		elseif id=="frost" then e.frozen=math.max(e.frozen,s.now+duration)
		else e.root=math.max(e.root,s.now+duration) end
	end
	if shoe=="glass" and shoeStyle=="focus" then pr.moveReady=s.now end
	pr.pulse={post=pad,untilTime=s.now+.65,kind=id}
	return true
end

-- Combat ---------------------------------------------------------------------------
local function spawn(s,kind,lane,pos)
	local def=C.enemy[kind]
	s.nextId+=1
	local hp=math.ceil(def.hp*C.hpScale(s.wave)*teamScale(s))
	local e={id=s.nextId,kind=kind,lane=lane,pos=pos,hp=hp,maxHp=hp,root=0,slow=0,deepSlow=0,frozen=0,flash=-1,copied=false}
	table.insert(s.enemies,e)
	return e
end
-- A princess's Little Lantern shows disguised foes near her post.
local function lights(pr,e)
	local charm,level,style=gear(pr,"charm")
	local lane,pos=C.pad(pr.post)
	if petOf(pr)=="fox" and e.lane==lane and math.abs(e.pos-pos)<=.2 then return true end
	return charm=="lantern" and e.lane==lane and math.abs(e.pos-pos)<=(if style=="reach" then .43 elseif level>1 then .34 else .26)
end
-- Dream Weaver: a sleeping foe it put to sleep takes extra damage from everything.
local function dreamy(s,e)
	return if e.dream and (e.asleep or 0)>s.now then e.dream else 1
end
local function revealed(s,e)
	local def=C.enemy[e.kind]
	if not def.concealed or e.pos>=.52 then return true end
	for _,pr in ipairs(present(s)) do if lights(pr,e) then return true end end
	return false
end
-- Lantern Focus: revealed disguised foes take extra damage.
local function exposed(s,e)
	if not C.enemy[e.kind].concealed or e.pos>=.52 then return false end
	for _,pr in ipairs(present(s)) do
		local charm,_,style=gear(pr,"charm")
		if charm=="lantern" and style=="focus" and lights(pr,e) then return true end
	end
	return false
end
local function postAura(s,pr,pad,id,level,style)
	local lane,pos=C.pad(pad)
	local pl,pp=C.pad(pr.post)
	local reach=if style=="reach" then .28 else .13
	if lane==pl and math.abs(pos-pp)<=reach then return true end
	if id=="wanderweave" and (s.now-pr.enteredPost)<(if level>1 then 7 else 5) then
		local ll,lp=C.pad(pr.lastPost)
		return lane==ll and math.abs(pos-lp)<=reach
	end
	return false
end
-- Bell Towers on the same road speed up (and War Bells strengthen) nearby towers.
local function bellBoost(s,pad)
	local lane,pos=C.pad(pad)
	local speed,might=1,1
	for other,t in pairs(s.towers) do
		if t.kind=="bell" and other~=pad then
			local st=stats(t)
			local l,p=C.pad(other)
			if l==lane and math.abs(p-pos)<=st.range then
				speed=math.min(speed,st.buff)
				if st.might then might=math.max(might,st.might) end
			end
		end
	end
	return speed,might
end
local function canHit(def,e)
	local foe=C.enemy[e.kind]
	if foe.flying and not def.air then return false end
	return true
end
-- What the princesses add to the tower on `pad`: each helps from her own post, and the
-- strongest help counts.
local function princessHelp(s,pad,t)
	local lane,pos=C.pad(pad)
	local help={interval=1,power=1,splash=0,stall=0,range=1,burn=0}
	for _,pr in ipairs(present(s)) do
		local pl,pp=C.pad(pr.post)
		local nearPost=lane==pl and math.abs(pos-pp)<=.13
		local mult=if nearPost then crown(pr).aura else 1
		local shoes,shoeLevel,shoeStyle=gear(pr,"shoes")
		if shoes=="boots" and s.now-pr.enteredPost>=(if shoeStyle=="focus" then 1.2 else 3) and (pad==pr.post or (shoeStyle=="reach" and lane==pl and math.abs(pos-pp)<=.24)) then
			mult*=if shoeLevel>1 then .72 else .8
		end
		help.interval=math.min(help.interval,mult)
		if nearPost then help.power=math.max(help.power,crown(pr).damage or 1) end
		local pet,petLevel=petOf(pr)
		if nearPost and pet=="kitten" then help.range=math.max(help.range,if petLevel>1 then 1.12 else 1.08) end
		if nearPost and pet=="dragon" then help.burn=math.max(help.burn,if petLevel>1 then 7 else 4) end
		local dress,level,style=gear(pr,"dress")
		if postAura(s,pr,pad,dress,level,style) then
			if t.kind=="mage" and dress=="starlight" then help.splash=math.max(help.splash,.035+(if level>1 then .018 else 0)+(if style=="focus" then .03 else 0)) end
			if dress=="roseguard" or dress=="wanderweave" then help.stall=math.max(help.stall,.5+(if level>1 then .2 else 0)+(if style=="focus" then .45 else 0)) end
		end
	end
	return help
end
local function attack(s,pad,t)
	local def=C.towers[t.kind]
	local st=stats(t)
	if not st.damage then t.ready=s.now+1; return end -- support and troop towers do not shoot
	local lane,pos=C.pad(pad)
	local best=nil
	local candidates={}
	-- Targeting order: First (furthest along), Last, Strongest (most health) or Closest.
	-- Towers on the back plots where the roads meet cover both roads.
	local mode=t.mode or "first"
	local both=C.coversBoth(pad)
	local help=princessHelp(s,pad,t)
	local reach=st.range*help.range
	local function better(e,b)
		if mode=="last" then return e.pos<b.pos
		elseif mode=="strong" then return e.hp>b.hp or (e.hp==b.hp and e.pos>b.pos)
		elseif mode=="close" then return math.abs(e.pos-pos)<math.abs(b.pos-pos)
		else return e.pos>b.pos end
	end
	for _,e in ipairs(s.enemies) do
		if e.hp>0 and (e.lane==lane or both) and math.abs(e.pos-pos)<=reach and (def.reveal or revealed(s,e)) and canHit(def,e) then
			table.insert(candidates,e)
			local foe=C.enemy[e.kind]
			local priority=def.airFirst and (foe.flying or foe.unblockable)
			local bestPriority=best and def.airFirst and (C.enemy[best.kind].flying or C.enemy[best.kind].unblockable)
			if not best or (priority and not bestPriority) or (priority==bestPriority and better(e,best)) then best=e end
		end
	end
	if not best then return end
	local speed,might=bellBoost(s,pad)
	local interval=st.interval*speed*help.interval
	local power=might*(if def.family=="damage" and nodes(s,t).rosesteel then 1.1 else 1)*help.power
	t.ready=s.now+interval
	t.flash=s.now+.25
	t.target=best.id
	local function damage(e,amount)
		if exposed(s,e) then amount*=1.25 end
		e.hp-=amount*power*dreamy(s,e)
		if help.burn>0 then
			-- Ember: a hit sets the foe alight for 3 seconds (the hottest burn counts).
			if (e.burnUntil or 0)<=s.now then e.burnDps=0 end
			e.burnUntil=s.now+3
			e.burnDps=math.max(e.burnDps or 0,help.burn)
		end
		e.flash=s.now+.22
		s.prettyHits+=1
	end
	if t.kind=="mage" or t.kind=="starfall" then
		local splash=st.splashBase+help.splash
		for _,e in ipairs(candidates) do
			if e.lane==best.lane and math.abs(e.pos-best.pos)<=splash then
				damage(e,st.damage)
				if st.chill then e.slow=math.max(e.slow,s.now+st.chill) end
			end
		end
		-- Splash also catches foes just outside the tower's own range.
		for _,e in ipairs(s.enemies) do
			if e.hp>0 and e.lane==best.lane and not table.find(candidates,e) and math.abs(e.pos-best.pos)<=splash and (def.reveal or revealed(s,e)) and canHit(def,e) then damage(e,st.damage) end
		end
	elseif t.kind=="hedge" then
		local slowUntil=s.now+st.slowBase+help.stall
		local hitList={best}
		if st.targets>1 and #candidates>1 then
			table.sort(candidates,function(a,b) return a.pos>b.pos end)
			hitList={}
			for idx=1,math.min(st.targets,#candidates) do table.insert(hitList,candidates[idx]) end
		end
		for _,e in ipairs(hitList) do
			damage(e,st.damage)
			e.slow=math.max(e.slow,slowUntil)
			if st.slowFactor<.68 then e.deepSlow=math.max(e.deepSlow or 0,slowUntil) end
		end
		if st.rootHit then best.root=math.max(best.root,s.now+st.rootHit) end
	elseif t.kind=="ballista" then
		for _,e in ipairs(s.enemies) do
			if e.hp>0 and e.lane==best.lane and e.pos<=best.pos and e.pos>=best.pos-st.pierce and canHit(def,e) and (e==best or revealed(s,e)) then damage(e,st.damage) end
		end
	elseif t.kind=="guard" then
		table.sort(candidates,function(a,b) return a.pos>b.pos end)
		for idx=1,math.min(st.targets,#candidates) do
			local e=if idx==1 then best else candidates[idx]
			damage(e,st.damage)
			e.root=math.max(e.root,s.now+st.rootBase+help.stall)
		end
	elseif t.kind=="archer" and st.targets>1 then
		table.sort(candidates,function(a,b) return a.pos>b.pos end)
		for idx=1,math.min(st.targets,#candidates) do
			local e=candidates[idx]
			damage(e,st.damage*(if C.enemy[e.kind].armored then st.armorMult else 1))
		end
	else
		damage(best,st.damage*(if C.enemy[best.kind].armored then st.armorMult else 1))
	end
end

-- Bluebell Gown: knights from halls near a princess wearing it hit harder and heal.
local function bluebell(s,pad)
	local might,heal=1,0
	for _,pr in ipairs(present(s)) do
		local dress,level,style=gear(pr,"dress")
		if dress=="bluebell" and postAura(s,pr,pad,dress,level,style) then
			might=math.max(might,if level>1 then 1.4 else 1.25)
			heal=math.max(heal,if style=="focus" then 10 else 4)
		end
	end
	return might,heal
end
-- Knights hold foes at their rally point; foes fight back.
local function squads(s,dt)
	local healers={}
	for pad,t in pairs(s.towers) do
		if t.kind=="fountain" then table.insert(healers,{pad=pad,st=stats(t)}) end
	end
	for pad,sq in pairs(s.squads) do
		local t=s.towers[pad]
		local st=stats(t)
		local might,gownHeal=bluebell(s,pad)
		local alive={}
		for _,k in ipairs(sq.knights) do
			if k.hp<=0 and k.back>0 and s.now>=k.back then k.hp=k.maxHp; k.back=0 end
			if k.hp>0 then
				local heal=(st.knightHeal or 0)+gownHeal
				for _,h in ipairs(healers) do
					local l,p=C.pad(h.pad)
					if l==sq.lane and math.abs(p-sq.rally)<=h.st.range then heal+=h.st.heal end
				end
				k.hp=math.min(k.maxHp,k.hp+heal*dt)
				table.insert(alive,k)
			end
		end
		sq.alive=#alive
		local held={}
		for _,e in ipairs(s.enemies) do
			if e.blockedBy==pad then
				if #alive==0 or e.hp<=0 then e.blockedBy=nil else table.insert(held,e) end
			end
		end
		-- Release foes beyond what the surviving knights can hold.
		while #held>#alive*st.block do
			local e=table.remove(held)
			e.blockedBy=nil
		end
		-- Catch new foes that reach the rally point.
		if #alive>0 then
			for _,e in ipairs(s.enemies) do
				local foe=C.enemy[e.kind]
				if #held>=#alive*st.block then break end
				if e.hp>0 and not e.blockedBy and e.lane==sq.lane and not foe.flying and not foe.unblockable and e.pos>=sq.rally-.012 and e.pos<=sq.rally+.006 then
					e.blockedBy=pad
					table.insert(held,e)
				end
			end
		end
		sq.held=#held
		if #held>0 and #alive>0 then
			-- Knights strike the frontmost foe they hold.
			table.sort(held,function(a,b) return a.pos>b.pos end)
			local front=held[1]
			front.hp-=#alive*st.knightDamage*troopPower(s,t)*might*dt*dreamy(s,front)
			front.flash=s.now+.15
			-- Held foes strike back; ogres smash every knight.
			for _,e in ipairs(held) do
				local foe=C.enemy[e.kind]
				local atk=(foe.atk or 0)*dt
				if foe.smash then
					for _,k in ipairs(alive) do k.hp-=atk end
				else
					local k=alive[1]
					for _,c in ipairs(alive) do if c.hp>0 then k=c; break end end
					k.hp-=atk
				end
			end
			for _,k in ipairs(alive) do
				if k.hp<=0 then k.hp=0; k.back=s.now+st.respawn end
			end
		end
	end
end

-- Cavalry ride from the castle gate toward the enemy gate, striking each foe once.
local function charges(s,dt)
	if s.phase=="wave" then
		for pad,t in pairs(s.towers) do
			if t.kind=="stables" and s.now>=(t.nextCharge or 0) then
				local st=stats(t)
				local lane=C.pad(pad)
				s.nextId+=1
				table.insert(s.charges,{id=s.nextId,lane=lane,pos=.98,hits=st.chargeHits,damage=st.chargeDamage,pierce=st.pierceArmor,struck={}})
				t.nextCharge=s.now+st.charge
				t.flash=s.now+.4
			end
		end
	end
	for i=#s.charges,1,-1 do
		local c=s.charges[i]
		c.pos-=.12*dt
		for _,e in ipairs(s.enemies) do
			if c.hits>0 and e.hp>0 and e.lane==c.lane and not c.struck[e.id] and not C.enemy[e.kind].flying and math.abs(e.pos-c.pos)<=.02 then
				c.struck[e.id]=true
				c.hits-=1
				e.hp-=c.damage*(if C.enemy[e.kind].armored and not c.pierce then .6 else 1)*dreamy(s,e)
				e.flash=s.now+.22
				s.prettyHits+=1
			end
		end
		if c.hits<=0 or c.pos<=0 then table.remove(s.charges,i) end
	end
end

-- Lullabies: Sleepy Sloths (and Snooze, the sloth pet) make foes drowsy. Drowsiness builds
-- while a foe is in range and slows it by up to 60%; at full drowsiness a sloth puts it to
-- sleep for a moment, then it stays awake for 3 seconds. Out of range it wears off.
-- Bosses get drowsy but never fall asleep. Only a Hammock Sloth reaches flying foes.
local function lullabies(s,dt)
	local songs={}
	for pad,t in pairs(s.towers) do
		if t.kind=="sloth" then
			local st=stats(t)
			local lane,pos=C.pad(pad)
			table.insert(songs,{lane=lane,pos=pos,range=st.range,rate=st.lull,sleep=st.sleep,dream=st.dream,air=st.lullAir,cap=1,both=C.coversBoth(pad)})
		end
	end
	for _,pr in ipairs(present(s)) do
		local pet,level=petOf(pr)
		if pet=="sloth" then
			local lane,pos=C.pad(pr.post)
			table.insert(songs,{lane=lane,pos=pos,range=.13,rate=if level>1 then .16 else .1,sleep=0,cap=.5})
		end
	end
	if #songs==0 then return end
	for _,e in ipairs(s.enemies) do
		if e.hp>0 then
			local foe=C.enemy[e.kind]
			local rate,sleep,dream,cap=0,0,nil,0
			for _,song in ipairs(songs) do
				if (e.lane==song.lane or song.both) and math.abs(e.pos-song.pos)<=song.range and (not foe.flying or song.air) then
					rate=math.max(rate,song.rate)
					cap=math.max(cap,song.cap)
					if song.sleep>sleep then sleep=song.sleep end
					dream=dream or song.dream
				end
			end
			if foe.sleepless then cap=math.min(cap,.7) end
			local awake=(e.asleep or 0)<=s.now
			if rate>0 and awake and (e.wakeful or 0)<=s.now then
				e.drowsy=math.min(cap,(e.drowsy or 0)+rate*dt)
				if e.drowsy>=1 and sleep>0 then
					e.asleep=s.now+sleep
					e.wakeful=e.asleep+3
					e.drowsy=0
					e.dream=dream
					s.naps=(s.naps or 0)+1
				end
			elseif rate==0 or not awake then
				e.drowsy=math.max(0,(e.drowsy or 0)-.35*dt)
			end
		end
	end
end

-- Wishing Star: extra crowns for every foe defeated.
local function wish(pr)
	local charm,level,style=gear(pr,"charm")
	if charm~="wish" then return 0 end
	return if style=="focus" then 3 elseif level>1 then 2 else 1
end
-- A princess's crowns at the end of a wave: her charm's bonus and her Fairy Fountains'
-- income. Fountains whose owner has left pay everyone.
local function payWave(s,pr)
	local charm,level,style=gear(pr,"charm")
	local bonus=0
	if charm=="mirror" and s.waveLeak<=(if style=="reach" then 1 else 0) then bonus=10+(if level>1 then 5 else 0)+(if style=="focus" then 7 else 0)
	elseif charm=="wish" and style=="reach" then bonus=10 end
	local income=0
	for _,t in pairs(s.towers) do
		if t.kind=="fountain" and (t.owner==pr.key or canManage(s,t,pr.key)) then income+=stats(t).income end
	end
	pr.lastWaveBonus=bonus
	pr.lastIncome=income
	pr.crowns+=25+bonus+income+(crown(pr).waveCrowns or 0)
end

-- Endless Night: carry on after winning the campaign, with the gate repaired. Any princess
-- still in the battle can start it; it ends when the gate falls or the last one leaves.
function M.goEndless(s,key)
	if s.phase~="won" or not me(s,key) then return false,"Win the battle first to start Endless Night." end
	s.endless=true
	s.gate=s.maxGate
	s.enemies={}
	s.charges={}
	s.phase="build"
	s.buildUntil=s.now+16
	for _,pr in ipairs(present(s)) do payWave(s,pr) end
	return true
end

function M.tick(s,dt)
	-- A bounded fixed-step server tick; timestamps are never client-provided.
	if s.phase=="won" or s.phase=="lost" then return end
	dt=math.clamp(dt,0,.2)
	s.now+=dt
	if s.phase=="build" then
		if s.now>=s.buildUntil then launch(s) end
		return
	end
	if s.phase~="wave" then return end
	while s.queue[s.spawnIndex] and s.waveStart+s.queue[s.spawnIndex].time<=s.now do
		local n=s.queue[s.spawnIndex]
		spawn(s,n.kind,n.lane,0)
		s.spawnIndex+=1
	end
	for pad=1,C.padCount do
		local tower=s.towers[pad]
		if tower and tower.ready<=s.now then attack(s,pad,tower) end
	end
	squads(s,dt)
	charges(s,dt)
	lullabies(s,dt)
	-- Ember's burn.
	for _,e in ipairs(s.enemies) do
		if (e.burnUntil or 0)>s.now and e.hp>0 then e.hp-=(e.burnDps or 0)*dt end
	end
	-- Mirror Healers mend nearby foes.
	for _,h in ipairs(s.enemies) do
		if h.hp>0 and C.enemy[h.kind].healer and (h.asleep or 0)<=s.now then
			for _,e in ipairs(s.enemies) do
				if e~=h and e.hp>0 and e.lane==h.lane and math.abs(e.pos-h.pos)<=.07 then e.hp=math.min(e.maxHp,e.hp+6*dt) end
			end
		end
	end
	local copies={}
	local splits={}
	local team=present(s)
	for i=#s.enemies,1,-1 do
		local e=s.enemies[i]
		if e.hp<=0 then
			-- Every princess earns the bounty.
			for _,pr in ipairs(team) do pr.crowns+=C.enemy[e.kind].bounty+wish(pr) end
			-- A Gumdrop Mama pops into Gumdrop Babies where she stood.
			local split=C.enemy[e.kind].split
			if split then table.insert(splits,{kind=split.kind,n=split.n,lane=e.lane,pos=e.pos}) end
			table.remove(s.enemies,i)
		else
			if e.kind=="witch" and not e.copied and (e.copyAt or e.pos>=.30) then
				if not e.copyAt then e.copyAt=s.now+(if anyNode(s,"watch") then 8 else 4)
				elseif s.now>=e.copyAt then
					e.copied=true
					s.clones+=1
					table.insert(copies,{lane=3-e.lane,pos=math.max(.1,e.pos-.12)})
				end
			end
			local flying=C.enemy[e.kind].flying
			local modifier=if e.blockedBy then 0
				elseif flying then 1
				elseif e.root>s.now then 0 elseif e.frozen>s.now then .44 elseif (e.deepSlow or 0)>s.now then .56 elseif e.slow>s.now then .68 else 1
			if (e.asleep or 0)>s.now then modifier=0 else modifier*=1-.6*(e.drowsy or 0) end
			e.pos+=C.enemy[e.kind].speed*dt*modifier
			if e.pos>=1 then
				local loss=if e.kind=="witch" then 5 elseif e.kind=="echo" or e.kind=="ogre" then 2 else 1
				s.waveLeak+=loss
				s.losses+=loss
				s.gate=math.max(0,s.gate-loss)
				table.remove(s.enemies,i)
			end
		end
	end
	for _,x in ipairs(copies) do spawn(s,"echo",x.lane,x.pos) end
	for _,x in ipairs(splits) do
		for k=1,x.n do spawn(s,x.kind,x.lane,math.max(0,x.pos-(k-1)*.012)) end
	end
	if s.gate==0 then s.phase="lost"; return end
	if s.spawnIndex>#s.queue and #s.enemies==0 then
		s.cleared=s.wave
		s.charges={}
		if s.wave==#C.waves and not s.endless then
			s.phase="won"
		else
			for _,pr in ipairs(team) do payWave(s,pr) end
			s.phase="build"
			s.buildUntil=s.now+(if s.auto then C.autoBreak else 16)
		end
	end
end

-- What one princess sees: the shared battle, with her own crowns, post and powers.
function M.view(s,key)
	key=key or s.host
	local pr=s.princesses[key]
	local eview,tview,sview,cview={},{},{},{}
	local alarm=nil
	local boss=nil
	for _,e in ipairs(s.enemies) do
		local show=revealed(s,e)
		local status=if (e.asleep or 0)>s.now then "sleep" elseif e.root>s.now then "root" elseif e.frozen>s.now then "frost"
			elseif (e.burnUntil or 0)>s.now then "burn" elseif e.slow>s.now then "slow" elseif (e.drowsy or 0)>=.2 then "drowsy" else nil
		table.insert(eview,{id=e.id,kind=if show then e.kind else "foot",lane=e.lane,pos=e.pos,
			hp=if show then e.hp/e.maxHp else 1,hidden=not show,flash=e.flash>s.now,
			slow=status~=nil,status=status,held=e.blockedBy~=nil})
		if not e.copied and e.copyAt then alarm={lane=3-e.lane,seconds=math.max(0,math.ceil(e.copyAt-s.now))} end
		if e.kind=="witch" then
			boss={hp=math.max(0,e.hp),maxHp=e.maxHp,lane=e.lane,copyIn=if not e.copied and e.copyAt then math.max(0,math.ceil(e.copyAt-s.now)) else nil}
		end
	end
	-- String keys avoid sparse numeric-key table serialization.
	for i,t in pairs(s.towers) do
		local by=owner(s,t)
		tview[tostring(i)]={kind=t.kind,tier=t.tier or 1,path=t.path,flash=t.flash>s.now,target=t.target,mode=t.mode or "first",
			mine=canManage(s,t,key),owner=if by and t.owner~=key then by.name else nil}
	end
	for i,sq in pairs(s.squads) do
		local knights={}
		for k,kn in ipairs(sq.knights) do knights[k]=if kn.hp>0 then kn.hp/kn.maxHp else 0 end
		sview[tostring(i)]={lane=sq.lane,rally=sq.rally,knights=knights,held=sq.held or 0}
	end
	for _,c in ipairs(s.charges) do table.insert(cview,{id=c.id,lane=c.lane,pos=c.pos}) end
	-- The others in the battle, for the HUD.
	local team={}
	for _,k in ipairs(s.order) do
		local other=s.princesses[k]
		if not other.left then table.insert(team,{name=other.name,crowns=other.crowns,post=other.post,me=k==key}) end
	end
	local dress,dressLevel=gear(pr,"dress")
	local lingerPost=if dress=="wanderweave" and pr.lastPost~=pr.post and (s.now-pr.enteredPost)<(if dressLevel>1 then 7 else 5) then pr.lastPost else nil
	local shoes,_,shoeStyle=gear(pr,"shoes")
	local bootsSettled=shoes=="boots" and (s.now-pr.enteredPost)>=(if shoeStyle=="focus" then 1.2 else 3)
	local pulseActive=pr.pulse~=nil and pr.pulse.untilTime>s.now
	local waveTotal=if s.queue then #s.queue else 0
	local waveRemaining=if s.phase=="wave" and s.queue then math.max(0,waveTotal-s.spawnIndex+1)+#s.enemies else 0
	-- A princess who left sees her battle as over.
	local phase=if pr.left and live(s) then "lost" else s.phase
	return {phase=phase,endless=s.endless==true,left=pr.left==true,wave=s.wave,cleared=s.cleared,gate=s.gate,maxGate=s.maxGate,crowns=pr.crowns,post=pr.post,
		team=team,alarm=alarm,boss=boss,enemies=eview,towers=tview,squads=sview,charges=cview,move=math.max(0,pr.moveReady-s.now),
		cast=math.max(0,pr.castReady-s.now),radius=castRadius(pr),
		pulse=if pulseActive then pr.pulse.kind else nil,
		pulsePost=if pulseActive then pr.pulse.post else nil,
		lingerPost=lingerPost,bootsSettled=bootsSettled,bootsReach=bootsSettled and shoeStyle=="reach",
		lastWaveBonus=pr.lastWaveBonus,lastIncome=pr.lastIncome,waveRemaining=waveRemaining,waveTotal=waveTotal,
		chapter=C.chapterOf(math.max(1,s.wave)),speed=s.speed,auto=s.auto,earlyCrowns=s.earlyCrowns,
		canCall=s.phase=="build" or (s.phase=="wave" and s.spawnIndex>#s.queue and (s.endless==true or s.wave<#C.waves)),
		callBonus=if s.phase=="build" then math.max(0,math.ceil(s.buildUntil-s.now)) else C.earlyCallBonus,
		preview=if s.endless or s.wave<#C.waves then C.waveCounts(s.wave+1) else nil,
		breakTime=if s.phase=="build" then math.max(0,math.ceil(s.buildUntil-s.now)) else 0}
end
return M
