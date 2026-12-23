-- Cross-server best-only records. Profile receipts are authoritative; the ordered
-- stores are an eventually consistent, idempotent projection. No client scores.
local DataStoreService=game:GetService("DataStoreService")
local Players=game:GetService("Players")
local UserService=game:GetService("UserService")
local B={}
local cache,workers={},{}
local names={}
local function store(kind,day)
    local suffix=kind=="daily" and ("Daily_v1_"..day) or ({campaign="Campaign_v1",endless="Endless_v1",hop="Hop_v1",coop="Convoy_v1"})[kind]
    if not suffix then return nil end
    return DataStoreService:GetOrderedDataStore("StarRun_"..suffix)
end
local function setBest(kind,day,uid,value)
    if type(value)~="number" or value<=0 then return true end
    local ok=pcall(function()
        store(kind,day):UpdateAsync(tostring(uid),function(old)
            return math.max(tonumber(old) or 0,value)
        end)
    end)
    if ok then cache[kind..(day or "")]=nil end
    return ok
end
function B.sync(uid,p,extraDay)
    local w=workers[uid]
    if not w then w={jobs={},running=false};workers[uid]=w end
    local function queue(kind,day,value)
        if value and value>0 then
            local key=kind..(day or "")
            local old=w.jobs[key]
            w.jobs[key]={kind=kind,day=day,value=math.max(old and old.value or 0,value),tries=0}
        end
    end
    queue("campaign",nil,p.bestCampaign)
    queue("endless",nil,p.stats.maxEndless)
    queue("coop",nil,p.bestCoop)
    if p.bestHop>0 then queue("hop",nil,60001-p.bestHop) end
    local days={};for day in pairs(p.dailyRecords) do table.insert(days,day) end
    table.sort(days,function(a,b)return a>b end)
    for i=1,math.min(#days,7) do local day=days[i];queue("daily",day,p.dailyRecords[day].best) end
    if extraDay and p.dailyRecords[extraDay] then queue("daily",extraDay,p.dailyRecords[extraDay].best) end
    if w.running then return end
    w.running=true
    task.spawn(function()
        while next(w.jobs) do
            local key,job=next(w.jobs);w.jobs[key]=nil
            if not setBest(job.kind,job.day,uid,job.value) and job.tries<2 then
                job.tries+=1
                if not w.jobs[key] then w.jobs[key]=job end
                task.wait(2*job.tries)
            end
            task.wait(.15)
        end
        w.running=false;workers[uid]=nil
    end)
end
function B.read(kind,day)
    local key=kind..(day or "")
    local old=cache[key]
    if old and os.clock()-old.at<45 then return old.rows end
    local ok,rows=pcall(function() return store(kind,day):GetSortedAsync(false,10):GetCurrentPage() end)
    if not ok then return nil,"Couldn't load the scores. Try again." end
    local ids={}
    for _,row in ipairs(rows) do local id=tonumber(row.key);if id and not names[id] then table.insert(ids,id) end end
    if #ids>0 then
        local success,users=pcall(function() return UserService:GetUserInfosByUserIdsAsync(ids) end)
        if success then for _,u in ipairs(users) do names[u.Id]=u.Username end end
    end
    local result={}
    for _,row in ipairs(rows) do
        local id=tonumber(row.key)
        if id then table.insert(result,{name=names[id] or ("Pilot "..id),userId=id,value=kind=="hop" and (60001-row.value) or row.value}) end
    end
    cache[key]={at=os.clock(),rows=result}
    return result
end
return B
