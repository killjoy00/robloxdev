--!nonstrict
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
function M.new(profile, seed)
	local p=P.normalize(profile)
	local maxGate=if p.nodes.bastion then 15 else 12
	return {
		profile=p, phase="first", wave=0, cleared=0, now=0,
		rng=(seed or 140)%2147483646+1, nextId=0, enemies={}, towers={},
		crowns=112, gate=maxGate, maxGate=maxGate, post=2, lastPost=2,
		castReady=0, moveReady=0, enteredPost=0, waveLeak=0, lastWaveBonus=0,
		prettyHits=0, clones=0, losses=0,
	}
end
local function gear(s,slot)
	local id=s.profile.equip[slot]
	local g=s.profile.gear[id]
	if not g then return nil,0,nil end
	return id,g.level,g.style
end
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
		table.insert(out,{lane=lane,kind=kind,time=(i-1)*row.gap})
	end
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
end
function M.startWave(s)
	if s.phase~="build" then return false,"The next wave is not ready." end
	launch(s)
	return true
end
function M.place(s,pad,id)
	if s.phase~="first" and s.phase~="wave" and s.phase~="build" then return false,"This run is over." end
	if not validPad(pad) or type(id)~="string" or #id>20 or not C.towers[id] then return false,"Choose a marked post and tower." end
	if s.towers[pad] then return false,"There is already a tower at that post." end
	local tower=C.towers[id]
	if tower.unlock and not s.profile.nodes[tower.unlock] then return false,"Unlock Glass Guard in the Workshop." end
	if s.crowns<tower.cost then return false,"Not enough crowns." end
	s.crowns-=tower.cost
	s.towers[pad]={kind=id,tier=1,ready=s.now,flash=-1,target=0}
	if s.phase=="first" then launch(s) end
	return true
end
function M.upgrade(s,pad)
	if s.phase~="first" and s.phase~="wave" and s.phase~="build" then return false,"This run is over." end
	if not validPad(pad) then return false,"Choose a marked post." end
	local t=s.towers[pad]
	if not t then return false,"No tower at that post." end
	if (t.tier or 1)>=2 then return false,"That tower is already at max tier." end
	local def=C.towers[t.kind]
	if s.crowns<def.upgradeCost then return false,"Not enough crowns to upgrade." end
	s.crowns-=def.upgradeCost
	t.tier=2
	return true
end
function M.sell(s,pad)
	if s.phase~="first" and s.phase~="wave" and s.phase~="build" then return false,"This run is over." end
	if not validPad(pad) then return false,"Choose a marked post." end
	local t=s.towers[pad]
	if not t then return false,"No tower at that post." end
	s.crowns+=C.sellRefund(t.kind,t.tier)
	s.towers[pad]=nil
	return true
end
function M.move(s,pad)
	if (s.phase~="first" and s.phase~="wave" and s.phase~="build") or not validPad(pad) then return false,"Choose a marked post." end
	if pad==s.post then return false,"Already at that post." end
	if s.now<s.moveReady then return false,"Your princess is still moving." end
	local id,level,style=gear(s,"shoes")
	local relief=if id=="glass" then 2+(if level>1 then 1 else 0)+(if style=="reach" then 1 else 0) else 0
	s.moveReady=s.now+math.max(1.6,C.heroes[s.profile.hero].move-relief)
	s.lastPost=s.post
	s.post=pad
	s.enteredPost=s.now
	return true
end
function M.cast(s,pad)
	if s.phase~="wave" or pad~=s.post then return false,"Cast at your princess's post during a wave." end
	local id,level,style=gear(s,"tiara")
	if not id then return false,"Equip a powered tiara in the Wardrobe." end
	if s.now<s.castReady then return false,"Your tiara is recharging." end
	local lane,pos=C.pad(pad)
	local radius=if style=="reach" then .27 else .19
	local targets={}
	for _,e in ipairs(s.enemies) do
		if e.lane==lane and math.abs(e.pos-pos)<=radius then table.insert(targets,e) end
	end
	if #targets==0 then return false,"Wait for foes to enter the marked cast area." end
	s.castReady=s.now+20-(if s.profile.hero=="Lumi" then 3 else 0)-(if style=="focus" then 5 else 0)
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
local function spawn(s,kind,lane,pos)
	local def=C.enemy[kind]
	s.nextId+=1
	local scale=1+math.max(0,s.wave-2)*.035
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
local function attack(s,pad,t)
	local lane,pos=C.pad(pad)
	local stats=C.towerStats(t.kind,t.tier)
	local best=nil
	local candidates=nil
	if t.kind=="hedge" and stats.targets>1 then candidates={} end
	for _,e in ipairs(s.enemies) do
		if e.hp>0 and e.lane==lane and math.abs(e.pos-pos)<=stats.range and revealed(s,e) then
			if not best or e.pos>best.pos then best=e end
			if candidates then table.insert(candidates,e) end
		end
	end
	if not best then return end
	local dress,level,style=gear(s,"dress")
	local near=postAura(s,pad,dress,level,style)
	local pl,pp=C.pad(s.post)
	local interval=stats.interval * (if lane==pl and math.abs(pos-pp)<=.13 then C.heroes[s.profile.hero].aura else 1)
	local shoes,shoeLevel,shoeStyle=gear(s,"shoes")
	if shoes=="boots" and s.now-s.enteredPost>=(if shoeStyle=="focus" then 1.2 else 3) and (pad==s.post or (shoeStyle=="reach" and lane==pl and math.abs(pos-pp)<=.24)) then
		interval*=if shoeLevel>1 then .72 else .8
	end
	t.ready=s.now+interval
	t.flash=s.now+.25
	t.target=best.id
	local function damage(e,amount)
		local charm,_,charmStyle=gear(s,"charm")
		if charm=="lantern" and charmStyle=="focus" and C.enemy[e.kind].concealed and revealed(s,e) and e.pos<.52 then amount*=1.25 end
		e.hp-=amount
		e.flash=s.now+.22
		s.prettyHits+=1
	end
	if t.kind=="mage" then
		local splash=stats.splashBase+(if dress=="starlight" and near then .035+(if level>1 then .018 else 0)+(if style=="focus" then .03 else 0) else 0)
		for _,e in ipairs(s.enemies) do
			if e.hp>0 and e.lane==lane and math.abs(e.pos-best.pos)<=splash and revealed(s,e) then damage(e,stats.damage) end
		end
	elseif t.kind=="hedge" then
		local stall=if (dress=="roseguard" or dress=="wanderweave") and near then .5+(if level>1 then .2 else 0)+(if style=="focus" then .45 else 0) else 0
		local slowUntil=s.now+stats.slowBase+stall
		local hitList={best}
		if candidates and #candidates>1 then
			table.sort(candidates,function(a,b) return a.pos>b.pos end)
			hitList={}
			for idx=1,math.min(stats.targets,#candidates) do table.insert(hitList,candidates[idx]) end
		end
		for _,e in ipairs(hitList) do
			damage(e,stats.damage)
			e.slow=math.max(e.slow,slowUntil)
			if stats.slowFactor<.68 then e.deepSlow=math.max(e.deepSlow or 0,slowUntil) end
		end
	else
		damage(best,stats.damage*(if t.kind=="archer" and C.enemy[best.kind].armored then stats.armorMult else 1))
		local stall=if (dress=="roseguard" or dress=="wanderweave") and near then .5+(if level>1 then .2 else 0)+(if style=="focus" then .45 else 0) else 0
		if t.kind=="guard" then best.root=math.max(best.root,s.now+stats.rootBase+stall) end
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
			local modifier=if e.root>s.now then 0 elseif e.frozen>s.now then .44 elseif (e.deepSlow or 0)>s.now then .56 elseif e.slow>s.now then .68 else 1
			e.pos+=C.enemy[e.kind].speed*dt*modifier
			if e.pos>=1 then
				local loss=if e.kind=="witch" then 5 elseif e.kind=="echo" then 2 else 1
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
		if s.wave==#C.waves then
			s.phase="won"
		else
			local charm,level,style=gear(s,"charm")
			local bonus=if charm=="mirror" and s.waveLeak<=(if style=="reach" then 1 else 0) then 10+(if level>1 then 5 else 0)+(if style=="focus" then 7 else 0) else 0
			s.lastWaveBonus=bonus
			s.crowns+=25+bonus
			s.phase="build"
			s.buildUntil=s.now+16
		end
	end
end
function M.view(s)
	local eview,tview={},{}
	local alarm=nil
	local boss=nil
	for _,e in ipairs(s.enemies) do
		local show=revealed(s,e)
		local status=if e.root>s.now then "root" elseif e.frozen>s.now then "frost" elseif e.slow>s.now then "slow" else nil
		table.insert(eview,{id=e.id,kind=if show then e.kind else "foot",lane=e.lane,pos=e.pos,
			hp=if show then e.hp/e.maxHp else 1,hidden=not show,flash=e.flash>s.now,
			slow=status~=nil,status=status})
		if not e.copied and e.copyAt then alarm={lane=3-e.lane,seconds=math.max(0,math.ceil(e.copyAt-s.now))} end
		if e.kind=="witch" then
			boss={hp=math.max(0,e.hp),maxHp=e.maxHp,lane=e.lane,copyIn=if not e.copied and e.copyAt then math.max(0,math.ceil(e.copyAt-s.now)) else nil}
		end
	end
	-- String keys avoid sparse numeric-key table serialization.
	for i,t in pairs(s.towers) do tview[tostring(i)]={kind=t.kind,tier=t.tier or 1,flash=t.flash>s.now,target=t.target} end
	local _,_,style=gear(s,"tiara")
	local dress,dressLevel=gear(s,"dress")
	local lingerPost=if dress=="wanderweave" and s.lastPost~=s.post and (s.now-s.enteredPost)<(if dressLevel>1 then 7 else 5) then s.lastPost else nil
	local shoes,_,shoeStyle=gear(s,"shoes")
	local bootsSettled=shoes=="boots" and (s.now-s.enteredPost)>=(if shoeStyle=="focus" then 1.2 else 3)
	local pulseActive=s.pulse~=nil and s.pulse.untilTime>s.now
	local waveTotal=if s.queue then #s.queue else 0
	local waveRemaining=if s.phase=="wave" and s.queue then math.max(0,waveTotal-s.spawnIndex+1)+#s.enemies else 0
	return {phase=s.phase,wave=s.wave,cleared=s.cleared,gate=s.gate,maxGate=s.maxGate,crowns=s.crowns,post=s.post,
		alarm=alarm,boss=boss,enemies=eview,towers=tview,move=math.max(0,s.moveReady-s.now),
		cast=math.max(0,s.castReady-s.now),radius=if style=="reach" then .27 else .19,
		pulse=if pulseActive then s.pulse.kind else nil,
		pulsePost=if pulseActive then s.pulse.post else nil,
		lingerPost=lingerPost,bootsSettled=bootsSettled,bootsReach=bootsSettled and shoeStyle=="reach",
		lastWaveBonus=s.lastWaveBonus,waveRemaining=waveRemaining,waveTotal=waveTotal,
		breakTime=if s.phase=="build" then math.max(0,math.ceil(s.buildUntil-s.now)) else 0}
end
return M
