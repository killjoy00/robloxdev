-- UTC periods, fixed 28-day seasons made up of four Monday-start weeks.
-- Daily question recipe is versioned: do not change selection mid-day.
local P={Version=1,MaxScore=2350}
-- Do not start a different official quiz during the UTC date of the owner-approved content cut.
-- Prior recorded scores remain intact; the sanitized catalog resumes next UTC day.
function P.catalogAvailable(day) return day~=20792 end
function P.day(seconds) return math.floor(seconds/86400) end
function P.week(day) return math.floor((day+3)/7) end
function P.season(day) return math.floor(P.week(day)/4) end
function P.key(kind,day)
    if kind=="day" then return "d"..day end
    if kind=="week" then return "w"..P.week(day) end
    if kind=="season" then return "s"..P.season(day) end
    return nil
end
function P.rng(day)
    local r={seed=(day*104729+P.Version*7919)%2147483646+1}
    function r:NextInteger(a,b)
        self.seed=self.seed*48271%2147483647
        return a+self.seed%(b-a+1)
    end
    return r
end
function P.clean(old,day)
    old=type(old)=="table" and old or {}
    old.days=type(old.days)=="table" and old.days or {}
    for key in pairs(old.days) do
        local n=tonumber(key)
        if not n or n<day-62 then old.days[key]=nil end
    end
    return old
end
function P.reserve(old,day,nonce)
    old=P.clean(old,day)
    local key=tostring(day)
    if not old.days[key] then old.days[key]={nonce=nonce,status="started"} end
    return old
end
function P.complete(old,day,nonce,score,correct)
    old=P.clean(old,day)
    local r=old.days[tostring(day)]
    if r and r.nonce==nonce and r.status=="started" then
        r.status="complete";r.score=math.clamp(math.floor(score),0,P.MaxScore);r.correct=math.clamp(math.floor(correct),0,10)
    end
    return old
end
function P.total(old,kind,day)
    local total=0
    local period=P.key(kind,day)
    for key,r in pairs((old and old.days) or {}) do
        local n=tonumber(key)
        if n and r.status=="complete" and P.key(kind,n)==period then total+=math.clamp(tonumber(r.score) or 0,0,P.MaxScore) end
    end
    return total
end
return P
