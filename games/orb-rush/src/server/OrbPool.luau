-- Bounded per-kind pool; only parented roots are authoritative collectibles.
local Arena=require(script.Parent.Arena)
local Pool={}
function Pool.create(folder,limit)
    local self={free={cyan={},gold={},purple={}},count=0,serial=0}
    function self.acquire(kind,pos,elevated)
        local list=self.free[kind]
        if not list then return nil end
        local orb=table.remove(list)
        if orb then
            self.count-=1
            orb.CFrame=CFrame.new(pos)*CFrame.Angles(0,0,kind=="gold" and math.pi/4 or 0)
            orb:SetAttribute("OriginY",pos.Y)
        else orb=Arena.orb(nil,kind,pos) end
        self.serial+=1
        orb:SetAttribute("Generation",self.serial)
        orb:SetAttribute("Elevated",elevated==true)
        orb.Parent=folder
        return orb
    end
    function self.release(orb)
        if orb.Parent~=folder then return end
        local kind=orb:GetAttribute("Kind")
        orb.Parent=nil
        local list=self.free[kind]
        if list and self.count<limit then table.insert(list,orb); self.count+=1 else orb:Destroy() end
    end
    function self.clear()
        for _,orb in ipairs(folder:GetChildren()) do self.release(orb) end
    end
    return self
end
return Pool
