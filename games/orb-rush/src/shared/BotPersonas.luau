-- Six competitive robot playstyles and the pure, deterministic decision
-- arithmetic shared by the live server, benchmarks and unit tests.
-- No Roblox services or instances: callers supply distances and times.
--
-- Playstyles are strategies, not difficulty tiers. Movement speeds stay
-- within one stud/s of each other and below players' 20; what differs is
-- what each robot notices, values, commits to and when it banks.
local Rules=if script then require(script.Parent.Rules) else require("./Rules")
local HotBank=if script then require(script.Parent.HotBank) else require("./HotBank")
local P={}
-- Fields:
--  speed       walking speed (studs/s)
--  think       seconds between deliberate re-plans (events still re-plan)
--  glance      seconds spent re-orienting (still running) after an
--              objective completes, before committing to the next one
--  dash        seconds between ordinary dashes
--  sight       awareness radius for ordinary orbs (studs); purple orbs and
--              announced event orbs are noticed from further away
--  misjudge    0..1 size of this robot's stable misreading of orb worth
--  aim         studs of steering error toward an orb (a miss curves back)
--  notice      seconds before a newly spawned orb registers
--  value       value exponent: <1 grabs what is near (as players mostly do);
--              higher values travel further for gold and purple
--  bankAt      ordinary carry at which this robot heads to the bank
--  hotMin      smallest carry worth timing for a hot-bank window
--  hotPlan     0..1 willingness to time collection around hot windows
--  hotSense    seconds ahead a robot pays attention to the HOT countdown
--  hotError    0..1 size of its stable error when judging arrival time
--  events      0..1 attraction to active event showers (no head start:
--              robots react when a shower lands, like players)
--  contest     0..1 aversion to orbs a rival will probably reach first
--  depth       orbs considered per planned route (1..3)
--  commit      fractional improvement required to abandon a plan
--  margin      seconds of safety kept for the final return
--  powers      0..1 interest in Power Rush and capacity pickups
--  fill        0..1 preference for exactly full loads
P.List={
    {key="sweeper",label="Sweeper",summary="Clears dense nearby clusters, avoids crowds and banks steady 10-point loads.",
        speed=15.5,think=.70,glance=.38,dash=4.6,sight=24,misjudge=.55,aim=4.0,notice=.5,value=.50,bankAt=8,hotMin=8,hotPlan=.25,hotSense=2,hotError=.35,events=.30,contest=1.0,depth=2,commit=.30,margin=3.0,powers=.45,fill=.35},
    {key="hunter",label="Hunter",summary="Travels for gold and purple orbs and contests the valuable ones.",
        speed=17.0,think=.65,glance=.44,dash=4.2,sight=34,misjudge=.55,aim=4.5,notice=.5,value=.90,bankAt=8,hotMin=8,hotPlan=.30,hotSense=2,hotError=.35,events=.55,contest=.45,depth=1,commit=.22,margin=2.6,powers=.55,fill=.30},
    {key="hotshot",label="Hotshot",summary="Times returns for the 1.5x hot bank and works the ring around it.",
        speed=16.25,think=.68,glance=.42,dash=4.4,sight=28,misjudge=.55,aim=4.5,notice=.5,value=.60,bankAt=9,hotMin=5,hotPlan=1.0,hotSense=6,hotError=.15,events=.30,contest=.75,depth=1,commit=.28,margin=3.0,powers=.40,fill=.30},
    {key="banker",label="Banker",summary="Banks small, safe loads early and never risks the final return.",
        speed=16.25,think=.75,glance=.48,dash=4.8,sight=26,misjudge=.55,aim=4.0,notice=.5,value=.55,bankAt=6,hotMin=6,hotPlan=.45,hotSense=3,hotError=.30,events=.20,contest=.80,depth=1,commit=.32,margin=4.5,powers=.35,fill=.15},
    {key="chaser",label="Chaser",summary="Reads event announcements, arrives early and fights for showers.",
        speed=16.0,think=.65,glance=.40,dash=4.2,sight=30,misjudge=.55,aim=5.0,notice=.5,value=.65,bankAt=8,hotMin=8,hotPlan=.25,hotSense=2,hotError=.35,events=1.0,contest=.30,depth=1,commit=.22,margin=2.8,powers=.70,fill=.25},
    {key="hauler",label="Hauler",summary="Plans exact full loads and banks complete 12-point hauls.",
        speed=16.5,think=.70,glance=.44,dash=4.6,sight=28,misjudge=.55,aim=4.5,notice=.5,value=.60,bankAt=12,hotMin=12,hotPlan=.40,hotSense=2.5,hotError=.30,events=.40,contest=.65,depth=2,commit=.30,margin=3.2,powers=.40,fill=1.0},
}
P.ByKey={}
for index,persona in ipairs(P.List) do persona.index=index; P.ByKey[persona.key]=persona end
-- Bot profile used by movement and shortcut planning. The legacy fields
-- (threshold, bias) remain for code that reads the old profile shape.
function P.profile(index)
    local p=P.List[(index-1)%#P.List+1]
    return {speed=p.speed,think=p.think,dash=p.dash,threshold=p.bankAt,bias=p.value,persona=p}
end
-- Player-like vision: a wide cone ahead plus a small all-round radius
-- (what is right beside you), within sight range and line of sight; orbs
-- seen recently are remembered for a few seconds.
P.ViewDot=math.cos(math.rad(100)) -- 200 degree field of view
P.NearSense=8
P.MemorySeconds=5
function P.visible(distance,dot)
    return distance<=P.NearSense or dot>=P.ViewDot
end
-- Players prefer what is ahead of them to U-turns: route value scales from
-- 0.78 (directly behind) to 1 (straight ahead).
function P.headingFactor(dot)
    return .78+.22*(math.clamp(dot,-1,1)+1)/2
end
-- Perception: whether an orb is noticed this decision. Purple orbs stand
-- out from further away; announced/active event orbs are known everywhere.
function P.notices(persona,distance,kind,eventOrb,eventFresh)
    if eventOrb and eventFresh then return true end
    local sight=persona.sight
    if kind=="purple" then sight*=1.45 elseif kind=="gold" then sight*=1.15 end
    return distance<=sight
end
-- Contest factor in (0,1]. `myEta` is this robot's arrival time. Rivals
-- are described by their ETA and whether they have publicly committed to
-- the same orb (other robots' intents; players' intents are unknown).
-- Legitimate competition stays possible: a factor never reaches zero.
function P.contestFactor(persona,myEta,rivalEta,rivalCommitted,teammate)
    if not rivalEta then return 1 end
    local c=persona.contest
    if teammate and rivalCommitted then return .12 end
    if rivalCommitted then
        if rivalEta<myEta-.35 then return 1-.80*c end
        if rivalEta<myEta+.45 then return 1-.40*c end
        return 1-.10*c
    end
    -- An uncommitted runner much closer will probably take it.
    if rivalEta<myEta*.55 and rivalEta<1.6 then return 1-.45*c end
    return 1
end
-- Give players room: an orb close to a player is treated as theirs. If the
-- player would reach it first or about as soon, robots almost always leave
-- it; otherwise they are less keen. Applies to players only.
P.RoomRadius=25
function P.playerRoom(myEta,playerEta,playerDistance)
    if playerDistance>P.RoomRadius then return 1 end
    if playerEta<=myEta+.5 then return .15 end
    return .5
end
-- Soft penalty for crowded areas outside banks and event showers.
function P.crowdFactor(persona,others)
    return 1/(1+.22*persona.contest*math.max(0,others))
end
-- Route value per second. `value` is total raw value collected along the
-- route, `travel` the seconds to collect it, `homeward` the seconds from the
-- route's last orb to the bank, `carryAfter` the resulting carry.
function P.routeRate(persona,value,travel,homeward,carryAfter,capacity,fullLoadMode)
    -- The bank trip is shared by the whole load: charge only this route's share.
    local share=homeward*math.clamp(carryAfter/math.max(1,persona.bankAt),.15,1)*.6
    local rate=value^persona.value/(.55+travel+share)
    local fillWeight=fullLoadMode and 1 or persona.fill
    if carryAfter==capacity then rate*=1+.35*fillWeight end
    return rate
end
-- Remaining capacity is usable only by orbs that fit.
function P.fits(carry,capacity,kind)
    local value=Rules.Orbs[kind]
    return value~=nil and carry+value<=capacity
end
-- When must/should a robot bank? Returns reason or nil.
--  carry, capacity, toBankSeconds, remaining, bestRate (route rate or nil
--  when nothing that fits is known), hotOnArrival (bool), nearBank (bool)
function P.bankReason(persona,carry,capacity,toBank,remaining,bestRate,hotOnArrival)
    if carry<=0 then return nil end
    if remaining<=toBank+persona.margin then return "time" end
    if carry>=capacity then return "full" end
    if hotOnArrival and carry>=persona.hotMin then return "hot" end
    if carry>=persona.bankAt then return "threshold" end
    -- Nothing known fits the remaining space: bank instead of wandering.
    if not bestRate then return "nothing_fits" end
    -- On the way past the bank with a respectable load (full-load
    -- specialists finish the load instead).
    if persona.fill<.9 and toBank<=1.1 and carry>=math.max(4,persona.bankAt*.55) then return "passing" end
    return nil
end
-- Players see the HOT countdown but judge their own arrival roughly. A robot
-- only plans for a window that is open or opens within its attention span,
-- and estimates its travel time with a stable personal error (noise -1..1).
function P.hotArrival(persona,remaining,toBank,noise)
    local active,seconds=HotBank.status(remaining)
    if not active and (not seconds or seconds>persona.hotSense) then return false end
    local eta=toBank*(1+persona.hotError*math.clamp(noise or 0,-1,1))
    return (HotBank.status(remaining-eta))==true
end
-- Hot-bank timing for a robot with a load: the next window, seconds until it
-- opens (0 if open now) and whether an arrival after `eta` seconds is paid.
function P.hotWindow(remaining,eta)
    local active,seconds=HotBank.status(remaining)
    local arrival=HotBank.status(remaining-eta)
    return active,seconds,arrival
end
-- Hotshot staging: with an upcoming window, collect only routes that finish
-- in time for it. Returns the latest acceptable bank-arrival delay, or nil.
function P.stagingBudget(persona,remaining,carry)
    if persona.hotPlan<.75 or carry<persona.hotMin then return nil end
    local active,seconds=HotBank.status(remaining)
    if active then return 0 end
    if not seconds or seconds>persona.hotSense*2 then return nil end
    return seconds+HotBank.duration-.6
end
-- Co-op pacing. Robots fill their fair share of the shared vault freely (the
-- deposit itself, at up to the hot rate, must fit inside the share); past it
-- they bank only while human teammates are contributing at a reasonable
-- pace, otherwise they hold and ferry loads to humans through relays. With no
-- humans the robots play normally. Returns true when banking is appropriate.
-- Seated human players and their banked points. Every seated human counts,
-- whether or not they pass this tick's movement check: a player who is
-- respawning or momentarily rejected must not switch co-op pacing off.
function P.coopTally(seated,scores)
    local humans,bank=0,0
    for id in pairs(seated) do
        humans+=1
        local s=scores[id]
        if s then bank+=s.bank end
    end
    return humans,bank
end
function P.coopMayBank(myBank,carry,goal,seats,humans,humanBank,elapsed,shared)
    if humans<=0 or goal<=0 then return true end
    if shared>=goal then return true end
    local share=goal/math.max(1,seats)
    if myBank+HotBank.payout(carry,true)<=share then return true end
    local progress=math.clamp(elapsed/Rules.RoundSeconds,.2,1)
    return humanBank>=.6*humans*share*progress
end
return P
