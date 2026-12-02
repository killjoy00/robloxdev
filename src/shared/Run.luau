-- Pure deterministic combat simulation. No Roblox APIs; usable in Luau CLI tests.
local Run = {}
local Catalog=if script then require(script.Parent.Abilities) else require("./Abilities")
Run.Abilities=Catalog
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
local passive={}
for _,u in ipairs(Run.Upgrades) do passive[u.id]=u end
for _,id in ipairs(Catalog.Order) do
    local a=Catalog.ById[id]
    table.insert(Run.Upgrades,{id=id,name=a.name,description=a.description,ability=true})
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
        effects={},repairRate=0,escortDamage=0,escortCount=0,guardCount=0,escortFire=0,guardFire=0,salvageCores=0,salvageWindow=0,
        shotId=0,shotX=0,shotZ=0,castId=0,lastCast="",castX=0,castZ=12,hitId=0,lastHit="",beam=0,beamIn=7,beamEvent=0,lastBeam="",cores=0,reason=""}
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
    s.cores=math.floor(s.kills/2)+math.floor(s.t/15)+(win and 24 or 5)+s.salvageCores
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
    s.regen=4
    local absorbed=math.min(s.shield,d)
    s.shield-=absorbed
    s.lastHit=absorbed<d and "hull" or "shield"
    s.hull=math.max(0,s.hull-(d-absorbed))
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
    local pool,newActives={},{}
    for _,u in ipairs(Run.Upgrades) do
        if u.ability then
            local rank=s.abilityRanks[u.id]
            if rank and rank<10 then table.insert(pool,u.id)
            elseif not rank and #s.slots<4 then table.insert(newActives,u.id) end
        elseif u.id=="repair" or (s.ranks[u.id] or 0)<5 then
            table.insert(pool,u.id)
        end
    end
    s.offers={}
    -- Guarantee an opportunity to learn a new active when a slot is empty.
    if #newActives>0 then
        local idx=math.floor(rand(s)*#newActives)+1
        table.insert(s.offers,table.remove(newActives,idx))
    end
    for _,id in ipairs(newActives) do table.insert(pool,id) end
    while #s.offers<3 and #pool>0 do
        local idx=math.floor(rand(s)*#pool)+1
        table.insert(s.offers,table.remove(pool,idx))
    end
    s.phase="draft"
end
local function collect(s)
    local deadBoss=false
    for i=#s.enemies,1,-1 do
        local e=s.enemies[i]
        if e.hp<=0 then
            table.remove(s.enemies,i)
            s.kills+=1
            s.xp+=e.kind=="gunship" and 2 or 1
            if active(s,"salvage") and s.salvageWindow<20 then
                s.salvageWindow+=2; s.salvageCores+=2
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
    if Catalog.ById[id] then
        local rank=s.abilityRanks[id]
        if rank then
            if rank>=10 then return false end
            s.abilityRanks[id]=math.min(10,rank+3)
        else
            if #s.slots>=4 then return false end
            table.insert(s.slots,id); s.abilityRanks[id]=1; s.cooldowns[id]=0
        end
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
    collect(s)
    return true
end
local function syncStarter(s)
    s.aegis=s.cooldowns.aegis or 0
    s.nova=s.cooldowns.nova or 0
end
function Run.cast(s,id)
    if s.phase~="combat" or type(id)~="string" or not Catalog.ById[id] or not table.find(s.slots,id) then return false end
    local rank=s.abilityRanks[id]
    if not rank or (s.cooldowns[id] or 0)>0 then return false end
    local p=Catalog.power(rank)
    s.cooldowns[id]=Catalog.cooldown(id,rank)
    s.castId+=1; s.lastCast=id; s.castX=0; s.castZ=12
    local target=nearest(s,0,12)
    if id=="aegis" then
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
        timer(s,"mend",4); s.repairRate=(24+3*(rank-1))*p/4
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
        timer(s,"wing_drones",(6+(rank-1)*.35)*p)
        s.escortCount=2+(rank>=5 and 1 or 0)+(rank>=10 and 1 or 0)
        s.escortDamage=4.5*p; s.escortFire=.1
    elseif id=="guard_drones" then
        timer(s,"guard_drones",(6+(rank-1)*.4)*p)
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
            local move=(b.kind=="rocket" and 25 or 34)*dt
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
function Run.step(s,dt)
    if s.phase~="combat" then return end
    s.t+=dt
    s.guard=math.max(0,s.guard-dt)
    for _,id in ipairs(s.slots) do s.cooldowns[id]=math.max(0,s.cooldowns[id]-dt) end
    syncStarter(s)
    for k,v in pairs(s.effects) do s.effects[k]=math.max(0,v-dt) end
    if active(s,"mend") then heal(s,s.repairRate*dt) end
    s.regen=math.max(0,s.regen-dt)
    if s.regen<=0 then shield(s,dt*3) end
    local slow=active(s,"chrono") and .42 or 1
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
        b.x+=b.vx*dt*slow; b.z+=b.vz*dt*slow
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
                if s.guard>0 and s.abilityRanks.aegis>=5 then damage(toughest(s),37) end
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
    s.fire-=dt*(active(s,"overdrive") and 2.15 or 1)
    if s.fire<=0 and #s.enemies>0 then
        local target=nearest(s,0,12)
        if target then
            damage(target,s.damage*(active(s,"focus") and 1.8 or 1))
            s.shotId+=1; s.shotX=target.x; s.shotZ=target.z
        end
        s.fire=s.interval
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
        escortCount=active(s,"wing_drones") and s.escortCount or 0,guardCount=active(s,"guard_drones") and s.guardCount or 0,salvageCores=s.salvageCores,
        shotId=s.shotId,shotX=s.shotX,shotZ=s.shotZ,castId=s.castId,lastCast=s.lastCast,castX=s.castX,castZ=s.castZ,
        hitId=s.hitId,lastHit=s.lastHit,beamEvent=s.beamEvent,lastBeam=s.lastBeam,cores=s.cores,win=s.win,reason=s.reason}
end
return Run
