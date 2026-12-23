-- The autopilot course: same path every time, always on screen, and fair to both sides.
local Run=require("../src/shared/Run")
local Course=Run.Course
local Checkpoint=require("../src/shared/Checkpoint")
local function flight(seed,ship)
    local s=Run.new(seed,{},ship or "vanguard","rookie",nil,"standard",true)
    s.openerIndex=9;s.spawnIn=1e6;s.need=1e6;s.weaponRanks={};s.director.nextPressure=1e9;assert(Run.enableCourse(s));return s
end
for ship in pairs(Run.Campaign.Ships) do assert(Course.Movement[ship],"no course for "..ship) end
for _,convoy in ipairs({false,true}) do
    local f=convoy and Course.Wing or Course.Solo
    for seed=1,40 do
        local c=Course.new(seed*7919,"kestrel",convoy)
        local x,z=Course.at(c,0);assert(x==0 and z==12,"flights start in the middle")
        local side,least,most=0,99,-99
        for i=1,3000 do
            local nx,nz=Course.at(c,i*.1)
            assert(math.abs(nx)<=f.x+1e-6 and nz>=f.far-1e-6 and nz<=f.near+1e-6,"left the field")
            assert(math.abs(nx-x)<2.2 and math.abs(nz-z)<1.2,"jumped")
            x,z=nx,nz;least=math.min(least,x);most=math.max(most,x);side+=x
        end
        assert(least<-f.x*.6 and most>f.x*.6 and math.abs(side/3000)<f.x*.4,"should use both sides")
    end
end
-- The outermost wing stays on a phone, and the rear wing stays above the controls.
assert(8.2+Course.Wing.x<=12.1 and 18+Course.Wing.near-12<=18)
-- Asking far ahead first gives the same path as asking in order.
local a,b=Course.new(5,"lancer"),Course.new(5,"lancer");Course.at(b,900)
for i=0,500 do local x,z=Course.at(a,i*.37);local p,q=Course.at(b,i*.37);assert(x==p and z==q) end
-- Combat rolls are untouched, and older flights keep the fixed ship.
local still,moving=Run.new(77,{},"vanguard","rookie",nil,"standard",true),Run.new(77,{},"vanguard","rookie",nil,"standard",true)
assert(Run.enableCourse(moving) and not Run.enableCourse(moving) and still.rng==moving.rng)
Run.step(still,.1);assert(not Run.enableCourse(still) and still.px==0 and still.pz==12)
still.px=nil;still.pz=nil;still.decoyX=nil;still.decoyZ=nil
local old=Checkpoint.decode(Checkpoint.encode(still));assert(old.px==0 and old.pz==12 and not old.course);Run.step(old,.1);assert(old.px==0 and old.pz==12)
-- Save and resume in mid-flight continues on the same path.
local s=flight(4242);for _=1,130 do Run.step(s,.1) end
local back=Checkpoint.decode(Checkpoint.encode(s))
for _=1,80 do Run.step(s,.1);Run.step(back,.1);assert(s.px==back.px and s.pz==back.pz) end
back.course=9;assert(not pcall(Checkpoint.decode,Checkpoint.encode(back)))
-- Enemy shots lead the ship and still land, at normal speed and with time slowed.
for _,slowed in ipairs({false,true}) do
    local landed,fired=0,0
    for seed=1,60 do
        local v=flight(seed*104729);for _=1,20+seed do Run.step(v,.1) end
        v.enemies={{id=1,kind="scout",hp=1e6,maxHp=1e6,x=(seed%5-2)*5,z=-12,speed=0,fire=0,interval=1e6,damage=1}}
        if slowed then v.effects.chrono=1e6 end
        Run.step(v,.1);assert(#v.bullets==1 and not v.bullets[1].laneShot);fired+=1
        local before=v.hitId;for _=1,90 do if v.hitId>before then break end;v.effects.chrono=slowed and 1e6 or 0;Run.step(v,.1) end
        if v.hitId>before then landed+=1 end
    end
    assert(landed>=fired*(slowed and .9 or .98),"aimed shots landed "..landed.."/"..fired)
end
-- A shot that misses flies on and can no longer hurt or be harvested.
local m=flight(9);Run.step(m,.1);m.bullets={{id=5,kind="chaff",x=m.px+7,z=m.pz-1,vx=0,vz=15,laneShot=true,convoyZ=11.5,damage=50}}
local hull,shield=m.hull,m.shield;Run.step(m,.1);assert(m.hull==hull and m.shield==shield and m.bullets[1] and m.bullets[1].passed)
for _=1,12 do Run.step(m,.1) end;assert(#m.bullets==0)
-- The beam waits where the ship will be when it fires, even if time slows.
for _,slowed in ipairs({0,1.2,9}) do
    for seed=1,20 do
        local v=flight(seed*31337);for _=1,30 do Run.step(v,.1) end
        v.boss=true;v.director.enabled=true
        v.enemies={{id=1,kind="boss",hp=1e6,maxHp=1e6,x=0,z=-10,speed=0,fire=1e6,interval=1e6,damage=1}}
        v.bossEmitters={1};v.bossBeamDamage=1;v.beam=1.8;v.effects.chrono=slowed
        local x=Run.beamAim(v);local first=x;local event=v.beamEvent
        while v.beamEvent==event do x=Run.beamAim(v);assert(math.abs(x-first)<1.6,"lane wandered");Run.step(v,.1) end
        assert(math.abs(v.px-x)<1.6,"beam fired away from the ship")
    end
end
-- A Convoy flies together: wings keep their places and stay in step with the captain.
local g=Run.new(31,{},"vanguard","rookie",nil,"standard",true)
assert(Run.configureConvoy(g,{{id=1,name="A",shipId="vanguard",pilotId="rookie"},{id=2,name="B",shipId="bulwark",pilotId="rookie"}}) and Run.enableCourse(g) and g.courseWing)
for _=1,200 do if g.phase=="combat" then Run.step(g,.1);assert(math.abs(g.px)<=Course.Wing.x+1e-6) end end
local snap=Run.snapshot(g);assert(snap.course.wing and snap.shipX==g.px and snap.convoy[2].x==-5.4)
print("Course: repeatable path, field limits, saves, leading shots, beam aim, misses and Convoy formation passed")
return true
