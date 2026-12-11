-- Bounded per-kind pool; only parented roots are authoritative collectibles.
local Arena=require(script.Parent.Arena)
local Ledger=require(game:GetService("ReplicatedStorage").Shared.PoolLedger)
local Pool={}
function Pool.create(folder,limit)
    local self={serial=0}
    local ledger=Ledger.new(limit,{"cyan","gold","purple"},function(orb) orb:Destroy() end)
    self.ledger=ledger
    function self.acquire(kind,pos,elevated)
        if not ledger.free[kind] then return nil end
        local reused=true
        local orb=ledger.take(kind,function() reused=false; return Arena.orb(nil,kind,pos) end)
        if not orb then return nil end
        if reused then
            local cf=CFrame.new(pos)
            local shell={}
            for _,p in ipairs(orb:GetDescendants()) do
                if p:IsA("BasePart") then
                    local offset=p:GetAttribute("OrbRushOrbOffset")
                    local weld=p:FindFirstChildOfClass("WeldConstraint")
                    if offset and weld then weld.Enabled=false; p.Anchored=true; table.insert(shell,{p=p,offset=offset,weld=weld}) end
                end
            end
            orb.CFrame=cf
            for _,e in ipairs(shell) do e.p.CFrame=cf*e.offset; e.p.Anchored=false; e.weld.Enabled=true end
            orb:SetAttribute("OriginY",pos.Y)
        end
        self.serial+=1
        orb:SetAttribute("Generation",self.serial)
        orb:SetAttribute("Elevated",elevated==true); orb:SetAttribute("Transport",false); orb:SetAttribute("EventOrb",false)
        orb.Parent=folder
        Arena.refreshOrbArt(orb)
        return orb
    end
    function self.release(orb)
        if orb.Parent~=folder or not ledger.release(orb) then return end
        orb.Parent=nil
    end
    function self.clear()
        for _,orb in ipairs(folder:GetChildren()) do self.release(orb) end
    end
    function self.destroy() self.clear(); ledger.destroyIdle() end
    return self
end
return Pool
