-- Roblox-scale choreography inspired by the native 1.5 campaign.
-- Phase thresholds depend on damage + destroyed components, never a wait timer.
local Endless=if script then require(script.Parent.Endless) else require("./Endless")
local B={}
local function core(s)
    for _,e in ipairs(s.enemies) do
        if e.hp>0 and (e.kind=="boss" or e.kind=="boss2" or e.kind=="boss3" or e.kind=="boss4") then return e end
    end
    return nil
end
function B.parts(s,parent)
    local list={}
    for _,e in ipairs(s.enemies) do
        if e.kind=="module" and e.parent==parent.id and e.hp>0 then table.insert(list,e) end
    end
    table.sort(list,function(a,b) return a.id<b.id end)
    return list
end
function B.target(s)
    if not s.director.enabled or not s.boss then return nil end
    local c=core(s)
    if not c then return nil end
    for _,e in ipairs(B.parts(s,c)) do if (e.entryUntil or 0)<=s.t then return e end end
    return nil
end
function B.floor(s,c)
    if not s.director.enabled or not c then return 0 end
    local phase=s.bossPhase
    if Endless.on(s) and (s.bossGate or phase<3) then return c.maxHp*Endless.Floors[phase] end
    if c.kind~="boss3" and c.kind~="boss4" then return 0 end
    if phase==1 then return c.maxHp*.65 end
    if phase==2 then return c.maxHp*(c.kind=="boss3" and .30 or .35) end
    if c.kind=="boss3" and #B.parts(s,c)>0 then return c.maxHp*.06 end
    return 0
end
function B.protection(s,c)
    if not s.director.enabled then return 1 end
    local count=#B.parts(s,c)
    if c.kind=="boss2" then return count>=2 and .55 or (count==1 and .78 or 1) end
    if c.kind=="boss3" then return count>=2 and .70 or (count==1 and .85 or 1) end
    if c.kind=="boss4" then return count>=2 and .40 or (count==1 and .70 or 1) end
    return 1
end
function B.reset(s)
    s.bossPhase=1; s.bossCue=""; s.bossAttack=0; s.bossAttackIn=2.2
    s.bossBeamDamage=0; s.bossEmitters={}; s.bossSurge=false; s.bossCoolingUntil=0; s.bossBayIn=3
    s.bossGate=Endless.on(s) or nil; s.bossGateFor=0; s.bossOpeners=1; s.bossSpecial=nil
end
function B.moduleDestroyed(s,e)
    if s.director.enabled and s.boss and s.world==3 and e.kind=="module" then
        s.bossCoolingUntil=s.t+2.5; s.bossCue="Vent down! It can't attack for a moment"
    end
end
function B.advance(s,spawnPart)
    if not s.director.enabled or not s.boss then return false end
    local c=core(s)
    local ascendant=Endless.on(s)
    if not c or (s.world~=3 and s.world~=4 and not ascendant) or s.bossPhase>=3 or s.world>=3 and #B.parts(s,c)>0 then return false end
    if s.bossGate then return false end
    local floor=ascendant and c.maxHp*Endless.Floors[s.bossPhase] or B.floor(s,c)
    if c.hp>floor+.00001 then return false end
    s.bossPhase+=1
    if ascendant then
        -- Phase two leads with a beam. Each phase must finish its own special.
        s.bossGate=true; s.bossGateFor=0; s.bossOpeners=s.bossPhase==2 and 1 or 0; s.bossSpecial=nil
        if s.bossPhase==2 then s.bossAttack=2 end
    end
    if s.world<3 then s.bossCue="It attacks faster now"; s.bossSurge=true; return true end
    if s.bossPhase==2 then
        spawnPart(c,-5.8,1); spawnPart(c,5.8,2)
    elseif s.world==3 then spawnPart(c,0,3) end
    s.bossCue=s.bossPhase==3 and (s.world==4 and "It attacks faster now" or "One last vent to break") or "It has new parts to break"
    s.bossSurge=true
    return true
end
function B.beamDamage(s)
    local c=core(s)
    if not c or #s.bossEmitters==0 then return 0 end
    local n=0
    for _,id in ipairs(s.bossEmitters) do
        for _,e in ipairs(s.enemies) do if e.id==id and e.hp>0 then n+=1; break end end
    end
    return s.bossBeamDamage*n/#s.bossEmitters
end
local function fan(e,kind,status,n,damage,emit)
    for i=1,n do emit(e,kind,status,e.x,damage,(i-(n+1)/2)*.13) end
end
function B.step(s,dt,slow,jammed,stage,emit,spawn,hurt,cancel,reflect)
    local c=core(s)
    if not c or c.z< -21 then return end
    if s.bossGate then
        -- Jamming can hold a boss still forever, so a phase always ends in time.
        s.bossGateFor+=dt
        if s.bossGateFor>=Endless.GateLimit then s.bossGate=nil;s.bossSpecial=nil end
    end
    local parts=B.parts(s,c)
    local heat=s.world==3 and (c.hp/c.maxHp<=.10 and 1.40 or (c.hp/c.maxHp<=.30 and 1.25 or (c.hp/c.maxHp<=.65 and 1.10 or 1))) or 1
    local status=s.world==2 and "ion" or (s.world==3 and "heat" or (s.world==4 and "gravity" or nil))
    if s.beam>0 then
        local d=B.beamDamage(s)
        if d<=0 then cancel(s); s.bossCue="You broke the beam!"
        else
            s.beam-=dt*slow
            if s.beam<=0 then
                s.beam=0; s.bossEmitters={}; s.bossBeamDamage=0
                s.beamEvent+=1; s.lastBeam="fired"
                reflect(c)
                hurt(s,d,"beam",status,true,c.kind)
            end
        end
        return
    end
    if s.bossSurge then
        s.bossSurge=false
        fan(c,s.world==4 and "void" or "chaff",status,s.world==4 and 9 or 7,5*stage.damage*heat,emit)
        s.bossAttackIn=math.max(s.bossAttackIn,.8)
    end
    if s.world==2 and #parts>0 then
        s.bossBayIn-=dt*slow
        if s.bossBayIn<=0 and not jammed then
            s.bossBayIn=5
            for _,e in ipairs(parts) do
                if #s.enemies<16 then
                    local fighter=spawn(s,"interceptor",e.x,e.z+2,true)
                    if fighter then fighter.noReward=true; fighter.fire=2.6 end
                end
            end
            s.bossCue="Fighters launched. Break the launch bays"
        end
    end
    -- Jamming delays an Ascendant boss, but its special attack always breaks through.
    local breakout=s.bossGate and s.bossGateFor>=Endless.Breakout
    if not breakout and (jammed or (c.jammedUntil or 0)>s.t) or (s.world==3 and s.bossCoolingUntil>s.t) then return end
    if s.bossSpecial then
        local list=Endless.Specials[s.world][s.bossPhase];local special=s.bossSpecial
        special.t+=dt*slow
        while special.n<#list and list[special.n+1].t<=special.t do
            special.n+=1;local v=list[special.n]
            emit({kind=c.kind,x=v.x,z=v.z},v.kind,v.status,c.x*(s.world==4 and 1 or 0)+v.x,v.damage*stage.damage,v.angle)
        end
        -- The gate opens once the last shots have had time to land.
        if special.n>=#list and special.t>=list[#list].t+1.2 then s.bossSpecial=nil;s.bossGate=nil;s.bossCue="Now! It can't defend itself";s.bossAttackIn=2 end
        return
    end
    if breakout then s.bossOpeners=0;s.bossAttackIn=0 end
    s.bossAttackIn-=dt*slow
    if s.bossAttackIn>0 then return end
    if s.bossGate then
        if s.bossOpeners<=0 then s.bossSpecial={t=-.9,n=0};s.bossCue=Endless.Cues[s.world];return end
        s.bossOpeners-=1
    end
    local attacks=s.world==4 and s.bossPhase==3 and 4 or 3
    local index=s.bossAttack%attacks
    s.bossAttack+=1
    s.bossAttackIn=s.world==1 and 2.4 or (s.world==4 and s.bossPhase==3 and 1.8 or 2.6)
    if Endless.on(s) then s.bossAttackIn=({2.2,1.9,1.6})[s.bossPhase] end
    if index==attacks-1 then
        s.bossEmitters={}
        if s.world==4 and #parts>0 then
            for _,e in ipairs(parts) do table.insert(s.bossEmitters,e.id) end
        else table.insert(s.bossEmitters,c.id) end
        s.bossBeamDamage=37*stage.damage*heat
        s.beam=1.8; s.bossAttackIn+=1.2
        s.bossCue="Beam charging"
    elseif s.world==1 and index==0 or s.world==2 and index==0 or s.world==4 and index==2 then
        local count=s.world==2 and (1+#parts) or (s.world==4 and 3 or 2)
        fan(c,"ordnance",status,count,12*stage.damage,emit)
        s.bossCue="Missiles incoming"
    elseif s.world==3 then
        fan(c,index==0 and "slag" or "chaff","heat",index==0 and 3 or 7,(index==0 and 12 or 5)*stage.damage*heat,emit)
        s.bossCue=index==0 and "Slag bombs incoming" or "Heat shots incoming"
    elseif s.world==4 then
        local gravity=index==0
        if #parts==1 then gravity=parts[1].offset<0 end
        fan(c,gravity and "chaff" or "void",gravity and "gravity" or nil,s.bossPhase==3 and 15 or (#parts==1 and 11 or 13),5*stage.damage,emit)
        s.bossCue=gravity and "Gravity shots incoming" or "Void shots cut through shields"
    else
        fan(c,"chaff",status,s.world==1 and 11 or 7,5*stage.damage,emit)
        s.bossCue=s.world==1 and "Gunfire incoming" or "Ion shots stop your shield recharging"
    end
end
return B
