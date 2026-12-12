local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Services=require(script.Parent.SessionServices)
local DS=Services.stores
local Http=game:GetService("HttpService")
local R=require(RS.Shared.Rules)
local P=require(RS.Shared.Competition)
local Analytics=require(script.Parent.SessionAnalytics)
local D={}
local store=DS:GetDataStore("EZTriviaCompetition_v1")
local remote=Instance.new("RemoteEvent");remote.Name="EZTriviaDaily";remote.Parent=RS
local sessions,busy,limits,cache,names={},{},{},{},{}
local catalog,visual,canStart
local closing=false
local writes=0
local function now() return workspace:GetServerTimeNow() end
local function day() return P.day(os.time()) end
local function tell(p,value) if p.Parent==Players then remote:FireClient(p,value) end end
local function ordered(kind,d)
    return DS:GetOrderedDataStore("EZTriviaRanks_v1",P.key(kind,d))
end
local function updateBoards(userId,profile,d)
    local key=tostring(userId)
    for _,kind in ipairs({"day","week","season"}) do
        local score=P.total(profile,kind,d)
        local ok=pcall(function()
            ordered(kind,d):UpdateAsync(key,function(previous) return math.max(tonumber(previous) or 0,score) end)
        end)
        cache[P.key(kind,d)]=nil
        if not ok then return false end
    end
    return true
end
local function ranks(kind,d)
    local key=P.key(kind,d)
    if not key then return nil end
    local old=cache[key]
    if old and now()-old.time<30 then return old.rows end
    local ok,pages=pcall(function() return ordered(kind,d):GetSortedAsync(false,10) end)
    if not ok then return nil end
    local rows={}
    for _,entry in ipairs(pages:GetCurrentPage()) do
        local id=tonumber(entry.key)
        if id and id>0 then
            local n=names[id]
            if not n then
                local found,result=pcall(function() return Players:GetNameFromUserIdAsync(id) end)
                n=found and result or ("Player "..id);names[id]=n
            end
            table.insert(rows,{name=n,score=entry.value})
        end
    end
    cache[key]={time=now(),rows=rows};return rows
end
local function readProfile(p)
    local ok,profile=pcall(function() return store:GetAsync(tostring(p.UserId)) end)
    if not ok then return nil end
    return P.clean(profile,day())
end
local function readStatus(p)
    local d=day()
    local profile=readProfile(p)
    if not profile then tell(p,{phase="home",message="Competition data unavailable. Try again."});return end
    local r=profile.days[tostring(d)]
    tell(p,{phase="home",day=d,date=os.date("!%Y-%m-%d",d*86400),used=r~=nil or not P.catalogAvailable(d),score=r and r.score,week=P.total(profile,"week",d),season=P.total(profile,"season",d),message=not P.catalogAvailable(d) and "Daily returns after the next UTC reset (question bank update)." or r and r.status=="started" and "Today's official attempt was already started." or nil})
    if r and r.status=="complete" then
        task.spawn(function() updateBoards(p.UserId,profile,d) end)
    else
        local yesterday=profile.days[tostring(d-1)]
        if yesterday and yesterday.status=="complete" then task.spawn(function() updateBoards(p.UserId,profile,d-1) end) end
    end
end
local function finish(p,s)
    if s.finished then return end
    s.finished=true;s.phase="saving";writes+=1
    tell(p,{phase="saving",score=s.score.points,correct=s.score.correct})
    task.spawn(function()
        local saved,profile
        for attempt=1,3 do
            saved,profile=pcall(function()
                return store:UpdateAsync(tostring(p.UserId),function(old)
                    return P.complete(old,s.day,s.nonce,s.score.points,s.score.correct)
                end)
            end)
            if saved then break end
            task.wait(attempt)
        end
        local record=saved and profile and profile.days[tostring(s.day)]
        local confirmed=record and record.nonce==s.nonce and record.status=="complete"
        local ranked=confirmed and updateBoards(p.UserId,profile,s.day)
        tell(p,{phase="finished",score=s.score.points,correct=s.score.correct,saved=confirmed==true,ranked=ranked==true,day=s.day,message=not confirmed and "Score could not be saved." or not ranked and "Score saved. Ranking will retry on next visit." or (Services.studio and "Studio session score only; not saved online." or "Official score recorded.")})
        sessions[p]=nil;busy[p]=nil
        if p.Parent==Players then p:SetAttribute("TriviaDailyBusy",false) end
        writes-=1
    end)
end
local function reveal(p,s,choice)
    if sessions[p]~=s or s.phase~="question" then return end
    s.phase="reveal"
    local q=s.questions[s.index]
    if choice then Analytics.answer(p,"daily") end
    local earned=R.grade(s.score,choice,q.correct,s.index)
    tell(p,{phase="reveal",index=s.index,question=R.public(q,true),selected=choice or 0,earned=earned,score=s.score.points,deadline=now()+3.5})
end
local function play(p,s)
    for i,q in ipairs(s.questions) do
        if sessions[p]~=s or s.finished or p.Parent~=Players or closing then break end
        s.index=i;s.phase="question";s.deadline=now()+R.duration(q,i)
        if q.visualKey then q.visual=visual(q.visualKey) end
        tell(p,{phase="question",index=i,question=R.public(q,false),deadline=s.deadline,score=s.score.points,spec=R.roundSpec(i),token=s.nonce})
        while s.phase=="question" and now()<s.deadline and p.Parent==Players and not closing do task.wait(.10) end
        if s.phase=="question" then reveal(p,s,nil) end
        if p.Parent~=Players or closing then break end
        task.wait(3.5)
    end
    finish(p,s)
end
local function start(p)
    if closing or busy[p] or not canStart(p) then tell(p,{phase="notice",message="Enter the daily quiz between arena matches."});return end
    local d=day()
    if not P.catalogAvailable(d) then tell(p,{phase="home",used=true,day=d,message="Daily returns after the next UTC reset (question bank update)."});return end
    busy[p]=true;p:SetAttribute("TriviaDailyBusy",true)
    local nonce=Http:GenerateGUID(false)
    local ok,profile=pcall(function()
        return store:UpdateAsync(tostring(p.UserId),function(old) return P.reserve(old,d,nonce) end)
    end)
    local record=ok and profile and profile.days[tostring(d)]
    if not record or record.nonce~=nonce or p.Parent~=Players or closing then
        busy[p]=nil
        if p.Parent==Players then p:SetAttribute("TriviaDailyBusy",false);tell(p,{phase="home",used=record~=nil,message=record and "Today's official attempt has already been used." or "Could not reserve today's attempt."}) end
        return
    end
    local s={day=d,nonce=nonce,questions=R.match(catalog,P.rng(d)),score=R.newScore()}
    sessions[p]=s
    task.spawn(play,p,s)
end
function D.busy(p) return busy[p]==true end
function D.init(groups,resolve,admission)
    catalog=groups;visual=resolve;canStart=admission
    remote.OnServerEvent:Connect(function(p,kind,a,b,c)
        if closing or type(kind)~="string" then return end
        if kind=="answer" then
            local s=sessions[p]
            if s and s.phase=="question" and now()<s.deadline and a==s.nonce and b==s.index and type(c)=="number" and c%1==0 and c>=1 and c<=4 then reveal(p,s,c) end
            return
        end
        if kind~="open" and kind~="start" and kind~="board" then return end
        local current=now()
        limits[p]=limits[p] or {}
        if current-(limits[p][kind] or -1e9)<1.1 then
            if kind=="start" and not busy[p] then tell(p,{phase="notice",message="Please reopen Daily and try again."}) end
            return
        end
        limits[p][kind]=current
        if kind=="open" and not busy[p] and canStart(p) then readStatus(p)
        elseif kind=="start" then start(p)
        elseif kind=="board" and (a=="day" or a=="week" or a=="season") then
            local d=day()
            local rows=ranks(a,d)
            tell(p,{phase="board",kind=a,rows=rows or {},available=rows~=nil,period=P.key(a,d)})
        end
    end)
    Players.PlayerRemoving:Connect(function(p)
        limits[p]=nil
        local s=sessions[p]
        if s then finish(p,s) end
    end)
end
function D.pending() return writes end
function D.shutdown()
    closing=true
    for p,s in pairs(sessions) do finish(p,s) end
end
return D
