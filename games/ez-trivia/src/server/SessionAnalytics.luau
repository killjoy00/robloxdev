local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Analytics=game:GetService("AnalyticsService")
local Http=game:GetService("HttpService")
local S=require(RS.Shared.SessionRules)
local Services=require(script.Parent.SessionServices)
local A={}
local sessions={}
local function send(p,s,e)
    if Services.studio then return end
    local ok=pcall(function()
        local fields={
            [Enum.AnalyticsCustomFieldKeys.CustomField01.Name]=s.cohort or "unknown",
            [Enum.AnalyticsCustomFieldKeys.CustomField02.Name]=e.source or "arena",
        }
        if e.step then Analytics:LogFunnelStepEvent(p,"EZ Trivia session v1",s.id,e.step,e.name,fields)
        else Analytics:LogCustomEvent(p,e.name,e.value,fields) end
    end)
    -- Analytics failure must never block gameplay or persistence.
    if not ok and not s.warned then s.warned=true;warn("EZ Trivia analytics unavailable") end
end
local function emit(p,s,e)
    if s.cohort then send(p,s,e)
    elseif #s.queue<16 then table.insert(s.queue,e) end
end
local function step(p,s,n,name,source)
    if n~=s.step+1 then return end
    s.step=n;emit(p,s,{step=n,name=name,source=source})
end
local function metric(p,s,name,value,source)
    emit(p,s,{name=name,value=value,source=source})
end
function A.join(p)
    if sessions[p] then return sessions[p].id end
    local s=S.new(os.clock(),Http:GenerateGUID(false));sessions[p]=s
    step(p,s,1,"Joined experience","session")
    metric(p,s,"EZTrivia_SessionStarted",1,"session")
    task.delay(12,function()
        if sessions[p]==s and not s.cohort then A.classify(p,"unknown") end
    end)
    return s.id
end
function A.classify(p,cohort)
    local s=sessions[p];if not s or s.cohort then return end
    s.cohort=cohort
    for _,e in ipairs(s.queue) do send(p,s,e) end
    table.clear(s.queue)
end
function A.answer(p,source)
    local s=sessions[p];if not s then return end
    local elapsed=S.once(s,"firstAnswer",os.clock())
    if elapsed then
        metric(p,s,"EZTrivia_FirstAnswerSeconds",elapsed,source)
        step(p,s,2,"Submitted first answer",source)
    end
    if source=="warmup" then
        local first=S.once(s,"firstWarmupAnswer",os.clock())
        if first then metric(p,s,"EZTrivia_FirstWarmupAnswerSeconds",first,source) end
    end
    if source=="arena" or source=="team" or source=="survival" or source=="rapid" then
        local first=S.once(s,"firstArenaAnswer",os.clock())
        if first then metric(p,s,"EZTrivia_FirstArenaAnswerSeconds",first,source) end
    end
end
function A.start(p,match,mode)
    local s=sessions[p];if not s then return end
    local first,rematch=S.start(s,match)
    if first then metric(p,s,"EZTrivia_FirstArenaStarted",1,mode) end
    if rematch then metric(p,s,"EZTrivia_RematchStarted",1,mode);step(p,s,4,"Started another arena match",mode) end
end
function A.complete(p,match,mode)
    local s=sessions[p];if not s then return end
    if S.complete(s,match) then
        metric(p,s,"EZTrivia_FirstArenaCompleted",1,mode)
        metric(p,s,"EZTrivia_FirstArenaCompleteSeconds",math.max(0,os.clock()-s.joined),mode)
        step(p,s,3,"Completed an arena match",mode)
    end
end
function A.remove(p)
    local s=sessions[p];if not s then return end
    if not s.cohort then A.classify(p,"unknown") end
    sessions[p]=nil
end
return A
