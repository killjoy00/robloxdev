-- Local visual relief only. Do not change native camera control, collision,
-- collectible visibility, opponents, or authoritative part transparency.
local RS=game:GetService("ReplicatedStorage")
local Tags=game:GetService("CollectionService")
local Plan=require(RS.Shared.ClarityPlan)
local C={}
local TAG="OrbRushCameraRelief"
function C.eligible(p,world,coarse)
    return p:IsA("BasePart") and Tags:HasTag(p,TAG) and p.Anchored
        and not p.CanCollide and not p.CanTouch and not p.CanQuery
        and p.Transparency<.90 and (p:IsDescendantOf(world) or (coarse~=nil and p:IsDescendantOf(coarse)))
end
local function crosses(part,from,to)
    local a,b=part.CFrame:PointToObjectSpace(from),part.CFrame:PointToObjectSpace(to)
    local s=part.Size*.5
    return Plan.segmentBox(a.X,a.Y,a.Z,b.X,b.Y,b.Z,s.X,s.Y,s.Z)
end
function C.create(world)
    local self={}
    local hidden={}
    local candidates={}
    local nextScan=-math.huge
    -- Restore only our own contribution, before SceneDetail/MeshLOD writes.
    -- A removed part that streams back in must not retain our old override.
    function self.clear()
        for p,e in pairs(hidden) do
            if p.LocalTransparencyModifier==e.applied then p.LocalTransparencyModifier=e.old end
        end
        table.clear(hidden)
    end
    function self.update(t,cameraFrame,rootPosition,velocity)
        self.clear()
        if not cameraFrame or not rootPosition then nextScan=-math.huge; table.clear(candidates); return 0 end
        if t>=nextScan then
            nextScan=t+.20
            candidates=Tags:GetTagged(TAG)
        end
        local coarse=workspace:FindFirstChild("Orb Rush coarse architecture")
        local from=cameraFrame.Position
        local torso=rootPosition+Vector3.new(0,1.0,0)
        local targets={torso,torso+cameraFrame.RightVector*.65,torso-cameraFrame.RightVector*.65}
        local planar=velocity and Vector3.new(velocity.X,0,velocity.Z) or Vector3.zero
        if planar.Magnitude>3 then
            local lead=planar.Unit*math.min(12,planar.Magnitude*.35)
            table.insert(targets,torso+lead)
            table.insert(targets,torso+lead*.5)
        end
        local count=0
        for _,p in ipairs(candidates) do
            if not C.eligible(p,world,coarse) or p.LocalTransparencyModifier>=.84 then continue end
            -- Cheap rejection, using the bounding sphere for rotated meshes.
            if (p.Position-from).Magnitude>65+p.Size.Magnitude*.5 then continue end
            for _,to in ipairs(targets) do
                local delta=to-from
                if delta.Magnitude>.1 and cameraFrame.LookVector:Dot(delta.Unit)>.1 and crosses(p,from,to) then
                    local old=p.LocalTransparencyModifier
                    local applied=math.max(old,.84)
                    p.LocalTransparencyModifier=applied
                    -- Roblox stores this property at engine precision. Read back the
                    -- actual value so restoration is exact, even for .84.
                    hidden[p]={old=old,applied=p.LocalTransparencyModifier}
                    count+=1
                    break
                end
            end
        end
        return count
    end
    return self
end
return C
