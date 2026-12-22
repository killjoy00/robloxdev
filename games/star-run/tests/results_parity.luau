local Run=require("../src/shared/Run")
local R=Run.Results
local function eq(a,b) assert(math.abs(a-b)<.0001,tostring(a).." expected "..tostring(b)) end
local function fixture()
    local s=Run.new(123,{},"vanguard","rookie")
    s.worldT=30;s.t=30;s.openerIndex=9;s.spawnIn=999;s.fire=999;s.weaponRanks={};s.need=999;s.regen=999;s.enemies={}
    return s
end
local function enemy(id,hp)
    return {id=id,kind="gunship",hp=hp,maxHp=hp,x=0,z=-9,speed=0,fire=999,interval=999,xp=1}
end
local function hit(s,d,kind,status,source)
    s.bullets={{id=997,x=0,z=11.4,vx=0,vz=15,damage=d,kind=kind,status=status,source=source}}
    Run.step(s,.1)
end
local s=fixture()
s.slots={"nova","strike","barrage"};s.abilityRanks={nova=1,strike=1,barrage=1};s.cooldowns={nova=0,strike=0,barrage=0}
s.enemies={enemy(1,10),enemy(2,100)}
assert(Run.cast(s,"nova"));eq(s.results.dealt.nova,45);eq(s.results.totalDealt,45);eq(s.results.abilityUses,1)
assert(not Run.cast(s,"nova"));eq(s.results.abilityUses,1)
assert(Run.cast(s,"strike"));eq(s.results.dealt.strike,65);eq(s.results.totalDealt,110)
assert(Run.cast(s,"barrage"));eq(s.results.casts.barrage,1)
local f=fixture();f.slots={"barrage","nova"};f.abilityRanks={barrage=1,nova=1};f.cooldowns={barrage=0,nova=0};f.enemies={enemy(1,1000)}
assert(Run.cast(f,"barrage"));assert(f.friendly[1].damageSource=="barrage")
assert(Run.cast(f,"nova"))
for _=1,20 do Run.step(f,.1) end
assert(f.results.dealt.barrage and f.results.dealt.barrage>0 and f.results.dealt.nova==35 and not f.results.dealt.rocket)
local g=fixture();g.shield=5;g.hull=10
hit(g,9,"ordnance",nil,"missile_bomber");eq(g.results.totalTaken,9);eq(g.results.shieldLost,5);eq(g.results.hullLost,4)
g.guard=1;hit(g,20,"beam",nil,"boss");eq(g.results.totalTaken,9);eq(g.results.blocked,20)
g.guard=0;hit(g,50,"chaff",nil,"scout");eq(g.results.totalTaken,15);eq(g.results.hullLost,10);eq(g.results.takenSources.scout,6)
assert(g.phase=="ended");local snap=Run.snapshot(g);eq(snap.results.totalTaken,15);eq(snap.results.taken.ordnance,9);eq(snap.results.taken.chaff,6)
snap.results.taken.chaff=999;eq(g.results.taken.chaff,6)
local cor=fixture();cor.statuses.corrosion=5;local before=cor.hull
Run.step(cor,.1);eq(cor.results.taken.corrosion,before-cor.hull);eq(cor.results.totalTaken,.28)
local heal=fixture();heal.hull=10;heal.slots={"mend"};heal.abilityRanks={mend=1};heal.cooldowns={mend=0}
assert(Run.cast(heal,"mend"));Run.step(heal,.1);assert(heal.hull>10 and heal.results.totalTaken==0)
local m=fixture();m.enemies={enemy(1,1000)};m.slots={"ion_mine"};m.abilityRanks={ion_mine=1};m.cooldowns={ion_mine=0}
assert(Run.cast(m,"ion_mine"));for _=1,10 do Run.step(m,.1) end
eq(m.results.dealt.ion_mine,50)
local weapon=fixture();weapon.weaponRanks={pulse=1};weapon.fire=0;weapon.enemies={enemy(1,100)}
Run.step(weapon,.1);eq(weapon.results.dealt.pulse,12)
-- Players see names, never internal ids.
local Names=require("../src/shared/Campaign")
assert(R.enemyName("boss",Names)=="Harvester" and R.enemyName("missile_bomber",Names)=="Missile bomber" and R.enemyName("rival",Names)=="Your rival")
for id in pairs(Names.Enemies) do assert(not string.find(R.enemyName(id,Names),"_",1,true)) end
local sorted=R.rows({b=5,a=5,c=9,empty=0});assert(#sorted==3 and sorted[1].id=="c" and sorted[2].id=="a")
-- No result accounting changes the reward formula or save data.
assert(Run.reward(g).cores==g.cores and Run.reward(g).results==nil)
for _,run in ipairs({s,f,g,cor,heal,m,weapon}) do
    local dealt,taken,sources=0,0,0
    for _,n in pairs(run.results.dealt) do dealt+=n end
    for _,n in pairs(run.results.taken) do taken+=n end
    for _,n in pairs(run.results.takenSources) do sources+=n end
    eq(dealt,run.results.totalDealt);eq(taken,run.results.totalTaken);eq(taken,sources);eq(taken,run.results.hullLost+run.results.shieldLost)
end
print("Results parity: effective damage, source attribution, delayed attacks, cast counts, shields/hull, blocked/overkill, corrosion, sorted rows and reward isolation passed")
return true
