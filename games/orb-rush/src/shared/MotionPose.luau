-- Authored normalized joint offsets, shared across R6/R15. No position or score changes.
local A=if script then require(script.Parent.RunnerChoreography) else require("./RunnerChoreography")
local P={}
P.Duration={dash=.36,bank=.58,land=.25,jump=.48,victory=3.6}
local function vec(x,y,z) return {x or 0,y or 0,z or 0} end
function P.sample(speed,stride,event,age,turn,acceleration)
    local s=math.clamp(speed/20,0,1)
    local a=math.sin(stride)
    local b=math.cos(stride)
    local p={
        root=vec(-.12*s,0,.035*a*s),waist=vec(-.10*s,.08*a*s,0),neck=vec(.06*s,-.05*a*s,0),
        ls=vec(a*.42*s,0,-.12*s),rs=vec(-a*.42*s,0,.12*s),
        le=vec(-(.20+.25*math.max(0,b))*s,0,0),re=vec(-(.20+.25*math.max(0,-b))*s,0,0),
        lh=vec(-a*.26*s,0,.025*s),rh=vec(a*.26*s,0,-.025*s),
        lk=vec(.23*math.max(0,a)*s,0,0),rk=vec(.23*math.max(0,-a)*s,0,0),
        la=vec(-.08*b*s,0,0),ra=vec(.08*b*s,0,0),
    }
    local lean=math.clamp(acceleration or 0,-1,1)*.10
    local yaw=math.clamp(turn or 0,-1,1)*.14
    p.root[1]-=lean; p.root[3]+=yaw
    p.waist[1]-=lean*.65; p.waist[2]+=yaw; p.neck[2]-=yaw*.5
    local duration=P.Duration[event]
    if not duration or age<0 or age>=duration then return p end
    local phase=age/duration
    local weight=A.envelope(event,phase)
    local function add(key,x,y,z)
        local v=p[key]; v[1]+=x*weight; v[2]+=y*weight; v[3]+=z*weight
    end
    if event=="dash" then
        add("root",-.45,0,0); add("waist",-.35,0,0); add("neck",.3,0,0)
        add("ls",.85,0,-.22); add("rs",.85,0,.22)
        add("lh",-.3,0,0); add("rh",.24,0,0); add("lk",.45,0,0); add("rk",.22,0,0)
        add("le",-.22,0,0); add("re",-.22,0,0); add("la",-.12,0,0); add("ra",-.12,0,0)
    elseif event=="bank" then
        local arc=math.sin(phase*math.pi)
        add("ls",-1.05*arc,.25,-.26); add("rs",-1.05*arc,-.25,.26)
        add("le",-.50,0,0); add("re",-.50,0,0); add("waist",-.14,0,0)
        add("neck",.09,0,0); add("root",-.06,0,0)
    elseif event=="jump" then
        add("ls",-.40,0,-.6); add("rs",-.40,0,.6); add("lh",-.50,0,0); add("rh",-.26,0,0)
        add("lk",.55,0,0); add("rk",.32,0,0)
    elseif event=="land" then
        add("root",-.16,0,0); add("ls",.18,0,-.15); add("rs",.18,0,.15); add("lh",-.18,0,0); add("rh",-.18,0,0); add("lk",.38,0,0); add("rk",.38,0,0)
    elseif event=="victory" then
        local cheer=math.sin(age*7)
        add("ls",-1.25+.18*cheer,0,-.7); add("rs",-1.25-.18*cheer,0,.7)
        add("le",-.35,0,0); add("re",-.35,0,0); add("waist",0,.18*cheer,.10*cheer)
        add("neck",-.12,0,0)
    end
    return p
end
return P
