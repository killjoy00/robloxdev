local R = {}
R.Rounds = 10
R.Intermission = 8
R.RevealSeconds = 4
R.ResultsSeconds = 12
R.BasePoints = 100
R.Zones = {{-15,-15},{15,-15},{-15,15},{15,15}}
R.ZoneHalf = 11
R.Letters = {"A","B","C","D"}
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

function R.match(groups, rng)
    assert(#groups >= R.Rounds, "not enough categories")
    local cats = R.shuffle(groups,rng)
    local questions = {}
    for i, tier in ipairs(R.Tiers) do
        local cat = cats[i]
        local pool = {}
        for _, q in ipairs(cat.questions) do
            if q[2] == tier then table.insert(pool,q) end
        end
        assert(#pool > 0, "empty difficulty pool: "..cat.name)
        local q = pool[rng:NextInteger(1,#pool)]
        local order = R.shuffle({1,2,3,4},rng)
        local answers,correct = {},nil
        for index, original in ipairs(order) do
            answers[index] = q[4][original]
            if original == q[5] then correct = index end
        end
        questions[i] = {id=q[1],tier=tier,category=cat.name,prompt=q[3],answers=answers,correct=correct,explanation=q[6]}
    end
    return questions
end

function R.duration(q)
    local chars = utf8.len(q.prompt) or #q.prompt
    for _, a in ipairs(q.answers) do chars += utf8.len(a) or #a end
    return math.clamp(12 + math.floor(chars / 55),14,22)
end

function R.public(q, reveal)
    local out = {id=q.id,tier=q.tier,category=q.category,prompt=q.prompt,answers=table.clone(q.answers)}
    if reveal then out.correct=q.correct; out.explanation=q.explanation end
    return out
end

function R.newScore()
    return {points=0,correct=0,streak=0,bestStreak=0,attempts=0}
end

function R.grade(s, selection, correct)
    s.attempts += 1
    if selection ~= correct then s.streak=0; return 0 end
    s.correct += 1
    s.streak += 1
    s.bestStreak = math.max(s.bestStreak,s.streak)
    local earned = R.BasePoints + math.min(s.streak-1,4)*25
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
