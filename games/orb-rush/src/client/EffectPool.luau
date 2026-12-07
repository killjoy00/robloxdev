-- Bounded local-only effect pool; persistent carried orbs and markers stay separate.
local FX={}
function FX.new(parent,maxParts)
    local self={free={},active={},limit=maxParts or 120}
    function self:acquire(name,color,size,pos)
        local p=table.remove(self.free)
        if not p then
            local count=0; for _ in pairs(self.active) do count+=1 end
            if count>=self.limit then return nil end
            p=Instance.new("Part")
        end
        p.Name=name; p.Shape=Enum.PartType.Ball; p.Size=Vector3.new(size,size,size)
        p.Material=Enum.Material.Neon; p.Color=color; p.CFrame=CFrame.new(pos); p.Transparency=0
        p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
        p.Parent=parent; self.active[p]=true
        return p
    end
    function self:release(p)
        if not self.active[p] then return end
        self.active[p]=nil; p.Parent=nil; table.insert(self.free,p)
    end
    return self
end
return FX
