-- Persistent personal rivals, adapted from the original StarRun catalog.
local Rival={}
local Flavor=if script then require(script.Parent.RivalFlavor) else require("./RivalFlavor")
Rival.Flavor=Flavor
local fighterKinds={gunship=true,interceptor=true,shieldguard=true,missile_bomber=true,ion_frigate=true,sniper=true}
function Rival.combatKind(record)
    return fighterKinds[record.source] and record.source or "gunship"
end
function Rival.flavor(record)
    return Flavor[(record.seed*7919+math.floor(record.seed/13))%#Flavor+1]
end
Rival.HistoryLimit=12
local outcomes={created=true,escaped=true,defeated=true,retired=true}
Rival.TraitOrder={"charged_barrage","interceptor_screen","reactive_shield","hunter_lock","mine_scatter"}
Rival.Traits={
    charged_barrage={name="Charged Barrage",counter="Interrupt both beams with EMP, Nova or a fast kill; Aegis blocks them."},
    interceptor_screen={name="Interceptor Screen",counter="Destroy the captain or its two interceptors."},
    reactive_shield={name="Reactive Shield",counter="Heavy hits trigger a brief barrier. Attack between shield pulses."},
    hunter_lock={name="Hunter Lock",counter="A short beam warning. Time a defense or interrupt."},
    mine_scatter={name="Mine Scatter",counter="Shoot the mines down, or clear the field with Flak Screen or Nova."},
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
    local history,seen={},{}
    if type(v.history)=="table" then
        for _,entry in ipairs(v.history) do
            if type(entry)=="table" and type(entry.runId)=="string" and #entry.runId>=1 and #entry.runId<=80 and not seen[entry.runId] and outcomes[entry.outcome] and integer(entry.seed,1,2147483646) and integer(entry.world,1,4) and integer(entry.run,0,1000000) then
                table.insert(history,{runId=entry.runId,seed=entry.seed,world=entry.world,run=entry.run,outcome=entry.outcome}); seen[entry.runId]=true
                if #history>Rival.HistoryLimit then table.remove(history,1) end
            end
        end
    end
    return {version=1,id=v.id,seed=v.seed,name=name,source=v.source,world=v.world,trait=v.trait,created=v.created,
        defeats=math.clamp(count(v.defeats,3),1,3),encounters=count(v.encounters,1000000),escapes=count(v.escapes,1000000),
        history=history,retiredWorld=integer(v.retiredWorld,1,4) and v.retiredWorld or nil,retiredRun=integer(v.retiredRun,0,1000000) and v.retiredRun or nil}
end
function Rival.create(runId,seed,source,world,finished)
    if not sources[source] then return nil end
    return Rival.clean({version=1,id=runId,seed=seed,source=source,world=world,created=finished,trait=Rival.TraitOrder[math.floor(seed/7)%5+1],defeats=1,history={{runId=runId,seed=seed,world=world,run=finished,outcome="created"}}})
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
        for _,entry in ipairs(active.history) do if entry.runId==runId then return end end
        table.insert(active.history,{runId=runId,seed=v.seed,world=v.world,run=p.stats.finishedRuns,outcome=v.outcome})
        while #active.history>Rival.HistoryLimit do table.remove(active.history,1) end
        active.encounters=math.min(1000000,active.encounters+1)
        if v.outcome=="retired" then
            active.retiredWorld=v.world; active.retiredRun=p.stats.finishedRuns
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
-- Return the nearest destructible mine intersecting the path of a friendly shot.
function Rival.mineOnPath(s,x1,z1,x2,z2)
    local dx,dz=x2-x1,z2-z1
    local length=dx*dx+dz*dz
    if length<.00001 then return nil end
    local found,best=nil,math.huge
    for i,b in ipairs(s.bullets) do
        if b.rivalMine and b.hp>0 then
            local t=((b.x-x1)*dx+(b.z-z1)*dz)/length
            if t>=0 and t<=1 and t<best and (b.x-x1-t*dx)^2+(b.z-z1-t*dz)^2<=1.35^2 then found,best=i,t end
        end
    end
    return found
end
return Rival
