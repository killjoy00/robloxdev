-- Compressed adaptation of StarRun's adaptive wave clock, scout screens,
-- pressure wings and grouped attacks. No extra rewards for director ships.
local P={}
function P.new(enabled)
    return {enabled=enabled==true,wave=0,slot=0,nextPressure=1.5,pressureCount=0,formation=0,flow=1,contacts=0,emptyTime=0,maxEmpty=0,emptyStreak=0,serial=0,last=""}
end
function P.reset(s)
    local d=s.director
    d.wave=0; d.slot=0; d.nextPressure=1.2; d.formation=0; d.flow=1; d.emptyStreak=0
end
function P.count(s)
    local n,visible,pressure=0,0,0
    for _,e in ipairs(s.enemies) do
        if e.hp>0 then
            n+=1
            if e.z>=-23 then visible+=1 end
            if e.pressure then pressure+=1 end
        end
    end
    return n,visible,pressure
end
function P.step(s,dt,spawn)
    local d=s.director
    if not d.enabled then return dt end
    for i=#s.enemies,1,-1 do
        local e=s.enemies[i]
        if e.pressure and e.hp>0 and s.t>=e.expires then table.remove(s.enemies,i) end
    end
    local n,visible,pressure=P.count(s)
    if visible==0 then d.emptyTime+=dt; d.emptyStreak+=dt; d.maxEmpty=math.max(d.maxEmpty,d.emptyStreak) else d.emptyStreak=0 end
    -- Never slow down the schedule to rescue an overwhelmed player.
    local target=s.world==1 and 3.3 or 4.2
    d.flow=s.boss and 1 or (1+.6*math.clamp((target-n)/(target*.65),0,1))
    if s.world==1 and s.worldT<10 then d.flow=1 end
    d.wave+=dt*d.flow
    if s.worldT>=d.nextPressure and not s.boss and s.beam<=0 and n<12 and visible<2 and pressure<2 then
        d.nextPressure=s.worldT+(visible==0 and 1.25 or 2.0)
        local list=s.world==1 and {"scout","interceptor","drone"} or (s.world==2 and {"storm_weaver","interceptor"} or (s.world==3 and {"ember_hunter","drone"} or {"phase_stalker","interceptor"}))
        local count=math.min(2-visible,2-pressure,12-n)
        for i=1,count do
            local kind=list[(s.seed+d.pressureCount+i)%#list+1]
            local x=(i==1 and -1 or 1)* (5+(d.pressureCount%3)*1.4)
            local old=s.rng
            local e=spawn(s,kind,x,-22-i*.45)
            s.rng=old
            if e then
                e.pressure=true; e.xp=0; e.expires=s.t+7.5
                e.maxHp*=s.world==1 and .85 or .55; e.hp=e.maxHp
                e.damage*=.60; e.fire=2.6+i*.35; e.entryUntil=s.t+1.05
                d.pressureCount+=1
            end
        end
        if count>0 then d.serial+=1; d.last="SCOUT SWEEP" end
    end
    return dt*d.flow
end
function P.wave(s,spawn,kind,x,pace)
    local d=s.director
    if not d.enabled then return false end
    d.slot+=1
    -- Group three normal spawn opportunities into one readable formation.
    if d.slot%5~=0 or #s.enemies>10 then return false end
    local list=s.world==1 and {{"drone","gunship","drone"},{"interceptor","sniper","interceptor"},{"rusher","missile_bomber","rusher"}} or (s.world==2 and {{"storm_weaver","ion_frigate","storm_weaver"},{"ion_frigate","disruptor","interceptor"}} or (s.world==3 and {{"ember_hunter","forge_turret","ember_hunter"},{"splitter","slag_bomber","ember_hunter"}} or {{"phase_stalker","void_lancer","phase_stalker"},{"phase_stalker","gravity_sentinel","phase_stalker"}}))
    local group=list[(s.seed+d.formation)%#list+1]
    d.formation+=1; d.serial+=1; d.last="STRIKE WING"
    for i,id in ipairs(group) do
        local e=spawn(s,id,(i-2)*8,-22-(i==2 and .7 or 0))
        if e then e.fire=1.9+i*.25; e.formation=true; e.entryUntil=s.t+.85+i*.12 end
    end
    s.spawnIn=pace*3
    return true
end
return P
