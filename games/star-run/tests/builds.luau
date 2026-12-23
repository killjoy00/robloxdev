local Run=require("../src/shared/Run")
local testRun=require("./fixture")
local A,B=Run.Abilities,Run.Build
assert(#A.Order==23 and #A.FusionOrder==12 and #B.WeaponOrder==4 and #B.Synergies==5 and #B.Links==8)
local function fixture()
    local s=testRun(29,{})
    s.t=30; s.worldT=30; s.openerIndex=9; s.spawnIn=999; s.fire=999
    s.hull=45; s.shield=5; s.regen=999
    s.enemies={{id=101,kind="gunship",x=0,z=-1,hp=300,maxHp=300,damage=12,interval=2,speed=.1,fire=999}}
    s.bullets={{id=102,kind="chaff",x=0,z=10,vx=0,vz=15,damage=8},
        {id=103,kind="ordnance",x=0,z=7,vx=0,vz=11,damage=16}}
    s.serial=103
    return s
end
local function draft(s,id)
    s.phase="draft"; s.offers={id}; return Run.choose(s,id)
end
local function equip(s,ids,rank)
    s.slots=table.clone(ids); s.abilityRanks={}; s.cooldowns={}
    for _,id in ipairs(ids) do s.abilityRanks[id]=rank or 1; s.cooldowns[id]=0 end
end
for _,id in ipairs(A.FusionOrder) do
    local spec=A.Fusions[id]
    local s=fixture()
    equip(s,{spec.parts[1],spec.parts[2],"guard_drones"},4)
    assert(not B.eligible(s,A,id))
    assert(not draft(s,id),id.." allowed prematurely")
    s.abilityRanks[spec.parts[1]]=5; s.abilityRanks[spec.parts[2]]=7
    s.cooldowns[spec.parts[1]]=3; s.cooldowns[spec.parts[2]]=7
    assert(B.eligible(s,A,id))
    assert(draft(s,id),id.." could not fuse")
    assert(#s.slots==2 and s.slots[1]==id and s.slots[2]=="guard_drones")
    assert(s.abilityRanks[id]==1 and s.cooldowns[id]==7)
    for _,part in ipairs(spec.parts) do
        assert(not s.abilityRanks[part] and not s.cooldowns[part] and s.consumed[part])
        assert(not Run.cast(s,part),"consumed ability cast")
        assert(not draft(s,part),"consumed ability reacquired")
    end
    s.phase="combat"; s.offers={}
    assert(B.sources(s,A)[spec.parts[1]] and B.sources(s,A)[spec.parts[2]])
    assert(not Run.cast(s,id),"fusion reset its component cooldown")
    s.cooldowns[id]=0
    s.beam=.5; s.boss=true
    s.cooldowns.guard_drones=10
    assert(Run.cast(s,id),id.." cast rejected")
    assert(s.lastCast==id and s.castId==1 and s.cooldowns[id]>0)
    assert(not Run.cast(s,id),"fusion cooldown ignored")
    if id=="nova_aegis" then assert(s.guard>0 and #s.bullets==0 and s.beam==0 and s.hull>45 and s.enemies[1].hp<260)
    elseif id=="shieldstorm" then assert(s.guard>0 and #s.bullets==0 and s.beam==0 and s.shield==s.maxShield)
    elseif id=="railstorm" then assert(s.effects.overdrive>0 and s.enemies[1].hp<250)
    elseif id=="stasis_lock" then assert(s.beam==0 and s.effects.stasis>0 and s.effects.emp>0)
    elseif id=="repair_matrix" then assert(s.hull>45 and s.shield==s.maxShield and s.effects.barrier>0)
    elseif id=="missile_grid" then assert(#s.friendly>=12 and #s.bullets==1 and s.bullets[1].kind=="chaff")
    elseif id=="scrap_converter" then assert(s.effects.salvage>0 and s.hull>45 and s.enemies[1].hp<300)
    elseif id=="prism_focus" then assert(s.effects.focus>0 and #s.friendly==1 and #s.bullets==1)
    elseif id=="reflective_wall" then assert(s.effects.barrier>0 and #s.friendly==1 and s.shield>5)
    elseif id=="ghost_signal" then assert(s.effects.jammer>0 and s.effects.decoy>0 and s.beam==0)
    elseif id=="reactor_surge" then assert(#s.bullets==1 and s.enemies[1].hp<300 and s.cooldowns.guard_drones<10)
    elseif id=="storm_carrier" then assert(s.escortCount==4 and #s.mines==3) end
    assert(draft(s,id) and s.abilityRanks[id]==4)
    assert(draft(s,id) and s.abilityRanks[id]==7)
    assert(draft(s,id) and s.abilityRanks[id]==10)
    assert(not draft(s,id))
end
local elig=fixture()
equip(elig,{"aegis","nova","mend","strike"},7)
elig.enemies[1].hp=1; elig.fire=0; elig.bullets={}; elig.xp=elig.need-1
Run.step(elig,.1)
assert(elig.phase=="draft" and table.find(elig.offers,"nova_aegis"),"eligible fusion must appear")
assert(Run.choose(elig,"nova_aegis") and #elig.slots==3)
assert(draft(elig,"flak") and #elig.slots==4,"freed slot not learnable")
assert(not draft(elig,"aegis"),"consumed source cannot be learned")
local f=fixture()
equip(f,{"aegis","nova"},7)
assert(draft(f,"nova_aegis"))
assert(draft(f,"capacitor"))
assert(B.synergies(f,A).fortress,"fusion must preserve Aegis as a synergy source")
local cases={{"fortress",{"aegis","mend"}},{"assault",{"focus","strike"}},{"control",{"chrono","nova"}},{"salvager",{"salvage","siphon"}},{"swarm",{"mend","wing_drones"}}}
for _,c in ipairs(cases) do
    local s=fixture(); equip(s,c[2]); assert(B.synergies(s,A)[c[1]],c[1])
end
local alone=fixture(); equip(alone,{"mend"}); assert(not B.synergies(alone,A).swarm,"single drone source is not a pair")
for _,link in ipairs(B.Links) do
    local s=fixture(); s.weaponRanks={pulse=1}
    for _,id in ipairs(link.requires) do
        if B.Weapons[id] then s.weaponRanks[id]=1 else s.ranks[id]=1 end
    end
    assert(B.links(s)[link.id],link.id.." not activated")
    for _,id in ipairs(link.requires) do
        if id~="pulse" then s.weaponRanks[id]=nil; s.ranks[id]=nil; break end
    end
    assert(not B.links(s)[link.id],link.id.." activated without both requirements")
end
local function enemy(id,x,z,kind)
    return {id=id,kind=kind or "fighter",x=x,z=z,hp=150,maxHp=150,damage=9,interval=3,speed=.001,fire=999}
end
local pulse=fixture()
pulse.bullets={}; pulse.enemies={enemy(101,0,-1)}
pulse.weaponRanks.pulse=10; pulse.fire=0
Run.step(pulse,.1)
assert(#pulse.weaponEvents==3 and pulse.enemies[1].hp<150,"pulse milestone barrels")
local seeker=fixture()
seeker.bullets={}; seeker.enemies={enemy(101,0,-1),enemy(102,0,-12,"boss")}
seeker.boss=true; seeker.beam=2; seeker.weaponRanks.seeker=10
Run.step(seeker,.1)
assert(#seeker.friendly==3 and seeker.friendly[1].kind=="seeker" and seeker.friendly[1].target==102,"seeker targets charging boss")
local arc=fixture()
arc.bullets={}; arc.enemies={enemy(101,0,-1),enemy(102,3,-3),enemy(103,5,-6),enemy(104,30,-22)}
arc.weaponRanks.arc=7
Run.step(arc,.1)
assert(#arc.weaponEvents==3 and arc.enemies[1].hp<150 and arc.enemies[2].hp<150 and arc.enemies[3].hp<150 and arc.enemies[4].hp==150,"arc must chain locally")
local lance=fixture()
lance.bullets={}; lance.enemies={enemy(101,0,-1),enemy(102,0,-10),enemy(103,8,-1)}
lance.weaponRanks.lance=1
Run.step(lance,.1)
assert(#lance.weaponEvents==1 and lance.enemies[1].hp<150 and lance.enemies[2].hp<150 and lance.enemies[3].hp==150,"lance must pierce aligned enemies")
local unlock=fixture()
assert(draft(unlock,"seeker") and unlock.weaponRanks.seeker==1)
for _,rank in ipairs({4,7,10}) do assert(draft(unlock,"seeker") and unlock.weaponRanks.seeker==rank) end
assert(not draft(unlock,"seeker"))
local quick=fixture(); equip(quick,{"nova"}); quick.ranks.coolant=1; quick.ranks.amplifier=1
assert(Run.cast(quick,"nova") and quick.cooldowns.nova<24*.9 and quick.enemies[1].hp<265)
local shield=fixture(); equip(shield,{"aegis","capacitor"}); shield.bullets={}; shield.ranks.regen=1; shield.ranks.shield=1; shield.regen=0
Run.step(shield,.1)
assert(shield.shield>5+.3*1.4*1.6)
local snap=Run.snapshot(shield)
assert(snap.synergies.fortress and snap.links.shield_cycle and snap.weaponRanks.pulse==1)
print("12 fusion recipes and casts, 4 automatic weapons, 5 ability synergies, 8 passive pair recipes and rank/draft rules passed")

require("./engines")

require("./choices_pacing")

require("./audio")

require("./combat_parity")

require("./passive_parity")

require("./draft_parity")

require("./rival_parity")

require("./results_parity")

require("./experience")
-- Chained here because editing games.json republishes every auto-publish game.
require("./curve")
require("./hulls")
require("./course")
