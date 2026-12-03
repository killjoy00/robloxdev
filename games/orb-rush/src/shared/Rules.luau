local Rules={}
Rules.RoundSeconds=75
Rules.Intermission=12
Rules.Capacity=12
Rules.Orbs={cyan=1,gold=3,purple=5}
function Rules.new()
    return {carry=0,bank=0,collected=0}
end
function Rules.collect(s,kind)
    local v=Rules.Orbs[kind]
    if not v or s.carry+v>Rules.Capacity then return false end
    s.carry+=v; s.collected+=1; return true
end
function Rules.deposit(s)
    if s.carry<=0 then return 0 end
    local points=s.carry
    s.bank+=points; s.carry=0
    return points
end
function Rules.winners(scores)
    local best=0; local winners={}
    for id,s in pairs(scores) do
        if s.bank>best then best=s.bank; winners={id}
        elseif s.bank==best and best>0 then table.insert(winners,id) end
    end
    table.sort(winners)
    return winners,best
end
return Rules
