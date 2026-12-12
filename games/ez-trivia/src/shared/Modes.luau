-- Mode-specific policy. Classic and Team keep the original 10-round score format.
local M={}
M.Order={"classic","team","survival","rapid"}
M.Names={classic="Classic",team="Team",survival="Survival",rapid="Rapid Fire"}
M.RapidRounds=5
M.Lives=3
function M.options(number)
    local list={}
    for i=1,#M.Order do list[i]=M.Order[(math.max(1,number)+i-2)%#M.Order+1] end
    return list
end
function M.choose(options,votes,humans,private)
    if private then return "classic" end
    local counts={}
    for _,id in ipairs(options) do if M.Names[id] and (id~="team" or humans>=2) then counts[id]=0 end end
    for _,id in pairs(votes) do if counts[id]~=nil then counts[id]+=1 end end
    local best="classic";local n=-1
    for _,id in ipairs(options) do if counts[id]~=nil and counts[id]>n then best=id;n=counts[id] end end
    return best
end
function M.rounds(mode) return mode=="rapid" and M.RapidRounds or 10 end
function M.special(mode) return mode=="survival" or mode=="rapid" end
function M.spec(mode,index,default)
    if mode=="rapid" then return {name="RAPID FIRE",multiplier=1,speed=true} end
    if mode=="survival" then return {name="SURVIVAL",multiplier=default.multiplier,speed=default.speed} end
    return default
end
function M.rapidQuestions(groups,rng,event,recent)
    local tiers={"easy","easy","medium","medium","hard"}
    local out,used={},{}
    for index,tier in ipairs(tiers) do
        local focus,other={},{}
        for _,group in ipairs(groups) do
            if not used[group.name] then
                for _,q in ipairs(group.questions) do
                    local length=utf8.len(q[3]) or #q[3]
                    local longest=0
                    for _,a in ipairs(q[4]) do local n=utf8.len(a) or #a;length+=n;longest=math.max(longest,n) end
                    if q[2]==tier and not q[7] and length<=130 and longest<=38 then
                        local target=event and event.categories and table.find(event.categories,group.name) and focus or other
                        table.insert(target,{cat=group.name,q=q})
                    end
                end
            end
        end
        local pool=#focus>0 and index<=3 and focus or #other>0 and other or focus
        if #pool==0 then return nil end
        if recent then
            local fresh={}
            for _,item in ipairs(pool) do if not recent[item.q[1]] then table.insert(fresh,item) end end
            if #fresh>0 then pool=fresh end
        end
        local item=pool[rng:NextInteger(1,#pool)];local q=item.q
        used[item.cat]=true
        local order={1,2,3,4}
        for i=4,2,-1 do local j=rng:NextInteger(1,i);order[i],order[j]=order[j],order[i] end
        local answers,correct={},0
        for i,original in ipairs(order) do answers[i]=q[4][original];if original==q[5] then correct=i end end
        out[index]={id=q[1],tier=tier,category=item.cat,prompt=q[3],answers=answers,correct=correct,explanation=q[6]}
    end
    return out
end
function M.initLives(ids)
    local lives={};for _,id in ipairs(ids) do lives[id]=M.Lives end;return lives
end
function M.survivors(ids,lives)
    local out={};for _,id in ipairs(ids) do if (lives[id] or 0)>0 then table.insert(out,id) end end;return out
end
function M.lose(lives,id,choice,correct)
    if (lives[id] or 0)>0 and choice~=correct then lives[id]-=1 end
    return lives[id] or 0
end
-- Exact ranking: remaining lives first, then earned score; all equal leaders share.
-- If everybody loses their final life together, rank only that final cohort.
function M.survivalWinners(ids,lives,scores,initialCount)
    if initialCount<2 then return {} end
    local bestLife,bestPoints,winners=-1,-1,{}
    for _,id in ipairs(ids) do
        local s=scores[id];local life=lives[id] or 0
        if s and s.attempts>0 then
            if life>bestLife or life==bestLife and s.points>bestPoints then bestLife,bestPoints,winners=life,s.points,{id}
            elseif life==bestLife and s.points==bestPoints then table.insert(winners,id) end
        end
    end
    table.sort(winners);return winners
end
function M.rapidWinners(scores)
    local best,eligible,out=0,0,{}
    for id,s in pairs(scores) do
        if s.attempts==M.RapidRounds then
            eligible+=1
            if s.points>best then best=s.points;out={id}
            elseif s.points==best and best>0 then table.insert(out,id) end
        end
    end
    if eligible<2 then return {} end
    table.sort(out);return out
end
function M.finish(mode,s,lives,id,played)
    if mode=="rapid" then return s.attempts==M.RapidRounds end
    if mode=="survival" then return s.attempts>0 and ((lives[id] or 0)==0 or s.attempts==played) end
    return s.attempts==10
end
function M.stats(old)
    old.club=type(old.club)=="table" and old.club or {}
    old.club.modes=type(old.club.modes)=="table" and old.club.modes or {}
    return old.club.modes
end
function M.record(old,mode,s,won)
    assert(M.special(mode))
    local all=M.stats(old);local row=type(all[mode])=="table" and all[mode] or {}
    row.matches=(tonumber(row.matches) or 0)+1;row.wins=(tonumber(row.wins) or 0)+(won and 1 or 0)
    row.best=math.max(tonumber(row.best) or 0,s.points);row.correct=(tonumber(row.correct) or 0)+s.correct
    row.attempts=(tonumber(row.attempts) or 0)+s.attempts;all[mode]=row
    -- Deliberately separate from full-length match milestones and daily rankings.
    old.xp=math.max(0,tonumber(old.xp) or 0)+10+5*s.correct+(won and 15 or 0)
    return old
end
return M
