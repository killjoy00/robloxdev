-- Accelerated complete 90s rounds using the production score/mechanism
-- ticks, event scheduler, bot decision/movement code, field and scoring.
-- Headless bots have real roots; only presentation and network are omitted.
assert(game.PlaceId==130425295935465 and game.GameId==10780662936)
local folder=Instance.new("Folder"); folder.Name="Full match acceptance"; folder.Parent=workspace
local maps=Instance.new("Folder"); maps.Parent=folder
local orbs=Instance.new("Folder"); orbs.Parent=folder
local botFolder=Instance.new("Folder"); botFolder.Parent=folder
local now,phase,round,map,mode,endsAt=0,"WAITING",0,nil,nil,90
local fieldRandom=Random.new(293)
local fieldRng={}
function fieldRng:NextNumber(...) return fieldRandom:NextNumber(...) end
function fieldRng:NextInteger(...) return fieldRandom:NextInteger(...) end
local field=__OrbField.create(orbs,fieldRng,function() return map,phase,__Match.remaining(now,endsAt),__Match.isActive(phase,now,endsAt) end,function() return now end)
local totals={matches=0,ticks=0,mechanicTicks=0,events=0,eventOrbs=0,recycled=0,points=0,bank=0,transfers=0,departures=0,rejoins=0,cutoffChecks=0,capacityGrants=0,fullHauls=0,shuttleClaims=0,elevatedClaims=0,eventClaims=0,routeStats={},modeStats={},recoveries=0,journeys=0,journeySaved=0,journeyWaitRejected=0}
local function flat(v) return Vector3.new(v.X,0,v.Z) end
local function mergeStats(bot)
    totals.recoveries+=bot.recoveries or 0
    for kind,row in pairs(bot.routeStats or {}) do
        local dst=totals.routeStats[kind] or {}; totals.routeStats[kind]=dst
        for key,v in pairs(row) do dst[key]=(dst[key] or 0)+v end
    end
end
local function journeyCheck(map)
    local rail
    for _,r in ipairs(map.rush.rails) do if r.timed then rail=r end end
    local j=map.plan.journey
    local root=Instance.new("Part"); root.Anchored=true; root.CanCollide=false; root.CanQuery=false; root.Parent=folder
    for _,elapsed in ipairs({0,7.8,8,17.8,74.8,75}) do
        for _,direction in ipairs({1,-1}) do
            local from=direction==1 and j.from or j.to; local dest=direction==1 and j.to or j.from
            local a=rail.axis*direction
            local entry=rail.center-a*rail.half+Vector3.new(0,3,0)
            local exit=rail.center+a*rail.half+Vector3.new(0,3,0)
            local approach=(from+Vector3.new(0,3,0)-entry).Magnitude
            local egress=(dest+Vector3.new(0,3,0)-exit).Magnitude
            local walk=(dest-from).Magnitude/20
            local predicted,wait=__RushRules.shortcutJourney(elapsed,approach,rail.half*2,egress,20)
            local ctx={folder=map.folder,pads={},rush={rails={rail},powers={}}}
            __RushFeatures.updateRoutes(map.rush,elapsed,elapsed>=75)
            local bot={id=500,pos=from+Vector3.new(0,3,0),profile={speed=20}}
            local chosen=__BotRoutes.choose(bot,dest+Vector3.new(0,3,0),90-elapsed,ctx,elapsed,map.folder)
            if predicted+.07<walk then
                assert(chosen and chosen.kind=="shortcut","useful shortcut not selected")
                local st={dashUntil=0,railAt=0,boostUntil=0,boostStart=0}
                root.Position=from+Vector3.new(0,3,0)
                local t=elapsed; local entered=false; local finished=false; local traveled=0
                for step=1,240 do
                    __RushFeatures.updateRoutes(map.rush,t,t>=75)
                    if not entered and (root.Position-entry).Magnitude<.02 then
                        root.Position=entry
                        if rail.active then entered=true else t+=.025; continue end
                    end
                    if entered and not finished then
                        root.AssemblyLinearVelocity=a*20
                        local ride,_,why=__RushFeatures.ride(map.rush,root,{},st,t)
                        if why then assert(why=="finish"); finished=true
                        else assert(ride==rail); root.Position+=root.AssemblyLinearVelocity*.025 end
                    else
                        local target=not entered and entry or dest+Vector3.new(0,3,0)
                        local d=target-root.Position
                        if d.Magnitude>.001 then root.Position+=d.Unit*math.min(20*.025,d.Magnitude) end
                    end
                    t+=.025
                    if (root.Position-(dest+Vector3.new(0,3,0))).Magnitude<.1 then traveled=t-elapsed; break end
                end
                assert(finished and traveled>0 and traveled<walk-.12,"shortcut journey did not beat direct walk")
                totals.journeySaved+=walk-traveled
            else
                assert(not chosen,"waiting negated shortcut benefit")
                totals.journeyWaitRejected+=1
            end
            totals.journeys+=1
        end
    end
    root:Destroy()
end
-- Static clear-walk comparisons over actual seeded geometry. These are
-- modelled travel times, not measured human physics or claims of improvement.
local function routeComparisons(map)
    if stressArena~="stadium" and stressArena~="sky" then return end
    totals.signatureJourneys=totals.signatureJourneys or {cases=0,unavailable=0,faster=0,slower=0,totalSaved=0,byCarry={}}
    local report=totals.signatureJourneys
    local ray=__BotLaunch.params(map.folder)
    local offset=Vector3.new(0,3,0)
    for _,spawn in ipairs(map.spawns) do
        for _,ring in ipairs(map.identity.rings) do
            local approach=ring.entry+offset-ring.direction*3.2
            local entry=ring.entry+offset
            local landing=ring.landing+offset
            -- Use actual active bank positions at the beginning and final
            -- phase; vault mode starts/ends at center by contract.
            for _,carry in ipairs({0,6,12}) do
                local row=report.byCarry[tostring(carry)] or {cases=0,unavailable=0,faster=0,slower=0,saved=0}
                report.byCarry[tostring(carry)]=row
                -- For carried orbs the destination is the actual bank
                -- capture perimeter, not the center. A partial Full Haul
                -- corresponds to the final-bank period (same walk speed).
                local target=carry==0 and landing or offset
                local radius=carry==0 and 0 or __Rules.BankRadius
                local function captureFrom(from)
                    local flat=Vector3.new(from.X-target.X,0,from.Z-target.Z)
                    return flat.Magnitude>.01 and target+flat.Unit*math.min(radius,flat.Magnitude) or target
                end
                local directTarget=captureFrom(spawn); local exitTarget=captureFrom(landing)
                report.cases+=1; row.cases+=1
                if __BotLaunch.clearWalk(spawn,directTarget,ray) and __BotLaunch.clearWalk(spawn,approach,ray) and __BotLaunch.clearWalk(approach,entry,ray) and __BotLaunch.clearWalk(landing,exitTarget,ray) then
                    local speed=__Rules.BaseSpeed
                    local direct=(directTarget-spawn).Magnitude/speed
                    local via=((spawn-approach).Magnitude+(entry-approach).Magnitude+(landing-exitTarget).Magnitude)/speed+__BotLaunch.travelTime(ring)
                    local saved=direct-via
                    report.totalSaved+=saved; row.saved+=saved
                    if saved>.07 then report.faster+=1; row.faster+=1 else report.slower+=1; row.slower+=1 end
                else report.unavailable+=1; row.unavailable+=1 end
            end
        end
    end
end
local pairedInitial={}
local function match(modeName,seed,baseline)
    fieldRandom=Random.new(seed+293)
    round+=1; mode=modeName; now=0; endsAt=90; phase="PLAYING"
    local valid,why
    map,valid,why=__RoundLayout.build(maps,stressArena,mode,Random.new(seed),true)
    assert(valid,stressArena.." "..mode.." "..tostring(why))
    if not baseline then journeyCheck(map); routeComparisons(map) end
    __ArenaIdentity.step(map.identity,0)
    local scores,bots,seats,teams,departed,receipts={},{},{},{},{cyan=0,gold=0},{}
    local function create(index,score)
        local seat=math.floor((index-1)*#map.spawns/6)+1
        local bot=__Bots.create(botFolder,index,map.spawns[seat],true)
        bot.directOnly=baseline
        bots[bot.id]=bot; scores[bot.id]=score or __Rules.new(); seats[bot.id]=index
        if mode=="teams" then teams[bot.id]=__Modes.team(index) end
        return bot
    end
    for index=1,6 do create(index) end
    local slots=6; local claimSerial=0; local bankedShared=0; local coopGoal=mode=="coop" and __RushRules.coopGoal(slots) or 0
    local relayPos,relayUntil,chargePos,chargeUntil,chargeUsed=nil,0,nil,0,{}
    local vaultPos=Vector3.zero
    local collectedValue,claims,eventsSeen,placedEvents=0,0,0,0
    local delayed={}; local roundsnapshot=round
    local rng=Random.new(seed+76); local events=__RoundEvents.new(mode,seed+30)
    local function no() end
    local ray=__BotLaunch.params(map.folder)
    local function relayRay(from,to) return workspace:Raycast(from,to-from,ray) end
    local function relayBot(id,t)
        local from=bots[id]; if not from then return end
        local positions={}
        for other,bot in pairs(bots) do if other~=id then positions[other]=bot.pos end end
        local target=__ArenaIdentity.relayCandidate(map.identity,mode,teams,scores,id,from.pos,positions,t,relayRay)
        if target and flat(from.pos).Magnitude>flat(positions[target]).Magnitude+5 then
            local before=scores[id].carry+scores[target].carry
            local n=__ArenaIdentity.relay(map.identity,mode,teams,scores,id,target,from.pos,positions[target],t,relayRay)
            assert(scores[id].carry+scores[target].carry==before)
            if n>0 then totals.transfers+=1 end
        end
    end
    local bonusPoints,hotDeposits=0,0
    local function deposit(id,s,pos,p,bot,bankTarget,targetKind)
        local team=teams[id]
        local teamGoal=team and map.rush.teams[team]
        local amount,shared,_,completed,hot,raw=__RoundScoring.depositAt(mode,s,id,teamGoal,bankedShared,coopGoal,phase,now,endsAt,targetKind)
        assert(amount>0 and s.carry==0)
        assert(amount==__HotBank.payout(raw,hot))
        assert(hot==(__HotBank.active(phase,now,endsAt,targetKind)==true))
        bonusPoints+=amount-raw; if hot then hotDeposits+=1 end
        bankedShared=shared
        if completed then for member,side in pairs(teams) do if side==team then __RushFeatures.grant(map.rush,member,"magnet",now) end end end
        bot.model:SetAttribute("OrbRushCarry",0)
    end
    local loop=__MatchSimulation.new({
        clock=function() return now end,snapshot=function()
            return {phase=phase,endsAt=endsAt,map=map,participants={},bots=bots,players={},scores=scores,seats=seats,claimSerial=claimSerial,slots=slots,mode=mode,vaultPos=vaultPos,teams=teams,relayPos=relayPos,relayUntil=relayUntil,chargePos=chargePos,chargeUntil=chargeUntil,chargeUsed=chargeUsed,round=round}
        end,
        schedule=function(delay,fn) table.insert(delayed,{at=now+delay,fn=fn}) end,
        setClaimSerial=function(n) claimSerial=n end,relayBot=relayBot,setStormCenter=no,
        rootFor=no,scoreFor=no,eligible=no,place=no,lobbyPos=no,fx={FireClient=no,FireAllClients=no},pose=no,lobby={},orbFolder=orbs,field=field,
        updateVault=function(remaining)
            local pos=__ArenaIdentity.step(map.identity,90-remaining)
            if mode=="vault" and pos then vaultPos=pos end
        end,carryVisual=no,supplyLimit=function() return field.supply(scores) end,spawnOrb=field.spawn,deposit=deposit,
        onCollect=function(c,kind,pos,value,source)
            claims+=1; collectedValue+=value
            if source=="shuttle" then totals.shuttleClaims+=1 elseif source=="elevated" then totals.elevatedClaims+=1 elseif source=="event" then totals.eventClaims+=1 end
        end,
    })
    -- Restore the route clock after the isolated journey benchmark.
    __RushFeatures.updateRoutes(map.rush,0)
    __StageMechanics.step(map.mechanism,0,{})
    assert(__RushFeatures.spawnCapacity(map.rush,map,field,0,90))
    local count,required=field.seed(60)
    assert(count==60 and required==#map.orbNodes+2,stressArena.." "..mode.." initial supply "..count.."/"..required)
    local initial={}
    for _,orb in ipairs(orbs:GetChildren()) do table.insert(initial,orb:GetAttribute("Kind")..":"..tostring(orb.Position)) end
    table.sort(initial); local signature=table.concat(initial,";")
    if baseline then assert(pairedInitial[seed]==signature,"paired initial field differs") else pairedInitial[seed]=signature end
    local previousCount=count
    local leavingIndex=6; local leavingId=-10006
    local departureType=seed%3
    local latestSerial=0
    for tick=0,899 do
        now=tick*.1
        if relayPos and now>=relayUntil then relayPos=nil; map.relaySpot=nil end
        if chargePos and now>=chargeUntil then chargePos=nil; map.chargeSpot=nil end
        local remaining=__Match.remaining(now,90)
        __RoundEvents.step(events,remaining,seed,map,rng,function(kind,spec,pos,n,turn)
            if kind=="wave" or kind=="final" then
                local added,_,recycled=field.wave(kind=="final" and {pattern=spec.style} or spec,pos,n,turn)
                assert(added==n,stressArena.." "..mode.." event missing "..added.."/"..n.." at "..now)
                eventsSeen+=1; placedEvents+=added; totals.recycled+=recycled
            elseif kind=="charge" then chargePos=spec; chargeUntil=now+pos; chargeUsed={}; map.chargeSpot=chargePos
            elseif kind=="relay" then relayPos=spec; relayUntil=now+pos; map.relaySpot=relayPos end
        end)
        if departureType~=0 and tick==350 then
            local bot=bots[leavingId]; mergeStats(bot)
            __RoundRoster.leave(scores,seats,teams,departed,receipts,leavingId,round,phase,now,{spawn=bot.pos,nextDash=bot.nextDash})
            __RushFeatures.dropPower(map.rush,leavingId)
            bot.model:Destroy(); bots[leavingId]=nil
            totals.departures+=1
        elseif departureType==1 and tick==400 then
            local receipt=__RoundRoster.rejoin(scores,seats,teams,departed,receipts,leavingId,round,phase,now,true)
            assert(receipt and receipt.score.carry==0 and not __RoundRoster.rejoin(scores,seats,teams,departed,receipts,leavingId,round,phase,now,true))
            create(leavingIndex,receipt.score); totals.rejoins+=1
        end
        -- A 30Hz mechanism clock, with 10Hz authoritative score arbitration.
        for i=0,2 do loop.mechanics(now+i/30); totals.mechanicTicks+=1 end
        loop.score(now,.1); totals.ticks+=1
        for i=#delayed,1,-1 do local d=delayed[i]; if d.at<=now then table.remove(delayed,i); d.fn() end end
        local n=#orbs:GetChildren()
        assert(n<=90 and claimSerial>=latestSerial)
        latestSerial=claimSerial
        for id,s in pairs(scores) do
            assert(s.carry>=0 and s.carry<=__Rules.capacity(s) and s.bank>=0 and s.lost>=0)
            local b=bots[id]; assert(b and b.pos.Y>=-8 and math.abs(b.pos.X)<=59 and math.abs(b.pos.Z)<=59)
        end
        if remaining<=10 then
            assert(n<=previousCount,"new orbs during final bank")
            assert(#map.rush.pickups==0 and not map.rush.capacityPickup)
            totals.cutoffChecks+=1
        end
        previousCount=n
        if tick%30==0 then
            local pending=false; for _,b in pairs(bots) do if b.nav and b.nav.pending then pending=true; break end end
            if pending then task.wait() end
        end
    end
    assert(eventsSeen==5 and placedEvents==44,"incomplete scheduled lifecycle "..eventsSeen.." "..placedEvents)
    phase="RESULTS"; now=90
    local serialAtEnd=claimSerial; loop.mechanics(now); loop.score(now,.1)
    assert(claimSerial==serialAtEnd and not field.spawn(),"post-result scoring")
    local bank,accounted,hauls,upgrades=0,0,0,0
    for _,s in pairs(scores) do bank+=s.bank; accounted+=s.bank+s.carry+s.lost; hauls+=s.fullHauls; if s.capacity==13 then upgrades+=1 end end
    for _,receipt in pairs(receipts) do local s=receipt.score; bank+=s.bank; accounted+=s.bank+s.carry+s.lost; hauls+=s.fullHauls; if s.capacity==13 then upgrades+=1 end end
    -- Account for the intentional multiplier separately from raw collected
    -- points; retain the exact conservation check for raw orb value.
    assert(accounted==collectedValue+bonusPoints and claimSerial==claims,stressArena.." "..mode.." conservation failure "..accounted.."/"..collectedValue.." + "..bonusPoints)
    totals.hotBonus=(totals.hotBonus or 0)+bonusPoints
    totals.hotDeposits=(totals.hotDeposits or 0)+hotDeposits
    assert(bank>0 and claims>0,stressArena.." "..mode.." no competition")
    local winners,best,teamTotals=__RoundScoring.winners(mode,scores,teams,departed,bankedShared,coopGoal)
    if mode=="coop" then assert(bankedShared==bank and (#winners>0)==(bank>=coopGoal)) end
    if mode=="teams" then assert(teamTotals.cyan+teamTotals.gold==bank) end
    local row=totals.modeStats[mode] or {enabledBank=0,baselineBank=0,enabledMatches=0,baselineMatches=0,enabledHauls=0,baselineHauls=0,enabledClaims=0,baselineClaims=0,enabledPoints=0,baselinePoints=0}
    totals.modeStats[mode]=row
    local prefix=baseline and "baseline" or "enabled"
    row[prefix.."Bank"]+=bank; row[prefix.."Matches"]+=1; row[prefix.."Hauls"]+=hauls; row[prefix.."Claims"]+=claims; row[prefix.."Points"]+=collectedValue
    if not baseline then for _,b in pairs(bots) do mergeStats(b) end end
    totals.matches+=1; totals.events+=eventsSeen; totals.eventOrbs+=placedEvents; totals.points+=collectedValue; totals.bank+=bank; totals.capacityGrants+=upgrades; totals.fullHauls+=hauls
    -- Process old delayed callbacks after a reset, with a new round ID.
    phase="PLAYING"; round+=1; endsAt=180
    field.clear(); __RushFeatures.clearPickups(map.rush); __RushFeatures.clearCapacity(map.rush); table.clear(map.rush.powers)
    now=92; for _,item in ipairs(delayed) do item.fn() end
    assert(#orbs:GetChildren()==0 and #map.rush.pickups==0 and not next(map.rush.powers))
    phase="WAITING"
    botFolder:ClearAllChildren(); map.folder:Destroy()
end
local start=os.clock()
for index,mode in ipairs(__Arcade.ModeOrder) do
    for seed=1,3 do
        local number=19000+index*100+seed
        match(mode,number,false)
        match(mode,number,true)
        task.wait()
    end
end
assert(totals.matches==36 and totals.ticks==32400 and totals.events==180 and totals.eventOrbs==1584)
field.destroy(); folder:Destroy()
totals.seconds=os.clock()-start
return "ORB_FULL_MATCH_PASS",stressArena,totals
