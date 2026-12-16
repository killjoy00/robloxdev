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
local function shortcutCheck(map)
    assert(map.plan.shortcutAudit and not map.plan.shortcutAudit.qualified)
    local qualified=({stadium=true,temple=true,reactor=true,harbor=true})[stressArena]==true
    assert(#map.rush.rails==0 and #map.identity.rings==(qualified and 1 or 0))
    assert((map.bankCut~=nil)==qualified)
    if qualified then
        assert(map.identity.rings[1].bankCut.audit.qualified)
        totals.qualifiedCutChecks=(totals.qualifiedCutChecks or 0)+1
    end
    if map.mechanism.config.kind=="shuttle" then assert(map.mechanism.retired and not map.mechanism.deck) end
    totals.retiredRouteChecks=(totals.retiredRouteChecks or 0)+1
end
local pairedInitial={}
local function match(modeName,seed,baseline)
    fieldRandom=Random.new(seed+293)
    round+=1; mode=modeName; now=0; endsAt=90; phase="PLAYING"
    local valid,why
    map,valid,why=__RoundLayout.build(maps,stressArena,mode,Random.new(seed),true)
    assert(valid,stressArena.." "..mode.." "..tostring(why))
    shortcutCheck(map)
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
    -- A full 15-player server: every arena must hold the largest ordinary supply.
    field.setContestants(__Rules.MaxPlayers)
    local fullCount=field.seed(__Match.MaxSupply)
    assert(fullCount==__Match.MaxSupply,stressArena.." "..mode.." full-server supply "..tostring(fullCount).."/"..__Match.MaxSupply)
    field.clear(); field.setContestants(__Rules.TargetPlayers)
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
    for _,s in pairs(scores) do bank+=s.bank; accounted+=s.bank+s.carry+s.lost; hauls+=s.fullHauls; if s.capacity>12 then upgrades+=1 end end
    for _,receipt in pairs(receipts) do local s=receipt.score; bank+=s.bank; accounted+=s.bank+s.carry+s.lost; hauls+=s.fullHauls; if s.capacity>12 then upgrades+=1 end end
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
