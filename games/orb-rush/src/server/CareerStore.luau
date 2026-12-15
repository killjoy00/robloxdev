-- Server-only persistence, bounded retry and committed ranking reconciliation.
local RS=game:GetService("ReplicatedStorage")
local ModeRegistry=require(RS.Shared.ModeRegistry)
local Profile=require(RS.Shared.Profile)
local StorageEpoch=require(RS.Shared.StorageEpoch)
local Store={}
function Store.create(store,boards)
    local self={}
function self.view(st)
    local p=st.committed
    for _,receipt in ipairs(st.pending) do p=Profile.applyOperation(p,receipt) end
    return p
end
function self.reconcileBoards(st,week)
    local data=st.committed
    boards:record(st.id,st.name,data.soloBest,week,data.soloWeeks[tostring(week)] or 0)
end
function self.save(st)
    if st.saving or not st.loaded or #st.pending==0 then return end
    if not store then
        for _,entry in ipairs(st.pending) do
            st.committed=Profile.applyOperation(st.committed,entry)
            if entry.kind=="round" and ModeRegistry.get(entry.mode).soloRanked then self.reconcileBoards(st,entry.week) end
        end
        table.clear(st.pending); return
    end
    st.saving=true
    task.spawn(function()
        local failures=0
        while #st.pending>0 do
            local entry=st.pending[1]
            local ok,p=pcall(function()
                return store:UpdateAsync(StorageEpoch.careerKey(st.id),function(old)
                    return Profile.applyOperation(old,entry)
                end)
            end)
            if ok and type(p)=="table" then
                st.committed=Profile.normalize(p); table.remove(st.pending,1); failures=0; st.saveError=false; st.loadError=false
                if entry.kind=="round" and ModeRegistry.get(entry.mode).soloRanked then self.reconcileBoards(st,entry.week) end
            else
                failures+=1; st.saveError=true
                warn("Orb Rush career save failed for",st.id,"attempt",failures)
                if failures>=4 then break end
                task.wait(2^failures)
            end
        end
        st.saving=false
    end)
end
    function self.read(key)
        if not store then return true,nil end
        local ok,value
        for attempt=1,3 do
            ok,value=pcall(function() return store:GetAsync(key) end)
            if ok then return ok,value end
            if attempt<3 then task.wait(attempt) end
        end
        return ok,value
    end
    return self
end
return Store
