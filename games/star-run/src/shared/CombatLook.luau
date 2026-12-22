-- Pure combat visual language: hostile objects never share friendly projectile hues.
-- Geometry is cosmetic only; authoritative collision and flight timing remain in Run.
local L={}
local hostile={
    chaff={size={.29,.28,.92},color={255,104,126},shape="round"},
    ordnance={size={.54,.40,1.65},color={255,188,73},shape="solid"},
    mine={size={.80,.45,.80},color={255,188,73},shape="round"},
    slag={size={.57,.40,1.45},color={255,147,65},shape="solid"},
    void={size={.40,.32,1.15},color={246,102,223},shape="round"},
}
local status={
    ion={255,145,194},corrosion={255,198,81},disrupt={239,121,231},heat={255,133,76},gravity={239,121,231},
}
function L.projectile(kind,affiliation,condition,contrast)
    if affiliation=="enemy" then
        local spec=hostile[kind] or hostile.chaff
        local heavy=kind=="ordnance" or kind=="mine" or kind=="slag"
        return {size=spec.size,color=contrast and (heavy and {255,235,55} or {255,92,220}) or (status[condition] or spec.color),shape=spec.shape,heavy=heavy}
    end
    local missile=kind=="rocket" or kind=="seeker" or kind=="seeker_shard" or kind=="captured_missile"
    local ally=kind=="captured" or kind=="captured_missile" or kind=="salvage_sortie"
    local special=kind=="turret" or kind=="ace"
    return {size=missile and {.36,.30,1.46} or {.24,.22,.95},color=ally and {100,255,185} or special and {153,186,255} or missile and {122,226,255} or {76,226,255},shape=missile and "solid" or "round",heavy=missile}
end
L.Styles={
    -- band is the ring thickness; glow is the faint disc inside it.
    light={priority=1,life=.34,radius=3.2,band=.16,glow=0},
    impact={priority=1,life=.26,radius=2.2,band=.20,glow=0},
    cast={priority=1,life=.34,radius=5.2,band=.24,glow=.05},
    blocked={priority=2,life=.44,radius=4.0,band=.34,glow=.10},
    shield={priority=3,life=.68,radius=5.5,band=.40,glow=.10},
    arrival={priority=3,life=.78,radius=7.8,band=.40,glow=.08},
    nova={priority=3,life=.62,radius=25,band=.80,glow=.03},
    phase={priority=4,life=.83,radius=10,band=.50,glow=.02},
    boss={priority=5,life=.90,radius=10,band=.36,glow=0},
}
function L.slot(slots,style)
    local spec=assert(L.Styles[style]);local pick
    for i,v in ipairs(slots) do
        if v.left<=0 then return i end
        if v.priority<=spec.priority and (not pick or v.priority<slots[pick].priority or (v.priority==slots[pick].priority and v.left<slots[pick].left)) then pick=i end
    end
    return pick
end
-- Only advertise counters which are actually equipped and valid for this
-- attack. Defensive blocks are distinct from an interrupted beam.
local interruptOrder={"emp","nova","nova_aegis","shieldstorm","stasis_lock","ghost_signal","jammer"}
local interrupt={}
for _,id in ipairs(interruptOrder) do interrupt[id]=true end
local block={aegis=true}
local function ready(r,id)
    return table.find(r.slots or {},id)~=nil and (r.cooldowns[id] or 0)<=0
end
function L.beamCounter(r)
    if (r.guard or 0)>r.beam then return nil,"Shield active / hold" end
    for _,id in ipairs(interruptOrder) do
        if ready(r,id) and (id~="jammer" or r.beam<=1.5) then return id,"interrupt" end
    end
    if ready(r,"aegis") then return "aegis","block" end
    if ready(r,"jammer") then return "jammer","wait" end
    for _,id in ipairs(r.slots or {}) do
        if interrupt[id] or block[id] then return nil,"Counter cooling down" end
    end
    return nil,"No counter ready / destroy emitter"
end
function L.successText(r)
    if r.lastBeam=="cancelled" then
        if r.mode=="archive" then return "Lock broken · core exposed" end
        return "Beam interrupted · shot cancelled"
    end
    if r.blockedBeamDamage then
        return string.format("Beam blocked · %.1f damage prevented",r.blockedBeamDamage)
    end
    return "Beam blocked · no beam damage"
end
function L.counterOutcome(r)
    if r.lastBeam=="cancelled" then return "Beam interrupted",true end
    if r.beamOutcome=="blocked" then return "Beam blocked",true end
    if r.beamOutcome=="shield" then return "Beam hit shields",false end
    if r.beamOutcome=="hull" then return "Beam hit hull",false end
    return nil,false
end
function L.cardPayoff(id,r,catalog)
    if id=="aegis" then return "Blocks heavy hits, including beams" end
    if interrupt[id] then return id=="jammer" and "Interrupts during final 1.5s of charge" or "Interrupts charging beams" end
    if id=="flak" then return "Counters missiles and slag, not beams" end
    if id=="barrier" or id=="deflector" or id=="guard_drones" then return "Small-shot defense, not a beam counter" end
    local rank=(r.weaponRanks or {})[id]
    if rank and rank<5 and math.min(10,rank+3)>=5 then return "Next pick reaches rank 5 / evolution available" end
    if rank and rank<10 and math.min(10,rank+3)>=10 then return "Next pick reaches max rank 10" end
    if catalog.ById[id] and catalog.ById[id].role=="support" then return "Restore or support your build during combat" end
    return nil
end
function L.motion(dx,dz,dt)
    local speed=math.sqrt(dx*dx+dz*dz)/math.max(dt,.016)
    local lateral=math.clamp(dx/math.max(.3,math.abs(dz)+.25),-1,1)
    return math.clamp(lateral*.32,-.32,.32),math.clamp(lateral*.22,-.22,.22),speed
end
return L
