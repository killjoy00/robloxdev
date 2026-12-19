-- Best completed individual SOLO match, separate all-time and UTC-week boards.
-- Never trust a client score or publish bots. Studio uses local-only entries.
local DS=game:GetService("DataStoreService")
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Career=require(RS.Shared.Career)
local StorageEpoch=require(RS.Shared.StorageEpoch)
local Boards={}
function Boards.new()
    local self={studio=Run:IsStudio(),queue={},written={},cache={global={},weekly={},status="Loading rankings"},names={},localRows={},lastRead=0,week=nil}
    function self:store(kind,week)
        return DS:GetOrderedDataStore(StorageEpoch.soloNamespace,StorageEpoch.soloScope(kind,week))
    end
    function self:record(id,name,globalScore,week,weeklyScore)
        if type(id)~="number" or (id<=0 and not self.studio) then return end
        self.names[id]=name
        for _,kind in ipairs({"global","weekly"}) do
            local score=kind=="global" and globalScore or weeklyScore
            if type(score)=="number" and score>0 then
                score=math.floor(score)
                local period=kind=="global" and 0 or week
                local key=kind..":"..period..":"..id
                local entry={kind=kind,week=period,id=id,score=score,name=name}
                if self.studio then
                    local old=self.localRows[key]; if not old or score>old.score then self.localRows[key]=entry end
                elseif score>(self.written[key] or 0) and (not self.queue[key] or score>self.queue[key].score) then
                    self.queue[key]=entry
                end
            end
        end
        if self.studio then self.lastRead=0 end
    end
    function self:snapshot()
        return self.cache
    end
    function self:read(kind,week)
        if self.studio then
            local rows={}
            for _,r in pairs(self.localRows) do
                if r.kind==kind and (kind=="global" or r.week==week) then table.insert(rows,{name=r.name,score=r.score,id=r.id}) end
            end
            table.sort(rows,function(a,b) return a.score==b.score and a.id<b.id or a.score>b.score end)
            while #rows>10 do table.remove(rows) end
            return true,rows
        end
        local ok,pages=pcall(function() return self:store(kind,week):GetSortedAsync(false,10,1) end)
        if not ok then return false,{} end
        local rows={}
        for _,r in ipairs(pages:GetCurrentPage()) do
            local id=tonumber(r.key)
            if id and id>0 and type(r.value)=="number" then
                local name=self.names[id]
                if not name then
                    local got,value=pcall(function() return Players:GetNameFromUserIdAsync(id) end)
                    name=got and value or ("Player "..id)
                    if got then self.names[id]=name end
                end
                table.insert(rows,{id=id,name=name,score=r.value})
            end
        end
        return true,rows
    end
    function self:flush(maxItems)
        if self.studio or self.flushing then return end
        self.flushing=true
        local count=0
        for key,entry in pairs(self.queue) do
            if count>=maxItems then break end
            count+=1
            local ok=pcall(function()
                self:store(entry.kind,entry.week):UpdateAsync(tostring(entry.id),function(old) return math.max(tonumber(old) or 0,entry.score) end)
            end)
            if ok then
                self.written[key]=math.max(self.written[key] or 0,entry.score)
                if self.queue[key]==entry then self.queue[key]=nil end
            else
                warn("Orb Rush leaderboard write failed",entry.kind,entry.id)
            end
        end
        self.flushing=false
    end
    task.spawn(function()
        while true do
            local _,week=Career.periods(os.time())
            if self.week~=week then self.week=week; self.cache.weekly={}; self.lastRead=0 end
            self:flush(8)
            if #Players:GetPlayers()>0 and (self.lastRead==0 or os.clock()-self.lastRead>=90) then
                local g,global=self:read("global",week)
                local w,weekly=self:read("weekly",week)
                if g then self.cache.global=global end
                if w then self.cache.weekly=weekly end
                self.cache.status=self.studio and "LOCAL STUDIO RANKS" or (g and w and "Solo best • weekly resets Monday UTC" or "Rankings unavailable or stale")
                self.cache.week=week
                self.lastRead=os.clock()
            end
            task.wait(5)
        end
    end)
    game:BindToClose(function()
        local deadline=os.clock()+15
        while next(self.queue) and os.clock()<deadline do
            self:flush(8); task.wait(.5)
        end
    end)
    return self
end
return Boards
