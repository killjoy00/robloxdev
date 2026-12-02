-- Pure deterministic combat simulation. No Roblox APIs; usable in Luau CLI tests.
local Run = {}
Run.Upgrades = {
    {id="damage", name="Pulse amplifier", description="+6 automatic weapon damage"},
    {id="rate", name="Rapid fire", description="Fire 14% faster"},
    {id="hull", name="Hull plating", description="+20 max hull and heal 20"},
    {id="shield", name="Shield reserve", description="+18 max shield and restore 18"},
    {id="nova", name="Nova reactor", description="+18 Nova damage"},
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
function Run.cost(rank)
    return 15+rank*12
end
function Run.new(seed,hangar)
    hangar=hangar or {}
    local h=100+12*(hangar.hull or 0)
    local sh=44+8*(hangar.shield or 0)
    return {rng=math.floor(seed)%2147483646+1,phase="combat",t=0,serial=0,kills=0,level=1,xp=0,need=3,hull=h,maxHull=h,shield=sh,maxShield=sh,
        damage=12+2*(hangar.damage or 0),interval=.48,fire=.15,novaDamage=35,aegis=0,nova=0,guard=0,regen=0,spawnIn=.1,openerIndex=1,boss=false,
        enemies={},bullets={},offers={},ranks={},shotId=0,shotX=0,shotZ=0,castId=0,lastCast="",hitId=0,lastHit="",beam=0,beamIn=7,cores=0,reason=""}
end
local function finish(s,win,reason)
    s.phase="ended"
    s.win=win
    s.reason=reason
    s.cores=math.floor(s.kills/2)+math.floor(s.t/15)+(win and 24 or 5)
    s.bullets={}
    s.beam=0
    s.guard=0
end
local function hurt(s,d)
    s.hitId+=1
    if s.guard>0 then s.lastHit="blocked"; return end
    s.regen=4
    local absorbed=math.min(s.shield,d)
    s.shield-=absorbed
    s.lastHit=absorbed<d and "hull" or "shield"
    s.hull=math.max(0,s.hull-(d-absorbed))
    if s.hull<=0 then finish(s,false,"Ship destroyed") end
end
local function collect(s)
    local deadBoss=false
    for i=#s.enemies,1,-1 do
        local e=s.enemies[i]
        if e.hp<=0 then
            table.remove(s.enemies,i)
            s.kills+=1
            s.xp+=e.kind=="gunship" and 2 or 1
            if e.kind=="boss" then deadBoss=true end
        end
    end
    if deadBoss then finish(s,true,"Harvester defeated") return end
    if s.phase=="combat" and s.xp>=s.need then
        s.xp-=s.need
        s.level+=1
        s.need=math.min(8,s.need+1)
        s.offers={}
        local pool={}
        for _,u in ipairs(Run.Upgrades) do
            if u.id=="repair" or (s.ranks[u.id] or 0)<5 then table.insert(pool,u.id) end
        end
        for _=1,math.min(3,#pool) do
            local idx=math.floor(rand(s)*#pool)+1
            table.insert(s.offers,table.remove(pool,idx))
        end
        s.phase="draft"
    end
end
function Run.choose(s,id)
    if s.phase~="draft" or not table.find(s.offers,id) then return false end
    s.ranks[id]=(s.ranks[id] or 0)+1
    if id=="damage" then s.damage+=6
    elseif id=="rate" then s.interval=math.max(.19,s.interval*.86)
    elseif id=="hull" then s.maxHull+=20; s.hull+=20
    elseif id=="shield" then s.maxShield+=18; s.shield+=18
    elseif id=="nova" then s.novaDamage+=18
    elseif id=="repair" then s.hull=math.min(s.maxHull,s.hull+45); s.shield=math.min(s.maxShield,s.shield+20) end
    s.offers={}
    s.phase="combat"
    collect(s)
    return true
end
function Run.cast(s,id)
    if s.phase~="combat" then return false end
    if id=="aegis" and s.aegis<=0 then
        s.aegis=14; s.guard=3; s.castId+=1; s.lastCast=id
        return true
    elseif id=="nova" and s.nova<=0 then
        s.nova=21; s.castId+=1; s.lastCast=id
        for _,e in ipairs(s.enemies) do e.hp-=s.novaDamage end
        collect(s)
        return true
    end
    return false
end
function Run.step(s,dt)
    if s.phase~="combat" then return end
    s.t+=dt
    s.guard=math.max(0,s.guard-dt)
    s.aegis=math.max(0,s.aegis-dt)
    s.nova=math.max(0,s.nova-dt)
    s.regen=math.max(0,s.regen-dt)
    if s.regen<=0 then s.shield=math.min(s.maxShield,s.shield+dt*3) end
    if s.t>=55 and not s.boss then
        s.boss=true
        spawn(s,"boss",0)
    elseif not s.boss and s.t<24 then
        local wave=opener[s.openerIndex]
        while wave and s.t>=wave.t and #s.enemies+#wave.ships<=14 do
            for _,spec in ipairs(wave.ships) do spawn(s,spec[1],spec[2]) end
            s.openerIndex+=1
            wave=opener[s.openerIndex]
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
        e.z=math.min(e.kind=="boss" and -14 or 1,e.z+dt*e.speed*2.7)
        if e.z>=-21 then
            e.fire-=dt
            if e.fire<=0 then
                e.fire=e.interval
                if #s.bullets<100 then
                    s.serial+=1
                    local dx,dz=-e.x,12-e.z
                    local mag=math.sqrt(dx*dx+dz*dz)
                    table.insert(s.bullets,{id=s.serial,x=e.x,z=e.z,vx=dx/mag*15,vz=dz/mag*15,damage=e.damage})
                end
            end
        end
    end
    for i=#s.bullets,1,-1 do
        local b=s.bullets[i]
        b.x+=b.vx*dt; b.z+=b.vz*dt
        if b.z>=11.5 then
            table.remove(s.bullets,i)
            hurt(s,b.damage)
            if s.phase=="ended" then return end
        end
    end
    if s.boss then
        if s.beam>0 then
            s.beam-=dt
            if s.beam<=0 then
                s.beam=0; s.beamIn=8; hurt(s,37)
                if s.phase=="ended" then return end
            end
        else
            s.beamIn-=dt
            if s.beamIn<=0 then s.beam=2.6 end
        end
    end
    s.fire-=dt
    if s.fire<=0 and #s.enemies>0 then
        local target=s.enemies[1]
        for _,e in ipairs(s.enemies) do if e.z>target.z then target=e end end
        target.hp-=s.damage
        s.shotId+=1; s.shotX=target.x; s.shotZ=target.z
        s.fire=s.interval
        collect(s)
    end
    if s.phase=="combat" and s.t>=150 then finish(s,false,"Retreat: time limit") end
end
function Run.snapshot(s)
    local enemies,bullets={},{}
    for _,e in ipairs(s.enemies) do
        table.insert(enemies,{id=e.id,kind=e.kind,x=e.x,z=e.z,hp=e.hp,maxHp=e.maxHp})
    end
    for _,b in ipairs(s.bullets) do table.insert(bullets,{id=b.id,x=b.x,z=b.z}) end
    return {phase=s.phase,t=s.t,kills=s.kills,level=s.level,xp=s.xp,need=s.need,hull=s.hull,maxHull=s.maxHull,shield=s.shield,maxShield=s.maxShield,
        aegis=s.aegis,nova=s.nova,guard=s.guard,beam=s.beam,boss=s.boss,enemies=enemies,bullets=bullets,offers=table.clone(s.offers),
        shotId=s.shotId,shotX=s.shotX,shotZ=s.shotZ,castId=s.castId,lastCast=s.lastCast,hitId=s.hitId,lastHit=s.lastHit,cores=s.cores,win=s.win,reason=s.reason}
end
return Run
