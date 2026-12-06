-- Versioned career data; legacy numeric personal bests are merged without rewriting the old key.
local Career=if script then require(script.Parent.Career) else require("./Career")
local Profile = {}
local function integer(v)
    return type(v) == "number" and v == v and v >= 0 and v < math.huge and math.floor(v) or 0
end
function Profile.normalize(raw)
    local p = {version=3,best=0,rounds=0,wins=0,orbs=0,deposits=0,points=0,largest=0,trail="classic",title="rookie",receipts={}}
    if type(raw) == "number" then p.best=integer(raw); return p end
    if type(raw) ~= "table" then return p end
    for _,key in ipairs({"best","rounds","wins","orbs","deposits","points","largest"}) do p[key]=integer(raw[key]) end
    p.trail=Career.equipped({rounds=p.rounds,points=p.points,wins=p.wins,trail=raw.trail},"trail")
    p.title=Career.equipped({rounds=p.rounds,points=p.points,wins=p.wins,title=raw.title},"title")
    if type(raw.receipts) == "table" then
        for _,id in ipairs(raw.receipts) do
            if type(id) == "string" then table.insert(p.receipts,id) end
        end
        while #p.receipts>128 do table.remove(p.receipts,1) end
    end
    return p
end
function Profile.withLegacy(raw, legacy)
    local p=Profile.normalize(raw)
    p.best=math.max(p.best,Profile.normalize(legacy).best)
    return p
end
function Profile.apply(raw, receipt, score, won)
    local p=Profile.normalize(raw)
    if table.find(p.receipts,receipt) then return p end
    p.rounds += 1
    if won then p.wins += 1 end
    p.best=math.max(p.best,integer(score.bank))
    p.points+=integer(score.bank)
    p.orbs+=integer(score.collected)
    p.deposits+=integer(score.deposits)
    p.largest=math.max(p.largest,integer(score.largest))
    table.insert(p.receipts,receipt)
    while #p.receipts>128 do table.remove(p.receipts,1) end
    return p
end
function Profile.applyOperation(raw,entry)
    local p=Profile.normalize(raw)
    if entry.kind=="equip" then
        if table.find(p.receipts,entry.id) then return p end
        if not Career.canEquip(p,entry.slot,entry.item) then return p end
        p[entry.slot]=entry.item
        table.insert(p.receipts,entry.id)
        while #p.receipts>128 do table.remove(p.receipts,1) end
        return p
    end
    return Profile.apply(p,entry.id,entry.score,entry.won)
end
function Profile.public(p)
    return {best=p.best,rounds=p.rounds,wins=p.wins,orbs=p.orbs,deposits=p.deposits,points=p.points,largest=p.largest,trail=p.trail,title=p.title,progress=Career.progress(p)}
end
return Profile
