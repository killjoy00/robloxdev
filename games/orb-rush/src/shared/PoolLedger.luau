-- Bounded keyed instance ledger, independent of Roblox Instances.
-- A checkout can evict an idle item of another kind, but never an active item.
local Ledger={}
function Ledger.new(limit,keys,dispose)
    assert(limit>=1 and #keys>0)
    local self={limit=limit,total=0,idle=0,active={},free={},keys=keys}
    for _,key in ipairs(keys) do self.free[key]={} end
    function self.take(key,create)
        local bucket=self.free[key]; assert(bucket,"unknown pool key")
        local item=table.remove(bucket)
        if item then self.idle-=1 else
            if self.total>=self.limit then
                for _,other in ipairs(self.keys) do
                    local old=table.remove(self.free[other])
                    if old then self.idle-=1; self.total-=1; dispose(old); break end
                end
                if self.total>=self.limit then return nil end
            end
            item=create()
            if not item then return nil end
            self.total+=1
        end
        assert(self.active[item]==nil,"item already active")
        self.active[item]=key
        return item
    end
    function self.release(item)
        local key=self.active[item]
        if not key then return false end
        self.active[item]=nil
        table.insert(self.free[key],item); self.idle+=1
        return true
    end
    function self.isActive(item) return self.active[item]~=nil end
    function self.activeCount() return self.total-self.idle end
    function self.destroyIdle()
        for _,key in ipairs(self.keys) do
            local list=self.free[key]
            for _,item in ipairs(list) do dispose(item); self.total-=1 end
            table.clear(list)
        end
        self.idle=0
    end
    return self
end
return Ledger
