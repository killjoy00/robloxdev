local Run=require("../src/shared/Run")
local F=Run.Pacing.Formations
local B=Run.Bosses
local P=Run.Pacing
local function eq(a,b) assert(math.abs(a-b)<.0001,tostring(a).." expected "..tostring(b)) end
assert(#F.Shapes==5 and #F.Worlds==4)
local names={}
for w,forms in ipairs(F.Worlds) do
    assert(#forms==15)
    local seen={}
    for _,spec in ipairs(forms) do
        assert(not names[spec.name] and #spec.ships==3 and F.Shapes[spec.shape])
        names[spec.name]=true
        for _,kind in ipairs(spec.ships) do assert(Run.Campaign.Enemies[kind],kind) end
    end
    for i=0,14 do seen[F.pick(w,23,i,Run.Campaign.Worlds[w].bossAt,Run.Campaign.Worlds[w].bossAt).name]=true end
    for _,spec in ipairs(forms) do assert(seen[spec.name],"unreachable formation "..spec.name) end
end
local s=Run.new(123,{},"vanguard","rookie",nil,"standard",true)
s.weaponRanks={}; s.need=999; s.director.nextPressure=999
Run.step(s,.9)
assert(#s.enemies==4 and P.count(s)==1)
local lead=s.enemies[1]; local pack=lead.pack
assert(pack and pack.size==4 and not lead.packFollower)
local hp=0
for _,e in ipairs(s.enemies) do
    assert(e.pack==pack); hp+=e.maxHp; e.z=-10; e.entryUntil=0
end
eq(hp,22*1.08)
pack.fire=0
Run.step(s,.1); assert(#s.bullets==1,"one shared firing budget")
for i=2,4 do s.enemies[i].hp=0 end
Run.step(s,.1); assert(s.kills==0 and s.xp==0 and #s.enemies==1)
lead.hp=0
Run.step(s,.1); assert(s.kills==1 and s.xp==1 and #s.enemies==0)
assert(s.destroyId==4 and P.count(s)==0)
local function bossFixture(world)
    local s=Run.new(41,{hull=10,shield=10},"vanguard","rookie",nil,"standard",true)
    s.world=world; s.worldT=Run.Campaign.Worlds[world].bossAt-.05; s.t=100
    s.director.nextPressure=999; s.weaponRanks={}; s.need=999; s.spawnIn=999
    Run.step(s,.1)
    assert(s.boss)
    local core
    for _,e in ipairs(s.enemies) do if Run.Campaign.isBoss(e.kind) then core=e; e.z=-14 end end
    assert(core)
    for _,e in ipairs(B.parts(s,core)) do e.z=-12 end
    return s,core
end
local function nuke(s)
    s.slots={"nova"}; s.abilityRanks={nova=1}; s.cooldowns={nova=0}; s.ranks.amplifier=5000
    assert(Run.cast(s,"nova"))
end
for _,world in ipairs({3,4}) do
    local s,c=bossFixture(world)
    local start=s.worldBonus; local hp=c.maxHp
    nuke(s)
    eq(c.hp,hp*.65); assert(s.bossPhase==2 and #B.parts(s,c)==2 and s.bossSurge)
    assert(s.kills==2 and s.worldBonus==start+6)
    for _,e in ipairs(B.parts(s,c)) do assert(e.noReward and e.phaseObjective and e.xp==0) end
    local snap=Run.snapshot(s); assert(snap.bossPhase==2 and #snap.enemies==3)
    nuke(s)
    eq(c.hp,hp*(world==3 and .30 or .35)); assert(s.bossPhase==3)
    assert(s.kills==2 and s.worldBonus==start+6 and #B.parts(s,c)==(world==3 and 1 or 0))
    if world==3 then
        nuke(s)
        eq(c.hp,hp*.06); assert(#B.parts(s,c)==0 and s.kills==2 and s.worldBonus==start+6)
    end
    nuke(s)
    assert(s.stageClears==world and s.kills==3 and (world==3 and s.phase=="intermission" or world==4 and s.phase=="ended"))
end
local h,c=bossFixture(1)
h.bossAttackIn=0; Run.step(h,.1)
assert(h.bossCue:find("Missiles",1,true) and #h.bullets==2)
assert(h.bullets[1].laneShot and h.bullets[1].vx~=h.bullets[2].vx)
h.bullets={};h.bossAttackIn=0;Run.step(h,.1)
assert(h.bossCue:find("Gunfire",1,true) and #h.bullets==11)
h.bullets={};h.bossAttackIn=0;Run.step(h,.1)
assert(h.beam>0 and #h.bossEmitters==1)
h.slots={"emp"};h.abilityRanks={emp=1};h.cooldowns={emp=0}
assert(Run.cast(h,"emp") and h.beam==0 and h.beamsCancelled==1)
local storm,stormCore=bossFixture(2)
storm.bossBayIn=0; storm.bossAttackIn=999; Run.step(storm,.1)
local fighters=0
for _,e in ipairs(storm.enemies) do if e.kind=="interceptor" then assert(e.noReward); fighters+=1 end end
assert(fighters==2)
eq(B.protection(storm,stormCore),.55)
local bays=B.parts(storm,stormCore); bays[1].hp=0
Run.step(storm,.1); eq(B.protection(storm,stormCore),.78)
bays[2].hp=0; Run.step(storm,.1); eq(B.protection(storm,stormCore),1)
local hot,hotCore=bossFixture(3); B.parts(hot,hotCore)[1].hp=0; Run.step(hot,.1)
assert(hot.bossCoolingUntil>hot.t)
local v,vc=bossFixture(4); v.bossAttack=2;v.bossAttackIn=0;Run.step(v,.1)
assert(v.beam>0 and #v.bossEmitters==2)
local before=B.beamDamage(v)
local pylons=B.parts(v,vc);pylons[1].hp=0
eq(B.beamDamage(v),before*.5)
pylons[2].hp=0;Run.step(v,.1)
assert(v.beam==0 and v.beamsCancelled==1)
local void,voidCore=bossFixture(4);void.bullets={{id=990,kind="void",damage=10,x=0,z=11.4,vx=0,vz=15}}
local hull=void.hull;local shield=void.shield;Run.step(void,.1)
eq(void.hull,hull-3.5);eq(void.shield,shield-6.5)
print("Combat parity: all 60 formations/five shapes, shared-budget swarm, boss attack patterns, bay and vent counters, phase floors/reconfigured objectives, twin emitters and no extra rewards passed")
return true
