local C=require("../src/shared/Content")
local P=require("../src/shared/Profile")
local M=require("../src/shared/Match")
local function first(hero)
	local p=assert(P.action(nil,"hero",hero))
	return M.new(p,140)
end
local a,b=first("Briar"),first("Lumi")
assert(a.phase=="first" and a.wave==0 and a.crowns==112)
for _,s in ipairs({a,b}) do
	assert(not M.place(s,math.huge,"archer"))
	assert(not M.place(s,0/0,"archer"))
	assert(not M.place(s,2.5,"archer"))
	assert(not M.place(s,2,"fake"))
	assert(not M.place(s,2,"guard"))
	assert(not M.cast(s,2))
	assert(M.move(s,1))
	assert(not M.move(s,5))
	assert(M.place(s,2,"archer") and s.phase=="wave" and s.wave==1 and s.crowns==78)
	assert(not M.place(s,2,"archer"))
	local expected=0
	for _,row in ipairs(C.waveCounts(1)) do expected+=row[2] end
	assert(s.crowns==78 and #s.queue==expected and expected>=C.waves[1].n*2)
	M.tick(s,.1)
	assert(s.enemies[1].lane==1)
	assert(not M.cast(s,5))
	assert(M.cast(s,1))
	assert(not M.cast(s,1))
end
assert(math.abs(a.enemies[1].root-b.enemies[1].root-1)<.001)
assert(a.moveReady>b.moveReady and a.castReady>b.castReady)
for i,x in ipairs(a.queue) do
	local y=b.queue[i]
	assert(x.kind==y.kind and x.lane==y.lane and x.time==y.time)
end
local neutral=assert(P.action(nil,"equip","petal","tiara"))
local c=M.new(neutral,140)
assert(M.place(c,2,"archer") and M.move(c,1))
M.tick(c,.1)
assert(not M.cast(c,1) and c.enemies[1].root==0)
local noSpend=first("Lumi")
assert(M.place(noSpend,2,"mage") and M.place(noSpend,6,"mage"))
assert(not M.place(noSpend,3,"hedge") and noSpend.crowns==16)
local glass=M.new(P.normalize({nodes={guard=true,bastion=true}}),140)
assert(glass.gate==15 and M.place(glass,7,"guard"))

-- Full deterministic campaign runs: a bot builds a plan in order as crowns allow, walks
-- the princess to the busier road, and casts. Plan steps: {pad, tower} or {pad, "up", path}.
local function bot(hero, raw, plan)
	raw.hero=hero
	raw.best=raw.best or #C.waves -- every crown unlocked, so each plays as itself
	local s=M.new(P.normalize(raw),140)
	local at=1
	for _=1,20000 do
		if s.phase=="won" or s.phase=="lost" then break end
		local step=plan[at]
		if step then
			if step[2]=="up" then
				local t=s.towers[step[1]]
				if t and s.crowns>=C.towers[t.kind].upgrade[t.tier] then assert(M.upgrade(s,step[1],step[3])); at+=1 end
			elseif s.crowns>=C.towers[step[2]].cost then assert(M.place(s,step[1],step[2])); at+=1 end
		end
		if s.phase=="wave" then
			local count={0,0}
			for _,e in ipairs(s.enemies) do count[e.lane]+=1 end
			local want=if count[1]>=count[2] then 2 else 6
			if s.post~=want then M.arrive(s,want) end
			M.cast(s,s.post)
		end
		M.tick(s,.1)
	end
	return s
end
local ups={"up"}
-- Mixed: archers, mages and hedges, plus Knight Halls on the outer pads by the gate.
local mixed={{2,"archer"},{6,"archer"},{3,"hedge"},{7,"hedge"},{1,"hedge"},{5,"hedge"},{11,"mage"},{15,"mage"},{12,"knight"},{16,"knight"},
	{2,"up"},{6,"up"},{3,"up"},{7,"up"},{11,"up"},{15,"up"},{4,"archer"},{8,"archer"},{1,"up"},{5,"up"},
	{3,"up","a"},{7,"up","a"},{2,"up","a"},{6,"up","a"},{11,"up","a"},{15,"up","a"},{12,"up"},{16,"up"},
	{10,"mage"},{14,"mage"},{4,"up"},{8,"up"},{10,"up"},{14,"up"},{9,"archer"},{13,"archer"},
	{1,"up","a"},{5,"up","a"},{4,"up","a"},{8,"up","a"},{9,"up"},{13,"up"},{10,"up","a"},{14,"up","a"},{12,"up","a"},{16,"up","a"}}
local damageOnly={{2,"archer"},{6,"archer"},{3,"mage"},{7,"mage"},{1,"archer"},{5,"archer"},{11,"mage"},{15,"mage"},
	{2,"up"},{6,"up"},{3,"up"},{7,"up"},{11,"up"},{15,"up"},{4,"archer"},{8,"archer"},{1,"up"},{5,"up"},
	{3,"up","a"},{7,"up","a"},{2,"up","a"},{6,"up","a"},{11,"up","a"},{15,"up","a"},
	{4,"up"},{8,"up"},{1,"up","b"},{5,"up","b"},{4,"up","b"},{8,"up","b"}}
for _,hero in ipairs(C.heroOrder) do
	local s=bot(hero,{},mixed)
	print(string.format("PTD_FULL_RUN mixed hero=%s result=%s waves=%d hearts=%d elapsed=%.1f",hero,s.phase,s.cleared,s.gate,s.now))
	assert(s.phase=="won" and s.cleared==#C.waves and s.gate>0 and s.prettyHits>0)
	local d=bot(hero,{loadout={"archer","mage"}},damageOnly)
	print(string.format("PTD_FULL_RUN damage-only hero=%s result=%s waves=%d hearts=%d",hero,d.phase,d.cleared,d.gate))
	assert(d.phase=="lost","winning needs more than one tower family")
end
_=ups

-- Isolated fixture: Witch wind-up, copy, and warning exposed to the client.
local function witchScenario(watch)
	local p=P.normalize({nodes={frost=watch,watch=watch}})
	local s=M.new(p,140)
	s.phase="wave"; s.wave=6; s.queue={{kind="witch",lane=1,time=0}}; s.spawnIndex=1; s.waveStart=0
	for _=1,220 do M.tick(s,.1) end
	return s
end
local regular=witchScenario(false)
local scouted=witchScenario(true)
assert(regular.clones==1 and scouted.clones==0 and #regular.enemies==2)
assert(M.view(scouted).alarm.lane==2 and M.view(scouted).alarm.seconds>0)
for _=1,100 do M.tick(scouted,.1) end
assert(scouted.clones==1 and #scouted.enemies==2)
for _=1,200 do M.tick(scouted,.1) end
assert(scouted.clones==1)
local failed=first("Briar")
assert(M.place(failed,1,"archer"))
for _=1,5100 do M.tick(failed,.1) end
assert(failed.phase=="lost" and failed.gate==0 and failed.cleared<#C.waves)

-- Helper for isolated wave fixtures with custom profile loadouts.
-- Fixture foes start at fixed reference health (unless a case sets hp), so the damage
-- maths below stays the same when the campaign's foe health is retuned.
local referenceHp={foot=24,runner=19,armor=48,shade=44,moth=16}
local function fixture(rawProfile, enemies)
	local s=M.new(P.normalize(rawProfile),140)
	s.phase="wave"; s.wave=1; s.queue={}; s.spawnIndex=1; s.waveStart=0
	for i,e in ipairs(enemies or {}) do
		local def=C.enemy[e.kind]
		local hp=e.hp or referenceHp[e.kind] or def.hp
		table.insert(s.enemies,{id=i,kind=e.kind,lane=e.lane or 1,pos=e.pos or .40,hp=hp,maxHp=hp,root=0,slow=0,frozen=0,flash=-1,copied=false})
	end
	s.nextId=#s.enemies
	return s
end

-- Frost Tiara L1/L2/L3 (reach & focus) + Glass Slippers focus resetting move + anchored pulsePost.
do
	local frostReach=fixture({hero="Lumi",nodes={frost=true},equip={tiara="frost",shoes="glass"},gear={frost={level=3,style="reach"},glass={level=3,style="focus"}}},{{kind="foot",lane=1,pos=.64}})
	assert(M.move(frostReach,2)==false) -- already at post 2 (pos .40); .64 is distance .24 <= .27 (reach)
	assert(M.move(frostReach,1)) -- move away then back? Instead start move cooldown and test focus reset:
	local frostFocus=fixture({hero="Lumi",nodes={frost=true},equip={tiara="frost",shoes="glass"},gear={frost={level=3,style="focus"},glass={level=3,style="focus"}}},{{kind="foot",lane=1,pos=.20}})
	assert(M.move(frostFocus,1))
	assert(frostFocus.moveReady>frostFocus.now)
	assert(M.cast(frostFocus,1))
	assert(frostFocus.moveReady==frostFocus.now) -- Glass Slippers focus cleared move cooldown
	assert(math.abs((frostFocus.castReady-frostFocus.now)-12)<.001) -- 20 - 3 (Lumi) - 5 (focus)
	assert(M.view(frostFocus).enemies[1].status=="frost")
	assert(M.move(frostFocus,5))
	local v=M.view(frostFocus)
	assert(v.post==5 and v.pulse=="frost" and v.pulsePost==1) -- cast pulse stays anchored to cast post!
	local reachTest=fixture({hero="Briar",nodes={frost=true},equip={tiara="frost"},gear={frost={level=3,style="reach"}}},{{kind="foot",lane=1,pos=.65}})
	assert(M.cast(reachTest,2)) -- dist .25 <= .27
	assert(math.abs((reachTest.enemies[1].frozen-reachTest.now)-7)<.001) -- 5 + 1 (Briar) + 1 (L2+)
end

-- Kitty Archer vs armored Mirror Knight vs Lantern Owl armor-piercing & Starlight Gown splash.
do
	local armorTest=fixture({hero="Lumi"},{{kind="armor",lane=1,pos=.40}})
	assert(M.place(armorTest,2,"archer"))
	M.tick(armorTest,.1)
	assert(math.abs(armorTest.enemies[1].hp-(48-8*.48))<.01)
	local mageTest=fixture({hero="Lumi",equip={dress="starlight"},gear={starlight={level=3,style="focus"}}},{{kind="armor",lane=1,pos=.40},{kind="foot",lane=1,pos=.22}})
	-- dist .18 <= .11 + .035 + .018 + .03 = .193 (hits secondary only with Starlight Focus!)
	assert(M.place(mageTest,2,"mage"))
	M.tick(mageTest,.1)
	assert(mageTest.enemies[1].hp==38 and mageTest.enemies[2].hp==14)
	local noStarlight=fixture({hero="Lumi",equip={dress="moon"}},{{kind="armor",lane=1,pos=.40},{kind="foot",lane=1,pos=.22}})
	assert(M.place(noStarlight,2,"mage"))
	M.tick(noStarlight,.1)
	assert(noStarlight.enemies[1].hp==38 and noStarlight.enemies[2].hp==24) -- cosmetic Moonlit Dress adds zero splash
end

-- Thorn Hedge slow, Glass Guard root, Roseguard & Wanderweave lingering stall aura.
do
	local rose=fixture({hero="Lumi",nodes={roseguard=true,guard=true},equip={dress="roseguard"},gear={roseguard={level=3,style="focus"}}},{{kind="foot",lane=1,pos=.40}})
	assert(M.place(rose,2,"guard"))
	M.tick(rose,.1)
	assert(M.view(rose).enemies[1].status=="root")
	assert(math.abs((rose.enemies[1].root-rose.now)-(1.3+.5+.2+.45))<.01)
	local wander=fixture({hero="Lumi",nodes={roseguard=true,wanderweave=true},equip={dress="wanderweave"},gear={wanderweave={level=2}}},{{kind="foot",lane=1,pos=.40}})
	assert(M.place(wander,2,"hedge"))
	assert(M.move(wander,6)) -- leave post 2; linger lasts 7s at L2
	assert(M.view(wander).lingerPost==2)
	M.tick(wander,.1)
	assert(M.view(wander).enemies[1].status=="slow")
	assert(math.abs((wander.enemies[1].slow-wander.now)-(1.5+.5+.2))<.01)
	for _=1,70 do M.tick(wander,.1) end
	assert(M.view(wander).lingerPost==nil)
end

-- Briar Boots settle timing (normal vs focus, L2 speed, reach adjacent post).
do
	local boots=fixture({hero="Lumi",equip={shoes="boots"},gear={boots={level=3,style="focus"}}},{{kind="armor",lane=1,pos=.40}})
	assert(M.place(boots,2,"archer"))
	assert(not M.view(boots).bootsSettled)
	for _=1,12 do M.tick(boots,.1) end -- 1.2s settled for focus
	assert(M.view(boots).bootsSettled)
	local bootsReach=fixture({hero="Lumi",equip={shoes="boots"},gear={boots={level=3,style="reach"}}},{{kind="armor",lane=1,pos=.17}})
	assert(M.place(bootsReach,1,"archer"))
	for _=1,30 do M.tick(bootsReach,.1) end -- 3.0s settled at post 2, buffs adjacent post 1
	assert(M.view(bootsReach).bootsSettled and M.view(bootsReach).bootsReach)
	local readyBefore=bootsReach.towers[1].ready
	for _=1,12 do M.tick(bootsReach,.1) end
	assert(bootsReach.towers[1].ready>readyBefore and (bootsReach.towers[1].ready-bootsReach.now)<=.73)
end

-- Little Lantern reveal (disguised Shade) & Focus +25% bonus damage.
do
	local noLantern=fixture({hero="Lumi",equip={charm="brooch"}},{{kind="shade",lane=1,pos=.20}})
	assert(M.view(noLantern).enemies[1].hidden==true and M.view(noLantern).enemies[1].kind=="foot")
	assert(M.place(noLantern,2,"archer"))
	M.tick(noLantern,.1)
	assert(noLantern.enemies[1].hp==44) -- cannot target hidden shade
	local lanternFocus=fixture({hero="Lumi",equip={charm="lantern"},gear={lantern={level=3,style="focus"}}},{{kind="shade",lane=1,pos=.20}})
	assert(M.view(lanternFocus).enemies[1].hidden==false and M.view(lanternFocus).enemies[1].kind=="shade")
	assert(M.place(lanternFocus,2,"archer"))
	M.tick(lanternFocus,.1)
	assert(math.abs(lanternFocus.enemies[1].hp-(44-8*1.25))<.01)
end

-- Pocket Mirror bonus crowns (clean wave, L3 focus, L3 reach 1-breach tolerance) & M.startWave skip.
do
	local mirrorFocus=fixture({hero="Lumi",equip={charm="mirror"},gear={mirror={level=3,style="focus"}}},{{kind="foot",lane=1,pos=.40,hp=1}})
	-- Before the first tower there is no wave to start.
	assert(not M.startWave(M.new(P.normalize({}),140)))
	local startCrowns=mirrorFocus.crowns
	assert(M.place(mirrorFocus,2,"archer")) -- costs 34
	M.tick(mirrorFocus,.1) -- kills foot (its bounty), ends wave (+25 base + 22 mirror focus)
	assert(mirrorFocus.phase=="build" and mirrorFocus.lastWaveBonus==22 and M.view(mirrorFocus).lastWaveBonus==22)
	assert(mirrorFocus.crowns==startCrowns-34+C.enemy.foot.bounty+25+22)
	assert(M.startWave(mirrorFocus) and mirrorFocus.phase=="wave" and mirrorFocus.wave==2 and mirrorFocus.lastWaveBonus==0)
	local mirrorReach=fixture({hero="Lumi",equip={charm="mirror"},gear={mirror={level=3,style="reach"}}},{{kind="foot",lane=1,pos=.999}})
	M.tick(mirrorReach,.1) -- 1 heart breach still qualifies for Reach (+15 crowns at L2+)
	assert(mirrorReach.phase=="build" and mirrorReach.waveLeak==1 and mirrorReach.lastWaveBonus==15)
end

-- Tower Tier-2 upgrades, 75% sell refund, validation, and Tier-2 combat mechanics.
do
	local s=fixture({hero="Lumi",nodes={guard=true}},{{kind="armor",lane=1,pos=.40}})
	assert(not M.upgrade(s,2)) -- empty pad
	assert(not M.sell(s,2)) -- empty pad
	assert(not M.upgrade(s,99) and not M.sell(s,0/0))
	assert(M.place(s,2,"archer")) -- 112 - 34 = 78
	assert(M.view(s).towers["2"].tier==1)
	assert(M.upgrade(s,2)) -- 78 - 28 = 50
	assert(s.crowns==50 and M.view(s).towers["2"].tier==2)
	assert(not M.upgrade(s,2)) -- already max tier
	M.tick(s,.1)
	-- T2 Archer vs armor: 12 * 0.62 = 7.44 damage
	assert(math.abs(s.enemies[1].hp-(48-12*.62))<.01)
	-- Selling T2 Archer refunds floor((34+28)*0.75) = 46 crowns and frees pad 2.
	assert(M.sell(s,2) and s.towers[2]==nil and s.crowns==50+46)
	-- Insufficient crowns rejects upgrade.
	s.crowns=25
	assert(M.place(s,2,"hedge") and s.crowns==0)
	assert(not M.upgrade(s,2))
	-- T2 Hedge hits 2 foes and applies deepSlow (0.56 speed multiplier).
	local h=fixture({hero="Lumi"},{{kind="foot",lane=1,pos=.42},{kind="foot",lane=1,pos=.35}})
	assert(M.place(h,2,"hedge") and M.upgrade(h,2))
	M.tick(h,.1)
	assert(h.enemies[1].hp==21 and h.enemies[2].hp==21)
	assert(h.enemies[1].deepSlow>h.now and h.enemies[2].deepSlow>h.now)
	local posBefore=h.enemies[1].pos
	M.tick(h,.1)
	assert(math.abs((h.enemies[1].pos-posBefore)-(C.enemy.foot.speed*.1*.56))<.0001)
	-- T2 Guard deals 14 damage and roots for 1.7s base.
	local g=fixture({hero="Lumi",nodes={guard=true}},{{kind="foot",lane=1,pos=.40}})
	assert(M.place(g,2,"guard") and M.upgrade(g,2))
	M.tick(g,.1)
	assert(g.enemies[1].hp==10 and math.abs((g.enemies[1].root-g.now)-1.7)<.01)
	-- T2 Mage deals 15 splash damage over 0.14 base radius (hits foe 0.13 away without Starlight).
	local mg=fixture({hero="Lumi",equip={dress="moon"}},{{kind="armor",lane=1,pos=.40},{kind="foot",lane=1,pos=.27}})
	assert(M.place(mg,2,"mage") and M.upgrade(mg,2))
	M.tick(mg,.1)
	assert(mg.enemies[1].hp==33 and mg.enemies[2].hp==9)
end

-- Boss HUD telemetry & waveRemaining count in M.view.
do
	local wb=witchScenario(true)
	local vb=M.view(wb)
	assert(vb.boss~=nil and vb.boss.maxHp==math.ceil(C.enemy.witch.hp*C.hpScale(6)) and vb.boss.lane==1 and vb.boss.copyIn and vb.boss.copyIn>0)
	assert(vb.waveTotal==1 and vb.waveRemaining==1)
end

-- Hordes and wave controls: packs, early calls, game speed, auto-start, targeting.
do
	-- Packs: a pack foe's slot sends several, a short gap apart, on one lane.
	local s=first("Briar")
	assert(M.place(s,2,"archer"))
	local q=s.queue
	assert(q[1].kind=="foot" and q[2].kind=="foot" and q[1].lane==q[2].lane and math.abs((q[2].time-q[1].time)-C.packGap)<1e-6)
	for i=2,#q do assert(q[i].time>=q[i-1].time) end
	local counts=C.waveCounts(#C.waves)
	local witches=0
	for _,row in ipairs(counts) do if row[1]=="witch" then witches=row[2] end end
	assert(witches==1)
	-- Calling early: not before every foe of the wave is on the road; then +bonus and the next wave.
	assert(not M.startWave(s))
	for _=1,400 do M.tick(s,.1) if s.spawnIndex>#s.queue then break end end
	assert(s.phase=="wave" and s.spawnIndex>#s.queue)
	local before,left=s.crowns,#s.enemies
	assert(M.view(s).canCall and M.view(s).callBonus==C.earlyCallBonus)
	assert(M.startWave(s) and s.wave==2 and s.crowns==before+C.earlyCallBonus and #s.enemies==left)
	-- Skipping a break pays a crown per second skipped.
	local b=fixture({},{{kind="foot",lane=1,pos=.40,hp=1}})
	assert(M.place(b,2,"archer"))
	M.tick(b,.1)
	assert(b.phase=="build")
	local beforeSkip=b.crowns
	local secs=math.ceil(b.buildUntil-b.now)
	assert(M.startWave(b) and b.crowns==beforeSkip+secs and b.earlyCrowns==secs)
	-- Speed and auto-start.
	local v=first("Lumi")
	assert(not M.setSpeed(v,5) and not M.setSpeed(v,"2") and M.setSpeed(v,3) and v.speed==3 and M.view(v).speed==3)
	assert(not M.setAuto(v,"yes") and M.setAuto(v,true) and v.auto and M.view(v).auto)
	local a=fixture({},{{kind="foot",lane=1,pos=.40,hp=1}})
	assert(M.setAuto(a,true) and M.place(a,2,"archer"))
	M.tick(a,.1)
	assert(a.phase=="build" and math.abs((a.buildUntil-a.now)-C.autoBreak)<.11)
	local late=fixture({},{{kind="foot",lane=1,pos=.40,hp=1}})
	assert(M.place(late,2,"archer"))
	M.tick(late,.1)
	assert(late.buildUntil-late.now>10 and M.setAuto(late,true) and late.buildUntil-late.now<=C.autoBreak)
	-- Targeting orders pick different foes in range.
	-- Pad 2 sits at lane progress .40: foe 4 is furthest along, 1 is last, 2 has the most
	-- health and 3 is closest to the tower.
	assert(select(2,C.pad(2))==.40)
	local function shotAt(mode)
		local t=fixture({},{{kind="foot",lane=1,pos=.28,hp=50},{kind="foot",lane=1,pos=.33,hp=95},{kind="foot",lane=1,pos=.41,hp=40},{kind="foot",lane=1,pos=.50,hp=60}})
		assert(M.place(t,2,"archer"))
		if mode then assert(M.setTarget(t,2,mode)) end
		M.tick(t,.1)
		return t.towers[2].target, M.view(t).towers["2"].mode
	end
	local firstT,firstMode=shotAt(nil)
	assert(firstT==4 and firstMode=="first")
	assert(shotAt("last")==1 and shotAt("strong")==2 and shotAt("close")==3)
	local bad=fixture({},{})
	assert(M.place(bad,2,"archer") and not M.setTarget(bad,2,"random") and not M.setTarget(bad,3,"last"))
end

-- Back plots by the castle (pads 4 and 8) cover both roads; other plots only their own.
do
	assert(C.coversBoth(4) and C.coversBoth(8) and not C.coversBoth(3) and not C.coversBoth(12))
	local back=fixture({},{{kind="foot",lane=2,pos=.80}})
	assert(M.place(back,4,"archer"))
	M.tick(back,.1)
	assert(back.towers[4].target==1 and back.enemies[1].hp<24)
	local mid=fixture({},{{kind="foot",lane=2,pos=.63}})
	assert(M.place(mid,3,"archer"))
	M.tick(mid,.1)
	assert(mid.enemies[1].hp==24)
	-- Splash stays on the struck foe's road.
	local splash=fixture({},{{kind="foot",lane=2,pos=.80},{kind="foot",lane=1,pos=.80}})
	assert(M.setTarget(splash,4,"first")==false)
	assert(M.place(splash,4,"mage") and M.setTarget(splash,4,"last"))
	M.tick(splash,.1)
	local hit,missed=0,0
	for _,e in ipairs(splash.enemies) do if e.hp<24 then hit+=1 else missed+=1 end end
	assert(hit==1 and missed==1)
end

-- Phase 4: loadouts, limits, Tier 3 paths, troops, support towers and new foes.
do
	local s=fixture({hero="Briar",loadout={"archer","knight"}},{})
	assert(not M.place(s,2,"mage") and not M.place(s,2,"bell"))
	s.crowns=1000
	for pad=1,6 do assert(M.place(s,pad,"archer")) end
	assert(not M.place(s,9,"archer"))
	assert(M.upgrade(s,1) and not M.upgrade(s,1) and not M.upgrade(s,1,"c"))
	assert(M.upgrade(s,1,"b") and s.towers[1].tier==3 and s.towers[1].path=="b" and not M.upgrade(s,1,"a"))
	assert(C.towerStats("archer",3,"b").range==.40 and C.towerStats("archer",3,"a").targets==3 and C.towerStats("archer",2,"a").targets==1)
	assert(C.sellRefund("archer",3)==math.floor((34+28+45)*.75))
	assert(M.view(s).towers["1"].path=="b")
end
do
	-- Knights hold ground foes at the rally point and fight; fliers pass over.
	local k=fixture({hero="Lumi"},{{kind="foot",lane=1,pos=.39},{kind="moth",lane=1,pos=.39}})
	assert(M.place(k,2,"knight"))
	for _=1,5 do M.tick(k,.1) end
	local foot,moth=k.enemies[1],k.enemies[2]
	assert(foot.blockedBy==2 and moth.blockedBy==nil and moth.pos>.40)
	local held=foot.pos
	M.tick(k,.1)
	assert(foot.pos==held and foot.hp<24 and M.view(k).squads["2"].held==1 and M.view(k).enemies[1].held)
	-- Ogres smash every knight; fallen knights return after 10 seconds.
	local o=fixture({hero="Lumi"},{{kind="ogre",lane=1,pos=.395}})
	assert(M.place(o,2,"knight"))
	for _=1,40 do M.tick(o,.1) end
	local down=0
	for _,kn in ipairs(o.squads[2].knights) do if kn.hp<=0 then down+=1 end end
	assert(down==3 and o.enemies[1].blockedBy==nil)
	for _=1,110 do M.tick(o,.1) end
	assert(o.squads[2].knights[1].hp==C.towers.knight.knightHp)
	local cap=fixture({hero="Lumi",nodes={stables=true,captains=true}},{})
	assert(M.place(cap,2,"knight") and #cap.squads[2].knights==4)
	assert(M.sell(cap,2) and cap.squads[2]==nil)
end
do
	-- Cavalry ride from the gate, striking each ground foe once; armor cuts the blow.
	local c=fixture({hero="Lumi",nodes={stables=true},loadout={"stables"}},{{kind="armor",lane=1,pos=.5,hp=48},{kind="moth",lane=1,pos=.5}})
	c.crowns=500
	assert(M.place(c,2,"stables"))
	for _=1,80 do M.tick(c,.1) end
	assert(math.abs(c.enemies[1].hp-(48-30*.6))<.01 and c.enemies[2].hp==16)
end
do
	-- Bell Towers speed up towers on their road; Fountains pay crowns each wave.
	local function belled(bellPad)
		local b=fixture({hero="Lumi",nodes={guard=true,bell=true},loadout={"archer","bell"}},{{kind="foot",lane=1,pos=.40,hp=500}})
		b.crowns=500
		assert(M.place(b,2,"archer") and M.place(b,bellPad,"bell"))
		M.tick(b,.1)
		return b.towers[2].ready-b.now
	end
	assert(math.abs(belled(3)-1)<.01 and math.abs(belled(10)-.85)<.01)
	local f=fixture({hero="Lumi",nodes={guard=true,bell=true,fountain=true},loadout={"archer","fountain"}},{{kind="foot",lane=1,pos=.40,hp=1}})
	f.crowns=200
	assert(M.place(f,2,"archer") and M.place(f,10,"fountain"))
	local before=f.crowns
	M.tick(f,.1)
	assert(f.phase=="build" and f.lastIncome==12 and f.crowns==before+C.enemy.foot.bounty+25+12 and M.view(f).lastIncome==12)
	-- Rose Steel: damage towers hit 10% harder.
	local r=fixture({hero="Lumi",nodes={ballista=true,rosesteel=true}},{{kind="foot",lane=1,pos=.40}})
	assert(M.place(r,2,"archer"))
	M.tick(r,.1)
	assert(math.abs(r.enemies[1].hp-(24-8.8))<.001)
	-- Hedges cannot touch fliers; archers can.
	local mh=fixture({hero="Lumi"},{{kind="moth",lane=1,pos=.40}})
	assert(M.place(mh,2,"hedge"))
	M.tick(mh,.1)
	assert(mh.enemies[1].hp==16 and mh.enemies[1].slow==0)
	local ma=fixture({hero="Lumi"},{{kind="moth",lane=1,pos=.40}})
	assert(M.place(ma,2,"archer"))
	M.tick(ma,.1)
	assert(ma.enemies[1].hp==8)
	-- Mirror Healers mend nearby foes.
	local hl=fixture({hero="Lumi"},{{kind="healer",lane=1,pos=.1},{kind="foot",lane=1,pos=.12,hp=10}})
	hl.enemies[2].maxHp=24
	for _=1,10 do M.tick(hl,.1) end
	assert(hl.enemies[2].hp>15 and hl.enemies[2].hp<=24)
	-- Sixteen pads: 9-16 mirror 1-8 on the far side of each road.
	assert(C.padCount==16 and select(3,C.pad(9)) and not select(3,C.pad(1)) and C.pad(13)==2 and select(2,C.pad(13))==select(2,C.pad(5)))
end

-- 3D castle: walking onto a pad makes it the post at once; the layout maps pads both ways.
do
	local L=require("../src/shared/Layout")
	local w=first("Briar")
	assert(M.arrive(w,5) and w.post==5 and w.lastPost==2 and w.enteredPost==w.now)
	assert(M.arrive(w,1) and w.post==1 and w.lastPost==5)
	assert(not M.arrive(w,1) and not M.arrive(w,0) and not M.arrive(w,17) and not M.arrive(w,1.5))
	assert(w.moveReady==0)
	for i=1,C.padCount do
		local x,z=L.pad(i)
		local lane=C.pad(i)
		assert(L.postAt(x,z)==i and L.nearestPad(x,z)==i)
		assert((z<0)==(lane==1),"pads sit on their own lane's side")
		for other=1,C.padCount do
			if other~=i then
				local ox,oz=L.pad(other)
				assert(math.sqrt((ox-x)^2+(oz-z)^2)>L.padRadius*2,"pads do not overlap")
			end
		end
		for l=1,2 do
			for k=0,200 do
				local rx,rz=L.point(l,k/200)
				assert(math.sqrt((rx-x)^2+(rz-z)^2)>=L.roadWidth/2+L.padRadius,"pad clear of the road")
			end
		end
	end
	assert(L.postAt(L.spawn.x,L.spawn.z)==nil,"the princess arrives away from every post")
	local ex,ez=L.point(1,1)
	local fx,fz=L.point(2,1)
	assert(ex==fx and ez==fz and ex<L.gate.x,"both roads end at the gate")
	assert(math.abs(L.studsPerPos(1)-L.studsPerPos(2))<1e-6)
end

-- Co-op: up to four princesses share one battle, each with her own crowns, post and towers.
do
	local function as(hero) return P.normalize({hero=hero,best=#C.waves}) end
	local s=M.new(as("Briar"),140,"a","Ana")
	assert(M.join(s,as("Lumi"),"b","Bea") and M.count(s)==2)
	assert(not M.join(s,as("Lumi"),"b","Bea"))
	assert(M.join(s,as("Sol"),"c","Cy") and M.join(s,as("Pearl"),"d","Di"))
	assert(not M.join(s,as("Star"),"e","Eve") and M.count(s)==4)
	assert(s.princesses.d.crowns==112+C.heroes.Pearl.startCrowns)
	-- Her own purse pays for her towers; only she upgrades or sells them.
	assert(M.place(s,2,"archer","a") and s.phase=="wave")
	assert(s.princesses.a.crowns==78 and s.princesses.b.crowns==112 and s.towers[2].owner=="a")
	assert(not M.upgrade(s,2,nil,"b"))
	local sold,why=M.sell(s,2,"b")
	assert(not sold and why:find("Ana"))
	assert(M.setTarget(s,2,"last"))
	local va,vb=M.view(s,"a"),M.view(s,"b")
	assert(va.crowns==78 and vb.crowns==112 and va.towers["2"].mine and not vb.towers["2"].mine and vb.towers["2"].owner=="Ana")
	assert(#va.team==4 and va.team[1].me and not vb.team[1].me)
	-- Foes are tougher with more princesses; every princess earns each bounty.
	M.tick(s,.1)
	local foot=s.enemies[1]
	assert(foot.maxHp==math.ceil(C.enemy.foot.hp*C.hpScale(1)*(1+C.teamHp*3)))
	local before={}
	for k,pr in pairs(s.princesses) do before[k]=pr.crowns end
	foot.hp=0
	M.tick(s,.1)
	for k,pr in pairs(s.princesses) do assert(pr.crowns==before[k]+C.enemy.foot.bounty) end
	-- Each princess has her own post.
	assert(M.arrive(s,5,"b") and s.princesses.b.post==5 and s.princesses.a.post==2)
	-- Leaving: her towers stay for anyone to manage; the battle goes on until the last one leaves.
	assert(M.leave(s,"a") and M.count(s)==3 and M.isLive(s))
	assert(M.view(s,"a").phase=="lost" and M.view(s,"a").left)
	assert(M.view(s,"b").towers["2"].mine and M.sell(s,2,"b"))
	assert(not M.place(s,3,"archer","a"))
	assert(M.leave(s,"b") and M.leave(s,"c") and M.isLive(s))
	assert(M.leave(s,"d") and s.phase=="lost")
end
do
	-- A princess who joins late catches up with crowns; her rewards count from her arrival.
	local s=M.new(P.normalize({}),140,"a","Ana")
	s.cleared=4
	assert(M.join(s,P.normalize({}),"b","Bea") and s.princesses.b.crowns==112+4*C.lateCrowns)
	s.cleared=10
	assert(M.clearedBy(s,"a")==10 and M.clearedBy(s,"b")==6)
	-- Outfit powers help every tower near the wearer, whoever built it: Bea's Starlight
	-- Gown widens the splash of Ana's Lantern Owl.
	local t=M.new(P.normalize({hero="Lumi",equip={dress="moon"}}),140,"a","Ana")
	assert(M.join(t,P.normalize({hero="Lumi",equip={dress="starlight"},gear={starlight={level=3,style="focus"}}}),"b","Bea"))
	t.phase="wave"; t.wave=1; t.queue={}; t.spawnIndex=1; t.waveStart=0
	t.enemies={{id=1,kind="armor",lane=1,pos=.40,hp=48,maxHp=48,root=0,slow=0,frozen=0,flash=-1,copied=false},
		{id=2,kind="foot",lane=1,pos=.22,hp=24,maxHp=24,root=0,slow=0,frozen=0,flash=-1,copied=false}}
	t.nextId=2
	assert(M.arrive(t,5,"a") and M.place(t,2,"mage","a"))
	M.tick(t,.1)
	assert(t.enemies[1].hp==38 and t.enemies[2].hp==14)
end

-- Co-op campaign: 2 and 4 princesses share the mixed plan (whoever has the most crowns
-- builds; a tower's owner upgrades it) and each defends her own post. Co-op should win
-- about as solo does: foes' extra health per princess (C.teamHp) balances the extra crowns.
do
	local function coop(n)
		local function prof() return P.normalize({hero="Briar",best=#C.waves}) end
		local s=M.new(prof(),140,"p1","P1")
		for i=2,n do assert(M.join(s,prof(),"p"..i,"P"..i)) end
		local at=1
		local posts={{2,6},{6,2},{3,7},{7,3}}
		for _=1,30000 do
			if s.phase=="won" or s.phase=="lost" then break end
			local progressed=true
			while progressed and mixed[at] do
				progressed=false
				local step=mixed[at]
				if step[2]=="up" then
					local t=s.towers[step[1]]
					local pr=t and s.princesses[t.owner]
					if t and pr and pr.crowns>=C.towers[t.kind].upgrade[t.tier] then assert(M.upgrade(s,step[1],step[3],t.owner)); at+=1; progressed=true end
				else
					local best
					for i=1,n do local pr=s.princesses["p"..i]; if not best or pr.crowns>best.crowns then best=pr end end
					if best.crowns>=C.towers[step[2]].cost then assert(M.place(s,step[1],step[2],best.key)); at+=1; progressed=true end
				end
			end
			if s.phase=="wave" then
				local count={0,0}
				for _,e in ipairs(s.enemies) do count[e.lane]+=1 end
				for i=1,n do
					local want=if count[1]>=count[2] then posts[i][1] else posts[i][2]
					if s.princesses["p"..i].post~=want then M.arrive(s,want,"p"..i) end
					M.cast(s,s.princesses["p"..i].post,"p"..i)
				end
			end
			M.tick(s,.1)
		end
		return s
	end
	for _,n in ipairs({2,4}) do
		local s=coop(n)
		print(string.format("PTD_COOP_RUN princesses=%d result=%s waves=%d hearts=%d",n,s.phase,s.cleared,s.gate))
		assert(s.phase=="won" and s.gate>=6,"co-op stays winnable")
	end
end

-- New wardrobe powers: Starburst Tiara, Cloud Slippers, Wishing Star, Bluebell Gown.
do
	local sb=fixture({hero="Lumi",equip={tiara="starburst"}},{{kind="foot",lane=1,pos=.40,hp=100},{kind="foot",lane=1,pos=.45,hp=100}})
	assert(M.cast(sb,2))
	assert(math.abs(sb.enemies[1].hp-(100-C.starburst*C.hpScale(1)))<.01 and sb.enemies[2].hp<100 and sb.enemies[1].root==0)
	assert(M.view(sb).pulse=="starburst")
	local cl=fixture({hero="Briar",equip={shoes="cloud"}},{{kind="foot",lane=1,pos=.40}})
	assert(M.cast(cl,2) and math.abs((cl.castReady-cl.now)-17)<.001)
	local w=fixture({hero="Lumi",equip={charm="wish"}},{{kind="foot",lane=1,pos=.40,hp=1}})
	local before=w.crowns
	assert(M.place(w,2,"archer"))
	M.tick(w,.1)
	assert(w.phase=="build" and w.crowns==before-34+C.enemy.foot.bounty+1+25)
	local function knightHit(dress)
		local k=fixture({hero="Lumi",equip={dress=dress}},{{kind="foot",lane=1,pos=.39,hp=500}})
		assert(M.place(k,2,"knight"))
		for _=1,5 do M.tick(k,.1) end
		return 500-k.enemies[1].hp
	end
	local plain,blue=knightHit("moon"),knightHit("bluebell")
	assert(plain>0 and blue>plain*1.2 and blue<plain*1.3)
	for _,id in ipairs({"starburst","butterfly","bluebell","cloud","ruby","wish","locket"}) do
		assert(C.gear[id] and table.find(C.gearOrder,id) and P.owns(P.normalize({}),id))
	end
end

-- Sleepy Sloth: drowsiness builds and slows, then sleep stops a foe; it wakes and stays
-- awake for a moment; bosses never sleep; only the Hammock Sloth reaches fliers; Dream
-- Weaver's sleepers take extra damage.
do
	local slothy={hero="Lumi",nodes={guard=true,sloth=true},loadout={"sloth","archer","hedge"}}
	local s=fixture(slothy,{{kind="foot",lane=1,pos=.40,hp=500}})
	assert(M.place(s,2,"sloth"))
	local e=s.enemies[1]
	local start=e.pos
	for _=1,10 do M.tick(s,.1) end -- ticks are capped at 0.2 s
	assert(e.drowsy and e.drowsy>.25 and e.drowsy<.35 and M.view(s).enemies[1].status=="drowsy")
	local p1=e.pos
	for _=1,25 do M.tick(s,.1) end
	assert(e.asleep and e.asleep>s.now and M.view(s).enemies[1].status=="sleep" and s.naps==1)
	local p2=e.pos
	M.tick(s,.5)
	assert(e.pos==p2)                       -- asleep: not moving
	for _=1,15 do M.tick(s,.1) end          -- wakes after 1.5 s, then stays awake
	assert(e.asleep<=s.now and e.pos>p2 and (e.drowsy or 0)==0 and e.wakeful>s.now)
	assert(p1>start and p1-start<C.enemy.foot.speed*1) -- drowsy: slower than full speed
	-- The witch gets drowsy but never sleeps.
	local w=fixture(slothy,{{kind="witch",lane=1,pos=.40,hp=5000}})
	assert(M.place(w,2,"sloth"))
	for _=1,60 do M.tick(w,.1) end
	assert(not w.enemies[1].asleep and w.enemies[1].drowsy<=.7 and w.enemies[1].drowsy>.6)
	-- Fliers: only a Hammock Sloth.
	local function flier(path)
		local f=fixture(slothy,{{kind="moth",lane=1,pos=.40,hp=5000}})
		f.crowns=1000
		assert(M.place(f,2,"sloth"))
		if path then assert(M.upgrade(f,2) and M.upgrade(f,2,path)) end
		for _=1,10 do M.tick(f,.1) end
		return f.enemies[1].drowsy or 0
	end
	assert(flier(nil)==0 and flier("a")==0 and flier("b")>.3)
	-- Dream Weaver: archers hit a sleeping foe 25% harder.
	local function sleeperDamage(path)
		local d=fixture(slothy,{{kind="foot",lane=1,pos=.40,hp=5000}})
		d.crowns=1000
		assert(M.place(d,2,"sloth") and M.upgrade(d,2) and M.upgrade(d,2,path))
		local foe=d.enemies[1]
		foe.asleep=d.now+10; foe.dream=C.towerStats("sloth",3,path).dream
		assert(M.place(d,3,"archer"))
		local before=foe.hp
		M.tick(d,.05)
		return before-foe.hp
	end
	local dreamHit,plainHit=sleeperDamage("a"),sleeperDamage("b")
	assert(plainHit>0 and math.abs(dreamHit/plainHit-1.25)<.01)
end
-- Gumdrop Mama: pops into three Gumdrop Babies where she was defeated; both pay bounties.
do
	local g=fixture({hero="Lumi"},{{kind="gumdrop",lane=1,pos=.40,hp=1}})
	local before=g.crowns
	assert(M.place(g,2,"archer"))
	M.tick(g,.1)
	local babies=0
	for _,e in ipairs(g.enemies) do
		if e.kind=="gumbaby" then babies+=1; assert(e.lane==1 and e.pos<=.4005 and e.pos>=.37) end
	end
	assert(babies==3 and g.crowns==before-34+C.enemy.gumdrop.bounty)
	for _,row in ipairs(C.waves) do for _,k in ipairs(row.mix) do assert(C.enemy[k]) end end
end
-- Pets: Mittens reaches farther, Ember burns, Snooze makes foes drowsy (never asleep),
-- Biscuit's knights are tougher, Pip spots Shades and quickens the tiara.
do
	local function reachTest(pet)
		local k=fixture({hero="Lumi",best=15,pet=pet},{{kind="foot",lane=1,pos=.40+.28*1.05,hp=500}})
		assert(M.place(k,2,"archer"))
		M.tick(k,.05)
		return 500-k.enemies[1].hp
	end
	assert(reachTest("bunny")==0 and reachTest("kitten")>0)
	local b=fixture({hero="Lumi",best=15,pet="dragon"},{{kind="foot",lane=1,pos=.42,hp=500}})
	assert(M.place(b,2,"archer"))
	M.tick(b,.05)
	local foe=b.enemies[1]
	assert(foe.burnUntil and foe.burnUntil>b.now and M.view(b).enemies[1].status=="burn")
	local hp=foe.hp
	b.towers[2]=nil
	for _=1,10 do M.tick(b,.1) end
	assert(hp-foe.hp>3.5 and hp-foe.hp<4.5)
	local z=fixture({hero="Lumi",pet="sloth",pets={sloth=1}},{{kind="foot",lane=1,pos=.40,hp=500}})
	z.post=2
	for _=1,80 do M.tick(z,.1) end
	assert(not z.enemies[1].asleep and (z.enemies[1].drowsy or 0)<=.5)
	local function knightHp(pet)
		local kh=fixture({hero="Lumi",best=15,pet=pet},{})
		assert(M.place(kh,2,"knight"))
		return kh.squads[2].knights[1].maxHp
	end
	assert(math.abs(knightHp("puppy")/knightHp("bunny")-1.1)<.001)
	local f=fixture({hero="Lumi",pet="fox",pets={fox=1},equip={charm="mirror"}},{{kind="shade",lane=1,pos=.38}})
	f.post=2
	assert(M.view(f).enemies[1].hidden==false)
	local n=fixture({hero="Lumi",equip={charm="mirror"}},{{kind="shade",lane=1,pos=.38}})
	n.post=2
	assert(M.view(n).enemies[1].hidden==true)
	local c=fixture({hero="Briar",pet="fox",pets={fox=1}},{{kind="foot",lane=1,pos=.40}})
	assert(M.cast(c,2) and math.abs((c.castReady-c.now)-18)<.001)
end

-- Endless Night: only after a win; the gate is repaired, waves keep coming and get tougher,
-- newcomers start their own battle, and it ends when the gate falls.
do
	assert(not M.goEndless(first("Briar")))
	local s=bot("Briar",{},mixed)
	assert(s.phase=="won" and s.cleared==#C.waves)
	s.gate=3
	local purse=s.crowns
	assert(M.goEndless(s) and s.phase=="build" and s.gate==s.maxGate and s.crowns>purse and not M.goEndless(s))
	local v=M.view(s)
	assert(v.endless and v.canCall and #v.preview>0)
	assert(not M.join(s,P.normalize({}),"late","Late"))
	for _=1,40000 do
		if s.phase=="lost" then break end
		if s.phase=="wave" then
			local count={0,0}
			for _,e in ipairs(s.enemies) do count[e.lane]+=1 end
			local want=if count[1]>=count[2] then 2 else 6
			if s.post~=want then M.arrive(s,want) end
			M.cast(s,s.post)
		end
		M.tick(s,.1)
	end
	print(string.format("PTD_ENDLESS_RUN mixed result=%s waves=%d",s.phase,s.cleared))
	assert(s.phase=="lost" and s.cleared>#C.waves and s.cleared<25 and M.reached(s)==s.cleared)
	-- Leaving keeps the wave she reached, even as the others go on.
	local t=M.new(P.normalize({}),140,"a","Ana")
	assert(M.join(t,P.normalize({}),"b","Bea"))
	t.phase="won"; t.wave=#C.waves; t.cleared=#C.waves
	assert(M.goEndless(t,"b") and M.leave(t,"a"))
	t.cleared=18
	assert(M.reached(t,"a")==#C.waves and M.reached(t,"b")==18 and M.isLive(t))
	-- Rows: campaign waves are unchanged; every fifth night brings Witches, more of them later.
	for w=1,#C.waves do assert(C.waveRow(w)==C.waves[w] and C.witches(w)==(if w==#C.waves then 1 else 0)) end
	assert(C.witches(20)==1 and C.witches(21)==0 and C.witches(25)==2 and C.witches(35)==3 and C.witches(995)==4)
	for w=16,60 do
		local witches,foes=0,0
		for _,r in ipairs(C.waveCounts(w)) do assert(C.enemy[r[1]]); foes+=r[2]; if r[1]=="witch" then witches=r[2] end end
		assert(witches==C.witches(w) and foes<=100 and C.hpScale(w)>C.hpScale(w-1))
	end
end
-- First visit: a brand-new princess in a ready-made look joins a battle already under way,
-- and the look gives her no power.
do
	local s=M.new(P.normalize({runs=5,settled=5,best=6}),140,"vet","Ana")
	assert(M.place(s,2,"archer","vet") and s.phase=="wave")
	for _=1,120 do M.tick(s,.1) end
	assert(s.phase=="wave" and #s.enemies>0)
	local wave,cleared=s.wave,s.cleared
	local new=P.begin(nil,"tap",C.firstLookOrder[1])
	assert(M.join(s,new,"new","Bea") and M.count(s)==2)
	-- The same tap again can't put her in twice, and the battle carries on as it was.
	assert(not M.join(s,new,"new","Bea") and M.count(s)==2 and s.phase=="wave" and s.wave==wave and s.cleared==cleared)
	assert(s.princesses.new.crowns==112+cleared*C.lateCrowns and M.clearedBy(s,"new")==0)
	assert(M.place(s,4,"archer","new") and M.view(s,"new").towers["4"].mine and not M.view(s,"vet").towers["4"].mine)
	-- A full battle turns her away, so the server starts her a new one.
	assert(M.join(s,P.normalize({}),"c","Cy") and M.join(s,P.normalize({}),"d","Di"))
	assert(not M.join(s,P.begin(nil,"tap","rose"),"e","Eve"))
	-- The same battle in every first look and in none: crowns, foes and gate all match.
	local function fight(profile)
		local b=M.new(profile,140,"a","Ana")
		assert(M.place(b,2,"archer","a") and M.place(b,6,"mage","a"))
		for i=1,900 do
			if i%50==0 then M.cast(b,1,"a") end
			M.tick(b,.1)
		end
		local hp=0
		for _,foe in ipairs(b.enemies) do hp+=foe.hp+foe.pos end
		return table.concat({b.wave,b.phase,b.gate,b.princesses.a.crowns,#b.enemies,string.format("%.6f",hp)},"|")
	end
	local plain=fight(P.normalize(nil))
	for _,id in ipairs(C.firstLookOrder) do assert(fight(P.begin(nil,"tap",id))==plain,id.." changes the battle") end
end
-- Invite reward in co-op: a friend who joins a battle already under way is paid for the
-- first wave cleared while she is there, not for waves cleared before; and the circlet
-- changes nothing in battle.
do
	local R=require("../src/server/Referral")
	local t=M.new(P.normalize(nil),140,"a","Ann")
	t.cleared=4
	assert(M.join(t,P.normalize(nil),"b","Bea"))
	local e={invitedBy=42,newcomer=true}
	assert(M.clearedBy(t,"b")==0 and R.claim(e,M.clearedBy(t,"b"))==nil)
	t.cleared=5
	assert(R.claim(e,M.clearedBy(t,"b"))==42 and R.claim(e,M.clearedBy(t,"b"))==nil)
	-- She left before a wave was cleared: nothing, however far the others get.
	local u=M.new(P.normalize(nil),140,"a","Ann")
	assert(M.join(u,P.normalize(nil),"b","Bea"))
	M.leave(u,"b")
	u.cleared=6
	assert(R.claim({invitedBy=42,newcomer=true},M.clearedBy(u,"b"))==nil)
end
print("PASS PTD 15-wave campaign (mixed wins, damage-only loses), loss, determinism, gear, Tier 2 and 3 upgrades, sell, troops, support towers, new foes, 16 pads, 3D walking posts, packs, early calls, game speed, auto-start, targeting, back plots covering both roads, co-op battles and campaign, new wardrobe powers, Sleepy Sloth, Gumdrops, pets, first-visit looks joining a battle under way")
