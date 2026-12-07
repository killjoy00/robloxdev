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
function A.foot(phase,blend,personality)
    local u=(phase/TAU)%1
    local style=({{1.02,.95},{1.13,1.12},{.91,1.10},{.95,.80},{1.00,.88},{1.08,1.16}})[personality or 1]
    if not personality then style={1,1} end
    local stride=.83*blend*style[1]
    local lift=0
    local z
    if u<.58 then z=-stride+2*stride*(u/.58)
    else
        local f=(u-.58)/.42
        z=stride*(1-2*smooth(f)); lift=math.sin(math.pi*f)^1.4*.48*blend*style[2]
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
-- Personality profiles affect only visual choreography, never navigation,
-- speed, ability cooldowns, score, or the bot decision policy.
local styles={
    {arm=.57,elbow=.46,lean=.08,roll=.04,style="salute"},
    {arm=.72,elbow=.62,lean=.14,roll=.035,style="pump"},
    {arm=.43,elbow=.36,lean=.04,roll=.07,style="ta-da"},
    {arm=.46,elbow=.58,lean=.06,roll=.025,style="scan"},
    {arm=.51,elbow=.40,lean=.055,roll=.055,style="bow"},
    {arm=.67,elbow=.50,lean=.11,roll=.045,style="double"},
}
function A.victory(personality,phase)
    local t=math.clamp(phase,0,1)
    local w=A.envelope("victory",t)
    local style=styles[personality or 1].style
    local pulse=math.sin(t*TAU*2.2)*.16*w
    local pose={left=0,right=0,leftElbow=0,rightElbow=0,body=0,twist=0,head=0,wide=0,kneel=0}
    if style=="salute" then
        pose.right=-1.76*w; pose.rightElbow=-1.04*w; pose.left=-.28*w
        pose.head=.10*w; pose.twist=.16*w
    elseif style=="pump" then
        pose.right=(-1.70+pulse)*w; pose.rightElbow=-.48*w
        pose.left=(-.95-pulse)*w; pose.leftElbow=-.68*w; pose.body=-.08*w
    elseif style=="ta-da" then
        pose.left=-1.26*w; pose.right=-1.26*w; pose.wide=.68*w
        pose.head=-.14*w; pose.twist=.10*w*math.sin(t*TAU)
    elseif style=="scan" then
        pose.left=-.60*w; pose.leftElbow=-.94*w; pose.right=-1.05*w; pose.rightElbow=-.66*w
        pose.head=.14*w*math.sin(t*TAU*2); pose.twist=.20*w*math.sin(t*TAU)
    elseif style=="bow" then
        pose.body=.30*w*math.sin(math.pi*t); pose.head=.22*w; pose.left=-.45*w; pose.right=-.38*w
        pose.kneel=.12*w
    else
        pose.left=(-1.70+pulse)*w; pose.right=(-1.70-pulse)*w
        pose.leftElbow=-.38*w; pose.rightElbow=-.38*w; pose.wide=.28*w; pose.body=-.09*w
    end
    return pose
end
function A.runSample(phase,blend,turn,accel,age,event,personality,idleTime)
    local style=styles[personality or 1]
    local weight=A.envelope(event,age)
    local dash=event=="dash" and weight or 0
    local bank=event=="bank" and weight or 0
    local cheer=event=="victory" and weight or 0
    local wave=math.sin(phase)
    local idle=(1-blend)*(1-math.max(dash,bank,cheer))
    local breath=math.sin((idleTime or 0)*2.2+(personality or 1)*.72)*idle
    local victory=A.victory(personality,event=="victory" and age or 0)
    return {
        bob=(.055+.075*math.abs(math.cos(phase)))*blend+.025*breath,
        pitch=-style.lean*blend-.18*dash-.09*bank-.10*accel+victory.body,
        roll=style.roll*wave*blend+.12*turn+.022*breath,
        twist=.09*wave*blend-.10*turn+victory.twist,
        headPitch=.055*blend+.14*dash+.032*breath+victory.head,
        arm=wave*style.arm*blend,
        elbow=.20+style.elbow*blend,
        dash=dash,bank=bank,cheer=cheer,victory=victory,
    }
end
return A
