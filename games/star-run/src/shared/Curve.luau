-- Solo campaign difficulty curve. One table sets how hard each sector is and how
-- a run pays, so training, a first flight and a fiftieth flight share one slope.
-- Applied only to new solo campaign flights. Daily, Convoy, training and flights
-- suspended before this version keep the original tables.
local C={}
C.Version=1
C.Draft="balanced"
-- health scales ordinary ships; damage scales every hostile attack.
C.Sectors={
    {health=1,damage=.5,bossHp=290},
    {health=1.35,damage=.95,bossHp=1350,moduleHp=200},
    {health=2.2,damage=1.45,bossHp=3700,moduleHp=480},
    {health=3.8,damage=2.25,bossHp=9500,moduleHp=1250},
}
-- Pay follows progress: a first win is worth several early runs, not fifty.
C.LegacyPay={base=5,win=24,killsPerCore=2,sector=12,sectorStep=8}
C.Pay={base=12,win=24,killsPerCore=6,sector=10,sectorStep=4}
function C.stage(base,world)
    local row=C.Sectors[world]
    local v=table.clone(base)
    v.damage=row.damage;v.bossHp=row.bossHp;v.moduleHp=row.moduleHp or base.moduleHp
    v.enemyHealth=row.health;v.enemyDamage=1;v.enemyFire=1
    return v
end
return C
