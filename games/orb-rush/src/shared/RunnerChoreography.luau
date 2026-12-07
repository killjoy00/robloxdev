-- Authored choreography, pure math. Visual transforms only.
local A={}
local TAU=2*math.pi
local function smooth(u) u=math.clamp(u,0,1); return u*u*(3-2*u) end
local function key(t,frames)
    if t<=frames[1][1] then return frames[1][2] end
    for i=2,#frames do
        local a,b=frames[i-1],frames[i]
        if t<=b[1] then return a[2]+(b[2]-a[2])*smooth((t-a[1])/(b[1]-a[1])) end
    end
    return frames[#frames][2]
end
local envelopes={
    dash={{0,0},{.10,.55},{.28,1},{.63,.92},{.85,.25},{1,0}},
    bank={{0,0},{.16,.40},{.32,1},{.58,1},{.77,.45},{1,0}},
    jump={{0,0},{.12,.55},{.34,1},{.66,.75},{.88,.22},{1,0}},
    land={{0,0},{.18,1},{.48,.75},{.78,.22},{1,0}},
    victory={{0,0},{.08,.68},{.20,1},{.78,1},{.92,.5},{1,0}},
}
function A.envelope(event,phase)
    local curve=envelopes[event]
    return curve and key(math.clamp(phase,0,1),curve) or 0
end
-- Foot target in the local sagittal plane. Stance follows the ground;
-- swing lifts, then eases into contact. Distinct left/right phases.
function A.foot(phase,blend)
    local u=(phase/TAU)%1
    local stride=.83*blend
    local lift=0
    local z
    if u<.58 then z=-stride+2*stride*(u/.58)
    else
        local f=(u-.58)/.42
        z=stride*(1-2*smooth(f)); lift=math.sin(math.pi*f)^1.4*.48*blend
    end
    return z,lift
end
-- Two-link solve from a hip origin; flex knees forward. Clamp unreachable
-- targets before acos, so no NaNs and no stretched/teleporting joints.
function A.leg(y,z,a,b)
    local distance=math.sqrt(y*y+z*z)
    local d=math.clamp(distance,math.abs(a-b)+.0001,a+b-.0001)
    local aim=math.atan2(-z,-y)
    local hip=aim+math.acos(math.clamp((a*a+d*d-b*b)/(2*a*d),-1,1))
    local knee=-math.acos(math.clamp((d*d-a*a-b*b)/(2*a*b),-1,1))
    return hip,knee,d
end
function A.runSample(phase,blend,turn,accel,age,event)
    local weight=A.envelope(event,age)
    local dash=event=="dash" and weight or 0
    local bank=event=="bank" and weight or 0
    local cheer=event=="victory" and weight or 0
    local wave=math.sin(phase)
    return {
        bob=(.06+.07*math.abs(math.cos(phase)))*blend,
        pitch=-.08*blend-.18*dash-.09*bank-.10*accel,
        roll=.045*wave*blend+.12*turn,
        twist=.09*wave*blend-.10*turn,
        headPitch=.055*blend+.14*dash,
        arm=wave*.56*blend,
        elbow=.20+.50*blend,
        dash=dash,bank=bank,cheer=cheer,
        cheerWave=cheer*math.sin(age*TAU*2.5)*.14
    }
end
return A
