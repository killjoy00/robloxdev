-- The autopilot flight path, ported from the original StarRun simulation.gd.
-- A seeded course of short legs that never reacts to threats, so the same flight
-- always flies the same way and enemies can aim at where the ship is going.
-- It has its own random numbers: combat and draft rolls never change.
local C={}
C.Version=1
C.Home={x=0,z=12}
-- Studs. The ship stays on a phone held upright, below the enemy line and above the controls.
C.Solo={x=9.8,near=12,far=7.5,sideways=12.7,forward=3}
-- A Convoy moves as one formation, so the outer wings limit how far it can go.
C.Wing={x=3.8,near=12,far=9.5,sideways=5.5,forward=1.6}
-- How restless each ship is. Higher means shorter legs.
C.Movement={vanguard=1,kestrel=1.30,bulwark=.75,wraith=1.12,arcwing=1.18,haven=.87,lancer=1.05}
local function extend(c,untilTime)
    local field=c.field
    local function rand() c.rng=(c.rng*48271)%2147483647;return c.rng/2147483647 end
    local function range(a) return (rand()*2-1)*a end
    local last=c.legs[#c.legs]
    while last.t<untilTime do
        local t=last.t+(1.65+rand()*1.15)/c.movement
        local dx,dz=range(field.sideways),range(field.forward)
        -- Now and then the ship holds nearly straight.
        if rand()<.05 then dx,dz=range(.9),range(.3) end
        last={t=t,x=math.clamp(last.x+dx,-field.x,field.x),z=math.clamp(last.z+dz,field.far,field.near)}
        table.insert(c.legs,last)
    end
end
function C.new(seed,shipId,convoy)
    -- A few warm-up rolls keep neighbouring seeds from starting alike.
    local rng=(seed*7+88651)%2147483646+1
    for _=1,4 do rng=(rng*48271)%2147483647 end
    local home=C.Home
    return {rng=rng,movement=C.Movement[shipId] or 1,field=convoy and C.Wing or C.Solo,
        legs={{t=-6,x=home.x,z=home.z},{t=0,x=home.x,z=home.z}}}
end
-- Smooth curve through the legs. Handles stay inside the field, so the ship never overshoots it.
function C.at(c,t)
    local legs=c.legs
    t=math.max(0,t)
    if #legs<4 or t>=legs[#legs-2].t then extend(c,t+45) end
    local lo,hi=2,#legs-2
    while lo<hi do
        local mid=math.floor((lo+hi)/2)
        if t>legs[mid+1].t then lo=mid+1 else hi=mid end
    end
    local p0,a,b,p3=legs[lo-1],legs[lo],legs[lo+1],legs[lo+2]
    local d=b.t-a.t
    local u=math.clamp((t-a.t)/d,0,1);local v=1-u
    local field=c.field
    local function curve(k,low,high)
        local h1=math.clamp(a[k]+(b[k]-p0[k])/(b.t-p0.t)*d/3,low,high)
        local h2=math.clamp(b[k]-(p3[k]-a[k])/(p3.t-a.t)*d/3,low,high)
        return a[k]*v^3+3*h1*v*v*u+3*h2*v*u*u+b[k]*u^3
    end
    return curve("x",-field.x,field.x),curve("z",field.far,field.near)
end
return C
