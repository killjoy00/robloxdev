local Run=require("../src/shared/Run")
local Profile=require("../src/shared/Profile")
local R=Run.Rival
assert(#R.Flavor==300)
local function eq(a,b) assert(math.abs(a-b)<.0001,tostring(a).." expected "..tostring(b)) end
local record=R.create("original",42,"sniper",2,1)
assert(record.history[1].outcome=="created" and #record.history==1 and R.combatKind(record)=="sniper")
assert(R.flavor(record)==R.flavor(R.clean(record)) and #R.flavor(record)>0)
assert(R.combatKind(R.create("boss",51,"boss4",4,1))=="gunship")
local corrupted=table.clone(record)
corrupted.history={record.history[1],record.history[1],{runId="bad",seed=5,world=99,run=2,outcome="escaped"},false}
assert(#R.clean(corrupted).history==1)
local old=table.clone(record);old.history=nil;old.encounters=7
assert(#R.clean(old).history==0 and R.clean(old).encounters==7)
local p=Profile.clean({rivalActive=record})
local function settle(id,outcome,seed,world)
    p=Profile.apply(p,"reward",id,{cores=5,maxWorld=0,maxPrevented=0,maxSeeker=1,maxArc=0,swarm=0,kills=0,beamsCancelled=0,rivalResult={seed=seed,world=world,id=record.id,outcome=outcome,source=outcome=="defeated" and "rival" or nil}})
end
for i=1,15 do settle("escape"..i,"escaped",100+i,2) end
assert(p.rivalActive.encounters==15 and p.rivalActive.escapes==15 and #p.rivalActive.history==R.HistoryLimit)
settle("escape15","escaped",115,2)
assert(p.rivalActive.encounters==15)
settle("retire","retired",200,2)
assert(not p.rivalActive and #p.rivalArchive==1 and p.rivalArchive[1].retiredWorld==2 and p.rivalArchive[1].history[#p.rivalArchive[1].history].outcome=="retired")
local function fixture(trait)
    local r=R.create("captain-"..trait,42,"interceptor",1,1);r.trait=trait
    local s=Run.new(12,{},"vanguard","rookie",r,"standard",true)
    s.weaponRanks={};s.t=30;s.worldT=30;s.openerIndex=9;s.spawnIn=999;s.director.nextPressure=999;s.fire=999;s.need=999
    Run.step(s,.1)
    assert(s.phase=="rivalIntro" and #s.enemies==1 and s.enemies[1].kind=="interceptor" and not s.enemies[1].pack)
    assert(Run.continueRival(s));local e=s.enemies[1];e.rivalTimer=.01;e.fire=999
    return s,e
end
local twin,c=fixture("charged_barrage")
Run.step(twin,.1)
assert(twin.rivalBeam and #twin.rivalBeamLanes==2 and twin.rivalBeamSource==c.id)
assert(Run.snapshot(twin).rivalBeamLanes[1]~=Run.snapshot(twin).rivalBeamLanes[2])
local total=twin.rivalBeamDamage
twin.beam=.01;local sh=twin.shield;local hits=twin.hitId
Run.step(twin,.1)
eq(twin.shield,sh-total);assert(twin.hitId==hits+2 and #twin.rivalBeamLanes==0)
local counter=fixture("charged_barrage");Run.step(counter,.1)
counter.slots={"emp"};counter.abilityRanks={emp=1};counter.cooldowns={emp=0}
assert(Run.cast(counter,"emp") and not counter.rivalBeam and #counter.rivalBeamLanes==0)
local mines,e=fixture("mine_scatter");Run.step(mines,.1)
assert(#mines.bullets==3)
for _,b in ipairs(mines.bullets) do assert(b.rivalMine and b.hp==15 and b.fuse>0 and b.fuse<3.8) end
local center=mines.bullets[2];center.x=0;center.z=3;center.vz=0;center.vx=0
e.x=0;e.z=-14
assert(R.mineOnPath(mines,0,11,0,-14)==2)
mines.weaponRanks={pulse=10};mines.fire=0
Run.step(mines,.1)
assert(mines.rivalMinesDestroyed>=1 and #mines.bullets<3 and mines.kills==0 and mines.xp==0)
mines.slots={"flak"};mines.abilityRanks={flak=1};mines.cooldowns={flak=0}
assert(Run.cast(mines,"flak") and #mines.bullets==0 and mines.rivalMinesDestroyed==3)
local timed=fixture("mine_scatter");Run.step(timed,.1)
timed.bullets={{id=999,kind="mine",x=0,z=9,vx=0,vz=0,damage=10,rivalMine=true,hp=15,maxHp=15,fuse=.05,source="rival"}}
local before=timed.shield;Run.step(timed,.1)
assert(#timed.bullets==0);eq(timed.shield,before-10)
local retired=fixture("hunter_lock");retired.enemies[1].hp=0;Run.step(retired,.1)
assert(retired.rivalOutcome=="retired" and retired.phase=="rivalVictory")
assert(Run.continueRival(retired)); retired.world=3; retired.stageClears=3; retired.phase="intermission"
assert(Run.retreat(retired)); assert(Run.reward(retired).rivalResult.world==1)
print("Rival parity: 300 lore lines, source fighter, bounded/migrated history, dual beams, mine intercept and fuse, no bonus rewards, original encounter world passed")
return true
