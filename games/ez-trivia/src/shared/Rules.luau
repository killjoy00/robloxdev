local R = {}
R.Rounds = 10
R.Intermission = 12
R.IntroSeconds = 1.4
R.RevealSeconds = 3.5
R.ResultsSeconds = 12
R.MaxTiebreaks = 3
R.ScoreFormat = 2
R.BasePoints = 100
R.Zones = {{-17,-17},{17,-17},{-17,17},{17,17}}
R.ZoneHalf = 12
R.Letters = {"A","B","C","D"}
R.AnswerSymbols = {"●","▲","■","◆"}
function R.answerLabel(i) return R.Letters[i].." "..R.AnswerSymbols[i] end
R.Tiers = {"easy","easy","easy","medium","medium","medium","medium","hard","hard","hard"}

function R.zone(x,y,z)
    if y < -1 or y > 13 then return nil end
    for i, center in ipairs(R.Zones) do
        if math.abs(x-center[1]) <= R.ZoneHalf and math.abs(z-center[2]) <= R.ZoneHalf then return i end
    end
    return nil
end

function R.shuffle(list, rng)
    local copy = table.clone(list)
    for i = #copy, 2, -1 do
        local j = rng:NextInteger(1,i)
        copy[i],copy[j] = copy[j],copy[i]
    end
    return copy
end

-- Bounded server-local recency; Daily and practice pass no recent set.
function R.recentQuestions(limit)
    return {limit=limit,order={},set={}}
end
function R.rememberQuestion(recent,id)
    if recent.set[id] then table.remove(recent.order,table.find(recent.order,id)) end
    table.insert(recent.order,id);recent.set[id]=true
    while #recent.order>recent.limit do recent.set[table.remove(recent.order,1)]=nil end
end
function R.preferFresh(pool,recent,idOf)
    if not recent then return pool end
    local fresh={}
    for _,item in ipairs(pool) do if not recent[idOf(item)] then table.insert(fresh,item) end end
    return #fresh>0 and fresh or pool
end
local function questionFrom(cat,tier,rng,used,recent)
    local pool={}
    for _,q in ipairs(cat.questions) do
        if q[2]==tier and not used[q[1]] then table.insert(pool,q) end
    end
    assert(#pool>0,"empty difficulty pool: "..cat.name)
    pool=R.preferFresh(pool,recent,function(q) return q[1] end)
    local q=pool[rng:NextInteger(1,#pool)]
    local answers,correct={},nil
    for index,original in ipairs(R.shuffle({1,2,3,4},rng)) do
        answers[index]=q[4][original]
        if original==q[5] then correct=index end
    end
    used[q[1]]=true
    return {id=q[1],tier=tier,category=cat.name,prompt=q[3],answers=answers,correct=correct,explanation=q[6],visualKey=q[7]}
end

function R.match(groups,rng,event,recent)
    assert(#groups>=R.Rounds,"not enough categories")
    local shuffled=R.shuffle(groups,rng)
    local flags
    local visualGroups={}
    local mixed,focus={},{}
    for _,cat in ipairs(shuffled) do
        if cat.name=="World Flags" then flags=cat
        elseif cat.name=="Visual Math" or cat.name=="Chart Reading" then table.insert(visualGroups,cat)
        else
            table.insert(mixed,cat)
            if event and event.categories and table.find(event.categories,cat.name) then table.insert(focus,cat) end
        end
    end
    local flagSlot=flags and ({3,6,8})[rng:NextInteger(1,3)] or -1
    local focusSlots={[1]=true,[2]=true,[4]=true,[5]=true,[7]=true,[9]=true}
    local visualSlots={}
    for _,slot in ipairs({3,6,8,10}) do if slot~=flagSlot then table.insert(visualSlots,slot) end end
    local visualSlot=#visualGroups>0 and visualSlots[rng:NextInteger(1,#visualSlots)] or -1
    local used,cats,questions={},{},{}
    local focusIndex=0
    for index,tier in ipairs(R.Tiers) do
        local cat
        if index==flagSlot then cat=flags
        elseif index==visualSlot then cat=visualGroups[rng:NextInteger(1,#visualGroups)]
        elseif #focus>0 and focusSlots[index] then
            focusIndex+=1;cat=focus[(focusIndex-1)%#focus+1]
        else
            for _,c in ipairs(mixed) do if not cats[c.name] then cat=c;break end end
            assert(cat,"not enough mixed categories")
        end
        cats[cat.name]=true
        questions[index]=questionFrom(cat,tier,rng,used,recent)
    end
    return questions
end

function R.roundSpec(index)
    if index > R.Rounds then return {name="SUDDEN DEATH",multiplier=0,speed=false,tiebreak=true} end
    if index==10 then return {name="FINAL SHOWDOWN",multiplier=3,speed=false} end
    if index==9 then return {name="DOUBLE POINTS",multiplier=2,speed=false} end
    if index==7 or index==8 then return {name="SPEED ROUND",multiplier=1,speed=true} end
    return {name="QUICK FIRE",multiplier=1,speed=false}
end

function R.duration(q,index)
    local chars = utf8.len(q.prompt) or #q.prompt
    for _, a in ipairs(q.answers) do chars += utf8.len(a) or #a end
    local normal=math.clamp(12 + math.floor(chars / 55),14,22)
    if R.roundSpec(index or 1).speed then return math.max(12,normal-3) end
    return normal
end

function R.revealDuration(q)
    local chars=utf8.len(q.explanation) or #q.explanation
    return math.clamp(R.RevealSeconds+math.max(0,chars-90)/55,R.RevealSeconds,6)
end

function R.extraQuestion(groups,used,rng,recent)
    local pool={}
    for _,cat in ipairs(groups) do
        for _,q in ipairs(cat.questions) do
            if q[2]=="hard" and not used[q[1]] then table.insert(pool,{cat=cat.name,q=q}) end
        end
    end
    if #pool==0 then return nil end
    pool=R.preferFresh(pool,recent,function(item) return item.q[1] end)
    local item=pool[rng:NextInteger(1,#pool)]
    local q=item.q
    local answers,correct={},nil
    for index,original in ipairs(R.shuffle({1,2,3,4},rng)) do
        answers[index]=q[4][original]
        if original==q[5] then correct=index end
    end
    used[q[1]]=true
    return {id=q[1],tier=q[2],category=item.cat,prompt=q[3],answers=answers,correct=correct,explanation=q[6],visualKey=q[7]}
end

-- A correct answer narrows a tie; if nobody gets it right, retain the tie.
-- Disconnected contestants are removed by the caller; no score is awarded.
function R.resolveTie(candidates,choices,correct)
    local right={}
    for _,id in ipairs(candidates) do
        if choices[id]==correct then table.insert(right,id) end
    end
    return #right>0 and right or table.clone(candidates)
end

function R.public(q, reveal)
    local out = {tier=q.tier,category=q.category,prompt=q.prompt,answers=table.clone(q.answers)}
    -- Never expose a visual question ID or flag filename (both encode its answer).
    if q.visualKey then out.visual=q.visual else out.id=q.id end
    if reveal then out.correct=q.correct; out.explanation=q.explanation end
    return out
end

function R.newScore()
    return {points=0,correct=0,streak=0,bestStreak=0,attempts=0}
end

function R.grade(s, selection, correct, index)
    s.attempts += 1
    if selection ~= correct then s.streak=0; return 0 end
    s.correct += 1
    s.streak += 1
    s.bestStreak = math.max(s.bestStreak,s.streak)
    local earned = (R.BasePoints + math.min(s.streak-1,4)*25)*R.roundSpec(index or s.attempts).multiplier
    s.points += earned
    return earned
end

function R.winners(scores)
    local best, eligible, winners = 0,0,{}
    for id, s in pairs(scores) do
        if s.attempts == R.Rounds then
            eligible += 1
            if s.points > best then best=s.points; winners={id}
            elseif s.points == best and best > 0 then table.insert(winners,id) end
        end
    end
    if eligible < 2 then return {},best end
    table.sort(winners)
    return winners,best
end

return R
