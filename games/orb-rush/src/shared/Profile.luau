-- Versioned profile data; numeric v1 personal bests migrate in place.
local Profile = {}
local function integer(v)
    return type(v) == "number" and v == v and v >= 0 and v < math.huge and math.floor(v) or 0
end
function Profile.normalize(raw)
    local p = {version=2,best=0,rounds=0,wins=0,orbs=0,deposits=0,points=0,largest=0,receipts={}}
    if type(raw) == "number" then p.best=integer(raw); return p end
    if type(raw) ~= "table" then return p end
    for _,key in ipairs({"best","rounds","wins","orbs","deposits","points","largest"}) do p[key]=integer(raw[key]) end
    if type(raw.receipts) == "table" then
        for _,id in ipairs(raw.receipts) do
            if type(id) == "string" then table.insert(p.receipts,id) end
        end
        while #p.receipts>128 do table.remove(p.receipts,1) end
    end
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
function Profile.public(p)
    return {best=p.best,rounds=p.rounds,wins=p.wins,orbs=p.orbs,deposits=p.deposits,points=p.points,largest=p.largest}
end
return Profile
