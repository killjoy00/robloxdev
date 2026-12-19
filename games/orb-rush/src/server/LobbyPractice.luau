-- Owns ordered parkour and sprint state; competitive score remains isolated.
local RS=game:GetService("ReplicatedStorage")
local Experience=require(RS.Shared.Experience)
local Arcade=require(RS.Shared.Arcade)
local Modes=require(RS.Shared.Modes)
local Arena=require(script.Parent.Arena)
local Practice={}
local function planar(v) return Vector3.new(v.X,0,v.Z) end
function Practice.step(p,st,root,hum,lobby,clock,place,lobbyPos,fx,onArcadeBest)
    local relative=root.Position-Arena.Lobby
    if root.Position.Y< -8 or relative.Y>26 or math.abs(relative.X)>48 or relative.Z< -30 or relative.Z>76 then
        st.trial={next=1,best=st.trial.best,finished=0}; st.trialContact=nil; st.activity=nil; st.activityContact=nil; place(p,lobbyPos(p)); return
    end
    if st.tutorial>=3 then
        local activity=st.activity
        if activity and activity.start then
            local station=lobby.activities[activity.kind]
            if clock()>=activity.deadline then
                st.activity=nil; st.activityContact=nil; fx:FireClient(p,"activityTimeout",Arcade.Activities[activity.kind].name)
            else
                local contact=nil
                for i,point in ipairs(station.points) do if (root.Position-point).Magnitude<=3 then contact=i; break end end
                if contact and contact~=st.activityContact then
                    local nextRun,finished=Arcade.activityHit(activity,contact,clock())
                    st.activity=nextRun
                    if finished then
                        st.activityBests[activity.kind]=nextRun.best
                        if onArcadeBest then onArcadeBest(p,activity.kind,nextRun.finished) end
                        fx:FireClient(p,"activityFinish",nextRun.finished,nextRun.best)
                    elseif nextRun~=activity then fx:FireClient(p,"activityStep",nextRun.next-1,#nextRun.order) end
                end
                st.activityContact=contact
            end
            return
        end
        if st.trial.start and clock()-st.trial.start>120 then st.trial={next=1,best=st.trial.best,finished=0}; st.trialContact=nil end
        local contact=nil
        for i,point in ipairs(lobby.checkpoints) do
            if (point-root.Position).Magnitude<2.6 then contact=i; break end
        end
        if contact and st.trialContact~=contact then
            local old=st.trial
            local nextRun,finished=Modes.checkpoint(old,contact,#lobby.checkpoints,clock())
            st.trial=nextRun
            if finished then
                if onArcadeBest then onArcadeBest(p,"parkour",nextRun.finished) end
                fx:FireClient(p,"trialFinish",nextRun.finished,nextRun.best)
            elseif nextRun~=old then fx:FireClient(p,"trialStep",contact,#lobby.checkpoints) end
        end
        st.trialContact=contact
    end
    if st.queued or st.tutorial>=3 then return end
    local step=st.tutorial
    if step==0 and (root.Position-Arena.PracticeOrb).Magnitude<5 then
        step=Experience.tutorial(step,"pickup")
    elseif step==1 and Experience.practiceBoostContact(planar(root.Position-Arena.PracticeBoost).Magnitude,root.Position.Y-Arena.PracticeBoost.Y) then
        local t=clock()
        if t>=st.boostUntil then st.boostStart=t end
        st.boostUntil=t+1.25; hum.WalkSpeed=34
        local v=root.AssemblyLinearVelocity; local direction=planar(v)
        if direction.Magnitude>.5 then root.AssemblyLinearVelocity=direction.Unit*34+Vector3.new(0,v.Y,0) end
        fx:FireClient(p,"practiceBoost",root.Position,root.AssemblyLinearVelocity,t)
        step=Experience.tutorial(step,"boost")
    elseif step==2 and planar(root.Position-Arena.PracticeBank).Magnitude<8 and math.abs(root.Position.Y)<8 then
        step=Experience.tutorial(step,"bank")
    end
    if step~=st.tutorial then
        st.tutorial=step
        if p.Character then p.Character:SetAttribute("OrbRushCarry",Experience.practiceCarry(step)) end
        fx:FireClient(p,"practice",step,root.Position)
        return step
    end
end
return Practice
