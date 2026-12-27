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
-- Extra Cores for finishing the Daily several days in a row. Later days pay the last amount.
C.StreakCores={25,50,75,100,150,200,300}
C.StyleOrder={"standard","sunburst","copper","aurora","midnight","spectrum","streak","veteran","champion","master","derelict","borealis","singularity","wingmate","cobalt","rally","jade","hazard","chrome","royal","neon","arctic","ember","eclipse","nebula","pulsar","meteor","saturn","bubblegum","supernova"}
-- color: hull. accent: lights. stripe: panels and painted stripes (glow lights the stripes).
-- pattern: twin, center, bars or sash. metal: shiny hull.
C.Styles={
    standard={name="Factory",description="Original ship colors"},
    sunburst={name="Sunburst",description="Amber armor, gold engine trails",color={244,171,72},trail={255,215,118},stat="finishedRuns",target=3},
    aurora={name="Aurora",description="Mint armor, teal engine trails",color={76,209,172},trail={114,255,214},stat="maxWorld",target=2},
    midnight={name="Midnight",description="Violet armor, blue engine trails",color={94,89,160},trail={147,173,255},stat="maxWorld",target=4},
    spectrum={name="Spectrum",description="Pearl armor, rose engine trails",color={214,219,239},trail={255,146,207},daily=3},
    royal={name="Royal",description="Indigo armor, gold engine trails",color={104,88,198},trail={255,213,120},pack="collection"},
    neon={name="Neon",description="Graphite armor, electric green trails",color={50,70,83},trail={154,255,74},pack="collection"},
    arctic={name="Arctic",description="White armor, blue engine trails",color={218,235,248},trail={103,193,255},pack="collection"},
    ember={name="Ember",description="Crimson armor, amber engine trails",color={154,57,50},trail={255,153,66},pack="collection"},
    eclipse={name="Eclipse",description="Dark metal armor, lilac engine trails",color={43,43,66},trail={213,159,255},pack="collection"},
    copper={name="Copper",description="Copper armor, mint engine trails",color={178,107,75},trail={111,234,192},stat="finishedRuns",target=5},
    streak={name="Streak",description="Orange and white armor, orange engine trails",color={232,104,40},stripe={255,244,226},pattern="bars",trail={255,142,58},stat="bestStreak",target=7},
    veteran={name="Veteran",description="Gray and blue armor, blue engine trails",color={112,124,138},accent={96,190,255},stripe={72,156,232},pattern="sash",trail={96,190,255},mastery="worlds",target=5},
    champion={name="Champion",description="White and red armor, red engine trails",color={236,238,242},accent={255,86,86},stripe={214,48,52},pattern="center",trail={255,86,86},mastery="wins",target=1},
    master={name="Master",description="Polished gold and black armor, gold engine trails",color={250,190,48},accent={255,232,150},stripe={44,38,34},metal=true,trail={255,214,96},mastery="worlds",target=Identity.MasterWorlds},
    derelict={name="Derelict",description="Rust and bone armor, red engine trails",color={138,66,46},accent={255,120,96},stripe={226,214,190},pattern="sash",trail={255,96,78},stat="maxEndless",target=2},
    borealis={name="Borealis",description="Deep teal armor, glowing green stripes, green engine trails",color={16,70,82},accent={150,255,200},stripe={70,255,160},glow=true,pattern="bars",trail={96,255,176},stat="maxEndless",target=5},
    singularity={name="Singularity",description="Polished black armor, a glowing violet stripe, violet engine trails",color={16,13,24},accent={255,206,150},stripe={184,96,255},glow=true,metal=true,pattern="center",trail={196,124,255},stat="maxEndless",target=10},
    wingmate={name="Wingmate",description="Teal armor with two coral stripes, coral engine trails",color={18,138,148},accent={255,164,140},stripe={255,108,88},trail={255,134,108},referral=true},
    cobalt={name="Cobalt",description="Blue armor, white engine trails",color={38,92,214},trail={226,240,255},cores=300},
    rally={name="Rally",description="Cream and orange armor, orange engine trails",color={240,226,198},accent={255,140,52},stripe={236,106,34},pattern="center",trail={255,152,70},cores=600},
    jade={name="Jade",description="Green and gold armor, gold engine trails",color={24,122,86},accent={255,214,110},stripe={246,200,92},trail={255,214,110},cores=1000},
    hazard={name="Hazard",description="Yellow and black armor, yellow engine trails",color={246,196,30},accent={255,240,150},stripe={28,28,30},pattern="bars",trail={255,226,82},cores=1500},
    chrome={name="Chrome",description="Polished silver armor, blue-white engine trails",color={206,214,224},accent={214,240,255},stripe={92,104,120},metal=true,trail={196,232,255},cores=3000},
    nebula={name="Nebula",description="Purple and pink armor, glowing stripes, pink engine trails",color={86,38,140},accent={255,120,226},stripe={255,92,214},glow=true,trail={255,112,222},pack="cosmic"},
    pulsar={name="Pulsar",description="Navy and cyan armor, glowing stripes, cyan engine trails",color={24,40,92},accent={92,244,255},stripe={72,236,255},glow=true,pattern="bars",trail={92,240,255},pack="cosmic"},
    meteor={name="Meteor",description="Charcoal and orange armor, a glowing stripe, orange engine trails",color={58,54,58},accent={255,142,60},stripe={255,116,36},glow=true,pattern="sash",trail={255,132,48},pack="cosmic"},
    saturn={name="Saturn",description="Sand and brown armor, gold engine trails",color={226,192,136},accent={255,222,150},stripe={142,92,56},pattern="bars",trail={255,214,132},pack="cosmic"},
    bubblegum={name="Bubblegum",description="Pink and white armor, mint engine trails",color={255,132,190},accent={255,240,250},stripe={255,250,253},pattern="center",trail={150,255,214},pack="cosmic"},
    supernova={name="Supernova",description="Polished black and gold armor, a glowing stripe, gold engine trails",color={26,24,32},accent={255,206,92},stripe={255,184,48},glow=true,metal=true,pattern="center",trail={255,200,80},pack="supporter"},
}
function C.styleOwned(p,id,packs,ship)
    local s=C.Styles[id]
    if not s then return false end
    return Identity.unlocked(p,s,packs,"style:"..id,ship)
end
-- Every look has one name, "slot:id". Ship paint uses the slot "style".
function C.look(key)
    if type(key)~="string" or #key>40 then return nil end
    local slot,id=string.match(key,"^(%a+):(%w+)$")
    if not slot then return nil end
    if slot=="style" then return C.Styles[id],slot,id end
    return Identity.BySlot[slot] and Identity.BySlot[slot][id],slot,id
end
-- The next look a pilot can earn in Endless: its name, what it is, and the sector to clear.
function C.nextEndless(p,cleared)
    local best=math.max((p.stats or {}).maxEndless or 0,cleared or 0);local name,kind,target
    local function try(spec,what) if spec.stat=="maxEndless" and spec.target>best and (not target or spec.target<target) then name,kind,target=spec.name,what,spec.target end end
    for _,id in ipairs(C.StyleOrder) do try(C.Styles[id],"paint") end
    for _,spec in ipairs(Identity.Catalog.title) do try(spec,"title") end
    return name,kind,target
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
    return {id=str(v.id,96),day=Modes.validDay(v.day) and v.day or "",date=Modes.validDay(v.date) and v.date or "",ship=v.ship,pilot=v.pilot,role=str(v.role,24),rescues=number(v.rescues,10),downed=v.downed==true,wingPerks=ranks(v.wingPerks),difficulty=v.difficulty,mode=v.mode=="endless" and "endless" or v.mode=="archive" and "archive" or v.mode=="coop" and "coop" or "campaign",world=number(v.world,4),endless=number(v.endless,100000),kills=number(v.kills,100000),destroyed=math.max(number(v.kills,100000),number(v.destroyed,100000)),level=number(v.level,100000,1),seconds=number(v.seconds,10000000),cores=number(v.cores,10000),score=number(v.score,1000000000),win=v.win==true,archive=v.archive==true,reason=str(v.reason,160),weapons=ranks(v.weapons),abilities=ranks(v.abilities),systems=ranks(v.systems),dealt=ranks(v.dealt),taken=ranks(v.taken),totalDealt=number(v.totalDealt,1000000000),totalTaken=number(v.totalTaken,1000000000)}
end
function C.summary(s,id,date)
    return C.cleanSummary({id=id,date=date,day=s.dailyDay,ship=s.shipId,pilot=s.pilotId,difficulty=s.difficulty or "normal",mode=s.mode,world=s.stageClears,endless=s.endlessCleared,kills=s.kills,destroyed=s.destroyed,level=s.level,seconds=s.t,cores=s.cores,score=Modes.score(s),win=s.win,archive=s.archiveWon,reason=s.reason,weapons=s.weaponRanks,abilities=s.abilityRanks,systems=s.ranks,dealt=s.results.dealt,taken=s.results.taken,totalDealt=s.results.totalDealt,totalTaken=s.results.totalTaken})
end
function C.clean(p,v)
    p.history={};p.dailyRecords={};p.dailyDays=0;p.discovery={};p.styles={};p.looks={};p.mastery={}
    p.settings={music=2,effects=3,reduced=false,quality="auto",highContrast=false,difficulty="normal",ship="vanguard",pilot="rookie",artifact="standard"}
    p.bestCampaign=0;p.bestCoop=0;p.bestHop=0;p.legacyScavenger=false;p.coopVictory=false
    p.difficultyBest={normal=0,hard=0,insane=0}
    p.stats.dailyDays=0;p.stats.bestStreak=0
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
    p.stats.dailyDays=p.dailyDays;p.stats.bestStreak=C.bestStreak(p)
    if type(v.looks)=="table" then
        for key,has in pairs(v.looks) do
            local spec=C.look(key)
            if has==true and spec and spec.cores then p.looks[key]=true end
        end
    end
    if type(v.mastery)=="table" then
        for ship,row in pairs(v.mastery) do
            if Campaign.Ships[ship] and type(row)=="table" then p.mastery[ship]={worlds=number(row.worlds,1000000),wins=number(row.wins,1000000)} end
        end
    else for _,row in ipairs(p.history) do C.master(p,row) end end -- Start from the runs we still have.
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
        p.settings.music=number(s.music,3,2);p.settings.effects=number(s.effects,3,3);p.settings.reduced=s.reduced==true;p.settings.quality=Quality.valid(s.quality) and s.quality or "auto";p.settings.highContrast=s.highContrast==true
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
    elseif (k=="reduced" or k=="highContrast") and type(v)=="boolean" then p.settings[k]=v
    elseif k=="quality" and Quality.valid(v) then p.settings.quality=v
    else return false end
    return true
end
function C.equip(p,value)
    if type(value)~="table" or type(value.ship)~="string" or type(value.style)~="string" or not Campaign.owned(p,value.ship) or not C.styleOwned(p,value.style,value.verifiedPremium,value.ship) then return false end
    p.styles[value.ship]=value.style;return true
end
-- Buying a look also puts it on, the same way a new ship becomes your ship.
function C.buyLook(p,value)
    if type(value)~="table" then return false end
    local spec,slot,id=C.look(value.key)
    if not spec or not spec.cores or p.looks[value.key] or p.cores<spec.cores then return false end
    if slot=="style" and not (type(value.ship)=="string" and Campaign.owned(p,value.ship)) then return false end
    p.cores-=spec.cores;p.looks[value.key]=true
    if slot=="style" then p.styles[value.ship]=id else p.identity[slot]=id end
    return true
end
function C.master(p,row)
    local m=p.mastery[row.ship] or {worlds=0,wins=0}
    m.worlds=math.min(1000000,m.worlds+row.world);m.wins=math.min(1000000,m.wins+(row.world>=4 and 1 or 0))
    p.mastery[row.ship]=m
end
-- The streak is read from the saved Daily results, so it can never disagree with them.
local function paidDays(p)
    local set={}
    for day,row in pairs(p.dailyRecords or {}) do if row.paid then set[Modes.dayNumber(day)]=true end end
    return set
end
-- Days in a row up to `day`. A streak still stands while today's Daily is unfinished.
function C.streak(p,day)
    local set=paidDays(p);local at=Modes.dayNumber(day)
    if not set[at] then at-=1 end
    local n=0
    while set[at] do n+=1;at-=1 end
    return n
end
function C.bestStreak(p)
    local set=paidDays(p);local best=0
    for at in pairs(set) do
        if not set[at-1] then
            local n=1
            while set[at+n] do n+=1 end
            best=math.max(best,n)
        end
    end
    return best
end
function C.streakCores(n) return n>0 and C.StreakCores[math.min(n,#C.StreakCores)] or 0 end
function C.record(p,value,id,cores)
    local row=C.cleanSummary(value.record)
    if not row or row.id~=id then return false end
    row.cores=cores
    table.insert(p.history,1,row);while #p.history>C.HistoryLimit do table.remove(p.history) end
    C.master(p,row)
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
    local first=not row.paid
    if first then row.paid=true;row.paidReceipt=id end
    p.dailyRecords[day]=row
    if first then
        pay=math.min(10000,pay+C.streakCores(C.streak(p,day)))
        p.stats.bestStreak=C.bestStreak(p)
    end
    if not C.record(p,value,id,pay) then return nil end
    return pay
end
return C
