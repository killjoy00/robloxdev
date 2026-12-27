-- Versioned career data for the fresh hot-bank storage epoch; no legacy import.
local ModeRegistry=if script then require(script.Parent.ModeRegistry) else require("./ModeRegistry")
local Career=if script then require(script.Parent.Career) else require("./Career")
local Experience=if script then require(script.Parent.Experience) else require("./Experience")
local Rules=if script then require(script.Parent.Rules) else require("./Rules")
local Profile = {}
local function integer(v)
    return type(v) == "number" and v == v and v >= 0 and v < math.huge and math.floor(v) or 0
end
function Profile.normalize(raw)
    local p = {version=6,tutorialDone=false,settings=Experience.settings(nil),best=0,soloBest=0,soloWeeks={},arcadeBests={},rounds=0,wins=0,orbs=0,deposits=0,points=0,largest=0,challengeXP=0,daily={},weekly={},trail="classic",title="rookie",celebration="burst",aura="none",deposit="pulse",outfit="original",premiumSelection={},earned={},seasonPoints={},arenas={},receipts={}}
    if type(raw) ~= "table" then return p end
    p.tutorialDone=raw.tutorialDone==true or integer(raw.rounds)>0
    p.settings=Experience.settings(raw.settings)
    if type(raw.arcadeBests)=="table" then
        for _,kind in ipairs({"sprint","parkour"}) do
            local ms=integer(raw.arcadeBests[kind])
            if ms>0 and ms<=(kind=="sprint" and 30000 or 120000) then p.arcadeBests[kind]=ms end
        end
    end
    for _,key in ipairs({"best","soloBest","rounds","wins","orbs","deposits","points","largest","challengeXP"}) do p[key]=integer(raw[key]) end
    for _,kind in ipairs({"daily","weekly"}) do
        if type(raw[kind])=="table" then
            local keys={}
            for id,bucket in pairs(raw[kind]) do
                local k=type(id)=="string" and tonumber(id) or nil
                if k and k>=0 and k<1e9 and k==math.floor(k) and type(bucket)=="table" then table.insert(keys,k) end
            end
            table.sort(keys,function(a,b) return a>b end)
            for i=1,math.min(3,#keys) do
                if keys[i]>=keys[1]-2 then
                    local key=tostring(keys[i]); local source=raw[kind][key]
                    if type(source)=="table" then
                        local bucket={}
                        for _,field in ipairs({"rounds","points","orbs","deposits"}) do bucket[field]=integer(source[field]) end
                        p[kind][key]=bucket
                    end
                end
            end
        end
    end
    if type(raw.soloWeeks)=="table" then
        local keys={}
        for id in pairs(raw.soloWeeks) do local n=type(id)=="string" and tonumber(id) or nil; if n and n>=0 and n<1e9 and n==math.floor(n) then table.insert(keys,n) end end
        table.sort(keys,function(a,b) return a>b end)
        for i=1,math.min(3,#keys) do local key=tostring(keys[i]); if keys[i]>=keys[1]-2 then p.soloWeeks[key]=integer(raw.soloWeeks[key]) end end
    end
    if type(raw.earned)=="table" then
        for _,theme in ipairs(Career.Seasons) do if raw.earned[theme.id]==true then p.earned[theme.id]=true end end
    end
    -- Arenas with a finished round. Profiles saved before this field start empty.
    if type(raw.arenas)=="table" then
        for _,id in ipairs(Rules.Maps) do if raw.arenas[id]==true then p.arenas[id]=true end end
    end
    if type(raw.seasonPoints)=="table" then
        local keys={}
        for id,value in pairs(raw.seasonPoints) do
            local n=type(id)=="string" and tonumber(id) or nil
            if n and n>=0 and n<1e9 and n==math.floor(n) then table.insert(keys,n) end
        end
        table.sort(keys,function(a,b) return a>b end)
        for i=1,math.min(2,#keys) do if keys[i]>=keys[1]-1 then local key=tostring(keys[i]); p.seasonPoints[key]=integer(raw.seasonPoints[key]) end end
    end
    -- Duo Comet, earned once from a friend invite. Set before slots are checked.
    if raw.duo==true then p.duo=true end
    p.trail=raw.trail; p.title=raw.title; p.celebration=raw.celebration; p.aura=raw.aura; p.deposit=raw.deposit; p.outfit=raw.outfit
    if type(raw.premiumSelection)=="table" then
        for _,slot in ipairs(Career.Slots) do
            local id=raw.premiumSelection[slot]; local item=Career.item(slot,id)
            if item and item.premium then p.premiumSelection[slot]=id end
        end
    end
    for _,slot in ipairs(Career.Slots) do p[slot]=Career.equipped(p,slot) end
    if type(raw.receipts) == "table" then
        for _,id in ipairs(raw.receipts) do
            if type(id) == "string" then table.insert(p.receipts,id) end
        end
        while #p.receipts>128 do table.remove(p.receipts,1) end
    end
    return p
end
-- late: a round joined partway counts its points, orbs and deposits, but is not
-- a match: no round, win or personal best (docs/late-join.md).
function Profile.apply(raw, receipt, score, won, late)
    local p=Profile.normalize(raw)
    if table.find(p.receipts,receipt) then return p end
    if not late then
        p.rounds += 1
        if won then p.wins += 1 end
        p.best=math.max(p.best,integer(score.bank))
    end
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
    if entry.kind=="settings" then
        if type(entry.key)=="string" and Experience.Settings[entry.key]~=nil and type(entry.value)=="boolean" then p.settings[entry.key]=entry.value end
        return p
    elseif entry.kind=="duo" then
        p.duo=true; return p
    elseif entry.kind=="tutorial" then
        p.tutorialDone=true; return p
    elseif entry.kind=="arcade_best" then
        local kind=entry.activity
        local ms=integer(entry.ms)
        if (kind=="sprint" or kind=="parkour") and ms>0 and ms<=(kind=="sprint" and 30000 or 120000) then
            local old=p.arcadeBests[kind]
            if not old or ms<old then p.arcadeBests[kind]=ms end
        end
        return p
    elseif entry.kind=="premium_choice" then
        -- This operation is only enqueued after the server independently
        -- verifies ownership. It persists a preference, never an entitlement.
        if type(entry.id)~="string" or table.find(p.receipts,entry.id) then return p end
        local item=Career.item(entry.slot,entry.item)
        if item and item.premium then
            p.premiumSelection[entry.slot]=entry.item
            table.insert(p.receipts,entry.id)
            while #p.receipts>128 do table.remove(p.receipts,1) end
        end
        return p
    elseif entry.kind=="equip" then
        if table.find(p.receipts,entry.id) then return p end
        if not Career.canEquip(p,entry.slot,entry.item) then return p end
        p[entry.slot]=entry.item
        p.premiumSelection[entry.slot]=nil
        table.insert(p.receipts,entry.id)
        while #p.receipts>128 do table.remove(p.receipts,1) end
        return p
    end
    if table.find(p.receipts,entry.id) then return p end
    local result=Profile.apply(p,entry.id,entry.score,entry.won,entry.late)
    if not entry.late and table.find(Rules.Maps,entry.map) then result.arenas[entry.map]=true end
    if entry.day~=nil and entry.week~=nil then
        result.challengeXP+=Career.recordChallenges(result,"daily",entry.day,entry.score,entry.late)
        result.challengeXP+=Career.recordChallenges(result,"weekly",entry.week,entry.score,entry.late)
    end
    if not entry.late and (ModeRegistry.get(entry.mode).soloRanked) then
        result.soloBest=math.max(result.soloBest,integer(entry.score.bank))
        if type(entry.week)=="number" and entry.week>=0 and entry.week==math.floor(entry.week) then
            local newest=entry.week
            for key in pairs(result.soloWeeks) do newest=math.max(newest,tonumber(key) or entry.week) end
            if entry.week>=newest-2 then
                local key=tostring(entry.week); result.soloWeeks[key]=math.max(result.soloWeeks[key] or 0,integer(entry.score.bank))
            end
            for key in pairs(result.soloWeeks) do if (tonumber(key) or -1)<newest-2 then result.soloWeeks[key]=nil end end
        end
    end
    if entry.season~=nil then Career.recordSeason(result,entry.season,entry.score) end
    return result
end
function Profile.public(p,day,week,season)
    return {duo=p.duo==true,tutorialDone=p.tutorialDone,settings=table.clone(p.settings),best=p.best,soloBest=p.soloBest,arcadeBests=table.clone(p.arcadeBests),rounds=p.rounds,wins=p.wins,orbs=p.orbs,deposits=p.deposits,points=p.points,largest=p.largest,trail=p.trail,title=p.title,celebration=p.celebration,aura=p.aura,deposit=p.deposit,outfit=p.outfit,premium=table.clone(p.premium or {}),earned=table.clone(p.earned),season=season and Career.seasonStatus(p,season) or nil,progress=Career.progress(p),challengeXP=p.challengeXP,daily=Career.challengeRows(p,"daily",day or -1),weekly=Career.challengeRows(p,"weekly",week or -1)}
end
return Profile
