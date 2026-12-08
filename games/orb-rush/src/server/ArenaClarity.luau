-- Geometry-based guard: use actual rotated part bounds, not just centers.
-- Decorative descendants are rejected before becoming visible in play.
local RS=game:GetService("ReplicatedStorage")
local P=require(RS.Shared.ClarityPlan)
local C={}
function C.bounds(p)
    local s=p.Size*.5; local cf=p.CFrame
    local r,u,l=cf.RightVector,cf.UpVector,cf.LookVector
    return {x=p.Position.X,y=p.Position.Y,z=p.Position.Z,
        hx=math.abs(r.X)*s.X+math.abs(u.X)*s.Y+math.abs(l.X)*s.Z,
        hy=math.abs(r.Y)*s.X+math.abs(u.Y)*s.Y+math.abs(l.Y)*s.Z,
        hz=math.abs(r.Z)*s.X+math.abs(u.Z)*s.Y+math.abs(l.Z)*s.Z}
end
function C.scenicPart(p)
    if not p:IsA("BasePart") then return true end
    local b=C.bounds(p)
    return not p.CanCollide and not p.CanTouch and not p.CanQuery
        and (P.outside(b.x,b.z,b.hx,b.hz) or b.y+b.hy<=-.1)
end
function C.scenicModel(model)
    for _,p in ipairs(model:GetDescendants()) do if not C.scenicPart(p) then return false end end
    return true
end
function C.guard(folder)
    -- Existing and future async geometry must obey the same perimeter rule.
    local function validate(obj)
        if obj:IsA("BasePart") and not C.scenicPart(obj) then
            warn("ORB_CLARITY_REJECT",obj.Name,obj.Position)
            obj:Destroy()
        end
    end
    for _,obj in ipairs(folder:GetDescendants()) do validate(obj) end
    return folder.DescendantAdded:Connect(validate)
end
function C.zones(map)
    local zones={}
    local function add(pos,r,h,name)
        table.insert(zones,{x=pos.X,y=pos.Y,z=pos.Z,radius=r,height=h,name=name})
    end
    for i,pad in ipairs(map.pads) do add(pad.pos,P.padRadius,P.padHeadroom,"pad "..i) end
    add(Vector3.zero,P.bankRadius,P.bankHeadroom,"center bank")
    for i,pos in ipairs(map.vaults) do add(pos,P.bankRadius,P.bankHeadroom,"vault "..i) end
    return zones
end
return C
