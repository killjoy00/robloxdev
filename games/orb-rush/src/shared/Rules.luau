-- Pure gameplay rules. The server is the only authority that mutates scores.
local Rules = {}
Rules.RoundSeconds = 90
Rules.Intermission = 15
Rules.MapVoteSeconds = 8
Rules.ModeVoteSeconds = Rules.Intermission - Rules.MapVoteSeconds
Rules.ResultsSeconds = 8
-- A short pause after results before the map vote opens (all platforms).
Rules.VoteBreather = 3
-- Rounds count down for this long. A queue of only new players goes straight
-- to it (QueueRules.firstRound), on this flat, open arena.
Rules.CountdownSeconds = 3
Rules.FirstArena = "stadium"
Rules.Capacity = 12
-- Each +1 CARRY pickup adds one, stacking within a round up to this ceiling.
Rules.MaxCapacity = Rules.Capacity+6
Rules.TargetPlayers = 6 -- robots fill a round up to this many seats
-- Every queued human races; the server size (place setting) caps how many.
-- Orb supply and the orb pool are sized for a full server.
Rules.MaxPlayers = 15
Rules.BaseSpeed = 20
Rules.DashSpeed = 54
Rules.DashDuration = 0.30
Rules.DashCooldown = 3.0
Rules.PickupRadius = 4.4
Rules.BankRadius = 9
Rules.Orbs = {cyan = 1, gold = 3, purple = 5}
Rules.Maps = {"stadium", "sky", "temple", "reactor", "frost", "harbor"}
Rules.JumpInSeconds=20 -- a late arrival needs at least this much round left
function Rules.new()
    return {capacity=Rules.Capacity, carry = 0, bank = 0, collected = 0, deposits = 0, largest = 0, lost = 0, fullHauls = 0}
end
function Rules.capacity(s)
    local c=s and tonumber(s.capacity) or Rules.Capacity
    return math.clamp(math.floor(c),Rules.Capacity,Rules.MaxCapacity)
end
function Rules.upgradeCarry(s)
    local c=Rules.capacity(s)
    if c>=Rules.MaxCapacity then return false end
    s.capacity=c+1; return true
end
function Rules.collect(s, kind)
    local value = Rules.Orbs[kind]
    if not value or s.carry + value > Rules.capacity(s) then return false end
    s.carry += value
    s.collected += 1
    return true
end
function Rules.deposit(s, hot)
    if s.carry <= 0 then return 0 end
    local points = s.carry
    local paid = hot and math.floor(points * 1.5) or points
    s.bank += paid
    s.carry = 0
    s.deposits += 1
    if points==Rules.capacity(s) then s.fullHauls=(s.fullHauls or 0)+1 end
    s.largest = math.max(s.largest, points)
    return paid
end
function Rules.lose(s)
    local points = s.carry
    s.lost += points
    s.carry = 0
    return points
end
function Rules.stage(remaining)
    if remaining <= 10 then return "FINAL BANK" end
    if remaining <= 30 then return "ORB RUSH" end
    if remaining <= 75 then return "COMPETE" end
    return "SCRAMBLE"
end
-- The final ten seconds preserve existing orbs but stop new spawns.
function Rules.canSpawn(remaining)
    return remaining > 10
end
function Rules.kind(roll, remaining)
    if remaining <= 30 then
        return roll < .45 and "cyan" or (roll < .82 and "gold" or "purple")
    end
    return roll < .70 and "cyan" or (roll < .94 and "gold" or "purple")
end
function Rules.dashReady(now, nextDash, eligible)
    return eligible and now >= nextDash
end
function Rules.ranking(scores)
    local rows = {}
    for id, s in pairs(scores) do table.insert(rows, {id = id, bank = s.bank, collected = s.collected, largest = s.largest}) end
    table.sort(rows, function(a,b) return a.bank == b.bank and a.id < b.id or a.bank > b.bank end)
    return rows
end
function Rules.winners(scores)
    local ranked = Rules.ranking(scores)
    local best = ranked[1] and ranked[1].bank or 0
    local winners = {}
    if best > 0 then
        for _,r in ipairs(ranked) do
            if r.bank ~= best then break end
            table.insert(winners, r.id)
        end
    end
    return winners,best
end
function Rules.mapVote(votes, previous)
    local counts = {}
    for _,id in ipairs(Rules.Maps) do counts[id] = 0 end
    for _,id in pairs(votes) do if counts[id] ~= nil then counts[id] += 1 end end
    local start = table.find(Rules.Maps, previous) or 0
    local winner, most = nil, -1
    for i = 1,#Rules.Maps do
        local id = Rules.Maps[(start+i-1)%#Rules.Maps+1]
        if counts[id] > most then winner, most = id, counts[id] end
    end
    return winner, counts
end
-- The server supplies a random integer function. Shuffled offer order is
-- also the neutral tie/no-vote order; no unoffered choice can win.
function Rules.ballotMaps(previous,randomIndex)
    local pool={}
    for _,id in ipairs(Rules.Maps) do if id~=previous then table.insert(pool,id) end end
    for i=#pool,2,-1 do local j=randomIndex(i); pool[i],pool[j]=pool[j],pool[i] end
    return {pool[1],pool[2],pool[3]}
end
function Rules.mapBallotVote(votes,choices)
    local counts={}
    for _,id in ipairs(choices) do counts[id]=0 end
    for _,id in pairs(votes) do if counts[id]~=nil then counts[id]+=1 end end
    local winner=choices[1]
    for _,id in ipairs(choices) do if counts[id]>counts[winner] then winner=id end end
    return winner,counts
end
function Rules.voteStage(t,mapEndsAt,endsAt,opensAt)
    if t>=endsAt or (opensAt and t<opensAt) then return nil end
    return t<mapEndsAt and "arena" or "mode"
end
return Rules
