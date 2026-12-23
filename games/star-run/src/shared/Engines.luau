-- Three-tier recipes from original StarRun/data/content.json.
-- All state belongs to the current run; no persistent data or extra cast slot.
local E={}
local function buildWorld(s) return s.mode=="endless" and 4 or s.world end
E.Order={"execution_network","missile_siege","storm_circuit","prism_hunter","fortress_reactor","salvage_carrier","hijacker"}
E.Specs={
    execution_network={name="Execution Network",primary="pulse",secondary="targeting",third="finisher",description="Hitting the same enemy with Pulse fires off an extra burst."},
    missile_siege={name="Missile Siege",primary="seeker",secondary="boss_hunter",third="opening_salvo",description="Seeker hits make tough enemies take more and more damage."},
    storm_circuit={name="Storm Circuit",primary="arc",secondary="autoloader",thirdAny={"pulse","seeker","lance"},description="Arc charges enemies. Your other guns set them off."},
    prism_hunter={name="Prism Hunter",primary="lance",secondary="targeting",third="opening_salvo",description="Every few Lance hits land one big hit."},
    fortress_reactor={name="Fortress Reactor",primary="shield",secondary="regen",third="shield_focus",description="Your ship fires back while your shield holds."},
    salvage_carrier={name="Salvage Carrier",primary="harvester",secondary="repair_bots",third="wing_drones",description="Kills and boss damage send out attack ships."},
    hijacker={name="Hijacker",primary="jammer",secondary="emp",third="decoy",description="Take over weak enemies with Jammer or EMP. Tier 2 does it on its own. Tier 3 holds three at once."},
}
E.Cards={
    {id="boss_hunter",name="Siege rounds",description="Guns do 5% more damage to bosses per rank. Bonus at ranks 5 and 10.",max=10,minWorld=2},
    {id="finisher",name="Finisher rounds",description="Guns do 4% more damage per rank to badly hurt enemies. Bonus at ranks 5 and 10.",max=10,minWorld=2},
    {id="opening_salvo",name="First strike",description="Guns do 4% more damage per rank to healthy enemies. Bonus at ranks 5 and 10.",max=10,minWorld=2},
    {id="shield_focus",name="Shield focus",description="Guns hit harder while your shield is above 75%. Bonus at ranks 5 and 10.",max=10,minWorld=2},
}
E.Roles={scout="gunship",fighter="gunship",drone="gunship",gunship="gunship",interceptor="gunship",rusher="gunship",ion_frigate="gunship",storm_weaver="gunship",ember_hunter="gunship",phase_stalker="gunship",splitter="gunship",missile_bomber="bomber",slag_bomber="bomber",minelayer="bomber",shieldguard="guard",gravity_sentinel="guard",arc_spire="arc",forge_turret="arc",disruptor="disruptor",corroder="disruptor",carrier="carrier",echo_carrier="carrier",void_lancer="lancer",sniper="lancer"}
function E.rank(s,id)
    return math.max(s.ranks and s.ranks[id] or (s.systemRanks and s.systemRanks[id] or 0),s.weaponRanks[id] or 0,s.abilityRanks[id] or 0,s.consumedRanks[id] or 0)
end
function E.tier(s,id)
    if buildWorld(s)<2 or s.artifactId=="drone_armada" then return 0 end
    local spec=E.Specs[id]
    if not spec then return 0 end
    local a,b=E.rank(s,spec.primary),E.rank(s,spec.secondary)
    local c=0
    if spec.thirdAny then for _,w in ipairs(spec.thirdAny) do c=math.max(c,E.rank(s,w)) end
    else c=E.rank(s,spec.third) end
    if a<4 or b<2 then return 0 end
    if a<5 or c<2 then return 1 end
    if a>=8 and b>=5 and c>=5 then return 3 end
    return 2
end
function E.new()
    return {tiers={},procs={},serial=0,last="",online=false,executionTarget=0,executionHits=0,executionReady=0,
        siegeTarget=0,siegeStacks=0,siegeExpires=0,stormMarks={},stormReady=0,prismTarget=0,prismHits=0,prismReady=0,
        fortressCharge=0,salvageCharge=0,salvageReady=0,allies={},captureReady=0,lost=0,blocked=0}
end
function E.proc(s,id,online)
    local e=s.engine
    e.serial+=1; e.last=id; e.online=online==true
    if not online then e.procs[id]=(e.procs[id] or 0)+1 end
end
function E.refresh(s)
    for _,id in ipairs(E.Order) do
        local tier=E.tier(s,id)
        if tier>(s.engine.tiers[id] or 0) then E.proc(s,id,true) end
        s.engine.tiers[id]=tier
    end
end
function E.hint(s,id)
    if buildWorld(s)<2 then return nil end
    for _,engine in ipairs(E.Order) do
        local spec=E.Specs[engine]
        if id==spec.primary or id==spec.secondary or id==spec.third or (spec.thirdAny and table.find(spec.thirdAny,id)) then
            if E.tier(s,engine)<3 then
                local target=E.tier(s,engine)==2 and 3 or 2
                local a,b=E.rank(s,spec.primary),E.rank(s,spec.secondary)
                local c=0
                if spec.thirdAny then for _,w in ipairs(spec.thirdAny) do c=math.max(c,E.rank(s,w)) end else c=E.rank(s,spec.third) end
                local progress=(a>=(target==3 and 8 or 5) and 1 or 0)+(b>=(target==3 and 5 or 2) and 1 or 0)+(c>=(target==3 and 5 or 2) and 1 or 0)
                return "Part of "..spec.name.." ("..progress.."/3)"
            end
        end
    end
    return nil
end
local function bonus(rank,step,five,ten)
    return rank*step+(rank>=5 and five or 0)+(rank>=10 and ten or 0)
end
function E.damageFactor(s,e,id,priority,isBoss)
    if id~="pulse" and id~="seeker" and id~="arc" and id~="lance" then return 1 end
    local name=({pulse="execution_network",seeker="missile_siege",arc="storm_circuit",lance="prism_hunter"})[id]
    local tier=E.tier(s,name)
    local factor=tier>=1 and 1.06 or 1
    local t=s.engine
    if id=="seeker" and tier>=2 and priority(e) and t.siegeTarget==e.id and t.siegeExpires>=s.t then factor*=1+.14*t.siegeStacks+(tier==3 and .06 or 0) end
    if isBoss(e.kind) then factor*=1+bonus(E.rank(s,"boss_hunter"),.05,.15,.25) end
    if e.hp<=e.maxHp*.30 then factor*=1+bonus(E.rank(s,"finisher"),.04,.15,.25) end
    if e.hp>=e.maxHp*.75 then factor*=1+bonus(E.rank(s,"opening_salvo"),.04,.15,.25) end
    local focus=E.rank(s,"shield_focus")
    if s.parityProgression then
        if focus>0 and s.shield>s.maxShield*.75 then factor*=1+bonus(focus,.025,.10,.15) end
        if s.hull>=s.maxHull-.01 then factor*=1+(focus>=5 and .12 or 0)+(focus>=10 and .18 or 0) end
    elseif focus>0 and s.shield>=s.maxShield*.75 then factor*=1+bonus(focus,.025,.10,.15)+(s.hull>=s.maxHull and (focus>=10 and .18 or (focus>=5 and .12 or 0)) or 0) end
    return factor
end
function E.charge(s,amount)
    if E.tier(s,"salvage_carrier")>=2 then s.engine.salvageCharge=math.min(8,s.engine.salvageCharge+amount) end
end
function E.onHit(s,e,amount,id,ops)
    if amount<=0 then return end
    if id~="pulse" and id~="seeker" and id~="arc" and id~="lance" then return end
    local t=s.engine
    if ops.isBoss(e.kind) then E.charge(s,math.min(.38,amount/140)) end
    if e.hp<=0 then return end
    local tier=E.tier(s,"execution_network")
    if id=="pulse" and tier>=2 then
        if t.executionTarget~=e.id then t.executionTarget=e.id; t.executionHits=0 end
        t.executionHits+=1
        local needed=math.max(3,(tier==3 and 3 or 5)-(s.pilotId=="ace" and 1 or 0)-((s.effects.overdrive or 0)>0 and 1 or 0))
        if t.executionHits>=needed and s.t>=t.executionReady then
            t.executionHits=0; t.executionReady=s.t+(tier==3 and .6 or .92)
            E.proc(s,"execution_network"); ops.strike(s,s.px,s.pz-1,e,amount*(tier==3 and 2 or 1.4)*(s.prototypes.volatile_core and 1.1 or 1),"execution")
        end
    elseif id=="seeker" and E.tier(s,"missile_siege")>=2 and ops.priority(e) then
        if t.siegeTarget~=e.id or t.siegeExpires<s.t then t.siegeTarget=e.id; t.siegeStacks=0 end
        local previous=t.siegeStacks
        t.siegeStacks=math.min(3,t.siegeStacks+(s.pilotId=="hunter" and 2 or 1)); t.siegeExpires=s.t+5
        if previous<2 and t.siegeStacks>=2 then E.proc(s,"missile_siege") end
    elseif id=="arc" and E.tier(s,"storm_circuit")>=2 then
        for i=#t.stormMarks,1,-1 do if t.stormMarks[i].expires<=s.t or t.stormMarks[i].id==e.id then table.remove(t.stormMarks,i) end end
        table.insert(t.stormMarks,{id=e.id,expires=s.t+4})
        if #t.stormMarks>6 then table.remove(t.stormMarks,1) end
    end
    tier=E.tier(s,"storm_circuit")
    if id~="arc" and tier>=2 and s.t>=t.stormReady then
        for i,mark in ipairs(t.stormMarks) do
            if mark.id==e.id and mark.expires>s.t then
                table.remove(t.stormMarks,i); t.stormReady=s.t+(tier==3 and .53 or ((s.pilotId=="tactician" or s.prototypes.null_harmonics) and .77 or .87))
                E.proc(s,"storm_circuit")
                ops.strike(s,s.px,s.pz-1,e,amount*(tier==3 and .95 or .65),"storm")
                for _,other in ipairs(ops.nearby(s,e,15,(tier==3 or s.shipId=="arcwing") and 2 or 1)) do ops.strike(s,e.x,e.z,other,amount*.35,"storm") end
                break
            end
        end
    end
    tier=E.tier(s,"prism_hunter")
    if id=="lance" and tier>=2 and ops.priority(e) and e.hp>0 then
        if t.prismTarget~=e.id then t.prismTarget=e.id; t.prismHits=0 end
        t.prismHits+=1
        if t.prismHits>=(tier==3 and 2 or 3) and s.t>=t.prismReady then
            t.prismHits=0; t.prismReady=s.t+1.5
            E.proc(s,"prism_hunter"); ops.strike(s,s.px,s.pz-1,e,amount*(tier==3 and 1.5 or 1.1)*((s.effects.focus or 0)>0 and 1.1 or 1),"prism_engine")
        end
    end
end
function E.capacity(s)
    return E.tier(s,"hijacker")
end
function E.tryCapture(s,manual,ops)
    local t=s.engine; local cap=E.capacity(s)
    if cap==0 or (not manual and cap<2) or s.boss or s.t<t.captureReady or #t.allies>=cap then return false end
    local threshold=manual and ({.50,.60,.70})[cap] or (cap==2 and .40 or .55)
    local chosen,weakest=nil,math.huge
    for _,e in ipairs(s.enemies) do
        local frac=e.hp/math.max(1,e.maxHp)
        if E.Roles[e.kind] and not e.rival and not e.rivalEscort and not e.pressure and not e.noReward and not e.pack and not e.captured and e.hp>0 and (e.entryUntil or 0)<=s.t and frac<=threshold and e.z>=-24 and e.z<11 and (frac<weakest or (frac==weakest and e.id<chosen.id)) then chosen,weakest=e,frac end
    end
    if not chosen then return false end
    local hp=50+18*buildWorld(s)+(cap==3 and 20 or 0)
    table.insert(t.allies,{id=chosen.id,kind=chosen.kind,role=E.Roles[chosen.kind],x=chosen.x,z=chosen.z,hp=hp,maxHp=hp,fire=.6})
    chosen.captured=true; chosen.hp=0
    t.captureReady=s.t+(cap==3 and 7 or 10); E.proc(s,"hijacker")
    return true
end
function E.manual(s,id,ops)
    if id=="jammer" or id=="emp" or id=="ghost_signal" or id=="stasis_lock" then return E.tryCapture(s,true,ops) end
    return false
end
function E.intercept(s,b,oldX,oldZ)
    if b.kind=="mine" or b.kind=="slag" then return false end
    local allies=s.engine.allies
    local dx,dz=b.x-oldX,b.z-oldZ
    local len=dx*dx+dz*dz
    for i,a in ipairs(allies) do
        local u=len>0 and math.clamp(((a.x-oldX)*dx+(a.z-oldZ)*dz)/len,0,1) or 0
        local x,z=oldX+u*dx,oldZ+u*dz
        local radius=a.role=="guard" and b.kind=="chaff" and 4 or 1.25
        if (x-a.x)^2+(z-a.z)^2<=radius^2 then
            a.hp-=b.damage; s.prevented+=b.damage; s.engine.blocked+=1
            if a.hp<=0 then table.remove(allies,i); s.engine.lost+=1 end
            return true
        end
    end
    return false
end
function E.update(s,dt,ops)
    local t=s.engine
    local cap=E.capacity(s)
    while #t.allies>cap do table.remove(t.allies); t.lost+=1 end
    E.tryCapture(s,false,ops)
    local offsets={{-6,6},{6,6},{0,3}}
    for i,a in ipairs(t.allies) do
        local p=offsets[i]; local dx,dz=math.clamp(p[1]+s.px,-12.5,12.5)-a.x,math.max(3,p[2]+s.pz-12)-a.z
        local len=math.sqrt(dx*dx+dz*dz)
        if len>.01 then local step=math.min(len,24*dt); a.x+=dx/len*step; a.z+=dz/len*step end
        a.fire=math.max(0,a.fire-dt)
        local target=ops.nearest(s,a.x,a.z)
        if a.fire<=0 and target then
            local power=10*ops.power(s,"pulse")*(1+.30*(buildWorld(s)-2))
            a.fire=cap==3 and 1.30 or 1.65
            if a.role=="gunship" then
                for n=-1,1 do ops.friendly(s,"captured",a.x+n*.45,a.z,target,power*.4) end
            elseif a.role=="bomber" or a.role=="carrier" then
                a.fire*=a.role=="bomber" and 1.3 or 1.45
                for _,side in ipairs({-1,1}) do ops.friendly(s,"captured_missile",a.x+side*.9,a.z,target,power*.8) end
            elseif a.role=="arc" then
                ops.strike(s,a.x,a.z,target,power,"storm")
                for _,other in ipairs(ops.nearby(s,target,16,1)) do ops.strike(s,target.x,target.z,other,power*.55,"storm") end
            elseif a.role=="lancer" then
                a.fire*=1.8; ops.strike(s,a.x,a.z,target,power*2,"prism_engine")
            else
                if a.role=="disruptor" and not ops.priority(target) then target.jammedUntil=s.t+1.8 end
                ops.friendly(s,"captured",a.x,a.z,target,power*(a.role=="guard" and .5 or .65))
            end
        end
    end
    local tier=E.tier(s,"fortress_reactor")
    if tier>=2 and (s.statuses.ion or 0)<=0 and s.maxShield>0 and s.shield>=s.maxShield*.75 then
        t.fortressCharge=math.min(9,t.fortressCharge+dt)
        -- guard is represented as its own timer.
        local threshold=(tier==3 and 6 or 8)-(s.pilotId=="engineer" and .7 or 0)-(s.guard>0 and .4 or 0)
        local target=ops.nearest(s,s.px,s.pz)
        if t.fortressCharge>=threshold and target then
            t.fortressCharge=0; E.proc(s,"fortress_reactor")
            ops.strike(s,s.px,s.pz-1,target,(tier==3 and 36 or 24)*ops.power(s,"pulse")*(1+.30*(buildWorld(s)-1))*(s.prototypes.bastion_lattice and 1.18 or 1),"fortress")
        end
    else t.fortressCharge=0 end
    tier=E.tier(s,"salvage_carrier")
    local target=ops.nearest(s,s.px,s.pz)
    if tier>=2 and t.salvageCharge>=6 and s.t>=t.salvageReady and target and #s.friendly<=94 then
        t.salvageCharge-=6; t.salvageReady=s.t+1.08; E.proc(s,"salvage_carrier")
        for i=1,(tier==3 and 2 or 1) do ops.friendly(s,"salvage_sortie",s.px+(i==1 and -3 or 3),s.pz-2,target,12*ops.power(s,"pulse")*(1+.25*(buildWorld(s)-1))) end
        ops.heal(s,(tier==3 and 4 or 2.5)+(s.pilotId=="engineer" and .5 or 0))
    end
end
return E
