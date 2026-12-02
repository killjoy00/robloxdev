-- Pure deterministic combat simulation. No Roblox APIs; usable in Luau CLI tests.
local Run = {}
local Catalog=if script then require(script.Parent.Abilities) else require("./Abilities")
Run.Abilities=Catalog
local Build=if script then require(script.Parent.Build) else require("./Build")
Run.Build=Build
Run.Upgrades = {
    {id="damage", name="Pulse amplifier", description="+6 automatic weapon damage"},
    {id="rate", name="Rapid fire", description="Fire 14% faster"},
    {id="hull", name="Hull plating", description="+20 max hull and heal 20"},
    {id="shield", name="Shield reserve", description="+18 max shield and restore 18"},
    {id="repair", name="Field repair", description="Restore 45 hull and 20 shield"},
}
Run.Hangar = {
    {id="damage", name="Weapons", description="+2 pulse damage / rank"},
    {id="hull", name="Hull", description="+12 hull / rank"},
    {id="shield", name="Shields", description="+8 shield / rank"},
}
-- Hand-authored opening formations. Times advance only during combat.
local opener={
    {t=.8, ships={{"scout",-5}}},
    {t=3.8, ships={{"scout",5}}},
    {t=6.6, ships={{"scout",-7},{"scout",7}}},
    {t=10.1, ships={{"fighter",0}}},
    {t=13.3, ships={{"scout",-9},{"scout",9}}},
    {t=16.5, ships={{"fighter",-5},{"fighter",5}}},
    {t=20.1, ships={{"gunship",0},{"scout",-10},{"scout",10}}},
    {t=23, ships={{"fighter",-6},{"fighter",6}}},
}
local function rand(s)
    s.rng = (s.rng * 48271) % 2147483647
    return s.rng / 2147483647
end
local function spawn(s,kind,x)
    local specs = {scout={22,5,2.8,3.5},fighter={42,9,3.1,2.2},gunship={75,15,3.8,1.2},boss={360,16,2.0,1.2}}
    local a=specs[kind]
    s.serial+=1
    table.insert(s.enemies,{id=s.serial,kind=kind,x=x,z=-29,hp=a[1],maxHp=a[1],damage=a[2],interval=a[3],speed=a[4],fire=1.6+rand(s)*1.8})
end
for _,id in ipairs(Build.SystemOrder) do table.insert(Run.Upgrades,Build.Systems[id]) end
local passive={}
for _,u in ipairs(Run.Upgrades) do passive[u.id]=u end
for _,id in ipairs(Build.WeaponOrder) do table.insert(Run.Upgrades,Build.Weapons[id]) end
for _,id in ipairs(Catalog.Order) do
    local a=Catalog.ById[id]
    table.insert(Run.Upgrades,{id=id,name=a.name,description=a.description,ability=true})
end
for _,id in ipairs(Catalog.FusionOrder) do
    local f=Catalog.Fusions[id]
    table.insert(Run.Upgrades,{id=id,name=f.name,description=f.description,ability=true,fusion=true})
end
function Run.cost(rank)
    return 15+rank*12
end
function Run.new(seed,hangar)
    hangar=hangar or {}
    local h=100+12*(hangar.hull or 0)
    local sh=44+8*(hangar.shield or 0)
    return {rng=math.floor(seed)%2147483646+1,phase="combat",t=0,serial=0,kills=0,level=1,xp=0,need=3,hull=h,maxHull=h,shield=sh,maxShield=sh,
        damage=12+2*(hangar.damage or 0),interval=.48,fire=.15,aegis=0,nova=0,guard=0,regen=0,spawnIn=.1,openerIndex=1,boss=false,
        enemies={},bullets={},friendly={},mines={},offers={},ranks={},slots={"aegis","nova"},abilityRanks={aegis=1,nova=1},cooldowns={aegis=0,nova=0},
        consumed={},weaponRanks={pulse=1},weaponTimers={seeker=0,arc=0,lance=0},weaponEvents={},weaponSerial=0,xpRemainder=0,synergyFlags={},linkFlags={},
        effects={},repairRate=0,escortDamage=0,escortCount=0,guardCount=0,escortFire=0,guardFire=0,salvageCores=0,salvageWindow=0,
        shotId=0,shotX=0,shotZ=0,castId=0,lastCast="",castX=0,castZ=12,hitId=0,lastHit="",beam=0,beamIn=7,beamEvent=0,lastBeam="",cores=0,reason=""}
end
local function refreshBuild(s)
    s.synergyFlags=Build.synergies(s,Catalog)
    s.linkFlags=Build.links(s)
end
local function rankOf(s,id)
    return s.ranks[id] or 0
end
local function gunPower(s,id)
    local flags,links=s.synergyFlags,s.linkFlags
    local p=1+.05*rankOf(s,"targeting")
    if flags.fortress then p*=.82 end
    if flags.assault then p*=1.28 end
    if flags.control then p*=.88 end
    if flags.salvager then p*=.82 end
    if flags.swarm then p*=.90 end
    if links.smart_pulse and id=="pulse" then p*=1.20 end
    if links.guided_payload then p*=id=="seeker" and 1.25 or 1.05 end
    if links.lance_sight and id=="lance" then p*=1.35 end
    if id=="seeker" then p*=1+.10*rankOf(s,"munitions") end
    if (s.effects.focus or 0)>0 then p*=1.8 end
    return p
end
local function timer(s,key,value)
    s.effects[key]=math.max(s.effects[key] or 0,value)
end
local function active(s,key)
    return (s.effects[key] or 0)>0
end
local function cancelBeam(s)
    if s.beam>0 then
        s.beam=0; s.beamIn=7; s.beamEvent+=1; s.lastBeam="cancelled"
        return true
    end
    return false
end
local function finish(s,win,reason)
    s.phase="ended"
    s.win=win
    s.reason=reason
    local base=math.floor(s.kills/2)+math.floor(s.t/15)+(win and 24 or 5)+s.salvageCores
    s.cores=s.synergyFlags.salvager and math.floor(base*1.25+.5) or base
    s.bullets={}; s.friendly={}; s.mines={}
    s.beam=0; s.guard=0; s.effects={}
end
local function heal(s,value)
    s.hull=math.min(s.maxHull,s.hull+value)
end
local function shield(s,value)
    s.shield=math.min(s.maxShield,s.shield+value)
end
local function hurt(s,d,kind)
    s.hitId+=1
    if s.guard>0 or (kind=="chaff" and active(s,"barrier")) then s.lastHit="blocked"; return end
    if kind=="chaff" then
        local reduction=.07*rankOf(s,"armor")+(s.linkFlags.reinforced_plating and .08 or 0)
        d*=math.max(.5,1-reduction)
    end
    s.regen=s.linkFlags.shield_cycle and 2.8 or 4
    local absorbed=math.min(s.shield,d)
    s.shield-=absorbed
    s.lastHit=absorbed<d and "hull" or "shield"
    local hullDamage=d-absorbed
    if s.synergyFlags.fortress then hullDamage*=.85 end
    if s.synergyFlags.assault then hullDamage*=1.28 end
    if s.linkFlags.reinforced_plating then hullDamage*=.90 end
    s.hull=math.max(0,s.hull-hullDamage)
    if s.hull<=0 then finish(s,false,"Ship destroyed") end
end
local function nearest(s,x,z)
    local target,dist=nil,math.huge
    for _,e in ipairs(s.enemies) do
        if e.hp>0 then
            local d=(e.x-x)^2+(e.z-z)^2
            if d<dist then target,dist=e,d end
        end
    end
    return target
end
local function toughest(s)
    local target=nil
    for _,e in ipairs(s.enemies) do
        if e.hp>0 and (not target or e.hp>target.hp) then target=e end
        if s.beam>0 and e.kind=="boss" and e.hp>0 then return e end
    end
    return target
end
local function damage(e,n)
    if not e or e.hp<=0 then return 0 end
    local actual=math.min(e.hp,n)
    e.hp-=actual
    return actual
end
local function damageAll(s,n)
    for _,e in ipairs(s.enemies) do damage(e,n) end
end
local function nearShip(b,dist)
    return b.x^2+(b.z-12)^2<=dist^2
end
local function clearBullets(s,predicate,limit)
    local count=0
    for i=#s.bullets,1,-1 do
        if count<(limit or math.huge) and predicate(s.bullets[i]) then
            table.remove(s.bullets,i); count+=1
        end
    end
    return count
end
local function friendly(s,kind,x,z,target,dmg)
    if #s.friendly>=96 or not target then return end
    s.serial+=1
    table.insert(s.friendly,{id=s.serial,kind=kind,x=x,z=z,target=target.id,damage=dmg,life=3})
end
local function draft(s)
    local systems,owned,newActives,weapons,fusions={},{},{},{},{}
    for _,u in ipairs(Run.Upgrades) do
        if u.fusion then
            if Build.eligible(s,Catalog,u.id) then table.insert(fusions,u.id)
            elseif s.abilityRanks[u.id] and s.abilityRanks[u.id]<10 then table.insert(owned,u.id) end
        elseif u.ability then
            local rank=s.abilityRanks[u.id]
            if rank and rank<10 then table.insert(owned,u.id)
            elseif not rank and not s.consumed[u.id] and #s.slots<4 then table.insert(newActives,u.id) end
        elseif u.weapon then
            if (s.weaponRanks[u.id] or 0)<10 then table.insert(weapons,u.id) end
        elseif u.id=="repair" or (s.ranks[u.id] or 0)<5 then
            table.insert(systems,u.id)
        end
    end
    s.offers={}
    local function pick(pool)
        if #pool>0 and #s.offers<3 then
            table.insert(s.offers,table.remove(pool,math.floor(rand(s)*#pool)+1))
        end
    end
    -- Fusion takes priority, then a learnable empty slot and a rank upgrade.
    pick(fusions)
    pick(newActives)
    pick(owned)
    -- Alternate guaranteed weapon/system cards once active slots are filled.
    if s.level%2==0 then pick(weapons) else pick(systems) end
    local pool={}
    for _,group in ipairs({fusions,newActives,owned,weapons,systems}) do
        for _,id in ipairs(group) do table.insert(pool,id) end
    end
    while #s.offers<3 and #pool>0 do pick(pool) end
    s.phase="draft"
end
local function collect(s)
    local deadBoss=false
    for i=#s.enemies,1,-1 do
        local e=s.enemies[i]
        if e.hp<=0 then
            table.remove(s.enemies,i)
            s.kills+=1
            local xp=(e.kind=="gunship" and 2 or 1)*(1+.08*rankOf(s,"harvester"))*(s.linkFlags.field_recovery and 1.2 or 1)
            s.xpRemainder+=xp
            local whole=math.floor(s.xpRemainder+1e-8)
            s.xp+=whole; s.xpRemainder-=whole
            if active(s,"salvage") and s.salvageWindow<20 then
                local reward=math.min(20-s.salvageWindow,s.synergyFlags.salvager and 3 or 2)
                s.salvageWindow+=reward; s.salvageCores+=reward
            end
            if e.kind=="boss" then deadBoss=true end
        end
    end
    if deadBoss then finish(s,true,"Harvester defeated") return end
    if s.phase=="combat" and s.xp>=s.need then
        s.xp-=s.need
        s.level+=1
        s.need=math.min(8,s.need+1)
        draft(s)
    end
end
function Run.choose(s,id)
    if s.phase~="draft" or type(id)~="string" or not table.find(s.offers,id) then return false end
    if Catalog.Fusions[id] and not s.abilityRanks[id] then
        if not Build.eligible(s,Catalog,id) then return false end
        local parts=Catalog.Fusions[id].parts
        local remaining=math.max(s.cooldowns[parts[1]] or 0,s.cooldowns[parts[2]] or 0)
        local slots={}
        local replaced=false
        for _,slot in ipairs(s.slots) do
            if table.find(parts,slot) then
                if not replaced then table.insert(slots,id); replaced=true end
            else table.insert(slots,slot) end
        end
        for _,part in ipairs(parts) do
            s.consumed[part]=true; s.abilityRanks[part]=nil; s.cooldowns[part]=nil
        end
        s.slots=slots; s.abilityRanks[id]=1; s.cooldowns[id]=math.min(remaining,Catalog.cooldown(id,1))
    elseif Catalog.ById[id] then
        local rank=s.abilityRanks[id]
        if rank then
            if rank>=10 then return false end
            s.abilityRanks[id]=math.min(10,rank+3)
        else
            if #s.slots>=4 or s.consumed[id] or Catalog.Fusions[id] then return false end
            table.insert(s.slots,id); s.abilityRanks[id]=1; s.cooldowns[id]=0
        end
    elseif Build.Weapons[id] then
        local rank=s.weaponRanks[id] or 0
        if rank>=10 then return false end
        s.weaponRanks[id]=rank==0 and 1 or math.min(10,rank+3)
    elseif passive[id] then
        if id~="repair" and (s.ranks[id] or 0)>=5 then return false end
        s.ranks[id]=(s.ranks[id] or 0)+1
        if id=="damage" then s.damage+=6
        elseif id=="rate" then s.interval=math.max(.19,s.interval*.86)
        elseif id=="hull" then s.maxHull+=20; s.hull+=20
        elseif id=="shield" then s.maxShield+=18; s.shield+=18
        elseif id=="repair" then heal(s,45); shield(s,20) end
    else return false end
    s.offers={}; s.phase="combat"
    refreshBuild(s)
    collect(s)
    return true
end
local function syncStarter(s)
    s.aegis=s.cooldowns.aegis or 0
    s.nova=s.cooldowns.nova or 0
end
local function reflectShots(s,p,limit)
    local count=0
    for i=#s.bullets,1,-1 do
        local b=s.bullets[i]
        if count<limit and b.kind~="ordnance" and nearShip(b,26) then
            friendly(s,"prism",b.x,b.z,nearest(s,b.x,b.z),12*p)
            table.remove(s.bullets,i); count+=1
        end
    end
    return count
end
local function rockets(s,p,count)
    local targets={}
    for _,e in ipairs(s.enemies) do if e.hp>0 then table.insert(targets,e) end end
    for i=1,count do
        if #targets>0 then friendly(s,"rocket",(i%7-3)*.5,11,targets[(i-1)%#targets+1],9*p) end
    end
end
local function mines(s,p,count,radius)
    local target=nearest(s,0,12)
    for i=1,count do
        local x,z=target and target.x or 0,target and target.z or -10
        s.serial+=1
        table.insert(s.mines,{id=s.serial,x=x+(i-(count+1)/2)*3,z=z,fuse=.85+(i-1)*.15,damage=55*p,radius=radius})
    end
end
local function rechargeOthers(s,id,rank,p)
    for _,other in ipairs(s.slots) do
        if other~=id then s.cooldowns[other]=math.max(0,s.cooldowns[other]*.4-2*rank*p) end
    end
end
local function castFusion(s,id,rank,p)
    local target=nearest(s,0,12)
    if id=="nova_aegis" then
        local imminent=s.beam>0 and s.beam<=.8
        for _,b in ipairs(s.bullets) do if nearShip(b,6) then imminent=true; break end end
        s.guard=(imminent and 3.8 or 2.4)*p
        shield(s,(imminent and 40 or 28)*p)
        if imminent then heal(s,12*p); s.cooldowns[id]*=.65 end
        clearBullets(s,function() return true end); cancelBeam(s)
        damageAll(s,(imminent and 86 or 42)*p)
    elseif id=="shieldstorm" then
        clearBullets(s,function() return true end); cancelBeam(s); shield(s,60*p); s.guard=3*p
    elseif id=="railstorm" then
        timer(s,"overdrive",6*p)
        target=toughest(s)
        if target then
            s.castX=target.x; s.castZ=target.z
            for _=1,3 do damage(target,(32+(target.kind=="boss" and 8 or 0))*p) end
        end
    elseif id=="stasis_lock" then
        cancelBeam(s); timer(s,"stasis",3.2*p); timer(s,"chrono",5*p); timer(s,"emp",5*p)
    elseif id=="repair_matrix" then
        heal(s,38*p); shield(s,52*p); timer(s,"barrier",5*p)
    elseif id=="missile_grid" then
        clearBullets(s,function(b) return b.kind=="ordnance" end); rockets(s,p,12+rank)
    elseif id=="scrap_converter" then
        timer(s,"salvage",12*p); s.salvageWindow=0
        if target then s.castX=target.x; s.castZ=target.z; heal(s,math.min(35*p,damage(target,50*p)*.55)) end
    elseif id=="prism_focus" then
        timer(s,"focus",7*p); reflectShots(s,p,24)
    elseif id=="reflective_wall" then
        timer(s,"barrier",7*p); shield(s,25*p+reflectShots(s,p,24)*3*p)
    elseif id=="ghost_signal" then
        cancelBeam(s); timer(s,"jammer",7*p); timer(s,"decoy",8*p); s.castX=8
    elseif id=="reactor_surge" then
        local n=clearBullets(s,function(b) return b.kind~="ordnance" and nearShip(b,32) end)
        damageAll(s,math.min(125,32+n*4)*p); rechargeOthers(s,id,rank,p)
    elseif id=="storm_carrier" then
        timer(s,"wing_drones",8*p*(s.synergyFlags.swarm and 1.4 or 1))
        s.escortCount=4; s.escortDamage=5*p; s.escortFire=.1; mines(s,p,3,12)
    end
end
function Run.cast(s,id)
    if s.phase~="combat" or type(id)~="string" or not Catalog.ById[id] or not table.find(s.slots,id) then return false end
    local rank=s.abilityRanks[id]
    if not rank or (s.cooldowns[id] or 0)>0 then return false end
    refreshBuild(s)
    local p=Catalog.power(rank)*(1+.06*rankOf(s,"amplifier"))
    if s.synergyFlags.assault then p*=1.20 end
    if s.linkFlags.quick_charge then p*=1.15 end
    local cooldown=Catalog.cooldown(id,rank)*math.max(.55,1-.06*rankOf(s,"coolant"))
    if s.synergyFlags.control then cooldown*=.82 end
    if s.linkFlags.quick_charge then cooldown*=.88 end
    if s.synergyFlags.swarm and (id=="mend" or id=="wing_drones" or id=="guard_drones" or id=="storm_carrier" or id=="repair_matrix") then cooldown*=.85 end
    s.cooldowns[id]=cooldown
    s.castId+=1; s.lastCast=id; s.castX=0; s.castZ=12
    local target=nearest(s,0,12)
    if Catalog.Fusions[id] then
        castFusion(s,id,rank,p)
    elseif id=="aegis" then
        local imminent=s.beam>0 and s.beam<=.8
        for _,b in ipairs(s.bullets) do if nearShip(b,6) then imminent=true; break end end
        if imminent then shield(s,14*p); s.cooldowns[id]*=.75 end
        s.guard=math.min(3+(rank-1)*.15,6)*p
    elseif id=="nova" then
        clearBullets(s,function() return true end); cancelBeam(s)
        damageAll(s,35*p)
    elseif id=="barrage" then
        local targets={}
        for _,e in ipairs(s.enemies) do if e.hp>0 then table.insert(targets,e) end end
        for i=1,math.min(17,7+rank-1) do
            if #targets>0 then friendly(s,"rocket",(i%7-3)*.5,11,targets[(i-1)%#targets+1],8*p) end
        end
    elseif id=="overdrive" then timer(s,"overdrive",(4+(rank-1)*.45)*p)
    elseif id=="chrono" then timer(s,"chrono",(4+(rank-1)*.4)*p)
    elseif id=="mend" then
        local duration=s.synergyFlags.swarm and 5.6 or 4
        timer(s,"mend",duration); s.repairRate=(24+3*(rank-1))*p/4
        if rank>=5 then shield(s,15) end
    elseif id=="flak" then
        local imminent=false
        for _,b in ipairs(s.bullets) do if b.kind=="ordnance" and nearShip(b,9) then imminent=true end end
        local count=clearBullets(s,function(b) return b.kind=="ordnance" end)
        if count>0 and imminent then shield(s,10*p); s.cooldowns[id]*=.90 end
        for _,e in ipairs(s.enemies) do if e.kind=="gunship" or e.kind=="boss" then damage(e,15*p) end end
    elseif id=="emp" then cancelBeam(s); timer(s,"emp",(3+rank*.25)*p)
    elseif id=="deflector" then
        local n=clearBullets(s,function(b) return b.kind~="ordnance" and nearShip(b,23) end)
        shield(s,n*(2+rank*.5)*p)
    elseif id=="strike" then
        target=toughest(s)
        if target then
            s.castX=target.x; s.castZ=target.z
            damage(target,(65+(target.kind=="boss" and 20 or 0))*p)
        end
    elseif id=="prism" then
        local reflected=0
        for i=#s.bullets,1,-1 do
            local b=s.bullets[i]
            if reflected<18 and b.kind~="ordnance" and nearShip(b,23) then
                friendly(s,"prism",b.x,b.z,nearest(s,b.x,b.z),9*p)
                table.remove(s.bullets,i); reflected+=1
            end
        end
    elseif id=="barrier" then timer(s,"barrier",(5+rank*.45)*p)
    elseif id=="capacitor" then shield(s,(30+rank*5)*p); s.regen=0
    elseif id=="focus" then timer(s,"focus",(5+rank*.45)*p)
    elseif id=="decoy" then timer(s,"decoy",(5+rank*.4)*p); s.castX=8; s.castZ=12
    elseif id=="jammer" then
        timer(s,"jammer",(5+rank*.35)*p)
        if s.beam>0 and s.beam<=1.5 then
            local precise=s.beam<=.9
            cancelBeam(s); s.cooldowns[id]*=precise and .70 or .90
        end
    elseif id=="siphon" then
        if target then
            s.castX=target.x; s.castZ=target.z
            heal(s,math.min(25*p,damage(target,38*p)*.45))
        end
    elseif id=="overload" then
        local n=clearBullets(s,function(b) return b.kind~="ordnance" and nearShip(b,32) end)
        damageAll(s,math.min(100,18+n*3)*p)
    elseif id=="reboot" then
        for _,other in ipairs(s.slots) do
            if other~=id then s.cooldowns[other]=math.max(0,s.cooldowns[other]*.4-2*rank*p) end
        end
    elseif id=="salvage" then timer(s,"salvage",(10+rank)*p); s.salvageWindow=0
    elseif id=="wing_drones" then
        timer(s,"wing_drones",(6+(rank-1)*.35)*p*(s.synergyFlags.swarm and 1.4 or 1))
        s.escortCount=2+(rank>=5 and 1 or 0)+(rank>=10 and 1 or 0)
        s.escortDamage=4.5*p; s.escortFire=.1
    elseif id=="guard_drones" then
        timer(s,"guard_drones",(6+(rank-1)*.4)*p*(s.synergyFlags.swarm and 1.4 or 1))
        s.guardCount=2+(rank>=5 and 1 or 0)+(rank>=10 and 1 or 0)
        s.guardFire=.1
    elseif id=="ion_mine" then
        for i=1,(rank>=10 and 2 or 1) do
            local x,z=target and target.x or 0,target and target.z or -10
            s.serial+=1
            table.insert(s.mines,{id=s.serial,x=x+(i-1)*3,z=z,fuse=.85+(i-1)*.15,damage=50*p,radius=rank>=5 and 13 or 10})
        end
    else return false end
    syncStarter(s)
    collect(s)
    return true
end
local function stepFriendly(s,dt)
    for i=#s.friendly,1,-1 do
        local b=s.friendly[i]
        local target=nil
        for _,e in ipairs(s.enemies) do if e.id==b.target and e.hp>0 then target=e; break end end
        target=target or nearest(s,b.x,b.z)
        b.life-=dt
        if not target or b.life<=0 then table.remove(s.friendly,i)
        else
            b.target=target.id
            local dx,dz=target.x-b.x,target.z-b.z
            local dist=math.sqrt(dx*dx+dz*dz)
            local move=((b.kind=="rocket" or b.kind=="seeker") and 25 or 34)*dt
            if dist<=move then damage(target,b.damage); table.remove(s.friendly,i)
            else b.x+=dx/dist*move; b.z+=dz/dist*move end
        end
    end
    for i=#s.mines,1,-1 do
        local m=s.mines[i]
        m.fuse-=dt
        if m.fuse<=0 then
            for _,e in ipairs(s.enemies) do if (e.x-m.x)^2+(e.z-m.z)^2<=m.radius^2 then damage(e,m.damage) end end
            clearBullets(s,function(b) return (b.x-m.x)^2+(b.z-m.z)^2<=m.radius^2 end)
            table.remove(s.mines,i)
        end
    end
end
local function recordWeapon(s,kind,x,z,tx,tz)
    s.weaponSerial+=1
    table.insert(s.weaponEvents,{id=s.weaponSerial,kind=kind,x=x,z=z,tx=tx,tz=tz})
    while #s.weaponEvents>24 do table.remove(s.weaponEvents,1) end
end
local function fireWeapon(s,id,rank)
    local p=(1+.10*(rank-1))*gunPower(s,id)
    if id=="seeker" then
        local target=s.beam>0 and toughest(s) or nearest(s,0,12)
        local count=1+(rank>=5 and 1 or 0)+(rank>=10 and 1 or 0)
        for i=1,count do friendly(s,"seeker",(i-(count+1)/2)*1.1,11,target,12*p) end
        s.weaponTimers.seeker=1.45
    elseif id=="arc" then
        local target=nearest(s,0,12)
        local hit={}
        local x,z=0,11
        local count=2+(rank>=5 and 1 or 0)+(rank>=10 and 1 or 0)+(s.linkFlags.arc_feed and 1 or 0)
        for _=1,count do
            if not target then break end
            recordWeapon(s,"arc",x,z,target.x,target.z)
            damage(target,8*p*(rank>=10 and 1.25 or 1)); hit[target.id]=true
            x,z=target.x,target.z
            local nextTarget,best=nil,15^2
            for _,e in ipairs(s.enemies) do
                local dist=(e.x-x)^2+(e.z-z)^2
                if e.hp>0 and not hit[e.id] and dist<=best then nextTarget,best=e,dist end
            end
            target=nextTarget
        end
        s.weaponTimers.arc=1.55
    elseif id=="lance" then
        local target=toughest(s)
        local dx,dz=target.x,target.z-11
        local length=math.max(.01,math.sqrt(dx*dx+dz*dz))
        dx/=length; dz/=length
        for _,e in ipairs(s.enemies) do
            local ex,ez=e.x,e.z-11
            local along=ex*dx+ez*dz
            local across=math.abs(ex*dz-ez*dx)
            if e.hp>0 and along>=0 and along<=55 and across<=2.1 then damage(e,19*p*(rank>=10 and 1.25 or 1)) end
        end
        recordWeapon(s,"lance",0,11,dx*52,11+dz*52)
        s.weaponTimers.lance=2.1*(rank>=10 and .60 or (rank>=5 and .78 or 1))
    end
end
function Run.step(s,dt)
    if s.phase~="combat" then return end
    refreshBuild(s)
    s.t+=dt
    s.guard=math.max(0,s.guard-dt)
    for _,id in ipairs(s.slots) do s.cooldowns[id]=math.max(0,s.cooldowns[id]-dt) end
    syncStarter(s)
    for k,v in pairs(s.effects) do s.effects[k]=math.max(0,v-dt) end
    if active(s,"mend") then heal(s,s.repairRate*dt) end
    s.regen=math.max(0,s.regen-dt)
    if rankOf(s,"repair_bots")>0 then heal(s,dt*.28*rankOf(s,"repair_bots")*(s.linkFlags.field_recovery and 1.4 or 1)) end
    if s.regen<=0 then
        shield(s,dt*3*(1+.15*rankOf(s,"regen"))*(s.linkFlags.shield_cycle and 1.4 or 1)*(s.synergyFlags.fortress and 1.6 or 1))
    end
    local slow=active(s,"chrono") and .42 or 1
    local bulletSlow=active(s,"stasis") and 0 or slow*(s.synergyFlags.control and .88 or 1)
    local jammed=active(s,"emp") or active(s,"jammer")
    if s.t>=55 and not s.boss then
        s.boss=true; spawn(s,"boss",0)
    elseif not s.boss and s.t<24 then
        local wave=opener[s.openerIndex]
        while wave and s.t>=wave.t and #s.enemies+#wave.ships<=14 do
            for _,spec in ipairs(wave.ships) do spawn(s,spec[1],spec[2]) end
            s.openerIndex+=1; wave=opener[s.openerIndex]
        end
    elseif not s.boss then
        s.spawnIn-=dt
        if s.spawnIn<=0 and #s.enemies<14 then
            local kind=s.t>27 and rand(s)<.27 and "gunship" or (s.t>9 and rand(s)<.45 and "fighter" or "scout")
            local x=(rand(s)*2-1)*11
            spawn(s,kind,x)
            if s.t>10 and rand(s)<.42 and #s.enemies<14 then spawn(s,"scout",-x) end
            s.spawnIn=math.max(.85,2.15-s.t*.018)
        end
    end
    for _,e in ipairs(s.enemies) do
        e.z=math.min(e.kind=="boss" and -14 or 1,e.z+dt*e.speed*2.7*slow)
        if e.z>=-21 and not jammed then
            e.fire-=dt*slow
            if e.fire<=0 then
                e.fire=e.interval
                if #s.bullets<100 then
                    s.serial+=1
                    local decoy=active(s,"decoy")
                    local tx=decoy and 8 or 0
                    local dx,dz=tx-e.x,12-e.z
                    local mag=math.sqrt(dx*dx+dz*dz)
                    local kind=(e.kind=="gunship" or (e.kind=="boss" and rand(s)<.4)) and "ordnance" or "chaff"
                    local speed=kind=="ordnance" and 11 or 15
                    table.insert(s.bullets,{id=s.serial,kind=kind,x=e.x,z=e.z,vx=dx/mag*speed,vz=dz/mag*speed,damage=e.damage,decoy=decoy})
                end
            end
        end
    end
    if active(s,"guard_drones") then
        s.guardFire-=dt
        if s.guardFire<=0 then
            s.guardFire=.45
            clearBullets(s,function(b) return b.kind~="ordnance" and nearShip(b,8) end,s.guardCount)
        end
    end
    for i=#s.bullets,1,-1 do
        local b=s.bullets[i]
        b.x+=b.vx*dt*bulletSlow; b.z+=b.vz*dt*bulletSlow
        if b.z>=11.5 then
            table.remove(s.bullets,i)
            if not b.decoy then hurt(s,b.damage,b.kind or "chaff") end
            if s.phase=="ended" then return end
        end
    end
    if s.boss then
        if s.beam>0 then
            s.beam-=dt*slow
            if s.beam<=0 then
                s.beam=0; s.beamIn=8; s.beamEvent+=1; s.lastBeam="fired"
                if s.guard>0 and ((s.abilityRanks.aegis or 0)>=5 or s.consumed.aegis) then damage(toughest(s),37) end
                hurt(s,37,"beam")
                if s.phase=="ended" then return end
            end
        elseif not jammed then
            s.beamIn-=dt*slow
            if s.beamIn<=0 then s.beam=2.6 end
        end
    end
    if active(s,"wing_drones") then
        s.escortFire-=dt
        if s.escortFire<=0 then
            s.escortFire=.65
            for i=1,s.escortCount do
                friendly(s,"drone",(i-(s.escortCount+1)/2)*2.4,12,nearest(s,0,12),s.escortDamage)
            end
        end
    end
    stepFriendly(s,dt)
    local gunRate=(active(s,"overdrive") and 2.15 or 1)*(1+.09*rankOf(s,"autoloader"))
    s.fire-=dt*gunRate
    if s.fire<=0 and #s.enemies>0 then
        local target=nearest(s,0,12)
        if target then
            local rank=s.weaponRanks.pulse
            local barrels=1+(rank>=5 and 1 or 0)+(rank>=10 and 1 or 0)
            local power=s.damage*(1+.09*(rank-1))*(rank>=10 and 1.2 or 1)*gunPower(s,"pulse")
            for i=1,barrels do
                target=nearest(s,0,12)
                if target then
                    damage(target,power*(barrels==1 and 1 or .72))
                    recordWeapon(s,"pulse",(i-(barrels+1)/2)*.8,11,target.x,target.z)
                end
            end
            s.shotId+=1; s.shotX=target and target.x or s.shotX; s.shotZ=target and target.z or s.shotZ
        end
        s.fire=s.interval
    end
    for _,id in ipairs({"seeker","arc","lance"}) do
        local rank=s.weaponRanks[id]
        if rank then
            s.weaponTimers[id]-=dt*gunRate*(id=="arc" and s.linkFlags.arc_feed and 1.15 or 1)
            if s.weaponTimers[id]<=0 and nearest(s,0,12) then
                fireWeapon(s,id,rank)
            end
        end
    end
    collect(s)
    if s.phase=="combat" and s.t>=150 then finish(s,false,"Retreat: time limit") end
end
function Run.snapshot(s)
    local enemies,bullets,shots,mines={},{},{},{}
    for _,e in ipairs(s.enemies) do table.insert(enemies,{id=e.id,kind=e.kind,x=e.x,z=e.z,hp=e.hp,maxHp=e.maxHp}) end
    for _,b in ipairs(s.bullets) do table.insert(bullets,{id=b.id,kind=b.kind or "chaff",x=b.x,z=b.z}) end
    for _,b in ipairs(s.friendly) do table.insert(shots,{id=b.id,kind=b.kind,x=b.x,z=b.z}) end
    for _,m in ipairs(s.mines) do table.insert(mines,{id=m.id,x=m.x,z=m.z,fuse=m.fuse}) end
    return {phase=s.phase,t=s.t,kills=s.kills,level=s.level,xp=s.xp,need=s.need,hull=s.hull,maxHull=s.maxHull,shield=s.shield,maxShield=s.maxShield,
        aegis=s.aegis,nova=s.nova,guard=s.guard,beam=s.beam,boss=s.boss,enemies=enemies,bullets=bullets,friendly=shots,mines=mines,offers=table.clone(s.offers),
        slots=table.clone(s.slots),abilityRanks=table.clone(s.abilityRanks),cooldowns=table.clone(s.cooldowns),effects=table.clone(s.effects),
        weaponRanks=table.clone(s.weaponRanks),systemRanks=table.clone(s.ranks),weaponEvents=table.clone(s.weaponEvents),synergies=table.clone(s.synergyFlags),links=table.clone(s.linkFlags),
        escortCount=active(s,"wing_drones") and s.escortCount or 0,guardCount=active(s,"guard_drones") and s.guardCount or 0,salvageCores=s.salvageCores,
        shotId=s.shotId,shotX=s.shotX,shotZ=s.shotZ,castId=s.castId,lastCast=s.lastCast,castX=s.castX,castZ=s.castZ,
        hitId=s.hitId,lastHit=s.lastHit,beamEvent=s.beamEvent,lastBeam=s.lastBeam,cores=s.cores,win=s.win,reason=s.reason}
end
return Run
