-- Local-only reusable presentation parts, with a hard total object ceiling.
local Ledger=require(game:GetService("ReplicatedStorage").Shared.PoolLedger)
local FX={}
function FX.new(parent,maxParts)
    local ledger=Ledger.new(maxParts or 120,{"effect"},function(p) p:Destroy() end)
    local self={ledger=ledger}
    function self:acquire(name,color,size,pos)
        local p=ledger.take("effect",function() return Instance.new("Part") end)
        if not p then return nil end
        p.Name=name; p.Shape=Enum.PartType.Ball; p.Size=Vector3.new(size,size,size)
        p.Material=Enum.Material.Neon; p.Color=color; p.CFrame=CFrame.new(pos); p.Transparency=0
        p.LocalTransparencyModifier=0; p.Reflectance=0
        p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
        p.Parent=parent
        return p
    end
    function self:release(p)
        if ledger.release(p) then p.Parent=nil end
    end
    return self
end
return FX
