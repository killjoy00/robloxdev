-- The first 24 seconds of a run. New solo campaign flights get the busier opening:
-- a launch boost doubles the fire rate while extra one-hit wings fly in. Extra ships
-- give no XP, kills or Cores, so upgrades and pay stay on the same curve.
-- Training, Daily, Convoy and flights saved before this version keep the original.
local O={}
O.Version=1
O.Boost={time=16,rate=2}
O.ExtraDamage=.35
O.ExtraFire=.6 -- Extra wings shoot early, so there is something to dodge.
O.Original={
    {t=.8, ships={{"scout",-5}}},
    {t=3.8, ships={{"scout",5}}},
    {t=6.6, ships={{"scout",-7},{"scout",7}}},
    {t=10.1, ships={{"fighter",0}}},
    {t=13.3, ships={{"scout",-9},{"scout",9}}},
    {t=16.5, ships={{"fighter",-5},{"fighter",5}}},
    {t=20.1, ships={{"gunship",0},{"scout",-10},{"scout",10}}, lesson="Gunship escort"},
    {t=23, ships={{"fighter",-6},{"fighter",6}}},
}
O.Waves={
    {t=.2, ships={{"scout",-6},{"scout",6}}},
    {t=1.8, ships={{"interceptor",0}}, extra=true},
    {t=3.2, ships={{"fighter",0}}},
    {t=4.4, ships={{"scout",-8},{"scout",8}}, extra=true},
    {t=6.4, ships={{"scout",5}}},
    {t=8, ships={{"interceptor",-7}}, extra=true},
    {t=10.2, ships={{"gunship",0},{"scout",-10},{"scout",10}}, lesson="Gunship escort"},
    {t=13.6, ships={{"interceptor",-7},{"interceptor",7}}, extra=true},
    {t=16.2, ships={{"fighter",-5},{"fighter",5}}},
    {t=17.8, ships={{"scout",-8},{"scout",8}}, extra=true},
    {t=22.4, ships={{"fighter",0}}},
}
function O.waves(s) return s.opening and O.Waves or O.Original end
-- Seconds of launch boost left.
function O.boost(s)
    return s.opening and s.mode=="campaign" and s.world==1 and math.max(0,O.Boost.time-s.worldT) or 0
end
return O
