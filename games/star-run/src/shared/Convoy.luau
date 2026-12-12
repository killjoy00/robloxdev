-- Pure same-server convoy roster. Captain authority and wing abilities are server-owned.
local C={}
C.Roles={
    {name="Captain",ability=nil,x=0,z=12},
    {name="Guardian",ability="aegis",cooldown=13,x=-5.4,z=15},
    {name="Striker",ability="barrage",cooldown=11,x=5.4,z=15},
    {name="Medic",ability="mend",cooldown=17,x=0,z=18},
}
function C.join(queue,id)
    if type(id)~="number" or table.find(queue,id) or #queue>=4 then return false end
    table.insert(queue,id);return true
end
function C.leave(queue,id)
    local i=table.find(queue,id);if not i then return false end
    table.remove(queue,i);return true
end
function C.canLaunch(queue,id)
    return #queue>=2 and #queue<=4 and queue[1]==id
end
function C.new(roster)
    if type(roster)~="table" or #roster<2 or #roster>4 then return nil end
    local out,seen={},{}
    for i,member in ipairs(roster) do
        if type(member.id)~="number" or seen[member.id] or type(member.shipId)~="string" then return nil end
        seen[member.id]=true
        local role=C.Roles[i]
        out[i]={id=member.id,shipId=member.shipId,pilotId=member.pilotId,name=member.name or "",paint=member.paint or "standard",identity=member.identity,role=role.name,ability=role.ability,cooldown=0,maxCooldown=role.cooldown or 0,x=role.x,z=role.z,fire=.35*i,active=true,captain=i==1}
    end
    return out
end
function C.member(roster,id)
    for _,m in ipairs(roster or {}) do if m.active and m.id==id then return m end end
    return nil
end
function C.remove(roster,id)
    local m=C.member(roster,id);if not m then return false end
    m.active=false
    if m.captain then
        m.captain=false
        for _,candidate in ipairs(roster) do if candidate.active then
            candidate.captain=true;candidate.role="Captain";candidate.ability=nil;candidate.x=0;candidate.z=12;break
        end end
    end
    return true
end
function C.captain(roster,id)
    local m=C.member(roster,id);return m~=nil and m.captain==true
end
-- The command ship uses the original Run health pipeline; the wings have
-- independent hulls, shields and regeneration. A new commander inherits the
-- shared command build, never the previous commander's health.
C.Perks={weapons="Wing weapons",shield="Reinforced hull",support="Support training"}
C.WeaponOrder={"pulse","seeker","arc","lance"}
C.AbilityOrder={"aegis","barrage","mend"}
C.DraftOrder={"pulse","seeker","arc","lance","aegis","barrage","mend","weapons","shield","support"}
C.DraftNames={pulse="Pulse cannon",seeker="Seeker pods",arc="Arc coil",lance="Prism lance",aegis="Aegis",barrage="Barrage",mend="Mend",weapons="Weapon training",shield="Reinforced hull",support="Support training"}
C.ActiveCooldown={aegis=13,barrage=11,mend=17}
function C.draftRank(m,id)
    if table.find(C.WeaponOrder,id) then return m.weaponRanks[id] or 0,5 end
    if C.ActiveCooldown[id] then return m.abilityRanks[id] or 0,4 end
    if C.Perks[id] then return m.perks[id],4 end
    return nil,nil
end
function C.draft(s,id,key)
    if type(key)~="string" or not table.find(C.DraftOrder,key) then return false end
    if s.phase~="combat" and s.phase~="draft" and s.phase~="intermission" then return false end
    local m=C.member(s.convoy,id)
    if not m or m.captain or m.downed or m.points<=0 then return false end
    local rank,cap=C.draftRank(m,key)
    if not rank or rank>=cap then return false end
    if C.Perks[key] then return C.upgrade(s,id,key) end
    m.points-=1
    if C.ActiveCooldown[key] then
        m.abilityRanks[key]=rank+1
        m.abilityCooldowns[key]=m.abilityCooldowns[key] or 0
    else
        m.weaponRanks[key]=rank+1
        m.weaponTimers[key]=m.weaponTimers[key] or .25
    end
    return true
end
function C.cooldown(m,id)
    return id==m.ability and m.cooldown or (m.abilityCooldowns[id] or 0)
end
function C.setCooldown(m,id,seconds)
    if id==m.ability then m.cooldown=seconds else m.abilityCooldowns[id]=seconds end
end
-- Sector-specific raid mechanics are deterministic, bounded and fail open.
-- An absent role never makes the encounter unwinnable.
C.RaidSpecs={
    {name="HARVESTER / OVERLOAD",role="defense",hint="Use a defensive ability",penalty=12},
    {name="STORM CARRIER / ION SCREEN",role="attack",hint="Use an attack ability",penalty=15},
    {name="CRUCIBLE / THERMAL LOCK",role="support",hint="Use a support ability",penalty=18},
    {name="VOID REGENT / GRAVITY WELL",role="control",hint="Use control or defense",penalty=21},
}
function C.raidTick(s,dt)
    if not s.coopSize or not s.boss or s.phase~="combat" or not C.RaidSpecs[s.world] then s.raid=nil;return 0 end
    local r=s.raid
    if not r or r.world~=s.world then
        r={world=s.world,state="ready",remaining=4,cycle=0,cleared=0,missed=0};s.raid=r
    end
    r.remaining=math.max(0,r.remaining-dt)
    if r.remaining>0 then return 0 end
    if r.state=="ready" then
        r.cycle+=1;r.state="counter";r.remaining=9;return 0
    elseif r.state=="counter" then
        r.missed+=1;r.state="ready";r.remaining=13
        return C.RaidSpecs[s.world].penalty
    else
        r.state="ready";r.remaining=9;return 0
    end
end
function C.raidCast(s,role)
    local r=s.raid
    if not r or r.state~="counter" then return false end
    local spec=C.RaidSpecs[r.world]
    if role~=spec.role and not (spec.role=="control" and role=="defense") then return false end
    r.state="exposed";r.remaining=6;r.cleared+=1
    return true
end
function C.raidDamage(s)
    local r=s.raid
    return r and r.state=="counter" and .64 or r and r.state=="exposed" and 1.24 or 1
end
function C.raidSnapshot(s)
    local r=s.raid
    if not r then return nil end
    local spec=C.RaidSpecs[r.world];local row=table.clone(r);row.name=spec.name;row.hint=spec.hint;return row
end
function C.command(s)
    for _,m in ipairs(s.convoy or {}) do if m.active and m.captain and not m.downed then return m end end
end
function C.sync(s)
    local m=C.command(s)
    if m then m.hull=s.hull;m.shield=s.shield;m.maxHull=s.maxHull;m.maxShield=s.maxShield;m.regen=s.regen;m.guard=s.guard;m.statuses=table.clone(s.statuses) end
end
function C.init(s,Campaign,Meta)
    for _,m in ipairs(s.convoy) do
        local ship=Campaign.Ships[m.shipId]
        m.maxHull=ship.hull+12*s.meta.hull
        m.maxShield=ship.shield+10*s.meta.shield+(m.pilotId=="engineer" and 20 or 0)
        m.hull=m.maxHull;m.shield=m.maxShield;m.regen=0;m.guard=0;m.statuses={};m.downed=false;m.rescues=1
        m.points=0;m.earned=0;m.perks={weapons=0,shield=0,support=0};m.hitId=0;m.lastHit="";m.rescued=0
        m.originalRole=m.role;m.originalAbility=m.ability or "aegis";m.originalCooldown=m.maxCooldown>0 and m.maxCooldown or 13
        m.weaponRanks=table.clone(ship.weapons);m.weaponTimers={pulse=.25,seeker=.8,arc=.5,lance=1}
        m.abilityRanks={[m.originalAbility]=1};m.abilityCooldowns={}
        m.homeX=m.x;m.homeZ=m.z
    end
    C.sync(s)
end
function C.target(s,serial)
    local alive={}
    for _,m in ipairs(s.convoy or {}) do if m.active and not m.downed then table.insert(alive,m) end end
    return #alive>0 and alive[(serial-1)%#alive+1] or nil
end
function C.promote(s)
    for _,m in ipairs(s.convoy) do
        if m.active and not m.downed then
            m.captain=true;m.role="Captain";m.ability=nil;m.x=0;m.z=12
            s.hull=m.hull;s.maxHull=m.maxHull;s.shield=m.shield;s.maxShield=m.maxShield;s.regen=m.regen
            s.guard=m.guard;s.effects={};s.statuses=table.clone(m.statuses);s.paint=m.paint;s.coopEvent=(s.coopEvent or 0)+1;s.coopMessage=m.name.." has command."
            return true
        end
    end
    return false
end
function C.downCommand(s)
    local m=C.command(s);if not m then return false end
    C.sync(s);m.hull=0;m.shield=0;m.downed=true;m.captain=false;m.role=m.originalRole=="Captain" and "Navigator" or m.originalRole
    m.ability=m.originalAbility;m.maxCooldown=m.originalCooldown;m.x=m.homeX==0 and -8.2 or m.homeX;m.z=m.homeZ==12 and 17.5 or m.homeZ
    s.coopEvent=(s.coopEvent or 0)+1;s.coopMessage=m.name.." disabled."
    return C.promote(s)
end
function C.leaveFlight(s,id)
    local m=C.member(s.convoy,id)
    if not m then return false,false end
    local captain=m.captain
    if s.phase=="ended" then m.active=false;return true,true end
    if captain then C.sync(s) end
    m.active=false;m.captain=false
    if captain then return true,C.promote(s) end
    return true,C.command(s)~=nil
end
function C.rejoin(s,id)
    if s.phase=="ended" or not C.command(s) then return false end
    for _,m in ipairs(s.convoy or {}) do
        if m.id==id and not m.active then
            m.active=true;m.captain=false
            m.role=m.originalRole=="Captain" and "Navigator" or m.originalRole
            m.ability=m.originalAbility;m.maxCooldown=m.originalCooldown
            m.x=m.homeX==0 and -8.2 or m.homeX;m.z=m.homeZ==12 and 17.5 or m.homeZ
            s.coopEvent=(s.coopEvent or 0)+1;s.coopMessage=m.name.." rejoined the convoy."
            return true
        end
    end
    return false
end
function C.hit(s,m,d,kind,status)
    if not m or not m.active or m.downed or m.captain then return 0,0 end
    m.hitId+=1
    if m.guard>0 then m.lastHit="blocked";return 0,0 end
    if m.shipId=="bulwark" and kind=="beam" then d*=.5 end
    d*=1-.05*m.perks.shield
    local bypass=kind=="void" and d*.35 or 0
    local absorbed=math.min(m.shield,d-bypass)
    local oldShield=m.shield
    m.shield-=absorbed;m.regen=4
    if oldShield>0 and m.shield<=0 then m.shieldBreakId=(m.shieldBreakId or 0)+1 end
    local lost=math.min(m.hull,d-absorbed);m.hull-=lost
    m.lastHit=lost>0 and "hull" or "shield"
    if s.world>1 and status then m.statuses[status]=math.max(m.statuses[status] or 0,status=="corrosion" and 5 or 4) end
    if m.hull<=0 then
        m.hull=0;m.shield=0;m.downed=true;m.lastHit="disabled"
        s.coopEvent=(s.coopEvent or 0)+1;s.coopMessage=m.name.." disabled. Rescue available."
    end
    return lost,absorbed
end
function C.rescue(s,id,target)
    if s.phase~="combat" or type(target)~="number" then return false end
    local m=C.member(s.convoy,id);local ally=C.member(s.convoy,target)
    if not m or m.downed or m.rescues<=0 or not ally or not ally.downed or m==ally then return false end
    m.rescues-=1;m.rescued+=1;ally.downed=false;ally.hull=ally.maxHull*.35;ally.shield=ally.maxShield*.15;ally.guard=2;ally.regen=3;ally.statuses={}
    s.coopEvent=(s.coopEvent or 0)+1;s.coopMessage=ally.name.." rescued by "..m.name.."."
    return true
end
function C.upgrade(s,id,perk)
    if s.phase~="combat" and s.phase~="draft" and s.phase~="intermission" then return false end
    local m=C.member(s.convoy,id)
    if not m or m.downed or m.captain or not C.Perks[perk] or m.points<=0 or m.perks[perk]>=4 then return false end
    m.points-=1;m.perks[perk]+=1
    if perk=="shield" then m.maxHull+=12;m.hull+=12;m.maxShield+=8;m.shield+=8 end
    return true
end
function C.tick(s,dt)
    local corrosion=0
    for _,m in ipairs(s.convoy) do
        if m.active and not m.downed and not m.captain then
            local earned=math.min(8,math.floor((s.earnedLevel or s.level)/3))
            if earned>m.earned then m.points+=earned-m.earned;m.earned=earned end
            local decay=dt*((m.statuses.disrupt or 0)>0 and .45 or 1)
            m.cooldown=math.max(0,m.cooldown-decay)
            for id,v in pairs(m.abilityCooldowns) do m.abilityCooldowns[id]=math.max(0,v-decay) end
            m.guard=math.max(0,m.guard-dt);m.regen=math.max(0,m.regen-dt)
            for key,v in pairs(m.statuses) do m.statuses[key]=math.max(0,v-dt) end
            if (m.statuses.corrosion or 0)>0 and m.guard<=0 then
                local lost=math.min(m.hull,dt*2.8);m.hull-=lost;corrosion+=lost
                if m.hull<=0 then m.hull=0;m.shield=0;m.downed=true;m.hitId+=1;m.lastHit="disabled";s.coopEvent=(s.coopEvent or 0)+1;s.coopMessage=m.name.." disabled by corrosion. Rescue available." end
            end
            if not m.downed then
                if m.regen<=0 and (m.statuses.ion or 0)<=0 then m.shield=math.min(m.maxShield,m.shield+dt*(3+.6*m.perks.shield)) end
                if m.shipId=="haven" then m.hull=math.min(m.maxHull,m.hull+dt*.25) end
            end
        end
    end
    return corrosion
end
function C.warp(s)
    for _,m in ipairs(s.convoy) do
        if m.active and not m.downed and not m.captain then
            m.hull=math.min(m.maxHull,m.hull+m.maxHull*.30);m.shield=m.maxShield;m.regen=0;m.statuses={}
        end
    end
end
function C.snapshot(s)
    C.sync(s)
    local list={}
    for _,m in ipairs(s.convoy or {}) do local row=table.clone(m);row.perks=table.clone(m.perks);row.statuses=table.clone(m.statuses);row.weaponRanks=table.clone(m.weaponRanks);row.weaponTimers=table.clone(m.weaponTimers);row.abilityRanks=table.clone(m.abilityRanks);row.abilityCooldowns=table.clone(m.abilityCooldowns);table.insert(list,row) end
    return list
end
function C.reward(s)
    -- No early-failure farming, no solo or Daily credit. Fixed team payout.
    return math.max(0,15*(s.stageClears or 0)+(s.win and 20 or 0))
end
return C
