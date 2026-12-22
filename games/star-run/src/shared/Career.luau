-- Bounded profile extensions. All records originate in authoritative flight settlement.
local C={}
local Campaign=if script then require(script.Parent.Campaign) else require("./Campaign")
local Meta=if script then require(script.Parent.Meta) else require("./Meta")
local Modes=if script then require(script.Parent.FlightModes) else require("./FlightModes")
local Abilities=if script then require(script.Parent.Abilities) else require("./Abilities")
local Build=if script then require(script.Parent.Build) else require("./Build")
local Choices=if script then require(script.Parent.Choices) else require("./Choices")
local Identity=if script then require(script.Parent.PilotIdentity) else require("./PilotIdentity")
C.Identity=Identity
local Quality=if script then require(script.Parent.Quality) else require("./Quality")
C.HistoryLimit=24
C.DailyLimit=3660
C.StyleOrder={"standard","sunburst","aurora","midnight","spectrum","royal","neon","arctic","ember","eclipse","copper"}
C.Styles={
    standard={name="Factory finish",description="Original ship colors"},
    sunburst={name="Sunburst",description="Amber armor, gold engine trails",color={244,171,72},trail={255,215,118},stat="finishedRuns",target=3},
    aurora={name="Aurora",description="Mint armor, teal engine trails",color={76,209,172},trail={114,255,214},stat="maxWorld",target=2},
    midnight={name="Midnight",description="Violet armor, blue engine trails",color={94,89,160},trail={147,173,255},stat="maxWorld",target=4},
    spectrum={name="Spectrum",description="Pearl armor, rose engine trails",color={214,219,239},trail={255,146,207},daily=3},
    royal={name="Royal",description="Indigo armor, gold engine trails",color={104,88,198},trail={255,213,120},premium=true},
    neon={name="Neon",description="Graphite armor, electric green trails",color={50,70,83},trail={154,255,74},premium=true},
    arctic={name="Arctic",description="Ice-white ceramic armor and blue trails",color={218,235,248},trail={103,193,255},premium=true},
    ember={name="Ember",description="Crimson armor with warm amber wakes",color={154,57,50},trail={255,153,66},premium=true},
    eclipse={name="Eclipse",description="Dark metallic hull and lilac trails",color={43,43,66},trail={213,159,255},premium=true},
    copper={name="Copper",description="Copper alloy finish with mint trails",color={178,107,75},trail={111,234,192},stat="finishedRuns",target=5},
}
function C.styleOwned(p,id,premium)
    local s=C.Styles[id]
    if not s then return false end
    if id=="standard" then return true end
    if s.premium then return premium==true end
    if s.daily then return (p.dailyDays or 0)>=s.daily end
    return ((p.stats or {})[s.stat] or 0)>=s.target
end
local function number(v,max,default)
    if type(v)~="number" or v~=v or v<0 or v>max then return default or 0 end
    return math.floor(v+.5)
end
local function str(v,max,default) return type(v)=="string" and #v<=max and v or default or "" end
local function ranks(v)
    local t={}
    if type(v)~="table" then return t end
    local count=0
    for k,n in pairs(v) do
        if type(k)=="string" and #k<=42 and type(n)=="number" and n==n and n>=0 and n<=1000000000 then
            t[k]=math.floor(n+.5);count+=1;if count>=80 then break end
        end
    end
    return t
end
function C.cleanSummary(v)
    if type(v)~="table" or not Campaign.Ships[v.ship] or not Meta.Pilots[v.pilot] or not Modes.Difficulties[v.difficulty] then return nil end
    return {id=str(v.id,96),day=Modes.validDay(v.day) and v.day or "",date=Modes.validDay(v.date) and v.date or "",ship=v.ship,pilot=v.pilot,role=str(v.role,24),rescues=number(v.rescues,10),downed=v.downed==true,wingPerks=ranks(v.wingPerks),difficulty=v.difficulty,mode=v.mode=="endless" and "endless" or v.mode=="archive" and "archive" or v.mode=="coop" and "coop" or "campaign",world=number(v.world,4),endless=number(v.endless,100000),kills=number(v.kills,100000),level=number(v.level,100000,1),seconds=number(v.seconds,10000000),cores=number(v.cores,10000),score=number(v.score,1000000000),win=v.win==true,archive=v.archive==true,reason=str(v.reason,160),weapons=ranks(v.weapons),abilities=ranks(v.abilities),systems=ranks(v.systems),dealt=ranks(v.dealt),taken=ranks(v.taken),totalDealt=number(v.totalDealt,1000000000),totalTaken=number(v.totalTaken,1000000000)}
end
function C.summary(s,id,date)
    return C.cleanSummary({id=id,date=date,day=s.dailyDay,ship=s.shipId,pilot=s.pilotId,difficulty=s.difficulty or "normal",mode=s.mode,world=s.stageClears,endless=s.endlessCleared,kills=s.kills,level=s.level,seconds=s.t,cores=s.cores,score=Modes.score(s),win=s.win,archive=s.archiveWon,reason=s.reason,weapons=s.weaponRanks,abilities=s.abilityRanks,systems=s.ranks,dealt=s.results.dealt,taken=s.results.taken,totalDealt=s.results.totalDealt,totalTaken=s.results.totalTaken})
end
function C.clean(p,v)
    p.history={};p.dailyRecords={};p.dailyDays=0;p.discovery={};p.styles={}
    p.settings={music=2,effects=3,reduced=false,quality="auto",autoRoutine=false,highContrast=false,difficulty="normal",ship="vanguard",pilot="rookie",artifact="standard"}
    p.bestCampaign=0;p.bestCoop=0;p.bestHop=0;p.legacyScavenger=false;p.coopVictory=false
    p.difficultyBest={normal=0,hard=0,insane=0}
    p.stats.dailyDays=0
    Identity.clean(p,type(v)=="table" and v.identity or nil)
    if type(v)~="table" then return end
    p.legacyScavenger=v.legacyScavenger==true or (v.legacyScavenger==nil and (p.stats.clearedRuns or 0)>=3)
    if type(v.history)=="table" then
        for _,item in ipairs(v.history) do
            local entry=C.cleanSummary(item);if entry then table.insert(p.history,entry) end
            if #p.history>=C.HistoryLimit then break end
        end
    end
    p.coopVictory=v.coopVictory==true
    for _,entry in ipairs(p.history) do if entry.mode=="coop" and entry.win and entry.world==4 then p.coopVictory=true end end
    if type(v.dailyRecords)=="table" then
        local days={}
        for day,row in pairs(v.dailyRecords) do if Modes.validDay(day) and type(row)=="table" then table.insert(days,day) end end
        table.sort(days,function(a,b)return a>b end)
        for i=1,math.min(#days,C.DailyLimit) do
            local day=days[i];local row=v.dailyRecords[day]
            p.dailyRecords[day]={best=number(row.best,1000000000),completed=number(row.completed,100000),paid=row.paid==true,world=number(row.world,4),won=row.won==true,paidReceipt=str(row.paidReceipt,96)}
        end
        p.dailyDays=math.max(number(v.dailyDays,100000),#days)
    end
    p.stats.dailyDays=p.dailyDays
    if type(v.discovery)=="table" then
        for id,seen in pairs(v.discovery) do
            if seen==true and type(id)=="string" and #id<=48 then
                local kind,key=string.match(id,"^(%a+):([%w_]+)$")
                if (kind=="enemy" and (Campaign.Enemies[key] or key=="boss" or key=="boss2" or key=="boss3" or key=="boss4" or key=="boss_warden")) or (kind=="ability" and (Abilities.ById[key] or Abilities.Fusions[key])) or (kind=="weapon" and Build.Weapons[key]) then p.discovery[id]=true end
            end
        end
    end
    if type(v.styles)=="table" then for ship,id in pairs(v.styles) do if Campaign.Ships[ship] and C.Styles[id] then p.styles[ship]=id end end end
    if type(v.settings)=="table" then
        local s=v.settings
        p.settings.music=number(s.music,3,2);p.settings.effects=number(s.effects,3,3);p.settings.reduced=s.reduced==true;p.settings.quality=Quality.valid(s.quality) and s.quality or "auto";p.settings.highContrast=s.highContrast==true;p.settings.autoRoutine=s.autoRoutine==true
        if Modes.Difficulties[s.difficulty] then p.settings.difficulty=s.difficulty end
        if Campaign.owned(p,s.ship) then p.settings.ship=s.ship end
        if Meta.pilotOwned(p,s.pilot) then p.settings.pilot=s.pilot end
        if Choices.owned(p,s.artifact) then p.settings.artifact=s.artifact end
    end
    p.bestCampaign=number(v.bestCampaign,1000000000);p.bestCoop=number(v.bestCoop,1000000000);p.bestHop=number(v.bestHop,60000)
    if type(v.difficultyBest)=="table" then for _,id in ipairs(Modes.Order) do p.difficultyBest[id]=number(v.difficultyBest[id],4) end end
end
function C.preference(p,value)
    if type(value)~="table" then return false end
    local k,v=value.key,value.value
    if k=="ship" and type(v)=="string" and Campaign.owned(p,v) then p.settings.ship=v
    elseif k=="pilot" and type(v)=="string" and Meta.pilotOwned(p,v) then p.settings.pilot=v
    elseif k=="artifact" and type(v)=="string" and Choices.owned(p,v) then p.settings.artifact=v
    elseif k=="difficulty" and type(v)=="string" and Modes.Difficulties[v] then p.settings.difficulty=v
    elseif (k=="music" or k=="effects") and type(v)=="number" and v%1==0 and v>=0 and v<=3 then p.settings[k]=v
    elseif (k=="reduced" or k=="highContrast" or k=="autoRoutine") and type(v)=="boolean" then p.settings[k]=v
    elseif k=="quality" and Quality.valid(v) then p.settings.quality=v
    else return false end
    return true
end
function C.equip(p,value)
    if type(value)~="table" or type(value.ship)~="string" or type(value.style)~="string" or not Campaign.owned(p,value.ship) or not C.styleOwned(p,value.style,value.verifiedPremium==true) then return false end
    p.styles[value.ship]=value.style;return true
end
function C.record(p,value,id,cores)
    local row=C.cleanSummary(value.record)
    if not row or row.id~=id then return false end
    row.cores=cores
    table.insert(p.history,1,row);while #p.history>C.HistoryLimit do table.remove(p.history) end
    if row.day=="" and row.mode~="coop" then
        if row.mode=="campaign" then p.bestCampaign=math.max(p.bestCampaign,row.score) end
        p.difficultyBest[row.difficulty]=math.max(p.difficultyBest[row.difficulty],row.world)
    elseif row.mode=="coop" then
        p.bestCoop=math.max(p.bestCoop,row.score)
        if row.win and row.world==4 then p.coopVictory=true end
    end
    for id in pairs(row.abilities) do p.discovery["ability:"..id]=true end
    for id in pairs(row.weapons) do p.discovery["weapon:"..id]=true end
    for id,seen in pairs(type(value.seen)=="table" and value.seen or {}) do if seen==true and type(id)=="string" and #id<=32 then p.discovery["enemy:"..id]=true end end
    return true
end
function C.daily(p,value,id)
    local record=C.cleanSummary(value.record)
    if not record or not Modes.validDay(record.day) or record.difficulty~="normal" or record.mode~="campaign" or record.id~=id then return nil end
    local day=record.day;local existing=p.dailyRecords[day]
    local count,oldest=0,nil
    for key in pairs(p.dailyRecords) do count+=1;if not oldest or key<oldest then oldest=key end end
    local eligible=existing~=nil or count<C.DailyLimit or day>oldest
    if not eligible then return 0 end
    if not existing and count>=C.DailyLimit then p.dailyRecords[oldest]=nil end
    local row=existing or {best=0,completed=0,world=0,won=false,paid=false,paidReceipt=""}
    if not existing then p.dailyDays=math.min(100000,p.dailyDays+1);p.stats.dailyDays=p.dailyDays end
    row.best=math.max(row.best,record.score);row.world=math.max(row.world,record.world);row.won=row.won or record.win
    row.completed=math.min(100000,row.completed+1)
    local pay=not row.paid and number(value.cores,10000) or 0
    if not row.paid then row.paid=true;row.paidReceipt=id end
    p.dailyRecords[day]=row
    if not C.record(p,value,id,pay) then return nil end
    return pay
end
return C
