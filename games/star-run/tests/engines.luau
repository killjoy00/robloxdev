local Run=require("../src/shared/Run")
local E=Run.Engines
assert(#E.Order==7 and #E.Cards==4)
local function eq(a,b) assert(math.abs(a-b)<.001,tostring(a).." expected "..tostring(b)) end
local function enemy(id,kind,hp,maxHp,x,z)
    return {id=id,kind=kind,hp=hp,maxHp=maxHp or hp,x=x or 0,z=z or -10,damage=8,interval=5,speed=.001,fire=999,xp=2}
end
local function fixture()
    local s=Run.new(23,{},"vanguard","rookie")
    s.world=2; s.worldT=25; s.t=80; s.spawnIn=999; s.openerIndex=9; s.weaponRanks={}; s.fire=999; s.need=999
    s.regen=999; s.enemies={}; s.serial=100
    return s
end
local function setRank(s,id,n)
    if Run.Build.Weapons[id] then s.weaponRanks[id]=n
    elseif Run.Abilities.ById[id] then s.abilityRanks[id]=n; if n>0 and not table.find(s.slots,id) then table.insert(s.slots,id); s.cooldowns[id]=0 end
    else s.ranks[id]=n end
end
local function recipe(s,id,tier)
    local a=E.Specs[id]
    setRank(s,a.primary,tier==3 and 8 or (tier==2 and 5 or 4))
    setRank(s,a.secondary,tier==3 and 5 or 2)
    setRank(s,a.third or a.thirdAny[1],tier==3 and 5 or (tier==2 and 2 or 0))
end
for _,id in ipairs(E.Order) do
    local s=fixture()
    assert(E.tier(s,id)==0)
    recipe(s,id,1); assert(E.tier(s,id)==1,id.." precursor")
    recipe(s,id,2); assert(E.tier(s,id)==2,id.." activation")
    recipe(s,id,3); assert(E.tier(s,id)==3,id.." mastery")
    s.world=1; assert(E.tier(s,id)==0,id.." world gate")
end
local passive=fixture()
for _,card in ipairs(E.Cards) do
    passive.world=1; passive.phase="draft"; passive.offers={card.id}
    assert(not Run.choose(passive,card.id))
    passive.world=2
    assert(Run.choose(passive,card.id) and passive.ranks[card.id]==1)
    passive.ranks[card.id]=9; passive.phase="draft"; passive.offers={card.id}
    assert(Run.choose(passive,card.id) and passive.ranks[card.id]==10)
    passive.phase="draft"; passive.offers={card.id}; assert(not Run.choose(passive,card.id))
end
local pulse=fixture(); recipe(pulse,"execution_network",2)
pulse.enemies={enemy(1,"gunship",2000)}
for _=1,3 do pulse.fire=0; Run.step(pulse,.1) end
assert(pulse.engine.procs.execution_network==1 and pulse.engine.executionHits==1)
local before=pulse.enemies[1].hp
pulse.fire=0; Run.step(pulse,.1)
assert(pulse.enemies[1].hp<before and pulse.engine.procs.execution_network==1,"must respect proc cooldown")
local snap=Run.snapshot(pulse)
assert(snap.engineTiers.execution_network==2 and snap.engineProcs.execution_network==1 and E.hint(snap,"pulse"))
local siege=fixture(); recipe(siege,"missile_siege",2)
siege.weaponTimers.seeker=999
siege.enemies={enemy(2,"boss2",2000,2000,0,-14)}
local function hit(s,e,kind,amount)
    s.serial+=1
    s.friendly={{id=s.serial,kind=kind,x=e.x,z=e.z,target=e.id,life=3,damage=amount}}
    local hp=e.hp; Run.step(s,.1); return hp-e.hp
end
local first=hit(siege,siege.enemies[1],"seeker",10)
local second=hit(siege,siege.enemies[1],"seeker",10)
assert(second>first and siege.engine.siegeStacks==2 and siege.engine.procs.missile_siege==1)
local third=hit(siege,siege.enemies[1],"seeker",10)
assert(third>second and siege.engine.siegeStacks==3)
siege.t+=6
eq(hit(siege,siege.enemies[1],"seeker",10),first)
local storm=fixture(); recipe(storm,"storm_circuit",2)
storm.enemies={enemy(1,"gunship",1000,1000,0,-1),enemy(2,"gunship",1000,1000,4,-5)}
storm.weaponTimers.arc=0; storm.fire=999
Run.step(storm,.1)
assert(#storm.engine.stormMarks==2)
storm.weaponTimers.arc=999; storm.fire=0
before=storm.enemies[2].hp
Run.step(storm,.1)
assert(storm.engine.procs.storm_circuit==1 and storm.enemies[2].hp<before)
storm.fire=0; Run.step(storm,.1)
assert(storm.engine.procs.storm_circuit==1)
local prism=fixture(); recipe(prism,"prism_hunter",3)
prism.enemies={enemy(1,"boss2",2000,2000,0,-14)}
for _=1,2 do prism.weaponTimers.lance=0; Run.step(prism,.1) end
assert(prism.engine.procs.prism_hunter==1 and prism.engine.prismHits==0)
local fortress=fixture(); recipe(fortress,"fortress_reactor",2)
fortress.enemies={enemy(1,"gunship",1000)}
fortress.shield=fortress.maxShield*.70; fortress.engine.fortressCharge=7.9
Run.step(fortress,.1); assert(fortress.engine.fortressCharge==0 and not fortress.engine.procs.fortress_reactor)
fortress.shield=fortress.maxShield; fortress.engine.fortressCharge=7.95
Run.step(fortress,.1)
assert(fortress.engine.procs.fortress_reactor==1 and fortress.enemies[1].hp<1000)
local salvage=fixture(); recipe(salvage,"salvage_carrier",3)
salvage.hull=30; salvage.enemies={enemy(100,"gunship",1000)}
for i=1,6 do table.insert(salvage.enemies,enemy(i,"drone",0,22,0,-1)) end
Run.step(salvage,.1)
assert(salvage.kills==6 and salvage.engine.salvageCharge==6)
before=salvage.hull
Run.step(salvage,.1)
assert(salvage.engine.procs.salvage_carrier==1 and salvage.hull>before+4 and #salvage.friendly==2)
local hijack=fixture(); recipe(hijack,"hijacker",1)
hijack.enemies={enemy(1,"splitter",20,200,0,-10),enemy(2,"gunship",300,300,4,-9)}
Run.step(hijack,.1); assert(#hijack.engine.allies==0)
assert(Run.cast(hijack,"jammer"))
assert(#hijack.engine.allies==1 and hijack.engine.allies[1].id==1 and hijack.kills==0 and hijack.xp==2 and #hijack.enemies==1)
assert(hijack.engine.procs.hijacker==1)
local ally=hijack.engine.allies[1]
for _=1,7 do Run.step(hijack,.1) end
assert(#hijack.friendly>0 or hijack.enemies[1].hp<300)
hijack.bullets={{id=901,kind="chaff",x=ally.x,z=ally.z-.5,vx=0,vz=15,damage=5}}
local hp=ally.hp
Run.step(hijack,.1)
assert(ally.hp==hp-5 and hijack.engine.blocked==1 and #hijack.bullets==0)
hijack.bullets={{id=902,kind="ordnance",x=ally.x,z=ally.z-.5,vx=0,vz=15,damage=10000}}
Run.step(hijack,.1)
assert(#hijack.engine.allies==0 and hijack.engine.lost==1 and hijack.kills==0)
local auto=fixture(); recipe(auto,"hijacker",3)
auto.enemies={enemy(1,"gunship",10,100),enemy(2,"carrier",20,100,2),enemy(3,"void_lancer",30,100,-2),enemy(4,"gunship",1,100,7),enemy(5,"gunship",1,100,-7)}
auto.enemies[4].rival=true; auto.enemies[4].rivalTrait="hunter_lock"; auto.enemies[4].rivalTimer=999; auto.enemies[4].rivalRank=1
auto.enemies[5].rivalEscort=true
for _=1,3 do auto.engine.captureReady=0; Run.step(auto,.1) end
assert(#auto.engine.allies==3 and #auto.enemies==2 and auto.kills==0 and auto.engine.procs.hijacker==3)
assert(auto.enemies[1].rival and auto.enemies[2].rivalEscort)
auto.boss=true; auto.engine.captureReady=0
assert(not E.tryCapture(auto,true,{}))
local fusion=fixture(); recipe(fusion,"hijacker",3)
fusion.slots={"jammer","emp","decoy"}; fusion.abilityRanks.jammer=8; fusion.abilityRanks.emp=5; fusion.abilityRanks.decoy=5
fusion.phase="draft"; fusion.offers={"ghost_signal"}
assert(Run.choose(fusion,"ghost_signal"))
assert(fusion.consumedRanks.jammer==8 and fusion.consumedRanks.decoy==5 and E.tier(fusion,"hijacker")==3)
fusion.enemies={enemy(1,"gunship",20,100)}
assert(Run.cast(fusion,"ghost_signal") and #fusion.engine.allies==1)
-- Capturing a splitter does not create offspring, a kill proc, or a second reward.
assert(fusion.kills==0 and #fusion.enemies==0 and fusion.xp==2)
local world=fixture(); recipe(world,"hijacker",2)
world.enemies={enemy(1,"gunship",10,100)}
Run.step(world,.1)
assert(#world.engine.allies==1)
world.phase="intermission"; world.stageClears=2
assert(Run.advance(world) and world.world==3 and #world.engine.allies==1)
assert(Run.snapshot(world).allies[1].id==1)
print("Seven build engines: three tiers, four system cards, proc timing, fleet capture/roles/interception, fusion ranks and world carryover passed")
return true
