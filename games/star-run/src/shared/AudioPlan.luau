-- Pure, deterministic audio event routing. Presentation only.
local A={}
A.Keys={"cruise","boss","pulse","seeker","explosion","shield","nova","impact","warning","card"}
A.Priority={weapon=1,destruction=2,ui=3,cast=4,alert=5,result=6}
local casts={
    aegis={"shield",1},deflector={"shield",.82},barrier={"shield",.70},capacitor={"shield",1.35},mend={"shield",1.55},
    nova={"nova",1},overload={"nova",1.3},emp={"nova",1.5},jammer={"pulse",.64},chrono={"shield",.62},
    barrage={"seeker",.67},strike={"nova",1.2},prism={"pulse",1.65},focus={"shield",1.16},siphon={"nova",1.65},
    overdrive={"seeker",1.3},reboot={"card",1.1},salvage={"card",.88},flak={"explosion",1.55},
    wing_drones={"seeker",1.65},guard_drones={"shield",1.28},decoy={"pulse",.84},ion_mine={"explosion",.75},
    nova_aegis={"nova",.85},shieldstorm={"shield",.72},railstorm={"nova",1.12},stasis_lock={"shield",.55},
    repair_matrix={"shield",1.45},missile_grid={"seeker",.58},scrap_converter={"card",.78},prism_focus={"pulse",1.5},
    reflective_wall={"shield",.92},ghost_signal={"pulse",.55},reactor_surge={"nova",.72},storm_carrier={"seeker",.73},
}
function A.new()
    return {last=nil,weapon=0,ready={},clock=0,lastLow=-100}
end
function A.mix(r)
    if not r then return .24,0 end
    if r.phase=="ended" then return .12,0 end
    local urgent=(r.beam or 0)>0
    local intense=r.boss or r.phase=="rivalIntro" or (r.rival and not r.rivalOutcome and r.rivalBeam)
    local gain=r.phase=="combat" and .58 or .27
    if urgent then gain*=.42 end
    if intense then return 0,gain end
    return gain,0
end
function A.events(state,r,now)
    local out={}
    local function cue(key,group,gain,pitch)
        table.insert(out,{key=key,group=group,gain=gain,pitch=pitch or 1,priority=A.Priority[group]})
    end
    local old=state.last
    state.last=r
    if not r then state.weapon=0; state.ready={}; state.lastLow=-100; return out end
    if not old or r.t<old.t then
        state.weapon=0; state.ready={}; state.lastLow=-100
        for _,e in ipairs(r.weaponEvents or {}) do state.weapon=math.max(state.weapon,e.id) end
        cue("card","result",.57,.86)
        return out
    end
    if r.world~=old.world then
        state.ready={}
        cue("card","result",.62,1.1)
    end
    local priorPhase=old.phase
    if r.phase~=priorPhase then
        if r.phase=="ended" then
            cue(r.win and "card" or "nova","result",.8,r.win and 1.18 or .58)
        elseif r.phase=="intermission" or r.phase=="rivalVictory" then
            cue("explosion","result",.75,.58); cue("card","result",.62,1.08)
        elseif r.phase=="draft" or r.phase=="evolution" or r.phase=="merchant" or r.phase=="fusionSwap" or r.phase=="fusionChoice" then
            cue("card","ui",.55,r.phase=="merchant" and .73 or 1.10)
        elseif r.phase=="rivalIntro" then
            cue("warning","alert",.86,.72)
        elseif r.phase=="combat" and priorPhase~="merchant" then cue("card","ui",.32,1.24) end
    end
    if r.boss and not old.boss and r.world==old.world then cue("warning","alert",.9,.76) end
    if (r.beam or 0)>0 and (old.beam or 0)<=0 then cue("warning","alert",.96,1.08) end
    if r.beamEvent~=old.beamEvent then
        cue(r.lastBeam=="fired" and "nova" or "shield","alert",r.lastBeam=="fired" and .92 or .65,r.lastBeam=="fired" and .65 or 1.28)
    end
    if (r.shieldBreakId or 0)>(old.shieldBreakId or 0) then
        cue("impact","alert",.88,.96)
    elseif r.hitId~=old.hitId then
        if r.lastHit=="blocked" then cue("shield","destruction",.25,1.45)
        elseif r.lastHit=="hull" then cue("impact","alert",.52,.72)
        else cue("impact","destruction",.24,1.38) end
    end
    if r.castId~=old.castId and (r.castId or 0)>0 then
        local c=casts[r.lastCast] or {"nova",.9}
        cue(c[1],"cast",.74,c[2])
    end
    if (r.destroyId or 0)>(old.destroyId or 0) and r.phase~="intermission" and r.phase~="ended" and r.phase~="rivalVictory" then
        cue("explosion","destruction",r.lastDestroy=="heavy" and .62 or .38,r.lastDestroy=="heavy" and .78 or 1.2)
    end
    if (r.friendlyFireId or 0)>(old.friendlyFireId or 0) then
        local missile=r.lastFriendlyFire=="seeker" or r.lastFriendlyFire=="rocket" or r.lastFriendlyFire=="captured_missile"
        cue(missile and "seeker" or "pulse","weapon",missile and .38 or .22,missile and 1 or 1.5)
    end
    local heard={}
    for _,e in ipairs(r.weaponEvents or {}) do
        if e.id>state.weapon then
            local key=e.kind
            if e.kind=="arc" or e.kind=="storm" then key="arc" end
            if not heard[key] then
                heard[key]=true
                if key=="pulse" then cue("pulse","weapon",.31,1)
                elseif key=="arc" then cue("pulse","weapon",.32,1.55)
                elseif key=="lance" or key=="prism_engine" then cue("seeker","weapon",.45,.75)
                elseif key=="execution" or key=="fortress" then cue("nova","weapon",.40,1.45) end
            end
            state.weapon=math.max(state.weapon,e.id)
        end
    end
    if r.engineSerial~=old.engineSerial and (r.engineSerial or 0)>0 then
        cue(r.lastEngine=="hijacker" and "shield" or "card","cast",.43,r.engineOnline and 1.34 or .87)
    end
    if r.arsenalProc~=old.arsenalProc and (r.arsenalProc or 0)>0 then cue("card","ui",.3,1.45) end
    if r.phase=="combat" then
        for _,id in ipairs(r.slots or {}) do
            if old.cooldowns and old.cooldowns[id] and old.cooldowns[id]>.05 and (r.cooldowns[id] or 0)<=0 then
                cue("shield","ui",.27,1.7); break
            end
        end
        if r.maxHull and r.hull/r.maxHull<.3 and now-state.lastLow>=4 then
            state.lastLow=now; cue("warning","alert",.64,.62)
        end
    end
    -- Highest priority first: warnings and casts precede automatic gun chatter.
    table.sort(out,function(x,y) return x.priority>y.priority end)
    return out
end
return A
