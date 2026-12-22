local Run=require("../src/shared/Run")
local P=Run.Passives
local function eq(a,b) assert(math.abs(a-b)<.0001,tostring(a).." expected "..tostring(b)) end
local function fixture()
    local s=Run.new(37,{},"vanguard","rookie",nil,"standard",true)
    s.world=2; s.worldT=30; s.t=100; s.director.nextPressure=999; s.spawnIn=999; s.openerIndex=9
    s.need=999; s.fire=999; s.weaponRanks={}; s.regen=999; s.enemies={}
    return s
end
local function pick(s,id)
    s.phase="draft";s.offers={id}
    return Run.choose(s,id)
end
local function enemy(id,hp)
    return {id=id,kind="gunship",hp=hp,maxHp=hp,x=0,z=-9,damage=0,interval=999,speed=0,fire=999,xp=2}
end
local function impact(s,kind,damage,status)
    s.bullets={{id=999,x=0,z=11.4,vx=0,vz=15,damage=damage,kind=kind,status=status}}
    Run.step(s,.1)
end
local count=0
for id,spec in pairs(P.Specs) do
    count+=1
    local s=fixture(); assert(spec.rank5 and spec.rank10)
    if spec.minWorld then s.world=1;assert(not pick(s,id));s.world=2 end
    assert(pick(s,id) and s.ranks[id]==3)
    assert(pick(s,id) and s.ranks[id]==6)
    assert(pick(s,id) and s.ranks[id]==10)
    assert(not pick(s,id))
end
assert(count==21 and #P.Missing==6)
local hull=fixture(); local old=hull.maxHull
assert(pick(hull,"hull"));eq(hull.maxHull,old+54)
assert(pick(hull,"hull"));eq(hull.maxHull,old+108+25)
assert(pick(hull,"hull"));eq(hull.maxHull,old+180+25+50)
assert(not pick(hull,"hull"));eq(hull.maxHull,old+255)
local shield=fixture();old=shield.maxShield
assert(pick(shield,"shield"));eq(shield.maxShield,old+30)
assert(pick(shield,"shield"));eq(shield.maxShield,old+60+18)
assert(pick(shield,"shield"));eq(shield.maxShield,old+100+18+35)
assert(not pick(shield,"shield"));eq(shield.maxShield,old+153)
local blast=fixture();blast.ranks.ablative=10
impact(blast,"ordnance",20)
eq(blast.shield,blast.maxShield-12)
local insulated=fixture();insulated.ranks.insulation=10
impact(insulated,"chaff",20,"heat")
eq(insulated.shield,insulated.maxShield-17);eq(insulated.statuses.heat,2)
local surge=fixture();surge.ranks.shield_surge=10;surge.shield=0
assert(Run.cast(surge,"aegis"));eq(surge.shield,surge.maxShield*.15)
local medic=fixture();medic.ranks.field_medic=10;medic.hull=20
medic.enemies={enemy(1,0)};Run.step(medic,.1);eq(medic.hull,21.75)
medic.enemies={enemy(2,0)};medic.enemies[1].pressure=true;medic.enemies[1].expires=999
Run.step(medic,.1);eq(medic.hull,21.75)
local function pulse(s)
    s.weaponRanks={pulse=1}; s.fire=0;s.enemies={enemy(1,1000)}
    Run.step(s,.1);return 1000-s.enemies[1].hp
end
local base=pulse(fixture())
local desperate=fixture();desperate.ranks.last_stand=10;desperate.hull=30
eq(pulse(desperate),base*1.6)
local healthy=fixture();healthy.ranks.last_stand=10;eq(pulse(healthy),base)
local follow=fixture();follow.ranks.afterburn=10;follow.fire=100
assert(Run.cast(follow,"aegis"));eq(follow.effects.afterburn,4)
Run.step(follow,.1);eq(follow.fire,100-.155)
follow.effects.afterburn=0;follow.fire=100;Run.step(follow,.1);eq(follow.fire,99.9)
local crit=fixture();crit.ranks.targeting=6;crit.critRng=1;local rng=crit.rng
eq(P.critical(crit,"pulse"),2.5);assert(crit.rng==rng)
crit.ranks.targeting=10;crit.critRng=1;eq(P.critical(crit,"pulse"),3)
crit.critRng=1;assert(pulse(crit)>base*3 and crit.critCount==1)
local weapons=fixture();weapons.ranks.munitions=10;eq(pulse(weapons),base*2.16)
local armor=fixture();armor.ranks.armor=10;impact(armor,"chaff",20);eq(armor.shield,armor.maxShield-8.25)
local regen=fixture();regen.ranks.regen=10;regen.shield=0;regen.regen=0;Run.step(regen,.1);eq(regen.shield,.905)
local bots=fixture();bots.ranks.repair_bots=10;bots.hull=20;Run.step(bots,.1);eq(bots.hull,20+.385)
local xp=fixture();xp.ranks.harvester=10;xp.enemies={enemy(1,0)};Run.step(xp,.1);assert(xp.xp==4);eq(xp.xpRemainder,.4)
local loader=fixture();loader.ranks.autoloader=10;loader.fire=100;Run.step(loader,.1);eq(loader.fire,99.77)
local cool=fixture();cool.ranks.coolant=10;assert(Run.cast(cool,"aegis"));eq(cool.cooldowns.aegis,14*.4*.95*.90)
local amp=fixture();amp.ranks.amplifier=10;amp.slots={"nova"};amp.abilityRanks={nova=1};amp.cooldowns={nova=0};amp.enemies={enemy(1,1000)}
assert(Run.cast(amp,"nova"));eq(amp.enemies[1].hp,930)
local preview=fixture();preview.ranks.hull=3
local snap=Run.snapshot(preview);local text,milestone=P.cardText(snap,P.Specs.hull)
assert(milestone:find("Rank 5:") and P.nextRank(snap,P.Specs.hull)==6 and text==P.Specs.hull.description)
print("Passive parity: all 21 native systems, six new cards, world gates, 3/6/10 ranks, capacity milestones, critical hits, all passive effects and exact card previews passed")
return true
