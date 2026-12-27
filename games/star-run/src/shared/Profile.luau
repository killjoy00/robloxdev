-- Server-side persistent profile operations; intentionally free of Roblox services.
local Profile={}
local Metrics=if script then require(script.Parent.FlightMetrics) else require("./FlightMetrics")
local Run=if script then require(script.Parent.Run) else require("./Run")
local Campaign=Run.Campaign
local Meta=Run.Meta
local Rival=Run.Rival
local Career=if script then require(script.Parent.Career) else require("./Career")
Profile.Career=Career
local cumulative={finishedRuns=1000000,totalKills=100000000,clearedRuns=1000000,rivalsDefeated=1000000}
local limits={maxWorld=4,maxEndless=100000,archiveCleared=1,maxPrevented=10000000,maxSeeker=10,maxArc=10,swarm=1,maxBeamsCancelled=100000}
local function bounded(v,max)
    return type(v)=="number" and v==v and v>=0 and v<=max and v%1==0
end
function Profile.clean(v)
    local p={metrics=Metrics.clean(type(v)=="table" and v.metrics),cores=0,hangar=Meta.defaults(),receipts={},stats={},purchasedShips={},purchasedPilots={},firstFlightSeen=false,firstFlightRewarded=false,legacyCustodian=false}
    for id in pairs(limits) do p.stats[id]=0 end
    for id in pairs(cumulative) do p.stats[id]=0 end
    Rival.cleanProfile(p,v)
    if type(v)~="table" then Career.clean(p,nil);return p end
    if type(v.flightOwner)=="string" and #v.flightOwner>0 and #v.flightOwner<100 then
        p.flightOwner=v.flightOwner
        if bounded(v.flightClaimedAt,9999999999999) then p.flightClaimedAt=v.flightClaimedAt end
    end
    -- Preserve an unreadable future-version checkpoint rather than deleting it.
    if v.flight~=nil then p.flight=v.flight end
    if type(v.cores)=="number" and v.cores==v.cores then p.cores=math.clamp(math.floor(v.cores),0,10000000) end
    p.hangar=Meta.cleanRanks(v.hangar)
    if type(v.stats)=="table" then
        for id,max in pairs(limits) do if bounded(v.stats[id],max) then p.stats[id]=v.stats[id] end end
        for id,max in pairs(cumulative) do if bounded(v.stats[id],max) then p.stats[id]=v.stats[id] end end
    end
    -- Existing campaign players are exempt; never retroactively grant tutorial money.
    local veteran=p.stats.finishedRuns>0
    p.firstFlightSeen=v.firstFlightSeen==true or veteran
    -- Grandfather the prior Roblox unlock substitution, without granting it to future campaign clears.
    p.legacyCustodian=v.legacyCustodian==true or (v.legacyCustodian==nil and type(v.stats)=="table" and (tonumber(v.stats.maxWorld) or 0)>=4)
    p.firstFlightRewarded=v.firstFlightRewarded==true or (v.firstFlightRewarded==nil and veteran)
    if p.firstFlightRewarded and type(v.firstFlightReceipt)=="string" and #v.firstFlightReceipt>0 and #v.firstFlightReceipt<100 then p.firstFlightReceipt=v.firstFlightReceipt end
    if type(v.purchasedPilots)=="table" and v.purchasedPilots.daredevil==true then p.purchasedPilots.daredevil=true end
    if type(v.purchasedShips)=="table" and v.purchasedShips.lancer==true then p.purchasedShips.lancer=true end
    if type(v.receipts)=="table" then
        local seen={}
        for _,id in ipairs(v.receipts) do
            if type(id)=="string" and #id>0 and #id<100 and not seen[id] then
                table.insert(p.receipts,id); seen[id]=true
            end
        end
        while #p.receipts>48 do table.remove(p.receipts,1) end
    end
    -- Wingmate paint, earned once from an invite. "new" until the pilot has been told.
    if v.wingmate=="new" or v.wingmate=="seen" then p.wingmate=v.wingmate end
    Career.clean(p,v)
    -- One Convoy invite, owed after a first World 1 win. Pilots who had already
    -- won, or already flown a Convoy, before this was added are never asked.
    if v.convoyOffer=="due" or v.convoyOffer=="done" then p.convoyOffer=v.convoyOffer
    else
        local won=p.stats.maxWorld>=1 or p.bestCoop>0
        for _,row in pairs(p.dailyRecords) do won=won or row.world>=1 end
        if won then p.convoyOffer="done" end
    end
    return p
end
-- Never finished a run of any kind, so an invite still counts.
function Profile.newcomer(p)
    return not p.wingmate and p.stats.finishedRuns==0 and #p.history==0 and p.dailyDays==0 and p.bestCoop==0
end
local finishes={reward=true,dailyReward=true,coopReward=true}
function Profile.apply(old,operation,id,value)
    if type(id)~="string" or #id==0 or #id>=100 then return nil end
    local p=Profile.clean(old)
    if table.find(p.receipts,id) then return p end
    local invited=finishes[operation] and type(value)=="table" and value.invited==true and Profile.newcomer(p)
    if operation=="firstFlight" then
        if value~=true then return nil end
        p.firstFlightSeen=true
        if not p.firstFlightRewarded then p.firstFlightRewarded=true; p.firstFlightReceipt=id; p.cores=math.min(10000000,p.cores+15) end
    elseif operation=="firstFlightSkip" then
        if value~=true then return nil end
        p.firstFlightSeen=true
    elseif operation=="preference" then
        if not Career.preference(p,value) then return nil end
    elseif operation=="style" then
        if not Career.equip(p,value) then return nil end
    elseif operation=="identity" then
        if not Career.Identity.equip(p,value) then return nil end
    elseif operation=="lookPurchase" then
        if not Career.buyLook(p,value) then return nil end
    elseif operation=="dailyReward" then
        local pay=type(value)=="table" and Career.daily(p,value,id)
        if type(pay)~="number" then return nil end
        p.cores=math.min(10000000,p.cores+pay)
        if value.record.world>=1 then p.convoyOffer=p.convoyOffer or "due" end
    elseif operation=="coopReward" then
        if type(value)~="table" or not bounded(value.cores,80) or not value.record or value.record.mode~="coop" or not Career.record(p,value,id,value.cores) then return nil end
        p.cores=math.min(10000000,p.cores+value.cores)
        p.convoyOffer="done"
    elseif operation=="convoyOffer" then
        if value~=true or p.convoyOffer~="due" then return nil end
        p.convoyOffer="done"
    elseif operation=="wingmateSeen" then
        if value~=true or p.wingmate~="new" then return nil end
        p.wingmate="seen"
    elseif operation=="hopRecord" then
        if not bounded(value,60000) or value<1000 then return nil end
        if p.bestHop==0 or value<p.bestHop then p.bestHop=value end
    elseif operation=="reward" then
        local cores=value
        if type(value)=="table" then
            cores=value.cores
            for stat,max in pairs(limits) do
                local v=stat=="maxBeamsCancelled" and (value.beamsCancelled or 0) or (stat=="maxEndless" and (value.endlessCleared or 0) or (stat=="archiveCleared" and (value.archiveWon==true and 1 or 0) or value[stat]))
                if not bounded(v,max) then return nil end
                p.stats[stat]=math.max(p.stats[stat],v)
            end
            -- Older saved results only carry the scoring count.
            local kills=value.destroyed or value.kills or 0
            if not bounded(kills,100000) then return nil end
            p.stats.finishedRuns=math.min(cumulative.finishedRuns,p.stats.finishedRuns+1)
            p.stats.totalKills=math.min(cumulative.totalKills,p.stats.totalKills+kills)
            if value.maxWorld>=1 then p.convoyOffer=p.convoyOffer or "due" end
            if value.maxWorld>=1 then p.stats.clearedRuns=math.min(cumulative.clearedRuns,p.stats.clearedRuns+1) end
            Rival.settle(p,id,value.rivalResult)
            if value.record and not Career.record(p,value,id,cores) then return nil end
        end
        if not bounded(cores,10000) then return nil end
        p.cores=math.min(10000000,p.cores+cores)
    elseif operation=="shipPurchase" then
        if type(value)~="string" then return nil end
        local ship=Campaign.Ships[value]
        if not ship or not ship.cost or Campaign.owned(p,value) or p.cores<ship.cost then return nil end
        p.cores-=ship.cost; p.purchasedShips[value]=true;p.settings.ship=value
    elseif operation=="pilotPurchase" then
        if type(value)~="string" then return nil end
        local pilot=Meta.Pilots[value]
        if not pilot or not pilot.purchase or Meta.pilotOwned(p,value) or p.cores<pilot.cost then return nil end
        p.cores-=pilot.cost; p.purchasedPilots[value]=true;p.settings.pilot=value
    elseif operation=="purchase" then
        if type(value)~="string" then return nil end
        local rank=p.hangar[value]
        local price=rank~=nil and Meta.price(value,rank) or nil
        if not price or p.cores<price then return nil end
        p.cores-=price; p.hangar[value]+=1
    else return nil end
    if invited then p.wingmate="new" end
    table.insert(p.receipts,id)
    while #p.receipts>48 do table.remove(p.receipts,1) end
    return p
end
return Profile
