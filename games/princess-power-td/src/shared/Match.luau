--!nonstrict
-- Server-authoritative match rules. Lanes are 0..1 progress lines; pads, ranges and
-- troop rally points are positions along them. The client only renders M.view.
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
local function crown(s) return C.heroes[s.profile.hero] end
function M.new(profile, seed)
	local p=P.normalize(profile)
	local maxGate=if p.nodes.bastion then 15 else 12
	return {
		profile=p, phase="first", wave=0, cleared=0, now=0,
		rng=(seed or 140)%2147483646+1, nextId=0, enemies={}, towers={}, squads={}, charges={},
		crowns=112+(C.heroes[p.hero].startCrowns or 0), gate=maxGate, maxGate=maxGate, post=2, lastPost=2, speed=1, auto=false, earlyCrowns=0,
		castReady=0, moveReady=0, enteredPost=0, waveLeak=0, lastWaveBonus=0, lastIncome=0,
		prettyHits=0, clones=0, losses=0,
	}
end
local function gear(s,slot)
	local id=s.profile.equip[slot]
	local g=s.profile.gear[id]
	if not g then return nil,0,nil end
	return id,g.level,g.style
end
local function stats(t) return C.towerStats(t.kind,t.tier,t.path) end
-- Each slot of the wave's mix sends a pack of that foe down one lane, close together.
local function rollWave(s,row)
	local out={}
	local firstLane=pick(s,2)
	for i=1,row.n do
		local kind=row.mix[(i-1)%#row.mix+1]
		if s.wave>=3 and i>2 and i<row.n and pick(s,5)==1 then kind=row.mix[pick(s,#row.mix)] end
		if s.wave==#C.waves and i==4 then kind="witch" end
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
	local row=C.waves[s.wave]
	s.phase="wave"
	s.queue=rollWave(s,row)
	s.spawnIndex=1
	s.waveStart=s.now
	s.waveLeak=0
	s.lastWaveBonus=0
	s.lastIncome=0
end
-- Start the next wave now. In the break, every second skipped pays a crown; during a
-- wave, once all its foes are on the road, calling the next one early pays a bonus.
function M.startWave(s)
	if s.phase=="build" then
		local bonus=math.max(0,math.ceil(s.buildUntil-s.now))
		s.crowns+=bonus
		s.earlyCrowns=bonus
		launch(s)
		return true
	end
	if s.phase=="wave" and s.spawnIndex>#s.queue and s.wave<#C.waves then
		s.crowns+=C.earlyCallBonus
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
local function squadSize(s,st) return st.knights+(if s.profile.nodes.captains then 1 else 0) end
local function makeSquad(s,pad)
	local t=s.towers[pad]
	local st=stats(t)
	local lane,pos=C.pad(pad)
	local sq={lane=lane,rally=pos,knights={}}
	local hp=st.knightHp*(crown(s).troops or 1)
	for i=1,squadSize(s,st) do sq.knights[i]={hp=hp,maxHp=hp,back=0} end
	s.squads[pad]=sq
end
local function refreshSquad(s,pad)
	local sq=s.squads[pad]
	if not sq then return end
	local st=stats(s.towers[pad])
	local hp=st.knightHp*(crown(s).troops or 1)
	for i=1,squadSize(s,st) do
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
function M.place(s,pad,id)
	if not live(s) then return false,"This run is over." end
	if not validPad(pad) or type(id)~="string" or #id>20 or not C.towers[id] then return false,"Pick a rose pad and a tower." end
	if s.towers[pad] then return false,"There's already a tower on that rose pad." end
	local def=C.towers[id]
	if def.unlock and not s.profile.nodes[def.unlock] then return false,"Unlock "..def.name.." in the Royal Workshop." end
	if not table.find(s.profile.loadout,id) then return false,"Add the "..def.name.." to your towers at the War Table first." end
	local count=0
	for _,t in pairs(s.towers) do if t.kind==id then count+=1 end end
	if count>=def.limit then return false,"You can place up to "..def.limit.." "..def.name.."s." end
	if s.crowns<def.cost then return false,"You need "..(def.cost-s.crowns).." more crowns for a "..def.name.."." end
	s.crowns-=def.cost
	s.towers[pad]={kind=id,tier=1,ready=s.now,flash=-1,target=0,mode="first"}
	if def.knights then makeSquad(s,pad) end
	if def.charge then s.towers[pad].nextCharge=s.now+3 end
	if s.phase=="first" then launch(s) end
	return true
end
function M.upgrade(s,pad,path)
	if not live(s) then return false,"This run is over." end
	if not validPad(pad) then return false,"Pick a rose pad." end
	local t=s.towers[pad]
	if not t then return false,"There's no tower on that rose pad." end
	local tier=t.tier or 1
	if tier>=3 then return false,"That tower is fully upgraded." end
	if tier==2 and path~="a" and path~="b" then return false,"Pick one of the two upgrades." end
	local cost=C.towers[t.kind].upgrade[tier]
	if s.crowns<cost then return false,"You need "..(cost-s.crowns).." more crowns to upgrade." end
	s.crowns-=cost
	t.tier=tier+1
	if t.tier==3 then t.path=path end
	refreshSquad(s,pad)
	return true
end
function M.sell(s,pad)
	if not live(s) then return false,"This run is over." end
	if not validPad(pad) then return false,"Pick a rose pad." end
	local t=s.towers[pad]
	if not t then return false,"There's no tower on that rose pad." end
	s.crowns+=C.sellRefund(t.kind,t.tier)
	s.towers[pad]=nil
	if s.squads[pad] then release(s,pad); s.squads[pad]=nil end
	return true
end

-- The princess ---------------------------------------------------------------------
function M.move(s,pad)
	if not live(s) or not validPad(pad) then return false,"Pick a rose pad." end
	if pad==s.post then return false,"You're already on that rose pad." end
	if s.now<s.moveReady then return false,"You're still walking there." end
	local id,level,style=gear(s,"shoes")
	local relief=if id=="glass" then 2+(if level>1 then 1 else 0)+(if style=="reach" then 1 else 0) else 0
	s.moveReady=s.now+math.max(1.6,C.heroes[s.profile.hero].move-relief)
	s.lastPost=s.post
	s.post=pad
	s.enteredPost=s.now
	return true
end
-- In the 3D castle the princess walks between posts; travel time replaces the
-- move cooldown, so arriving at a pad makes it her post at once.
function M.arrive(s,pad)
	if not live(s) or not validPad(pad) then return false,"Pick a rose pad." end
	if pad==s.post then return false,"You're already on that rose pad." end
	s.lastPost=s.post
	s.post=pad
	s.enteredPost=s.now
	return true
end
function M.cast(s,pad)
	if s.phase~="wave" or pad~=s.post then return false,"Cast your tiara during a wave, standing on a rose pad." end
	local id,level,style=gear(s,"tiara")
	if not id then return false,"Equip a tiara with a power at the Tiara Vanity." end
	if s.now<s.castReady then return false,"Your tiara is still recharging." end
	local lane,pos=C.pad(pad)
	local radius=(if style=="reach" then .27 else .19)+(crown(s).reach or 0)
	local targets={}
	for _,e in ipairs(s.enemies) do
		if e.lane==lane and math.abs(e.pos-pos)<=radius then table.insert(targets,e) end
	end
	if #targets==0 then return false,"No foes are close enough yet. Wait until they reach the glowing stretch of road." end
	s.castReady=s.now+20-(crown(s).recharge or 0)-(if style=="focus" then 5 else 0)
	local duration=(if id=="frost" then 5 else 3)+C.heroes[s.profile.hero].cast+(if level>1 then (if id=="frost" then 1 else .6) else 0)
	for _,e in ipairs(targets) do
		if id=="frost" then e.frozen=math.max(e.frozen,s.now+duration)
		else e.root=math.max(e.root,s.now+duration) end
	end
	local shoe,_,shoeStyle=gear(s,"shoes")
	if shoe=="glass" and shoeStyle=="focus" then s.moveReady=s.now end
	s.pulse={post=pad,untilTime=s.now+.65,kind=id}
	return true
end

-- Combat ---------------------------------------------------------------------------
local function spawn(s,kind,lane,pos)
	local def=C.enemy[kind]
	s.nextId+=1
	local scale=C.hpScale(s.wave)
	local hp=math.ceil(def.hp*scale)
	local e={id=s.nextId,kind=kind,lane=lane,pos=pos,hp=hp,maxHp=hp,root=0,slow=0,deepSlow=0,frozen=0,flash=-1,copied=false}
	table.insert(s.enemies,e)
	return e
end
local function revealed(s,e)
	local def=C.enemy[e.kind]
	if not def.concealed or e.pos>=.52 then return true end
	local charm,level,style=gear(s,"charm")
	local lane,pos=C.pad(s.post)
	return charm=="lantern" and e.lane==lane and math.abs(e.pos-pos)<=(if style=="reach" then .43 elseif level>1 then .34 else .26)
end
local function postAura(s,pad,id,level,style)
	local lane,pos=C.pad(pad)
	local pl,pp=C.pad(s.post)
	local reach=if style=="reach" then .28 else .13
	if lane==pl and math.abs(pos-pp)<=reach then return true end
	if id=="wanderweave" and (s.now-s.enteredPost)<(if level>1 then 7 else 5) then
		local ll,lp=C.pad(s.lastPost)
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
	local function better(e,b)
		if mode=="last" then return e.pos<b.pos
		elseif mode=="strong" then return e.hp>b.hp or (e.hp==b.hp and e.pos>b.pos)
		elseif mode=="close" then return math.abs(e.pos-pos)<math.abs(b.pos-pos)
		else return e.pos>b.pos end
	end
	for _,e in ipairs(s.enemies) do
		if e.hp>0 and (e.lane==lane or both) and math.abs(e.pos-pos)<=st.range and (def.reveal or revealed(s,e)) and canHit(def,e) then
			table.insert(candidates,e)
			local foe=C.enemy[e.kind]
			local priority=def.airFirst and (foe.flying or foe.unblockable)
			local bestPriority=best and def.airFirst and (C.enemy[best.kind].flying or C.enemy[best.kind].unblockable)
			if not best or (priority and not bestPriority) or (priority==bestPriority and better(e,best)) then best=e end
		end
	end
	if not best then return end
	local dress,level,style=gear(s,"dress")
	local near=postAura(s,pad,dress,level,style)
	local pl,pp=C.pad(s.post)
	local speed,might=bellBoost(s,pad)
	local nearPost=lane==pl and math.abs(pos-pp)<=.13
	local interval=st.interval*speed*(if nearPost then crown(s).aura else 1)
	local shoes,shoeLevel,shoeStyle=gear(s,"shoes")
	if shoes=="boots" and s.now-s.enteredPost>=(if shoeStyle=="focus" then 1.2 else 3) and (pad==s.post or (shoeStyle=="reach" and lane==pl and math.abs(pos-pp)<=.24)) then
		interval*=if shoeLevel>1 then .72 else .8
	end
	local power=might*(if def.family=="damage" and s.profile.nodes.rosesteel then 1.1 else 1)*(if nearPost then crown(s).damage or 1 else 1)
	t.ready=s.now+interval
	t.flash=s.now+.25
	t.target=best.id
	local function damage(e,amount)
		local charm,_,charmStyle=gear(s,"charm")
		if charm=="lantern" and charmStyle=="focus" and C.enemy[e.kind].concealed and revealed(s,e) and e.pos<.52 then amount*=1.25 end
		e.hp-=amount*power
		e.flash=s.now+.22
		s.prettyHits+=1
	end
	if t.kind=="mage" or t.kind=="starfall" then
		local splash=st.splashBase+(if t.kind=="mage" and dress=="starlight" and near then .035+(if level>1 then .018 else 0)+(if style=="focus" then .03 else 0) else 0)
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
		local stall=if (dress=="roseguard" or dress=="wanderweave") and near then .5+(if level>1 then .2 else 0)+(if style=="focus" then .45 else 0) else 0
		local slowUntil=s.now+st.slowBase+stall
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
		local stall=if (dress=="roseguard" or dress=="wanderweave") and near then .5+(if level>1 then .2 else 0)+(if style=="focus" then .45 else 0) else 0
		table.sort(candidates,function(a,b) return a.pos>b.pos end)
		for idx=1,math.min(st.targets,#candidates) do
			local e=if idx==1 then best else candidates[idx]
			damage(e,st.damage)
			e.root=math.max(e.root,s.now+st.rootBase+stall)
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

-- Knights hold foes at their rally point; foes fight back.
local function squads(s,dt)
	local healers={}
	for pad,t in pairs(s.towers) do
		if t.kind=="fountain" then table.insert(healers,{pad=pad,st=stats(t)}) end
	end
	for pad,sq in pairs(s.squads) do
		local st=stats(s.towers[pad])
		local alive={}
		for _,k in ipairs(sq.knights) do
			if k.hp<=0 and k.back>0 and s.now>=k.back then k.hp=k.maxHp; k.back=0 end
			if k.hp>0 then
				local heal=(st.knightHeal or 0)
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
			front.hp-=#alive*st.knightDamage*(crown(s).troops or 1)*dt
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
				e.hp-=c.damage*(if C.enemy[e.kind].armored and not c.pierce then .6 else 1)
				e.flash=s.now+.22
				s.prettyHits+=1
			end
		end
		if c.hits<=0 or c.pos<=0 then table.remove(s.charges,i) end
	end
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
	-- Mirror Healers mend nearby foes.
	for _,h in ipairs(s.enemies) do
		if h.hp>0 and C.enemy[h.kind].healer then
			for _,e in ipairs(s.enemies) do
				if e~=h and e.hp>0 and e.lane==h.lane and math.abs(e.pos-h.pos)<=.07 then e.hp=math.min(e.maxHp,e.hp+6*dt) end
			end
		end
	end
	local copies={}
	for i=#s.enemies,1,-1 do
		local e=s.enemies[i]
		if e.hp<=0 then
			s.crowns+=C.enemy[e.kind].bounty
			table.remove(s.enemies,i)
		else
			if e.kind=="witch" and not e.copied and (e.copyAt or e.pos>=.30) then
				if not e.copyAt then e.copyAt=s.now+(if s.profile.nodes.watch then 8 else 4)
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
	if s.gate==0 then s.phase="lost"; return end
	if s.spawnIndex>#s.queue and #s.enemies==0 then
		s.cleared=s.wave
		s.charges={}
		if s.wave==#C.waves then
			s.phase="won"
		else
			local charm,level,style=gear(s,"charm")
			local bonus=if charm=="mirror" and s.waveLeak<=(if style=="reach" then 1 else 0) then 10+(if level>1 then 5 else 0)+(if style=="focus" then 7 else 0) else 0
			local income=0
			for _,t in pairs(s.towers) do if t.kind=="fountain" then income+=stats(t).income end end
			s.lastWaveBonus=bonus
			s.lastIncome=income
			s.crowns+=25+bonus+income+(crown(s).waveCrowns or 0)
			s.phase="build"
			s.buildUntil=s.now+(if s.auto then C.autoBreak else 16)
		end
	end
end

function M.view(s)
	local eview,tview,sview,cview={},{},{},{}
	local alarm=nil
	local boss=nil
	for _,e in ipairs(s.enemies) do
		local show=revealed(s,e)
		local status=if e.root>s.now then "root" elseif e.frozen>s.now then "frost" elseif e.slow>s.now then "slow" else nil
		table.insert(eview,{id=e.id,kind=if show then e.kind else "foot",lane=e.lane,pos=e.pos,
			hp=if show then e.hp/e.maxHp else 1,hidden=not show,flash=e.flash>s.now,
			slow=status~=nil,status=status,held=e.blockedBy~=nil})
		if not e.copied and e.copyAt then alarm={lane=3-e.lane,seconds=math.max(0,math.ceil(e.copyAt-s.now))} end
		if e.kind=="witch" then
			boss={hp=math.max(0,e.hp),maxHp=e.maxHp,lane=e.lane,copyIn=if not e.copied and e.copyAt then math.max(0,math.ceil(e.copyAt-s.now)) else nil}
		end
	end
	-- String keys avoid sparse numeric-key table serialization.
	for i,t in pairs(s.towers) do tview[tostring(i)]={kind=t.kind,tier=t.tier or 1,path=t.path,flash=t.flash>s.now,target=t.target,mode=t.mode or "first"} end
	for i,sq in pairs(s.squads) do
		local knights={}
		for k,kn in ipairs(sq.knights) do knights[k]=if kn.hp>0 then kn.hp/kn.maxHp else 0 end
		sview[tostring(i)]={lane=sq.lane,rally=sq.rally,knights=knights,held=sq.held or 0}
	end
	for _,c in ipairs(s.charges) do table.insert(cview,{id=c.id,lane=c.lane,pos=c.pos}) end
	local _,_,style=gear(s,"tiara")
	local dress,dressLevel=gear(s,"dress")
	local lingerPost=if dress=="wanderweave" and s.lastPost~=s.post and (s.now-s.enteredPost)<(if dressLevel>1 then 7 else 5) then s.lastPost else nil
	local shoes,_,shoeStyle=gear(s,"shoes")
	local bootsSettled=shoes=="boots" and (s.now-s.enteredPost)>=(if shoeStyle=="focus" then 1.2 else 3)
	local pulseActive=s.pulse~=nil and s.pulse.untilTime>s.now
	local waveTotal=if s.queue then #s.queue else 0
	local waveRemaining=if s.phase=="wave" and s.queue then math.max(0,waveTotal-s.spawnIndex+1)+#s.enemies else 0
	return {phase=s.phase,wave=s.wave,cleared=s.cleared,gate=s.gate,maxGate=s.maxGate,crowns=s.crowns,post=s.post,
		alarm=alarm,boss=boss,enemies=eview,towers=tview,squads=sview,charges=cview,move=math.max(0,s.moveReady-s.now),
		cast=math.max(0,s.castReady-s.now),radius=(if style=="reach" then .27 else .19)+(crown(s).reach or 0),
		pulse=if pulseActive then s.pulse.kind else nil,
		pulsePost=if pulseActive then s.pulse.post else nil,
		lingerPost=lingerPost,bootsSettled=bootsSettled,bootsReach=bootsSettled and shoeStyle=="reach",
		lastWaveBonus=s.lastWaveBonus,lastIncome=s.lastIncome,waveRemaining=waveRemaining,waveTotal=waveTotal,
		chapter=C.chapterOf(math.max(1,s.wave)),speed=s.speed,auto=s.auto,earlyCrowns=s.earlyCrowns,
		canCall=s.phase=="build" or (s.phase=="wave" and s.spawnIndex>#s.queue and s.wave<#C.waves),
		callBonus=if s.phase=="build" then math.max(0,math.ceil(s.buildUntil-s.now)) else C.earlyCallBonus,
		preview=if s.wave<#C.waves then C.waveCounts(s.wave+1) else nil,
		breakTime=if s.phase=="build" then math.max(0,math.ceil(s.buildUntil-s.now)) else 0}
end
return M
