-- Solo campaign difficulty curve. One table sets how hard each sector is and how
-- a run pays, so training, a first flight and a fiftieth flight share one slope.
-- Applied only to new solo campaign flights. Daily, Convoy, training and flights
-- suspended before this version keep the original tables.
local C={}
C.Version=1
C.Draft="balanced"
-- health scales ordinary ships, damage scales every hostile attack, and spawn sets
-- how fast ships arrive. Sector 1 opens slower so a starting ship can keep up.
-- extraTime keeps the sector clock from ending a healthy flight against a tougher boss.
C.Sectors={
    {health=.85,damage=.6,spawn=.65,bossHp=380},
    {health=1.35,damage=1,spawn=1,bossHp=1500,moduleHp=220,extraTime=60},
    {health=2.4,damage=1.55,bossHp=4200,moduleHp=520,extraTime=60},
    {health=4.2,damage=2.4,bossHp=11000,moduleHp=1400,extraTime=60},
}
-- Pay follows progress: a first win is worth several early runs, not fifty.
C.LegacyPay={base=5,win=24,killsPerCore=2,sector=12,sectorStep=8}
C.Pay={base=12,win=24,killsPerCore=6,sector=10,sectorStep=4}
function C.stage(base,world)
    local row=C.Sectors[world]
    local v=table.clone(base)
    v.damage=row.damage;v.bossHp=row.bossHp;v.moduleHp=row.moduleHp or base.moduleHp
    v.spawn=row.spawn or base.spawn;v.timeout=base.timeout+(row.extraTime or 0);v.enemyHealth=row.health;v.enemyDamage=1;v.enemyFire=1
    return v
end
return C
