-- Shared, deterministic competition decisions used by the live server and simulation.
local Rules=if script then require(script.Parent.Rules) else require("./Rules")
local Match={}
Match.Events={{at=65,count=8},{at=43,count=8},{at=30,count=12},{at=20,count=8}}
Match.BotProfiles={
    {speed=17,threshold=8,bias=.75,think=.52,dash=4.8},
    {speed=21,threshold=11,bias=1.12,think=.33,dash=4.0},
    {speed=19,threshold=10,bias=1.0,think=.42,dash=4.5},
    {speed=16,threshold=7,bias=.65,think=.58,dash=5.2},
    {speed=20,threshold=10,bias=1.20,think=.38,dash=4.3},
    {speed=18,threshold=9,bias=.85,think=.47,dash=4.7},
}
-- Ordinary orbs on the field: 30 plus 5 per contestant. Six seats keep 60;
-- the supply keeps scaling to a full server (Rules.MaxPlayers, 105 orbs).
Match.MaxSupply=30+5*Rules.MaxPlayers
function Match.supply(count)
    return math.min(Match.MaxSupply,30+5*math.max(1,count))
end
function Match.shouldBank(score,profile,bankDistance,remaining)
    if score.carry==0 then return false end
    local timeToBank=math.max(0,bankDistance-Rules.BankRadius)/profile.speed
    return score.carry>=profile.threshold or score.carry>=Rules.capacity(score)
        or remaining<=timeToBank+3.0 or (bankDistance<=14 and score.carry>=6)
end
function Match.targetUtility(profile,score,kind,distance,bankDistance,remaining)
    local value=Rules.Orbs[kind]
    if not value or score.carry+value>Rules.capacity(score) then return -math.huge end
    local travel=distance/profile.speed
    local returnTime=math.max(0,bankDistance-Rules.BankRadius)/profile.speed
    if travel+returnTime+1.0>=remaining then return -math.huge end
    -- Prefer high-value nearby pickups, but account for the return trip when almost full.
    local carryPenalty=(score.carry+value>=profile.threshold) and returnTime*.5 or returnTime*.12
    return value^profile.bias/(.6+travel+carryPenalty)
end
-- Candidates use an assigned round slot; rotate equal-distance priority after each claim.
-- Physical distance wins, except for a small numerical tolerance at equal distances.
function Match.claim(candidates,kind,serial,seats)
    local value=Rules.Orbs[kind]
    if not value then return nil end
    local best,dist,priority=nil,math.huge,math.huge
    for _,c in ipairs(candidates) do
        if c.distance<=(c.pickupRadius or Rules.PickupRadius) and c.s.carry+value<=Rules.capacity(c.s) then
            local order=(c.slot-1-serial)%math.max(1,seats)
            if c.distance<dist-.001 or (math.abs(c.distance-dist)<=.001 and order<priority) then
                best,dist,priority=c,c.distance,order
            end
        end
    end
    return best
end
function Match.isActive(phase,now,endsAt)
    return phase=="PLAYING" and now<endsAt
end
function Match.remaining(now,endsAt)
    return math.max(0,math.ceil(endsAt-now))
end
function Match.tutorialStep(step,nearOrb,nearBank)
    if step==0 and nearOrb then return 1 end
    if step==1 and nearBank then return 2 end
    return step
end
function Match.previewEvent(triggered,remaining)
    for _,e in ipairs(Match.Events) do
        if not triggered[e.at] and remaining>e.at and remaining<=e.at+4 then return e end
    end
    return nil
end
function Match.nextEvent(triggered,remaining)
    -- Never replay a stale shower after a scheduling stall; final bank is quiet.
    if remaining<=10 then return nil end
    for i=#Match.Events,1,-1 do
        local e=Match.Events[i]
        if remaining<=e.at and not triggered[e.at] then
            for _,older in ipairs(Match.Events) do if older.at>=e.at then triggered[older.at]=true end end
            if e.at-remaining<=5 then return e end
            return nil
        end
    end
    return nil
end
return Match
