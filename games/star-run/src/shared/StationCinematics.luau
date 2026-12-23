-- Authored station shots shared by the live renderer and headless tests.
-- Positions are world-space studs, time in seconds; no game state changes.
local Layout=if script then require(script.Parent.StarportLayout) else require("./StarportLayout")
local C={}
C.Durations={depart=5.6,recovery=8.4,returnShip=6.4}
local B=Layout.Bay
local R=Layout.RecoveryBay
local function frame(t,x,y,z,cx,cy,cz,gate,thrust,yaw,fov,caption)
    return {t=t,p={x,y,z},camera={cx,cy,cz},gate=gate,thrust=thrust,yaw=yaw,fov=fov,caption=caption}
end
local shots={
    depart={
        frame(0,B.x,B.y,B.z,18,10,-13,0,.12,0,54,"Engines on"),
        frame(.8,B.x,B.y,B.z,15,9,-12,.20,.30,0,54,"Opening the doors"),
        frame(1.7,B.x,6.2,B.z-2,13,10,-15,1,.65,0,56,"Lift-off"),
        frame(2.7,B.x,6.4,-39,12,10,-27,1,.85,0,58,"Clear to go"),
        frame(3.8,B.x,6.4,-67,11,10,-55,1,1,0,60,"Leaving Starport One"),
        frame(5.0,B.x,7,-103,15,12,-85,1,1,0,62,"Ready to jump"),
        frame(5.6,B.x,7.5,-123,17,13,-100,1,1,0,62,"Here we go"),
    },
    recovery={
        frame(0,-8,7.5,-99,8,11,-110,1,.65,math.pi,54,"We got your signal"),
        frame(1.4,-8,7.5,-73,5,10,-85,1,.60,math.pi,54,"There's your capsule"),
        frame(2.6,-8,7.5,-47,4,10,-59,1,.45,math.pi,55,"Bringing you in"),
        frame(3.9,-11,7.2,-15,3,10,-27,1,.35,math.pi+.12,55,"Heading for the landing pad"),
        frame(5.2,-17,4.8,9,-5,9,-2,0,.22,math.pi+.25,54,"Slowing down"),
        frame(6.2,R.x,R.y,R.z,-8,7,31,0,.08,math.pi,50,"Safe and sound"),
        frame(8.4,R.x,R.y,R.z,-3,7,32,0,0,math.pi,52,"Welcome home"),
    },
    returnShip={
        frame(0,0,6.5,-101,12,11,-114,1,.70,math.pi,56,"Almost home"),
        frame(1.6,0,6.5,-77,12,10,-88,1,.55,math.pi,56,"Cleared to dock"),
        frame(3.1,0,6.5,-48,10,10,-60,1,.40,math.pi,56,"Through the doors"),
        frame(4.5,B.x,B.y,B.z,15,10,-14,0,.15,math.pi,54,"Docking"),
        frame(5.5,B.x,B.y,B.z,17,10,-13,0,0,0,54,"Docked"),
        frame(6.4,B.x,B.y,B.z,17,10,-13,0,0,0,54,"Welcome back"),
    },
}
local function lerp(a,b,t) return a+(b-a)*t end
local function vec(a,b,t) return {lerp(a[1],b[1],t),lerp(a[2],b[2],t),lerp(a[3],b[3],t)} end
function C.sample(kind,elapsed)
    local list=assert(shots[kind],"unknown cinematic")
    local duration=C.Durations[kind]
    local t=math.clamp(elapsed,0,duration)
    local a,b=list[1],list[2]
    for i=1,#list-1 do
        a,b=list[i],list[i+1]
        if t<=b.t then break end
    end
    local u=math.clamp((t-a.t)/(b.t-a.t),0,1)
    -- Continuous travel; smooth camera, shutter and rotation between shots.
    local ease=u*u*(3-2*u)
    local pos=vec(a.p,b.p,u)
    return {
        p=pos,camera=vec(a.camera,b.camera,u),gate=lerp(a.gate,b.gate,ease),
        thrust=lerp(a.thrust,b.thrust,u),yaw=lerp(a.yaw,b.yaw,ease),fov=lerp(a.fov,b.fov,ease),
        caption=u>=1 and b.caption or a.caption,progress=t/duration,done=t>=duration,
        fade=kind=="depart" and math.clamp((t-(duration-.22))/.22,0,1) or 0,
    }
end
return C
