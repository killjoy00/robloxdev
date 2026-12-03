-- Persistent personal rivals, adapted from the original StarRun catalog.
local Rival={}
Rival.TraitOrder={"charged_barrage","interceptor_screen","reactive_shield","hunter_lock","mine_scatter"}
Rival.Traits={
    charged_barrage={name="Charged Barrage",counter="Interrupt the double beam with EMP, Nova or a fast kill; Aegis blocks it."},
    interceptor_screen={name="Interceptor Screen",counter="Destroy the captain or its two interceptors."},
    reactive_shield={name="Reactive Shield",counter="Heavy hits trigger a brief barrier. Attack between shield pulses."},
    hunter_lock={name="Hunter Lock",counter="A short beam warning. Time a defense or interrupt."},
    mine_scatter={name="Mine Scatter",counter="Flak Screen and Nova clear the mine field."},
}
local first={"Vex","Mara","Sable","Kade","Nyro","Tessa","Drake","Iona","Rell","Solan","Kora","Brigg"}
local last={"Talon","Voss","Serrin","Kest","Orlan","Morrow","Cinder","Vane","Stryx","Hale","Crane","Dusk"}
local sources={}
for _,id in ipairs({"scout","fighter","drone","rusher","interceptor","gunship","sniper","missile_bomber","carrier","shieldguard","minelayer","ion_frigate","storm_weaver","disruptor","arc_spire","corroder","ember_hunter","forge_turret","splitter","splitling","slag_bomber","phase_stalker","void_lancer","gravity_sentinel","echo_carrier","station","module","boss","boss2","boss3","boss4"}) do sources[id]=true end
local function integer(v,lo,hi)
    return type(v)=="number" and v==v and v%1==0 and v>=lo and v<=hi
end
function Rival.clean(v)
    if type(v)~="table" or v.version~=1 or type(v.id)~="string" or #v.id<1 or #v.id>80 or not sources[v.source] or not Rival.Traits[v.trait] or not integer(v.seed,1,2147483646) or not integer(v.world,1,4) or not integer(v.created,0,1000000) then return nil end
    local function count(x,max) return integer(x,0,max) and x or 0 end
    local name="Captain "..first[v.seed%#first+1].." "..last[math.floor(v.seed/13)%#last+1]
    return {version=1,id=v.id,seed=v.seed,name=name,source=v.source,world=v.world,trait=v.trait,created=v.created,
        defeats=math.clamp(count(v.defeats,3),1,3),encounters=count(v.encounters,1000000),escapes=count(v.escapes,1000000)}
end
function Rival.create(runId,seed,source,world,finished)
    if not sources[source] then return nil end
    return Rival.clean({version=1,id=runId,seed=seed,source=source,world=world,created=finished,trait=Rival.TraitOrder[math.floor(seed/7)%5+1],defeats=1})
end
function Rival.launch(profile,seed)
    local r=Rival.clean(profile.rivalActive)
    if not r or (profile.stats.finishedRuns or 0)<=r.created or (seed*7+r.seed*11)%100>=38 then return nil end
    return r
end
function Rival.cleanProfile(p,v)
    p.rivalActive=nil; p.rivalArchive={}
    if type(v)~="table" then return end
    p.rivalActive=Rival.clean(v.rivalActive)
    local seen={}
    if type(v.rivalArchive)=="table" then
        for _,item in ipairs(v.rivalArchive) do
            local r=Rival.clean(item)
            if r and not seen[r.id] then table.insert(p.rivalArchive,r); seen[r.id]=true end
        end
        while #p.rivalArchive>24 do table.remove(p.rivalArchive,1) end
    end
    if p.rivalActive and seen[p.rivalActive.id] then p.rivalActive=nil end
end
function Rival.settle(p,runId,v)
    if type(v)~="table" or not integer(v.seed,1,2147483646) or not integer(v.world,1,4) then return end
    local active=p.rivalActive
    if active and v.id==active.id and (v.outcome=="retired" or v.outcome=="escaped" or v.outcome=="defeated") then
        active.encounters=math.min(1000000,active.encounters+1)
        if v.outcome=="retired" then
            table.insert(p.rivalArchive,active)
            while #p.rivalArchive>24 do table.remove(p.rivalArchive,1) end
            p.rivalActive=nil
            p.stats.rivalsDefeated=math.min(1000000,p.stats.rivalsDefeated+1)
        elseif v.outcome=="escaped" then active.escapes=math.min(1000000,active.escapes+1)
        else active.defeats=math.min(3,active.defeats+1) end
    elseif not active and v.outcome~="retired" and v.source then
        p.rivalActive=Rival.create(runId,v.seed,v.source,v.world,p.stats.finishedRuns)
    end
end
return Rival
