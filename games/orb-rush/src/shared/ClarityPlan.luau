-- Shared presentation layout, in studs. Gameplay timing/values unchanged.
local P={}
P.arenaHalf=58
P.sceneryEdge=60
P.padRadius=7
P.padHeadroom=8
P.bankRadius=10
P.bankHeadroom=7
P.lobbyOrigin={0,0,165}
P.podium={-34,0,185}
P.lobbyCorridor={x0=-10,x1=10,z0=150,z1=234}
P.practiceOrb={-24,2.3,160}
P.practiceBank={24,0,160}
P.practiceBoost={0,0,160}
P.locker={-16.5,1.2,153}
P.vaults={{-15,0,-20},{15,0,-20},{0,0,24}}
function P.outside(x,z,hx,hz)
    return math.abs(x)-hx>=P.sceneryEdge or math.abs(z)-hz>=P.sceneryEdge
end
function P.circleBox(x,z,r,bx,bz,hx,hz)
    local dx=math.max(0,math.abs(x-bx)-hx)
    local dz=math.max(0,math.abs(z-bz)-hz)
    return dx*dx+dz*dz<r*r
end
function P.intersectsZone(zone,b)
    return b.y+b.hy>zone.y+.55 and b.y-b.hy<zone.y+zone.height
        and P.circleBox(zone.x,zone.z,zone.radius,b.x,b.z,b.hx,b.hz)
end
-- Conservative continuous travel envelope, not only the deck's initial position.
function P.sweepX(b,centerX,halfTravel)
    return {x=centerX,y=b.y,z=b.z,hx=b.hx+halfTravel,hy=b.hy,hz=b.hz}
end
-- Segment vs oriented box: callers transform the endpoints into part space.
-- Test the complete finite segment, including a point inside the box.
function P.segmentBox(ax,ay,az,bx,by,bz,hx,hy,hz)
    local enter,leave=0,1
    local function slab(a,b,h)
        local d=b-a
        if math.abs(d)<1e-8 then return math.abs(a)<=h end
        local first,last=(-h-a)/d,(h-a)/d
        if first>last then first,last=last,first end
        enter=math.max(enter,first); leave=math.min(leave,last)
        return enter<=leave
    end
    return slab(ax,bx,hx) and slab(ay,by,hy) and slab(az,bz,hz)
end
function P.corridor(b)
    local c=P.lobbyCorridor
    return b.x+b.hx>c.x0 and b.x-b.hx<c.x1 and b.z+b.hz>c.z0 and b.z-b.hz<c.z1 and b.y+b.hy>.55 and b.y-b.hy<8
end
return P
