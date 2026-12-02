local Run=require("../src/shared/Run")
local testRun=require("./fixture")
local A=Run.Abilities
assert(#A.Order==23,"canonical base ability inventory")
local function equip(s,id,rank)
    if not s.abilityRanks[id] then table.insert(s.slots,id) end
    s.abilityRanks[id]=rank or 1
    s.cooldowns[id]=0
end
local function fixture(id,rank)
    local s=testRun(9,{})
    if id then equip(s,id,rank) end
    s.t=30; s.worldT=30; s.openerIndex=9; s.spawnIn=999; s.fire=999
    s.hull=50; s.shield=10; s.regen=999
    s.enemies={{id=11,kind="gunship",x=0,z=-1,hp=120,maxHp=120,damage=12,interval=2,speed=.1,fire=999}}
    s.bullets={{id=12,kind="chaff",x=0,z=9,vx=0,vz=15,damage=8},
        {id=13,kind="ordnance",x=0,z=7,vx=0,vz=11,damage=16}}
    s.serial=13
    return s
end
local function step(s,n)
    for _=1,n do Run.step(s,.1) end
end
for _,id in ipairs(A.Order) do
    local s=fixture(id)
    assert(A.ById[id].cooldown>0 and A.ById[id].description~="")
    assert(Run.cast(s,id),id.." cast failed")
    assert(s.lastCast==id and s.castId==1 and s.cooldowns[id]>0,id.." cast not recorded")
    assert(not Run.cast(s,id),id.." cooldown not enforced")
    assert(Run.snapshot(s).abilityRanks[id]==1,id.." rank missing in snapshot")
    if id=="aegis" then assert(s.guard>0 and s.shield>10)
    elseif id=="nova" then assert(#s.bullets==0 and s.enemies[1].hp<120)
    elseif id=="barrage" then assert(#s.friendly>=7); step(s,8); assert(s.enemies[1].hp<120)
    elseif id=="overdrive" then assert(s.effects.overdrive>0)
    elseif id=="chrono" then assert(s.effects.chrono>0); local z=s.enemies[1].z; step(s,1); assert(s.enemies[1].z-z<.02)
    elseif id=="mend" then s.bullets={}; step(s,10); assert(s.hull>50)
    elseif id=="flak" then assert(#s.bullets==1 and s.bullets[1].kind=="chaff" and s.shield>10)
    elseif id=="emp" then assert(s.effects.emp>0)
    elseif id=="deflector" then assert(#s.bullets==1 and s.bullets[1].kind=="ordnance" and s.shield>10)
    elseif id=="strike" then assert(s.enemies[1].hp<70 and s.castZ==-1)
    elseif id=="prism" then assert(#s.friendly==1 and #s.bullets==1 and s.bullets[1].kind=="ordnance")
    elseif id=="barrier" then assert(s.effects.barrier>0); step(s,2); assert(s.shield==10 and s.lastHit=="blocked"); step(s,3); assert(s.shield<10)
    elseif id=="capacitor" then assert(s.shield>10 and s.regen==0)
    elseif id=="focus" then s.bullets={}; s.fire=0; step(s,1); assert(s.enemies[1].hp<120-s.damage)
    elseif id=="decoy" then s.bullets={}; s.enemies[1].fire=.01; step(s,1); assert(#s.bullets==1 and s.bullets[1].decoy)
    elseif id=="jammer" then assert(s.effects.jammer>0); s.enemies[1].fire=.01; step(s,1); assert(#s.bullets==2)
    elseif id=="siphon" then assert(s.hull>50 and s.enemies[1].hp<120)
    elseif id=="overload" then assert(#s.bullets==1 and s.enemies[1].hp<120)
    elseif id=="reboot" then assert(s.cooldowns.reboot>0)
    elseif id=="salvage" then s.enemies[1].hp=1; s.fire=0; step(s,1); assert(s.salvageCores==2)
    elseif id=="wing_drones" then step(s,1); assert(s.escortCount==2 and #s.friendly>=2)
    elseif id=="guard_drones" then step(s,1); assert(s.guardCount==2 and #s.bullets==1 and s.bullets[1].kind=="ordnance")
    elseif id=="ion_mine" then assert(#s.mines==1); s.bullets={}; step(s,10); assert(#s.mines==0 and s.enemies[1].hp<120)
    end
end
local unowned=testRun(2,{})
assert(not Run.cast(unowned,"strike") and not Run.cast(unowned,{}))
for _,id in ipairs({"mend","strike"}) do
    unowned.phase="draft"; unowned.offers={id}
    assert(Run.choose(unowned,id))
end
assert(#unowned.slots==4)
unowned.phase="draft"; unowned.offers={"chrono"}
assert(not Run.choose(unowned,"chrono"),"fifth slot must be rejected")
for _=1,3 do unowned.phase="draft"; unowned.offers={"mend"}; assert(Run.choose(unowned,"mend")) end
assert(unowned.abilityRanks.mend==10)
unowned.phase="draft"; unowned.offers={"mend"}; assert(not Run.choose(unowned,"mend"))
assert(not Run.cast(unowned,"aegis"),"draft must prevent casts")
local cooldown=fixture("reboot")
cooldown.cooldowns.aegis=12; cooldown.cooldowns.nova=20
assert(Run.cast(cooldown,"reboot") and cooldown.cooldowns.aegis<12 and cooldown.cooldowns.nova<20)
for _,id in ipairs({"nova","emp","jammer"}) do
    local s=fixture(id); s.beam=.6; s.boss=true
    assert(Run.cast(s,id) and s.beam==0 and s.lastBeam=="cancelled")
end
local rank10=fixture("wing_drones",10)
assert(Run.cast(rank10,"wing_drones") and rank10.escortCount==4)
local mine10=fixture("ion_mine",10)
assert(Run.cast(mine10,"ion_mine") and #mine10.mines==2)
-- A real draft excludes new actives with all four slots filled.
local full=fixture("mend")
equip(full,"strike"); full.enemies[1].hp=1; full.xp=full.need-1; full.fire=0; full.bullets={}
step(full,1)
assert(full.phase=="draft" and #full.offers==3)
for _,id in ipairs(full.offers) do
    assert(not A.ById[id] or full.abilityRanks[id],"unlearnable fifth ability offered")
end
local open=fixture(nil)
open.enemies[1].hp=1; open.xp=open.need-1; open.fire=0; open.bullets={}
step(open,1)
assert(open.phase=="draft" and A.ById[open.offers[1]] and not open.abilityRanks[open.offers[1]],"empty slot needs an available new ability")
print("23 base abilities: cast mechanics, cooldowns, rank scaling, beam counters, four-slot draft constraints passed")
