-- Solo is the default. Teams share a score but retain individual stats.
local Modes={}
Modes.Names={solo="Solo Rush",teams="Team Rush"}
function Modes.choose(votes)
    local solo,teams=0,0
    for _,v in pairs(votes) do
        if v=="solo" then solo+=1 elseif v=="teams" then teams+=1 end
    end
    return teams>solo and "teams" or "solo",{solo=solo,teams=teams}
end
function Modes.team(slot)
    return slot%2==1 and "cyan" or "gold"
end
function Modes.totals(scores,teams,departed)
    local totals={cyan=departed and departed.cyan or 0,gold=departed and departed.gold or 0}
    for id,s in pairs(scores) do
        local team=teams[id]
        if team and totals[team]~=nil then totals[team]+=s.bank end
    end
    return totals
end
function Modes.winners(scores,teams,departed)
    local totals=Modes.totals(scores,teams,departed)
    local best=math.max(totals.cyan,totals.gold)
    local winning={}
    if best>0 then
        if totals.cyan==best then winning.cyan=true end
        if totals.gold==best then winning.gold=true end
    end
    local ids={}
    for id,team in pairs(teams) do
        if scores[id] and winning[team] then table.insert(ids,id) end
    end
    table.sort(ids)
    return ids,best,totals,winning
end
function Modes.canBank(distance,vertical,relayDistance,relayVertical,relayOpen)
    return (distance<=9 and vertical<8 and vertical> -1)
        or (relayOpen and relayDistance~=nil and relayDistance<=6 and relayVertical<8 and relayVertical> -1)
end
-- Pure sequential checkpoint state. No competitive score or XP is awarded.
function Modes.checkpoint(run,index,total,now)
    if index==1 then return {next=2,start=now,best=run.best or 0,finished=0},false end
    if not run.start or run.next~=index or now<run.start or now-run.start>120 then return run,false end
    if index==total then
        local duration=now-run.start
        return {next=1,best=run.best>0 and math.min(run.best,duration) or duration,finished=duration},true
    end
    return {next=index+1,start=run.start,best=run.best or 0,finished=0},false
end
return Modes
