local Run=require("../src/shared/Run")
local Profile=require("../src/shared/Profile")
local M=Run.Meta
assert(#M.Hangar==44 and #M.PilotOrder==7)
local function eq(a,b) assert(math.abs(a-b)<.001,tostring(a).." expected "..tostring(b)) end
-- Every catalog entry has valid, monotonic rank prices, a hard cap,
-- and a real transactional purchase (including the extended tiers).
local keys={}
local p=Profile.clean({cores=10000000,hangar={damage=4,hull=2,shield=1},receipts={"legacy"},stats={maxWorld=1}})
assert(p.hangar.damage==4 and p.hangar.hull==2 and p.hangar.shield==1 and p.stats.maxWorld==1)
for _,u in ipairs(M.Hangar) do
    assert(not keys[u.id] and table.find(M.Groups,u.group)); keys[u.id]=true
    local last=0
    for i=0,u.max-1 do
        local cost=M.price(u.id,i)
        assert(cost and cost>=last and cost%1==0); last=cost
    end
    assert(M.price(u.id,u.max)==nil and M.price(u.id,-1)==nil)
    local profile=Profile.clean({cores=1000000,hangar={[u.id]=u.max-1}})
    local price=M.price(u.id,u.max-1)
    local bought=Profile.apply(profile,"purchase","buy-"..u.id,u.id)
    assert(bought and bought.hangar[u.id]==u.max and bought.cores==1000000-price,u.id)
    local retry=Profile.apply(bought,"purchase","buy-"..u.id,u.id)
    assert(retry and retry.cores==bought.cores and retry.hangar[u.id]==u.max)
    assert(not Profile.apply(bought,"purchase","cap-"..u.id,u.id))
end
assert(M.price("hull",0)==7 and M.price("pulse_tuning",0)==90 and M.price("hull",7)>100)
assert(not M.pilotOwned(p,"engineer") and M.pilotOwned(p,"rookie"))
for i=1,5 do
    local reward={cores=5,maxWorld=2,maxPrevented=0,maxSeeker=1,maxArc=0,swarm=0,kills=200,beamsCancelled=5}
    p=Profile.apply(p,"reward","run-"..i,reward)
    local dup=Profile.apply(p,"reward","run-"..i,reward)
    assert(dup.stats.finishedRuns==i and dup.stats.totalKills==200*i)
end
for _,id in ipairs(M.PilotOrder) do
    if id~="daredevil" and id~="scavenger" then assert(M.pilotOwned(p,id),id.." not unlocked") end
end
-- New accounts unlock Scrap via three Daily dates, while pre-Daily owners keep it.
assert(not M.pilotOwned(p,"scavenger"))
assert(M.pilotOwned(Profile.clean({stats={clearedRuns=3}}),"scavenger"))
assert(M.pilotOwned(Profile.clean({dailyDays=3,dailyRecords={["2026-12-01"]=1,["2026-12-02"]=1,["2026-12-03"]=1}}),"scavenger"))
assert(not M.pilotOwned(p,"daredevil"))
local before=p.cores
local paid=Profile.apply(p,"pilotPurchase","buy-kade","daredevil")
assert(paid and M.pilotOwned(paid,"daredevil") and paid.cores==before-90)
assert(Profile.apply(paid,"pilotPurchase","buy-kade","daredevil").cores==paid.cores)
assert(not Profile.apply(paid,"pilotPurchase","forged","ace"))
local function fixture(ranks,pilot,ship)
    local s=Run.new(17,ranks or {},ship or "vanguard",pilot or "rookie")
    s.t=30; s.worldT=30; s.spawnIn=999; s.openerIndex=9; s.need=999
    s.weaponRanks={}; s.fire=999; s.enemies={}
    return s
end
local function enemy(id,hp,x,z,kind)
    return {id=id,kind=kind or "fighter",hp=hp,maxHp=hp,x=x or 0,z=z or -1,damage=10,interval=5,speed=.001,fire=999}
end
local function incoming(s,d,kind,status,bossShot)
    s.bullets={{id=900,kind=kind or "chaff",x=0,z=11.4,vx=0,vz=15,damage=d,status=status,bossShot=bossShot}}
    Run.step(s,.1)
end
local function equip(s,id)
    s.slots={id}; s.abilityRanks={[id]=1}; s.cooldowns={[id]=0}
end
local starters=Run.new(7,{hull=3,shield=2,pulse_start=1,seeker_start=1,arc_start=1,lance_start=1,signature_rank=2,rerolls=2,banishes=2,skips=2},"arcwing","engineer")
assert(starters.hull==116 and starters.shield==85 and starters.weaponRanks.pulse==2 and starters.weaponRanks.seeker==2 and starters.weaponRanks.arc==2 and starters.weaponRanks.lance==1)
assert(starters.abilityRanks.nova==3 and starters.rerolls==2 and starters.banishes==2 and starters.skips==2)
local control=fixture({extra_card=1,rerolls=2,banishes=2,skips=2,skip_patch=2,reroll_focus=1,banish_relay=2,warp_repairs=3},"tactician")
assert(control.rerolls==3)
control.enemies={enemy(1,0)}; control.need=1
Run.step(control,.1)
assert(control.phase=="draft" and #control.offers==4)
local old=table.clone(control.offers)
assert(Run.reroll(control) and control.rerolls==2 and #control.offers==4)
for _,id in ipairs(control.offers) do assert(not table.find(old,id),"reroll repeated card") end
local removed=control.offers[1]
assert(Run.banish(control,removed) and control.banishes==1 and control.banished[removed] and not table.find(control.offers,removed))
assert(not Run.choose(control,removed))
control.hull=10; control.xp=0
assert(Run.skip(control) and control.skips==1 and control.hull==34)
assert(not Run.reroll(control) and not Run.banish(control,"hull") and not Run.skip(control))
control.phase="intermission"; control.stageClears=1; control.hull=control.maxHull*.2
assert(Run.advance(control) and control.banishes==3 and control.rerolls==2 and control.skips==1)
eq(control.hull,control.maxHull*.62)
local armor=fixture({armor=5,beam_plating=4,point_defense=3,shield_restart=4})
incoming(armor,10,"chaff"); eq(armor.maxShield-armor.shield,9.4)
armor.shield=armor.maxShield; incoming(armor,20,"ordnance",nil,true)
eq(armor.maxShield-armor.shield,20*.88*.85)
armor.shield=1; incoming(armor,10,"chaff"); eq(armor.regen,3.2)
local sealed=fixture({hazard_seals=4}); sealed.world=2
incoming(sealed,1,"chaff","heat")
eq(sealed.statuses.heat,3.2)
local maintenance=fixture({repair=2,regen=2},"engineer")
maintenance.hull=50; maintenance.shield=5
Run.step(maintenance,.1)
eq(maintenance.hull,50.04); eq(maintenance.shield,5.44)
maintenance.shield=1; incoming(maintenance,10,"chaff")
assert(maintenance.engineerTurret>0 and maintenance.lastPilotProc=="ENGINEER TURRET")
maintenance.enemies={enemy(51,100)}; for _=1,8 do Run.step(maintenance,.1) end
assert(#maintenance.friendly>0 or maintenance.enemies[1].hp<100)
local life=fixture({second_wind=3,emergency=2}); life.hull=5; life.shield=0
incoming(life,100,"ordnance")
assert(life.phase=="combat" and life.secondWindUsed); eq(life.hull,life.maxHull*.55)
life.guard=0; life.hull=life.maxHull*.30; life.shield=0; incoming(life,12,"ordnance")
assert(life.emergencyUsed and life.guard>=2)
life.guard=0; life.hull=1; life.shield=0; incoming(life,1000,"ordnance")
assert(life.phase=="ended")
local ability=fixture({ability_power=2,ability_cooldown=2,reserve_shield=2,cast_repair=3,opening_charge=3},"tactician")
equip(ability,"nova"); ability.hull=50; ability.shield=5; ability.enemies={enemy(20,500)}
assert(Run.cast(ability,"nova"))
eq(ability.hull,53); eq(ability.shield,15); eq(ability.enemies[1].hp,500-35*1.16)
eq(ability.cooldowns.nova,Run.Abilities.cooldown("nova",1)*.77*.7)
incoming(ability,1)
assert(ability.counterUsed and ability.lastPilotProc=="TACTICIAN COUNTER")
assert(ability.enemies[1].hp<500-35*1.16)
ability.cooldowns.nova=0
assert(Run.cast(ability,"nova")); eq(ability.cooldowns.nova,Run.Abilities.cooldown("nova",1)*.77)
local function pulse(ranks,pilot,x,z,kind)
    local s=fixture(ranks,pilot)
    s.weaponRanks={pulse=1}; s.enemies={enemy(1,500,x,z,kind)}; s.fire=0
    Run.step(s,.1); return s
end
local base=pulse({},"rookie")
local ace=pulse({damage=2,pulse_tuning=2},"ace")
eq(base.enemies[1].hp,488); eq(ace.enemies[1].hp,500-12*1.2*1.1*1.25)
local far=pulse({guidance=4},"rookie",0,-35)
assert(far.enemies[1].hp<500)
local noGuide=pulse({},"rookie",0,-35)
assert(noGuide.enemies[1].hp==500)
local gunBoss=pulse({boss_damage=10},"rookie",0,-1,"boss")
eq(gunBoss.enemies[1].hp,500-12*1.3)
local speed=fixture({fire_rate=10}); speed.weaponRanks={pulse=1}; speed.fire=1
Run.step(speed,.1); eq(speed.fire,.84)
local hunter=fixture({ordnance_damage=4},"hunter")
hunter.weaponRanks={seeker=1}; hunter.enemies={enemy(2,500)}
Run.step(hunter,.1)
assert(hunter.hunterMark==2 and hunter.hunterMarkTime>0 and hunter.weaponTimers.seeker<1.45)
eq(hunter.friendly[1].damage,12*1.2*1.3)
local low=fixture({},"daredevil")
low.hull=low.maxHull*.49; low.weaponRanks={pulse=1}; low.fire=0; low.enemies={enemy(3,500)}
Run.step(low,.1); eq(low.enemies[1].hp,485)
equip(low,"nova"); assert(Run.cast(low,"nova")); eq(low.cooldowns.nova,Run.Abilities.cooldown("nova",1)*.8)
local aceChain=fixture({},"ace")
aceChain.enemies={enemy(1,0),enemy(2,0),enemy(3,0),enemy(4,500)}
for i=1,3 do aceChain.enemies[i].gunKill=true end
Run.step(aceChain,.1)
assert(aceChain.lastPilotProc=="ACE BONUS VOLLEY")
Run.step(aceChain,.1); assert(#aceChain.friendly>=5)
local loot=fixture({xp=4,cores=5,stipend=3,bounty=3,clean_clear=2,module_salvage=2},"scavenger")
loot.kills=11; loot.enemies={enemy(1,0),enemy(2,500)}
Run.step(loot,.1)
assert(loot.lastPilotProc=="SALVAGER SHOCKWAVE" and loot.enemies[1].hp==480 and loot.xpRemainder>.4)
loot.enemies={enemy(1,0,0,-10,"module"),enemy(2,0,0,-14,"boss")}
Run.step(loot,.1)
assert(loot.phase=="intermission" and loot.worldBonus==20+15+6+5)
assert(Run.retreat(loot))
local expected=math.floor((math.floor(loot.kills/2)+math.floor(loot.t/15)+5+loot.worldBonus+6)*1.4*1.15+.5)
eq(loot.cores,expected)
local breach=fixture({module_breaker=3}); breach.world=2; breach.worldT=Run.Campaign.Worlds[2].bossAt
Run.step(breach,.1)
equip(breach,"nova")
local module
for _,e in ipairs(breach.enemies) do if e.kind=="module" then module=e; break end end
assert(module)
assert(Run.cast(breach,"nova")); eq(module.maxHp-module.hp,35*1.18)
local arc=fixture({arc_tuning=5}); arc.weaponRanks={arc=1}; arc.enemies={enemy(1,500)}
Run.step(arc,.1); eq(arc.enemies[1].hp,490)
local lance=fixture({lance_tuning=5}); lance.weaponRanks={lance=1}; lance.enemies={enemy(1,500)}
Run.step(lance,.1); eq(lance.enemies[1].hp,500-19*1.25)
print("44 Hangar entries and purchases; seven pilots, unlocks, trait procs, permanent bonuses, tactics and settlement passed")
