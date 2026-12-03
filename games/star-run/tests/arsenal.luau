local Run=require("../src/shared/Run")
local A=Run.Arsenal
assert(#A.MutationOrder==8 and #A.WeaponOrder==4)
local function eq(a,b) assert(math.abs(a-b)<.001,tostring(a).." expected "..tostring(b)) end
local function enemy(id,hp,x,z,kind)
    return {id=id,kind=kind or "fighter",hp=hp,maxHp=hp,x=x or 0,z=z or -1,damage=10,interval=5,speed=.001,fire=999}
end
local function fixture()
    local s=Run.new(41,{},"vanguard","rookie")
    s.t=30; s.worldT=30; s.spawnIn=999; s.openerIndex=9; s.need=999; s.weaponRanks={}; s.fire=999; s.enemies={}
    s.regen=999; s.serial=100
    return s
end
local function choose(s,id)
    s.phase="draft"; s.offers={id}
    return Run.choose(s,id)
end
local function fire(s,id,rank)
    s.weaponRanks={[id]=rank or 1}
    if id=="pulse" then s.fire=0 else s.weaponTimers[id]=0 end
    Run.step(s,.1)
end
local function seekerHit(s,target,power)
    -- Bosses stop at z=-14; position the impact fixture at the legal boss location.
    if Run.Campaign.isBoss(target.kind) then target.z=math.min(-14,target.z) end
    s.friendly={{id=100,kind="seeker",x=target.x,z=target.z,target=target.id,life=3,damage=power or 10}}
    Run.step(s,.1)
end
for _,weapon in ipairs(A.WeaponOrder) do
    assert(#A.Evolutions[weapon]==2)
    for _,evo in ipairs(A.Evolutions[weapon]) do
        local s=fixture()
        s.weaponRanks[weapon]=1
        assert(choose(s,weapon) and s.weaponRanks[weapon]==4 and s.phase=="combat")
        assert(not Run.evolve(s,evo.id))
        assert(choose(s,weapon) and s.weaponRanks[weapon]==7 and s.phase=="evolution" and s.evolutionWeapon==weapon)
        local now=s.t; Run.step(s,1)
        assert(s.t==now and not Run.cast(s,"aegis"))
        assert(not Run.evolve(s,"invalid"))
        local different=weapon=="pulse" and "arc" or "pulse"
        assert(not Run.evolve(s,A.Evolutions[different][1].id))
        assert(Run.evolve(s,evo.id) and s.evolutions[weapon]==evo.id and s.phase=="combat")
        assert(not Run.evolve(s,evo.id))
        assert(choose(s,weapon) and s.weaponRanks[weapon]==10 and s.phase=="combat")
    end
end
for _,id in ipairs(A.MutationOrder) do
    local spec=A.Mutations[id]
    local s=fixture()
    assert(not Run.mutate(s,id))
    s.phase="intermission"; s.stageClears=1; s.mutationOffers={id}
    assert(not Run.mutate(s,id),"unowned weapon accepted")
    s.weaponRanks[spec.requires]=1
    local h,sh=s.maxHull,s.maxShield
    assert(Run.mutate(s,id) and s.mutation==id and #s.mutationOffers==0)
    eq(s.maxHull,h*spec.hull_factor); eq(s.maxShield,sh*spec.shield_factor)
    assert(s.hull<=s.maxHull and s.shield<=s.maxShield)
    assert(not Run.mutate(s,id))
    assert(Run.advance(s) and s.mutation==id and #s.mutationOffers==0)
end
local lab=fixture(); lab.weaponRanks.pulse=1; lab.enemies={enemy(1,0,0,-14,"boss")}
Run.step(lab,.1)
assert(lab.phase=="intermission" and lab.labSeen and #lab.mutationOffers==2)
for _,id in ipairs(lab.mutationOffers) do assert(A.Mutations[id].requires=="pulse") end
assert(not Run.mutate(lab,"arc_reactor"))
assert(Run.advance(lab) and #lab.mutationOffers==0 and not lab.mutation)
lab.enemies={enemy(2,0,0,-14,"boss2")}; lab.spawnIn=999; lab.need=999
Run.step(lab,.1)
assert(lab.phase=="intermission" and #lab.mutationOffers==0,"lab must be once per run")
local duelist=fixture(); duelist.evolutions.pulse="duelist"; duelist.enemies={enemy(1,500)}
local base=fixture(); base.enemies={enemy(1,500)}
fire(duelist,"pulse",7); fire(base,"pulse",7)
assert(duelist.enemies[1].duelistHits==2 and duelist.enemies[1].hp<base.enemies[1].hp)
local old=duelist.enemies[1].hp; fire(duelist,"pulse",7)
assert(duelist.enemies[1].hp<old and duelist.enemies[1].duelistHits==4 and duelist.lastArsenalProc=="duelist")
local spotter=fixture(); spotter.evolutions.pulse="spotter"; spotter.enemies={enemy(1,500)}
fire(spotter,"pulse",7)
assert(spotter.enemies[1].spotterUntil>spotter.t)
local hp=spotter.enemies[1].hp; fire(spotter,"arc",1)
eq(hp-spotter.enemies[1].hp,8*1.20)
assert(not spotter.enemies[1].spotterUntil)
local conductor=fixture(); conductor.evolutions.arc="conductor"; conductor.enemies={enemy(1,500)}
fire(conductor,"arc",7)
assert(conductor.enemies[1].conductorUntil>conductor.t)
hp=conductor.enemies[1].hp; fire(conductor,"pulse",1)
eq(hp-conductor.enemies[1].hp,12*1.23)
assert(not conductor.enemies[1].conductorUntil)
local breacher=fixture(); breacher.evolutions.seeker="breacher"; breacher.enemies={enemy(1,500,0,-10,"boss")}
seekerHit(breacher,breacher.enemies[1],10)
eq(breacher.enemies[1].hp,488.5)
local interceptor=fixture(); interceptor.evolutions.seeker="interceptor"; interceptor.boss=true; interceptor.beam=1.5; interceptor.enemies={enemy(1,500,0,-10,"boss")}
seekerHit(interceptor,interceptor.enemies[1],10)
assert(interceptor.beam==0 and interceptor.beamsCancelled==1 and interceptor.enemies[1].interceptReady>interceptor.t)
interceptor.beam=1.5; seekerHit(interceptor,interceptor.enemies[1],10)
assert(interceptor.beam>0 and interceptor.beamsCancelled==1)
local tempest=fixture(); tempest.evolutions.arc="tempest"; tempest.enemies={enemy(1,500,0,-1),enemy(2,500,2,-4),enemy(3,500,4,-7),enemy(4,500,6,-10)}
fire(tempest,"arc",7)
assert(#tempest.weaponEvents==4 and tempest.enemies[4].hp<500)
eq(tempest.enemies[1].hp,500-8*1.6*1.14)
local executioner=fixture(); executioner.evolutions.lance="executioner"; executioner.enemies={enemy(1,500,0,-10,"boss")}
fire(executioner,"lance",7); hp=executioner.enemies[1].hp
fire(executioner,"lance",7); eq(hp-executioner.enemies[1].hp,19*1.6*1.11)
local lifeline=fixture(); lifeline.evolutions.lance="lifeline"; lifeline.shield=5; lifeline.enemies={enemy(1,500,0,-1),enemy(2,490,0,-5)}
fire(lifeline,"lance",7)
eq(lifeline.enemies[1].hp,500-19*1.6*.88); eq(lifeline.shield,5+19*1.6*.88*.08)
local ghost=fixture(); ghost.mutation="piercing_pulse"; ghost.enemies={enemy(1,500,0,-1),enemy(2,500,0,-6),enemy(3,500,5,-4)}
fire(ghost,"pulse",1)
eq(ghost.enemies[1].hp,488); eq(ghost.enemies[2].hp,492.8); eq(ghost.enemies[3].hp,500)
local bank=fixture(); bank.mutation="ricochet_pulse"; bank.enemies={enemy(1,500,0,-1),enemy(2,500,4,-5)}
fire(bank,"pulse",1); eq(bank.enemies[2].hp,495.8)
local hydra=fixture(); hydra.mutation="split_seeker"; hydra.enemies={enemy(1,500),enemy(2,500,4,-4),enemy(3,500,-5,-6),enemy(4,500,7,-8)}
seekerHit(hydra,hydra.enemies[1])
assert(#hydra.friendly==3)
for _,b in ipairs(hydra.friendly) do assert(b.kind=="seeker_shard" and b.damage==3.5) end
for _=1,12 do Run.step(hydra,.1) end
assert(#hydra.friendly==0,"shards must not recurse")
local torpedo=fixture(); torpedo.mutation="breach_seeker"; torpedo.enemies={enemy(1,500,0,-1,"boss"),enemy(2,500,4,-4),enemy(3,500,-4,-4)}
seekerHit(torpedo,torpedo.enemies[1]); eq(torpedo.enemies[1].hp,487.5); eq(torpedo.enemies[2].hp,496.875); eq(torpedo.enemies[3].hp,496.875)
local reactor=fixture(); reactor.mutation="arc_reactor"; reactor.enemies={enemy(1,1,0,-1),enemy(2,500,2,-3),enemy(3,500,-4,-5)}
fire(reactor,"arc",1)
assert(reactor.lastArsenalProc=="arc_reactor" and #reactor.enemies==2 and reactor.enemies[1].hp<500 and reactor.enemies[2].hp<500)
local lock=fixture(); lock.mutation="grounding_arc"; lock.boss=true; lock.beam=1.5; lock.enemies={enemy(1,500,0,-10,"boss")}
fire(lock,"arc",1)
assert(lock.beam==0 and lock.enemies[1].jammedUntil>lock.t and lock.beamsCancelled==1)
local echo=fixture(); echo.mutation="refracting_lance"; echo.enemies={enemy(1,500,0,-1),enemy(2,400,6,-4)}
fire(echo,"lance",1); eq(echo.enemies[2].hp,400-19*.35)
local capacitor=fixture(); capacitor.mutation="capacitor_lance"; capacitor.enemies={enemy(1,1,0,-1),enemy(2,1,0,-4)}
fire(capacitor,"lance",1); eq(capacitor.weaponTimers.lance,2.1-.65)
assert(capacitor.kills==2 and capacitor.lastArsenalProc=="capacitor_lance")
print("Eight weapon evolutions and eight mutations: rank eligibility, one-per-run lab, trade-offs, secondary attacks, marks, beam counters and cooldown effects passed")
