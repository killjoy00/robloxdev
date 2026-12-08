-- Non-authoritative local scene animation and distance-based detail policy.
-- Never move collision geometry or an authoritative collectible root.
local Tags=game:GetService("CollectionService")
local Motion=require(game:GetService("ReplicatedStorage").Shared.ArenaMotion)
local Scene={}
function Scene.create(world)
    local entries={}
    local nextScan=0
    local self={}
    function self.update(t,focus,quality,motion,finalRush)
        if t>=nextScan then
            nextScan=t+.8
            local found={}
            for _,p in ipairs(Tags:GetTagged("OrbRushSceneDetail")) do
                if p:IsA("BasePart") and p:IsDescendantOf(world) and p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch then
                    found[p]=entries[p] or {base=p.CFrame,kind=p:GetAttribute("SceneMotion"),threshold=p:GetAttribute("DetailDistance") or 110,pivot=p:GetAttribute("ScenePivot"),phase=p:GetAttribute("ScenePhase") or 0,alpha=p:GetAttribute("SceneAlpha"),emitter=p:GetAttribute("SceneEmitter") and p:FindFirstChildWhichIsA("ParticleEmitter",true) or nil}
                end
            end
            for p,e in pairs(entries) do if not found[p] and p.Parent then p.LocalTransparencyModifier=0; if e.kind then p.CFrame=e.base end; if e.alpha~=nil then p.Transparency=e.alpha end end end
            entries=found
        end
        for p,e in pairs(entries) do
            if p.Parent and (p.CanCollide or p.CanQuery or p.CanTouch or not p.Anchored) then
                -- Never animate a part that became authoritative between scans.
                if e.kind then p.CFrame=e.base end; if e.alpha~=nil then p.Transparency=e.alpha end
                p.LocalTransparencyModifier=0; if e.emitter then e.emitter.Enabled=false end; entries[p]=nil
            elseif p.Parent then
                local distance=focus and (e.base.Position-focus).Magnitude or math.huge
                local limit=quality.avatarDistance<=48 and e.threshold*.58 or (quality.avatarDistance<=72 and e.threshold*.80 or e.threshold)
                -- Three visual levels: near animated, mid static/fading, far hidden.
                local fade=math.clamp((distance-limit*.82)/math.max(1,limit*.18),0,1)
                local near=distance<limit*.66
                p.LocalTransparencyModifier=fade
                if e.emitter then e.emitter.Enabled=near and motion and quality.particles>.3 end
                if e.pivot and near and motion and quality.avatarDistance>48 then
                    local x,y,z,rx,ry,rz,alpha=Motion.sample(e.kind,t,e.phase,finalRush==true)
                    p.CFrame=CFrame.new(e.pivot+Vector3.new(x,y,z))*CFrame.Angles(rx,ry,rz)*CFrame.new(-e.pivot)*e.base
                    if alpha~=nil then p.Transparency=alpha end
                elseif e.pivot then
                    if p.CFrame~=e.base then p.CFrame=e.base end
                    if e.alpha~=nil and p.Transparency~=e.alpha then p.Transparency=e.alpha end
                elseif e.kind and near and motion then
                    if e.kind=="rotor" then p.CFrame=e.base*CFrame.Angles(0,t*.7,0)
                    elseif e.kind=="float" then p.CFrame=e.base+Vector3.new(0,.5*math.sin(t*.8+e.base.Position.X),0)
                    elseif e.kind=="water" then p.CFrame=e.base+Vector3.new(0,.07*math.sin(t*1.4),0)
                    elseif e.kind=="sweep" then p.CFrame=e.base*CFrame.Angles(0,math.sin(t*.5)*.55,0) end
                elseif e.kind and p.CFrame~=e.base then p.CFrame=e.base end
            end
        end
    end
    return self
end
return Scene
