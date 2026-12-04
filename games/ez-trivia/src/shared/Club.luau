-- Server-authoritative progression. All mutations occur inside the existing profile
-- UpdateAsync receipt transaction. UTC days, Monday weeks, four-week seasons.
local C={}
C.Daily={
    {id="play",label="Finish an arena match",field="matches",target=1,xp=30},
    {id="accuracy",label="Get 6 answers right",field="correct",target=6,xp=45},
    {id="focus",label="Get 3 featured-category answers right",field="focus",target=3,xp=40},
}
C.Weekly={
    {id="play",label="Finish 5 arena matches",field="matches",target=5,xp=125,unlock="leagueMedal"},
    {id="accuracy",label="Get 30 answers right",field="correct",target=30,xp=150},
    {id="streak",label="Reach a 5-answer streak",field="streak",target=5,xp=90},
}
C.Track={
    {id="seasonVisor",name="Season visor",target=3},
    {id="seasonJacket",name="Season jacket",target=8},
    {id="seasonBurst",name="Season victory burst",target=15},
}
local function clean(n) return math.max(0,math.floor(tonumber(n) or 0)) end
function C.day(seconds) return math.floor(seconds/86400) end
function C.week(day) return math.floor((day+3)/7) end
function C.season(day) return math.floor(C.week(day)/4) end
local function bucket(old,id)
    if type(old)~="table" or old.id~=id then return {id=id,matches=0,correct=0,focus=0,streak=0,claimed={}} end
    old.claimed=type(old.claimed)=="table" and old.claimed or {}
    return old
end
function C.profile(old,day)
    old.club=type(old.club)=="table" and old.club or {}
    local x=old.club
    x.unlocks=type(x.unlocks)=="table" and x.unlocks or {}
    x.categories=type(x.categories)=="table" and x.categories or {}
    x.history=type(x.history)=="table" and x.history or {}
    x.daily=bucket(x.daily,day);x.weekly=bucket(x.weekly,C.week(day));x.season=bucket(x.season,C.season(day))
    x.loginStreak=clean(x.loginStreak);x.longestLogin=clean(x.longestLogin)
    x.bestStreak=clean(x.bestStreak);x.matches=clean(x.matches)
    x.attempted=clean(x.attempted);x.correct=clean(x.correct)
    return x
end
function C.login(old,day)
    local x=C.profile(old,day)
    local last=tonumber(x.lastLogin)
    if last and day<=last then return old end
    x.loginStreak=last==day-1 and x.loginStreak+1 or 1
    x.longestLogin=math.max(x.longestLogin,x.loginStreak)
    x.lastLogin=day
    local xp=10
    if x.loginStreak==3 then xp+=35;x.unlocks.sunrise=true
    elseif x.loginStreak==7 then xp+=75;x.unlocks.streakHalo=true
    elseif x.loginStreak==14 then xp+=150 end
    old.xp=clean(old.xp)+xp
    return old
end
local function add(b,s,focus)
    b.matches=clean(b.matches)+1;b.correct=clean(b.correct)+s.correct
    b.focus=clean(b.focus)+focus;b.streak=math.max(clean(b.streak),s.bestStreak)
end
local function reward(old,b,defs,unlocks)
    for _,m in ipairs(defs) do
        if not b.claimed[m.id] and clean(b[m.field])>=m.target then
            b.claimed[m.id]=true;old.xp=clean(old.xp)+m.xp
            if m.unlock then unlocks[m.unlock]=true end
        end
    end
end
function C.match(old,day,entry)
    local x=C.profile(old,day)
    -- A completed public arena match only; the caller already deduplicated its receipt.
    local s=entry.score
    x.matches+=1;x.attempted+=s.attempts;x.correct+=s.correct
    x.bestStreak=math.max(x.bestStreak,s.bestStreak)
    local focus=0
    local featured=entry.featured or {}
    for category,r in pairs(entry.categories or {}) do
        local stat=x.categories[category] or {attempted=0,correct=0}
        stat.attempted=clean(stat.attempted)+clean(r.attempted)
        stat.correct=clean(stat.correct)+clean(r.correct)
        x.categories[category]=stat
        if table.find(featured,category) then focus+=clean(r.correct) end
    end
    -- Classic Showdown treats every category as a featured question.
    if #featured==0 then focus=s.correct end
    for _,b in ipairs({x.daily,x.weekly,x.season}) do add(b,s,focus) end
    reward(old,x.daily,C.Daily,x.unlocks);reward(old,x.weekly,C.Weekly,x.unlocks)
    for _,r in ipairs(C.Track) do
        if x.season.matches>=r.target then x.unlocks[r.id]=true;x.season.claimed[r.id]=true end
    end
    table.insert(x.history,1,{day=day,event=entry.event,points=s.points,correct=s.correct,attempts=s.attempts,streak=s.bestStreak,won=entry.won==true,solo=entry.solo==true,mode=entry.mode or "classic"})
    while #x.history>20 do table.remove(x.history) end
    return old
end
function C.public(old,day)
    local x=C.profile(old,day)
    return {modes=x.modes or {},secrets=x.secrets or {},stars=x.stars or {},teamWins=x.teamWins or 0,teamMatches=x.teamMatches or 0,daily=x.daily,weekly=x.weekly,season=x.season,loginStreak=x.loginStreak,longestLogin=x.longestLogin,unlocks=x.unlocks,categories=x.categories,history=x.history,matches=x.matches,attempted=x.attempted,correct=x.correct,bestStreak=x.bestStreak}
end
return C
