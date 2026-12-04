local Run=require("../src/shared/Run")
local C=Run.Choices
assert(#C.PrototypeOrder==8 and #C.ArtifactOrder==5)
local function eq(a,b) assert(math.abs(a-b)<.001,tostring(a).." expected "..tostring(b)) end
local function fixture(artifact,pace)
    local s=Run.new(23,{},"vanguard","rookie",nil,artifact,pace)
    s.t=30; s.worldT=30; s.spawnIn=999; s.openerIndex=9; s.need=999; s.fire=999; s.weaponRanks={}; s.regen=999
    return s
end
local function enemy(id,kind,hp)
    return {id=id,kind=kind,hp=hp,maxHp=hp,x=0,z=-10,damage=8,interval=5,speed=.001,fire=999,xp=2}
end
local function install(s,id)
    s.phase="intermission"; s.prototypeOffers={id}
    assert(Run.prototype(s,id))
    assert(not Run.prototype(s,id) and not Run.skipPrototype(s))
    s.phase="combat"
end
local function pulse(s)
    s.weaponRanks={pulse=1}; s.enemies={enemy(1,"gunship",1000)}; s.fire=0
    Run.step(s,.1); return 1000-s.enemies[1].hp
end
local b=fixture()
b.phase="intermission"; b.stageClears=1; b.prototypeOffers=C.prototypeOffers(b)
assert(#b.prototypeOffers==3 and not Run.prototype(b,"invalid"))
assert(Run.skipPrototype(b) and b.worldBonus==10 and not Run.skipPrototype(b))
local base=pulse(fixture())
for id,factor in pairs({bastion_lattice=.88,volatile_core=1.55,null_harmonics=.88,salvage_charter=.85,emergency_safeguard=.90,breach_optics=.90}) do
    local s=fixture(); install(s,id); eq(pulse(s),base*factor)
end
local volatile=fixture(); install(volatile,"volatile_core"); volatile.shield=0; volatile.bullets={{id=1,x=0,z=11.4,vx=0,vz=15,kind="ordnance",damage=10}}
local h=volatile.hull; Run.step(volatile,.1); eq(volatile.hull,h-13)
local bastion=fixture(); install(bastion,"bastion_lattice"); bastion.shield=1; bastion.regen=0
Run.step(bastion,.1); eq(bastion.shield,1+.3*1.85)
local mirror=fixture(); local old=mirror.maxShield; install(mirror,"mirror_cell"); eq(mirror.maxShield,old*1.6); eq(mirror.shield,old*1.6)
assert(Run.cast(mirror,"aegis")); eq(mirror.cooldowns.aegis,Run.Abilities.cooldown("aegis",1)*1.15)
local echo=fixture(); install(echo,"echo_coil"); echo.slots={"nova"}; echo.abilityRanks={nova=1}; echo.cooldowns={nova=0}; echo.enemies={enemy(1,"gunship",1000)}
assert(Run.cast(echo,"nova")); eq(echo.enemies[1].hp,1000-35*1.7); eq(echo.cooldowns.nova,24*1.18)
local null=fixture(); install(null,"null_harmonics"); assert(Run.cast(null,"aegis")); eq(null.cooldowns.aegis,14*.62)
local breach=fixture(); install(breach,"breach_optics"); breach.slots={"nova"}; breach.abilityRanks={nova=1}; breach.cooldowns={nova=0}; breach.enemies={enemy(1,"module",1000),enemy(2,"gunship",1000)}
assert(Run.cast(breach,"nova")); eq(breach.enemies[1].hp,1000-35*2.4); eq(breach.enemies[2].hp,1000-35*.9)
local emergency=fixture(); install(emergency,"emergency_safeguard"); emergency.hull=50; emergency.shield=1
emergency.bullets={{id=1,x=0,z=11.4,vx=0,vz=15,kind="ordnance",damage=11}}
Run.step(emergency,.1); eq(emergency.hull,55); eq(emergency.shield,emergency.maxShield*.8); assert(emergency.safeguardUsed)
emergency.shield=1; emergency.regen=999; emergency.bullets={{id=2,x=0,z=11.4,vx=0,vz=15,kind="ordnance",damage=11}}
Run.step(emergency,.1); eq(emergency.hull,45); eq(emergency.shield,0)
emergency.phase="intermission"; emergency.stageClears=1; assert(Run.advance(emergency) and not emergency.safeguardUsed)
local charter=fixture(); install(charter,"salvage_charter"); charter.phase="intermission"; charter.worldBonus=20; assert(Run.retreat(charter)); eq(charter.cores,math.floor(27*1.75+.5))
local glass=Run.new(23,{},"vanguard","rookie",nil,"glass_fleet")
eq(glass.maxHull,54); eq(glass.maxShield,65)
local gf=fixture("glass_fleet"); eq(pulse(gf),base*1.5)
assert(not C.owned({stats={maxWorld=3}},"custodian_core") and not C.owned({stats={maxWorld=4},legacyCustodian=false},"custodian_core") and C.owned({stats={archiveCleared=1}},"custodian_core") and C.owned({legacyCustodian=true},"custodian_core"))
local cust=fixture("custodian_core"); cust.shield=1; assert(Run.cast(cust,"aegis")); eq(cust.shield,1+cust.maxShield*.08)
local armada=fixture("drone_armada")
assert(next(armada.weaponRanks)==nil and Run.snapshot(armada).escortCount==3)
armada.enemies={enemy(1,"gunship",1000)}; Run.step(armada,.1); assert(#armada.friendly==3)
armada.phase="draft"; armada.offers={"pulse"}; assert(not Run.choose(armada,"pulse"))
armada.phase="intermission"; armada.mutationOffers={"piercing_pulse"}; assert(not Run.mutate(armada,"piercing_pulse"))
local shift=fixture("arsenal_roulette"); shift.weaponRanks={pulse=7,seeker=4,arc=1}; shift.evolutions.pulse="duelist"; shift.mutation="piercing_pulse"
shift.phase="intermission"; shift.stageClears=1
assert(Run.advance(shift)); assert(shift.weaponRanks.pulse==7 and shift.weaponRanks.arc==4 and shift.weaponRanks.lance==1 and not shift.weaponRanks.seeker and shift.evolutions.pulse=="duelist")
local unpinned=fixture("arsenal_roulette"); unpinned.weaponRanks={pulse=7}; unpinned.evolutions.pulse="duelist"; unpinned.phase="intermission"; unpinned.stageClears=1
assert(Run.advance(unpinned) and unpinned.phase=="evolution" and unpinned.evolutionWeapon=="seeker")
assert(Run.evolve(unpinned,"breacher") and unpinned.evolutions.seeker=="breacher" and not unpinned.evolutions.pulse)
local function merchant(s,id)
    s.phase="merchant"; s.merchantStep="signal"; s.merchantOffers=C.merchantOffers(s,Run.Arsenal,Run.Abilities,Run.Campaign)
    assert(Run.merchant(s,"hail") and not Run.merchant(s,"accept"))
    assert(not Run.merchant(s,"preview","forged"))
    assert(Run.merchant(s,"preview",id)); assert(Run.merchant(s,"back")); assert(Run.merchant(s,"preview",id))
end
local pact=fixture(); merchant(pact,"pact")
old=pact.maxShield; assert(Run.merchant(pact,"accept") and pact.merchantPact); eq(pact.maxShield,old*.78)
assert(not Run.merchant(pact,"accept") and Run.merchant(pact,"leave")); eq(pulse(pact),base*1.35)
local repair=fixture(); repair.hull=20; repair.shield=0; repair.worldBonus=5; repair.salvageCores=2
merchant(repair,"repair"); assert(not Run.merchant(repair,"accept") and repair.worldBonus==5)
repair.salvageCores=3; assert(Run.merchant(repair,"accept") and repair.worldBonus==0 and repair.salvageCores==0); eq(repair.hull,20+repair.maxHull*.4)
local sell=fixture(); merchant(sell,"sell_hull"); old=sell.maxHull; assert(Run.merchant(sell,"accept")); eq(sell.maxHull,old*.82); assert(sell.worldBonus==16)
local exchange=fixture(); exchange.slots={"aegis","nova"}; exchange.abilityRanks.nova=7; exchange.cooldowns.nova=10
merchant(exchange,"exchange:nova:emp"); assert(Run.merchant(exchange,"accept") and exchange.slots[2]=="emp" and exchange.abilityRanks.emp==1 and not exchange.abilityRanks.nova)
local mutate=fixture(); mutate.weaponRanks={pulse=1}; local offers=C.merchantOffers(mutate,Run.Arsenal,Run.Abilities,Run.Campaign); local id=offers[1].id
assert(id:match("^mutation:")); merchant(mutate,id); assert(Run.merchant(mutate,"accept") and mutate.mutation and not Run.merchant(mutate,"accept"))
local signal=fixture(); signal.world=2; signal.merchantAt=29
Run.step(signal,.1); assert(signal.phase=="merchant" and signal.merchantStep=="signal")
local now=signal.t; Run.step(signal,1); assert(signal.t==now and not Run.cast(signal,"aegis"))
assert(Run.merchant(signal,"leave")); Run.step(signal,.1); assert(signal.phase=="combat")
-- Actual production director: immediate early contacts, bounded no-reward
-- wings, identical RNG to the ordinary authored opener, and no stale ships.
local fast=Run.new(23,{},"vanguard","rookie",nil,"standard",true)
local slow=Run.new(23,{},"vanguard","rookie",nil,"standard",false)
fast.weaponRanks={}; slow.weaponRanks={}; fast.need=999; slow.need=999
for _=1,16 do Run.step(fast,.1); Run.step(slow,.1) end
assert(fast.director.pressureCount>0 and fast.rng==slow.rng and #fast.enemies>#slow.enemies)
local arriving=fixture("standard",true); arriving.director.nextPressure=999; arriving.enemies={enemy(1,"gunship",100)}; arriving.enemies[1].entryUntil=arriving.t+.7; arriving.weaponRanks={pulse=10}; arriving.fire=0
Run.step(arriving,.1); assert(arriving.enemies[1].hp==100 and Run.snapshot(arriving).enemies[1].incoming)
arriving.t+=.8; arriving.fire=0; Run.step(arriving,.1); assert(arriving.enemies[1].hp<100)
local firstPressure
for _,e in ipairs(fast.enemies) do if e.pressure then firstPressure=e; e.hp=0 end end
assert(firstPressure)
Run.step(fast,.1); assert(fast.kills==0 and fast.xp==0)
local timed=fixture("standard",true); timed.director.nextPressure=999; timed.enemies={enemy(1,"gunship",100)}
timed.enemies[1].pressure=true; timed.enemies[1].expires=timed.t+.05
Run.step(timed,.1); assert(#timed.enemies==0 and timed.kills==0 and timed.xp==0 and timed.director.flow>1)
local group=fixture("standard",true); group.director.nextPressure=999; group.director.slot=4; group.spawnIn=.01
Run.step(group,.1); assert(Run.Pacing.count(group)==3 and group.director.formation==1 and group.spawnIn>2)
for _,e in ipairs(group.enemies) do assert(e.formation and not e.pressure) end
local function compare(enabled)
    local s=Run.new(42,{hull=10,shield=10,damage=10},"vanguard","rookie",nil,"standard",enabled)
    s.weaponRanks={pulse=10,seeker=7}; s.need=999; s.regen=0
    local empty,longest,streak=0,0,0
    for _=1,530 do
        if s.phase~="combat" then break end
        if s.shield<15 then Run.cast(s,"aegis") end
        Run.step(s,.1)
        local visible=0
        for _,e in ipairs(s.enemies) do if e.hp>0 and e.z>=-23 then visible+=1 end end
        if visible==0 then empty+=.1; streak+=.1; longest=math.max(longest,streak) else streak=0 end
        assert(#s.enemies<=(enabled and Run.Pacing.PhysicalCap or 19) and #s.bullets<=100)
    end
    return empty,longest,s
end
local oldEmpty,oldGap=compare(false)
local newEmpty,newGap,new=compare(true)
assert(new.director.pressureCount>0 and new.director.formation>0 and newEmpty<oldEmpty*.8 and newGap<oldGap*.5,"director must reduce blank combat time")
print(string.format("Pacing fixed-seed strong build: empty screen %.1fs -> %.1fs; longest gap %.1fs -> %.1fs",oldEmpty,newEmpty,oldGap,newGap))
print("Eight prototypes, five artifacts, five merchant trade types, offer validation, warp rotation, no-reward pressure and denser action passed")
return true
