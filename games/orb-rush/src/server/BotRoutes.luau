-- Purposeful movement planning. Evaluate the approach, traversal and exit
-- against the current target; no forced demonstration, score or teleport.
local RS=game:GetService("ReplicatedStorage")
local R=require(RS.Shared.RushRules)
local HotBank=require(RS.Shared.HotBank)
local Launch=require(script.Parent:WaitForChild("BotLaunch"))
local M={}
local function planar(v) return Vector3.new(v.X,0,v.Z) end
local function d(a,b) return planar(a-b).Magnitude end
local up=Vector3.new(0,3,0)
local function stat(bot,kind,field,amount)
    bot.routeStats=bot.routeStats or {}; local row=bot.routeStats[kind] or {chosen=0,completed=0,abandoned=0,predictedSaved=0}
    bot.routeStats[kind]=row; row[field]=(row[field] or 0)+(amount or 1)
end
local function count(bot,kind)
    bot.featureUses=bot.featureUses or {}; bot.featureUses[kind]=(bot.featureUses[kind] or 0)+1; stat(bot,kind,"completed")
end
-- Planning heuristic only; actual payout is evaluated by RoundScoring at
-- the physical bank on the server clock. Do not wait inside capture range.
function M.hotArrival(remaining,distance,speed,radius)
    local eta=R.toCapture(distance,radius)/math.max(1,speed)
    return HotBank.status(remaining-eta),eta
end
function M.hotBankIntent(score,profile,distance,remaining,radius)
    if score.carry<6 then return false end
    return M.hotArrival(remaining,distance,profile.speed,radius)
end
function M.bankTarget(bot,score,primary,relay,remaining,relaySeconds)
    if not relay or d(bot.pos,relay)>=d(bot.pos,primary) then return primary,9 end
    local primaryHot,primaryETA=M.hotArrival(remaining,d(bot.pos,primary),bot.profile.speed,9)
    local relayETA=R.toCapture(d(bot.pos,relay),6)/bot.profile.speed
    if relaySeconds and relayETA>=relaySeconds then return primary,9 end
    -- Prefer the hot bank only if it remains competitive after approach time.
    -- The baseline favors the closer relay; the bonus can justify a modest detour.
    if score.carry>=6 and primaryHot and primaryETA<=relayETA+1.25
        and HotBank.payout(score.carry,true)/(primaryETA+1)>=score.carry/(relayETA+1) then
        return primary,9
    end
    return relay,6
end
function M.choose(bot,goal,remaining,map,now,folder,goalRadius)
    if not map or remaining<2 or now<(bot.featureReady or 0) then return nil end
    local speed=bot.profile.speed; local ray=Launch.params(folder)
    local directDistance=R.toCapture(d(bot.pos,goal),goalRadius)
    local direct=directDistance/speed
    -- Don't detour for a nominal saving that an already-ready ordinary
    -- dash would beat. The bot's actual dash lasts .28s at 39 studs/s.
    if bot.nextDash and now>=bot.nextDash and directDistance>18 then direct=direct-.28*(39/speed-1) end
    if direct<.15 and math.abs(goal.Y-bot.pos.Y)<1.5 then return nil end
    local best,gain=nil,.07
    local function offer(kind,entry,exit,duration,device,flight,bonus,wait)
        local first=d(bot.pos,entry)
        wait=wait or 0
        local total=first/speed+wait+duration+R.toCapture(d(exit,goal),goalRadius)/speed
        local saved=direct-total+(bonus or 0)
        if first>24 or math.abs(bot.pos.Y-entry.Y)>1.4 or total>=remaining or saved<=gain then return end
        if not Launch.clearWalk(bot.pos,entry,ray) then return end
        if not flight and kind~="shuttle" and not Launch.clearWalk(entry,exit,ray) then return end
        -- Require a reachable exit-to-goal leg for ordinary walking goals.
        local finish=Vector3.new(goal.X,exit.Y,goal.Z)
        local toExit=planar(exit-finish)
        if goalRadius and goalRadius>0 and toExit.Magnitude>.01 then
            finish+=toExit.Unit*math.min(goalRadius,toExit.Magnitude)
        end
        if kind~="gate" and kind~="shuttle" and kind~="doubleJump" and math.abs(goal.Y-exit.Y)<2.2 and not Launch.clearWalk(exit,finish,ray) then return end
        best={kind=kind,entry=entry,exit=exit,device=device,flight=flight,gain=saved,goal=goal,phase="approach",expires=now+first/speed+wait+duration+2,map=map,wait=wait,total=total,baseline=direct}; gain=saved
    end
    for _,rail in ipairs(map.rush and map.rush.rails or {}) do
        for _,sign in ipairs({-1,1}) do
            local entry=rail.center-rail.axis*rail.half*sign+up
            local exit=rail.center+rail.axis*rail.half*sign+up
            local wait=rail.timed and R.shortcutWait(rail.elapsed or (90-remaining),d(bot.pos,entry)/speed) or 0
            -- Only wait if the complete trip still wins. Closed shortcuts
            -- are walkable but never grant their ride speed before opening.
            offer(rail.timed and "shortcut" or "grind",entry,exit,d(entry,exit)/R.RailSpeed,rail,nil,nil,wait)
        end
    end
    local function boost(kind,entry,device)
        -- A speed pad pushes along its own heading; only worth it when the
        -- goal lies far enough that way.
        local delta=planar(goal-entry)
        local heading=device.dir or (delta.Magnitude>.01 and delta.Unit or Vector3.zAxis)
        local along=delta:Dot(heading)
        if along<8 then return end
        local exit=entry+heading*math.min(along,34*1.25)
        offer(kind,entry,exit,d(entry,exit)/34,device,nil)
    end
    for _,pad in ipairs(map.pads or {}) do
        local entry=pad.pos+up
        if pad.kind=="speed" and now>=(bot.padReady or 0) then boost("speedPad",entry,pad)
        elseif pad.kind=="jump" and now>=(bot.launchReady or 0) and d(entry,goal)>13 then
            local delta=planar(goal-entry)
            local direction=pad.dir or delta.Unit
            local flight={entry=pad.pos,direction=direction,vertical=66}
            local duration=Launch.travelTime(flight)
            local landing=planar(pad.pos)+direction*34*duration
            flight.landing=landing
            if Launch.clearFlight(flight,folder) then offer("jumpPad",entry,landing+up,duration,pad,flight) end
        end
    end
    local jump=map.rush and map.rush.powers and map.rush.powers[bot.id]
    if R.active(jump,now)=="jump" and goal.Y>bot.pos.Y+1.5 and now>=(bot.launchReady or 0) then
        local delta=planar(goal-bot.pos)
        local landing=Vector3.new(goal.X,goal.Y-2,goal.Z)
        local flight={entry=bot.pos-up,direction=delta.Magnitude>.1 and delta.Unit or Vector3.xAxis,vertical=48,secondAt=.22,secondVy=48,power=jump,landing=landing}
        local duration=Launch.travelTime(flight)
        if duration>0 and jump.untilAt>now+.22 then
            flight.speed=delta.Magnitude/duration
            if flight.speed<=34 and Launch.clearFlight(flight,folder) then offer("doubleJump",bot.pos,landing+up,duration,nil,flight,2.5) end
        end
    end
    local mech=map.mechanism
    if mech and mech.active then
        if mech.lane and now>=(bot.mechanicAt or 0) then
            -- Both ends of the lane are deliberate choices; conveyor follows
            -- its north/south axis, pulse and ice may continue toward goal.
            for _,sign in ipairs({-1,1}) do
                local entry=mech.origin+Vector3.new(0,3,-8*sign)
                local exit=mech.origin+Vector3.new(0,3,13*sign)
                -- An open pulse now is not necessarily open when we arrive.
                local arrival=(mech.lastElapsed or 0)+d(bot.pos,entry)/speed
                if arrival%mech.config.period+.10<mech.config.open then
                    offer(mech.config.kind,entry,exit,d(entry,exit)/34,mech,nil)
                end
            end
        elseif mech.gate and not mech.gate.CanCollide then
            for _,sign in ipairs({-1,1}) do
                local entry=mech.origin+Vector3.new(0,3,-5*sign)
                local exit=mech.origin+Vector3.new(0,3,5*sign)
                -- A straight open crossing avoids a detour around the
                -- physical gate when it closes. Never route through it closed.
                offer("gate",entry,exit,d(entry,exit)/speed,mech,nil,.25)
            end
        elseif mech.deck and mech.displayStatus=="BOARD" then
            local deck=mech.deck
            local deckGoal=Vector3.new(deck.Position.X,mech.deckTop+2,deck.Position.Z)
            if (goal-deckGoal).Magnitude<4 then
                -- Board only for an actual moving-deck collectible. Walking
                -- the common floor is otherwise faster than waiting for it.
                local toward=planar(deck.Position-bot.pos)
                if toward.Magnitude>.1 then
                    local dir=toward.Unit
                    local entry=Vector3.new(deck.Position.X,0,deck.Position.Z)-dir*6+up
                    local landing=Vector3.new(deck.Position.X,mech.deckTop,deck.Position.Z)
                    local flight={entry=entry-up,direction=dir,vertical=48,landing=landing}
                    local duration=Launch.travelTime(flight)
                    if duration>.15 then
                        flight.speed=d(entry,landing)/duration
                        local phase=(mech.lastElapsed%mech.config.period)/mech.config.period
                        local dwell=((phase<.12 and .12 or .62)-phase)*mech.config.period
                        if flight.speed<=34 and d(bot.pos,entry)/speed+duration+.1<=dwell and Launch.clearFlight(flight,folder) then offer("shuttle",entry,landing+up,duration,mech,flight,2) end
                    end
                end
            end
        elseif mech.deck and bot.target and bot.target:GetAttribute("Transport") then
            -- Meet the shuttle at its next terminal rather than chasing its
            -- moving position underneath the deck. A short bounded wait.
            local phase=(mech.lastElapsed%mech.config.period)/mech.config.period
            local sign=phase<.5 and 1 or -1
            local entry=mech.origin+Vector3.new(12*sign,3,-6)
            if d(bot.pos,entry)<30 and math.abs(bot.pos.Y-entry.Y)<1.4 and remaining>6 and Launch.clearWalk(bot.pos,entry,ray) then
                local wait=mech.config.period*(phase<.5 and .5-phase or 1-phase)
                -- Do not assign a fictitious gain to waiting. Include actual
                -- approach time, terminal dwell and a conservative boarding leg.
                local approach=d(bot.pos,entry)/speed
                local boarding=.50
                local total=math.max(approach,wait)+boarding
                local saved=direct-total
                if saved>gain and approach+boarding<=wait+.12*mech.config.period and total<remaining-2 then
                    best={kind="shuttleWait",entry=entry,exit=entry,device=mech,goal=goal,gain=saved,phase="approach",expires=now+wait+2,map=map}
                end
            end
        end
    end
    return best
end
function M.cancel(bot,now,reason)
    if bot.featurePlan and reason then stat(bot,bot.featurePlan.kind,"abandoned"); stat(bot,bot.featurePlan.kind,"reason_"..reason) end
    bot.featurePlan=nil; bot.featureReady=now+.8
end
function M.route(bot,goal,remaining,map,now,folder,goalRadius)
    local p=bot.featurePlan
    if p and (p.map~=map or now>=p.expires or remaining<.6 or (p.phase=="approach" and p.kind~="shuttleWait" and (p.goal-goal).Magnitude>8)) then M.cancel(bot,now,"stale"); p=nil end
    if p and p.kind=="shuttleWait" then
        if not bot.target or not bot.target.Parent or not bot.target:GetAttribute("Transport") then M.cancel(bot,now,"target_lost"); p=nil
        elseif p.device.displayStatus=="BOARD" then count(bot,"shuttleWait"); bot.featurePlan=nil; bot.featureThink=0; p=nil
        else return p.entry,bot.profile.speed,false end
    end
    if p and p.phase=="approach" then
        local device=p.device
        if p.kind=="grind" and not device.active or p.kind=="gate" and device.gate.CanCollide or p.kind=="shuttle" and (device.displayStatus~="BOARD" or d(device.deck.Position,p.exit)>1.1) or (p.kind=="pulse" or p.kind=="conveyor" or p.kind=="glide") and not device.active then M.cancel(bot,now,"closed"); p=nil end
    end
    if not p and not bot.launchPlan and now>=(bot.featureThink or 0) then
        bot.featureThink=now+.5
        local candidate=M.choose(bot,goal,remaining,map,now,folder,goalRadius)
        local ring=Launch.choose(bot,goal,remaining,map and map.identity,now,folder,goalRadius)
        if candidate and (not ring or candidate.gain>ring.gain) then
            p=candidate; bot.featurePlan=p; stat(bot,p.kind,"chosen"); stat(bot,p.kind,"predictedSaved",p.gain)
            -- A validated boarding approach deliberately moves away from
            -- the deck edge. Do not carry forward the stuck time earned
            -- while chasing the moving reward on the floor below it.
            if p.kind=="shuttle" then bot.stuck=0 end
        end
    end
    if not p then return nil end
    if p.phase=="approach" and (bot.pos-p.entry).Magnitude<=1.2 then
        if p.kind=="shortcut" and not p.device.active then
            local wait=R.shortcutWait(p.device.elapsed or (90-remaining),0)
            local travel=d(p.entry,p.exit)/R.RailSpeed+R.toCapture(d(p.exit,goal),goalRadius)/bot.profile.speed
            if wait+travel+.07>=R.toCapture(d(bot.pos,goal),goalRadius)/bot.profile.speed or remaining<=wait+travel then M.cancel(bot,now,"wait_cost"); return nil end
            return p.entry,bot.profile.speed,false
        end
        if p.flight then
            if not Launch.clearFlight(p.flight,folder) then M.cancel(bot,now,"obstruction"); return nil end
            Launch.begin(bot,p.flight,now,p.kind); M.cancel(bot,now)
            return nil,nil,true
        end
        p.phase="traverse"; bot.boostUntil=0; bot.laneUntil=0
        if p.kind=="speedPad" then bot.padReady=now+2 end
        if p.kind=="pulse" or p.kind=="conveyor" or p.kind=="glide" then bot.mechanicAt=now+2 end
    end
    if p.phase=="traverse" and d(bot.pos,p.exit)<=1.1 then count(bot,p.kind); M.cancel(bot,now); return nil end
    if p.phase=="traverse" and p.kind=="gate" and p.device.gate.CanCollide then M.cancel(bot,now,"gate_closed"); return nil end
    return p.phase=="approach" and p.entry or p.exit,p.phase=="traverse" and (p.kind=="gate" and bot.profile.speed or 34) or bot.profile.speed,false
end
return M
