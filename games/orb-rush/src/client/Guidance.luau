-- Mode-aware direction guidance. Cached nearest-orb query, responsive arrow.
local RS=game:GetService("ReplicatedStorage")
local ModeRegistry=require(RS.Shared.ModeRegistry)
local Rules=require(RS.Shared.Rules)
local Experience=require(RS.Shared.Experience)
local G={}
function G.create(orbs,guide,arrow,guideText,cyan,gold,purple)
    local nextGuideAt=0
    local cachedTarget,cachedName=nil,""
    local wasFull=false
    local self={}
    function self.update(state,root,t)
    if state and root and guide.Visible then
        local target=nil; local name="BANK"
        local full=state.playing==true and (state.capacity or 0)>0 and state.carry==state.capacity
        if t>=nextGuideAt or full~=wasFull then
        nextGuideAt=t+.20; wasFull=full
        if state.playing then
            local teamFull=(ModeRegistry.get(state.mode).teamPlay) and state.teamGoal and not state.teamGoal.complete and state.seconds>10
            -- Late in the round any carried orbs go to the bank, ahead of events and more orbs.
            local advice=Experience.bankAdvice(state.mode,state.carry,state.seconds,state.capacity) or Experience.bankHurry(state.mode,state.carry,state.seconds,state.capacity)
            local bankNow=advice and (not teamFull or state.carry==state.capacity)
            if (ModeRegistry.get(state.mode).movingVault) and advice then target=state.vaultPos; name=ModeRegistry.get(state.mode).guidanceVaultName(state.vaultMoving)
            elseif (ModeRegistry.get(state.mode).fullHaulOnly) and bankNow then
                target=Vector3.zero
                if state.relayPos and t<state.relayUntil and (root.Position-state.relayPos).Magnitude<root.Position.Magnitude then target=state.relayPos; name="RELAY BANK" end
            elseif state.chargePos and t<state.chargeUntil and not state.chargeUsed and state.dashReadyAt>t and state.carry<7 and (root.Position-state.chargePos).Magnitude<18 then target=state.chargePos; name="RECHARGE"
            elseif (not ModeRegistry.get(state.mode).fullHaulOnly) and (not teamFull or state.carry==state.capacity) and Experience.canDeposit(state.mode,state.carry,state.seconds,state.capacity) and state.relayPos and t<state.relayUntil and (root.Position-state.relayPos).Magnitude<root.Position.Magnitude then target=state.relayPos; name="RELAY BANK"
            elseif bankNow then target=ModeRegistry.get(state.mode).primaryBank(state.vaultPos,Vector3.zero)
            elseif state.carry<10 and state.eventPos and t<state.eventUntil and state.seconds>10 then target=state.eventPos; name=state.eventName=="ORB STORM" and "ORB STORM" or "ORB EVENT"
            else
                local nearest,nearestDistance=nil,math.huge
                for _,orb in ipairs(orbs:GetChildren()) do
                    local kind=orb:GetAttribute("Kind"); local value=Rules.Orbs[kind]
                    if value and value+state.carry<=state.capacity then
                        local delta=orb.Position-root.Position
                        local dist=Vector3.new(delta.X,0,delta.Z).Magnitude+math.abs(delta.Y)*2
                        if dist<nearestDistance then nearest,nearestDistance=orb,dist end
                    end
                end
                local powerTarget,powerDistance=nil,18
                if not state.power and state.carry<=6 and state.seconds>10 then
                    for _,pickup in ipairs(state.powerTargets or {}) do
                        local d=(root.Position-pickup.pos).Magnitude
                        if (pickup.kind~="capacity" or state.capacity<Rules.MaxCapacity) and d<powerDistance then powerTarget,powerDistance=pickup,d end
                    end
                end
                if powerTarget then target=powerTarget.pos; name=({magnet="MAGNET",jump="DOUBLE JUMP",dash="QUICK DASH",capacity="+1 CARRY"})[powerTarget.kind] or "POWER"
                elseif nearest and state.seconds>10 then target=nearest.Position; name="ORB +"..Rules.Orbs[nearest:GetAttribute("Kind")]
                elseif Experience.canDeposit(state.mode,state.carry,state.seconds,state.capacity) then target=ModeRegistry.get(state.mode).primaryBank(state.vaultPos,Vector3.zero)
                else name="FIND FITTING ORBS" end
            end
            local cut=state.bankCut
            if cut and target and target.Magnitude<.01 and state.carry>0 and bankNow and root.Position.Y<5.2 then
                local offset=root.Position-cut.entry
                local lateral=offset:Dot(cut.right)
                local depth=offset:Dot(cut.outward)
                if depth>-.8 and math.abs(lateral)<=12 then
                    target=(math.abs(lateral)>1 and cut.runup or cut.entry-cut.outward*3)
                    name="BANK CUT"
                end
            end
        elseif state.tutorial==0 then target=state.practiceOrb; name="PRACTICE ORB"
        elseif state.tutorial==1 then target=state.practiceBoost; name="BOOST PAD"
        elseif state.tutorial==2 then target=state.practiceBank; name="PRACTICE BANK"
        elseif state.activityTarget then target=state.activityTarget; name="NEXT TARGET"
        elseif state.trialTarget and state.trial and state.trial.start then target=state.trialTarget; name=state.trial.next==1 and "TRIAL START" or ("STEP "..state.trial.next)
        else name="READY TO PLAY" end
        cachedTarget,cachedName=target,name
        end
        target,name=cachedTarget,cachedName
        arrow.Visible=target~=nil
        guideText.Position=target and UDim2.fromOffset(52,2) or UDim2.fromOffset(8,2)
        guideText.Size=target and UDim2.new(1,-58,1,-4) or UDim2.new(1,-16,1,-4)
        guideText.TextXAlignment=target and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
        local cam=workspace.CurrentCamera
        if target and cam then
            local delta=target-root.Position
            local relative=cam.CFrame:VectorToObjectSpace(Vector3.new(delta.X,0,delta.Z))
            arrow.Rotation=math.deg(math.atan2(relative.X,-relative.Z))
            guideText.Text=full and "BANK NOW" or (name.."  "..math.floor(Vector3.new(delta.X,0,delta.Z).Magnitude).." studs")
            local color=(full or name=="BANK" or name=="BANK CUT" or name=="PRACTICE BANK" or name=="RELAY BANK" or name=="ACTIVE VAULT" or name=="MOVING VAULT") and gold or ((name=="ORB EVENT" or name=="ORB STORM") and purple or cyan)
            arrow.TextColor3=color; guideText.TextColor3=color
        else arrow.Rotation=0; guideText.Text=full and "BANK NOW" or name; guideText.TextColor3=full and gold or cyan end
    end

    end
    return self
end
return G
