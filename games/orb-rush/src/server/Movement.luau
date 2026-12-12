-- Authoritative movement and ability validation. Receives explicit match context.
local RS=game:GetService("ReplicatedStorage")
local Rules=require(RS.Shared.Rules)
local Experience=require(RS.Shared.Experience)
local Motion={}
local function planar(v) return Vector3.new(v.X,0,v.Z) end
function Motion.reset(st,position,now)
    st.accepted=position; st.sampleAt=now; st.windowPos=position; st.windowAt=st.sampleAt
    st.railIntent=Vector3.zero; st.railRide=nil; st.airUntil=0
    st.dashUntil=0; st.dashStart=0; st.boostUntil=0; st.boostStart=0; st.padAt=0; st.mechanicAt=0; st.railAt=0; st.railCueAt=0; st.launchAt=0; st.rejectUntil=0
end
function Motion.eligible(st,p,root,t,lose,place)
    if not st or not root or not st.accepted then return false end
    local pos=root.Position
    if math.abs(pos.X)>61 or math.abs(pos.Z)>61 or pos.Y< -8 or pos.Y>35 then
        lose(p,"Out of bounds"); place(p,st.roundSpawn); st.rejectUntil=t+.5; return false
    end
    local dt=math.clamp(t-st.sampleAt,.05,.65)
    local limit=Experience.speed(t,st.dashUntil,st.boostUntil)
    local delta=planar(pos-st.accepted).Magnitude
    local windowDt=t-st.windowAt
    local tooFast=delta>Experience.travelBudget(t-dt,t,st.dashUntil,st.boostUntil,st.dashStart,st.boostStart)+5
    if windowDt>=.6 then
        tooFast=tooFast or planar(pos-st.windowPos).Magnitude>math.max(34*windowDt,Experience.travelBudget(st.windowAt,t,st.dashUntil,st.boostUntil,st.dashStart,st.boostStart))+8
        st.windowPos=pos; st.windowAt=t
    end
    if tooFast then
        local corrected=st.accepted
        p.Character:PivotTo(CFrame.new(corrected)); root.AssemblyLinearVelocity=Vector3.zero
        Motion.reset(st,corrected,t); st.rejectUntil=t+.7
        return false
    end
    st.railIntent=planar(pos-st.accepted)/dt
    st.accepted=pos; st.sampleAt=t
    return t>=st.rejectUntil
end
function Motion.dash(st,root,hum,t,arg,training,lobbyPos)
        if not root or not hum or not st.accepted or not Rules.dashReady(t,st.nextDash,t>=st.rejectUntil) then return nil end
        if not training and planar(root.Position-st.accepted).Magnitude>10 then return nil end
        if training and (root.Position-lobbyPos).Magnitude>32 then return nil end
        -- The native MoveDirection is client-side; accept only a finite unit intent, not position or speed.
        local d=planar(root.CFrame.LookVector)
        if typeof(arg)=="Vector3" and arg.X==arg.X and arg.Z==arg.Z and math.abs(arg.X)<=1.01 and math.abs(arg.Z)<=1.01 then
            local proposed=planar(arg); if proposed.Magnitude>.1 and proposed.Magnitude<=1.05 then d=proposed.Unit end
        end
        if d.Magnitude<.1 then return nil end
        st.nextDash=t+Rules.DashCooldown; st.dashUntil=t+Rules.DashDuration; st.dashStart=t
        hum.WalkSpeed=Rules.DashSpeed
        root.AssemblyLinearVelocity=d.Unit*Rules.DashSpeed+Vector3.new(0,root.AssemblyLinearVelocity.Y,0)
    return d.Unit
end
return Motion
