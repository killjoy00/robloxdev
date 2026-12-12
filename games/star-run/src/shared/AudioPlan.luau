-- Pure, deterministic audio event routing. Presentation only.
local A={}
A.Keys={"cruise","boss","pulse","seeker","explosion","shield","nova","impact","warning","card","bossexplosion","hit","lowhull","barrage","chrono","mend","overdrive","victory","defeat","start","readyaegis","readybarrage","readychrono","readymend","readynova","readyoverdrive","engine"}
A.SectorKeys={"starport","ion","foundry","citadel","archive"}
function A.musicKey(r)
    if not r then return "starport" end
    if r.mode=="archive" then return "archive" end
    return ({[1]="cruise",[2]="ion",[3]="foundry",[4]="citadel"})[r.world] or "cruise"
end
A.Fallback={bossexplosion="explosion",hit="impact",lowhull="warning",barrage="seeker",chrono="shield",mend="shield",overdrive="seeker",victory="card",defeat="nova",start="card",readyaegis="shield",readybarrage="shield",readychrono="shield",readymend="shield",readynova="shield",readyoverdrive="shield"}
A.Ready={aegis="readyaegis",barrage="readybarrage",chrono="readychrono",mend="readymend",nova="readynova",overdrive="readyoverdrive"}
A.VoiceCap=16
A.Priority={weapon=1,destruction=2,ui=3,cast=4,alert=5,result=6}
local casts={
    aegis={"shield",1},deflector={"shield",.82},barrier={"shield",.70},capacitor={"shield",1.35},mend={"mend",1},
    nova={"nova",1},overload={"nova",1.3},emp={"nova",1.5},jammer={"pulse",.64},chrono={"chrono",1},
    barrage={"barrage",1},strike={"nova",1.2},prism={"pulse",1.65},focus={"shield",1.16},siphon={"nova",1.65},
    overdrive={"overdrive",1},reboot={"card",1.1},salvage={"card",.88},flak={"explosion",1.55},
    wing_drones={"seeker",1.65},guard_drones={"shield",1.28},decoy={"pulse",.84},ion_mine={"explosion",.75},
    nova_aegis={"nova",.85},shieldstorm={"shield",.72},railstorm={"overdrive",.90},stasis_lock={"chrono",.82},
    repair_matrix={"mend",.86},missile_grid={"barrage",.82},scrap_converter={"card",.78},prism_focus={"pulse",1.5},
    reflective_wall={"shield",.92},ghost_signal={"pulse",.55},reactor_surge={"nova",.72},storm_carrier={"barrage",.72},
}
function A.new()
    return {last=nil,weapon=0,ready={},clock=0,lastLow=-100}
end
function A.mix(r)
    if not r then return .24,0 end
    if r.phase=="ended" then return .12,0 end
    local urgent=(r.beam or 0)>0
    local rival=r.phase=="rivalIntro" or r.rivalBeam==true
    if not rival and r.rival and not r.rivalOutcome then for _,enemy in ipairs(r.enemies or {}) do if enemy.rival then rival=true;break end end end
    local intense=r.boss or rival
    local gain=r.phase=="combat" and .58 or .27
    if urgent then gain*=.42 end
    if r.boss then return 0,gain end
    if rival then return gain*.15,gain*.85 end
    return gain,0
end
function A.engineGain(r)
    if not r or r.phase~="combat" then return 0 end
    if (r.beam or 0)>0 then return .018 end
    return ((r.effects or {}).overdrive or 0)>0 and .052 or .024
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
        cue("start","result",.62,1)
        return out
    end
    if r.world~=old.world or r.mode~=old.mode or r.endlessDepth~=old.endlessDepth then
        state.ready={}
        cue("card","result",.62,1.1)
    end
    if r.coopEvent and r.coopEvent~=old.coopEvent and r.coopEvent>0 then
        local msg=string.lower(r.coopMessage or "")
        if string.find(msg,"rescued",1,true) then cue("mend","alert",.74,1.15)
        elseif string.find(msg,"disabled",1,true) then cue("warning","alert",.78,.75)
        else cue("card","alert",.65,1.12) end
    end
    local priorPhase=old.phase
    if r.phase~=priorPhase then
        if r.phase=="ejection" then
            cue("bossexplosion","result",.78,.77)
        elseif r.phase=="ended" then
            if priorPhase=="ejection" then cue("card","result",.68,1.08) else cue(r.win and "victory" or "defeat","result",.8,1) end
        elseif r.phase=="intermission" or r.phase=="rivalVictory" or r.phase=="campaignChoice" or r.phase=="endlessChoice" then
            cue("bossexplosion","result",.75,1); cue("card","result",.54,1.08)
        elseif r.phase=="draft" or r.phase=="evolution" or r.phase=="merchant" or r.phase=="fusionSwap" or r.phase=="fusionChoice" or r.phase=="signal" or r.phase=="archiveIntro" then
            cue("card","ui",.55,r.phase=="merchant" and .73 or 1.10)
        elseif r.phase=="rivalIntro" then
            cue("warning","alert",.86,.72)
        elseif r.phase=="combat" and priorPhase=="coopDeparture" then cue("start","result",.68,1.1)
        elseif r.phase=="combat" and priorPhase~="merchant" then cue("card","ui",.32,1.24) end
    end
    if r.boss and not old.boss and r.world==old.world then
        cue("warning","alert",.88,({.76,.90,.64,.53})[r.world] or .76)
    end
    if r.boss and old.boss and r.world==old.world and r.bossPhase and old.bossPhase and r.bossPhase~=old.bossPhase then
        cue("bossexplosion","alert",.70,.84+.08*r.bossPhase)
    end
    if (r.beam or 0)>0 and (old.beam or 0)<=0 then cue("warning","alert",.96,1.08) end
    if r.beamEvent~=old.beamEvent then
        local counter=r.lastBeam~="fired" or r.beamOutcome=="blocked"
        cue(counter and "shield" or "nova","alert",counter and .74 or .92,counter and 1.28 or .65)
    end
    if (r.shieldBreakId or 0)>(old.shieldBreakId or 0) then
        cue("impact","alert",.88,.96)
    elseif r.hitId~=old.hitId then
        if r.lastHit=="blocked" then cue("shield","destruction",.25,1.45)
        elseif r.lastHit=="hull" then cue("hit","alert",.52,.93)
        else cue("hit","destruction",.21,1.35) end
    end
    if r.castId~=old.castId and (r.castId or 0)>0 then
        local c=casts[r.lastCast] or {"nova",.9}
        cue(c[1],"cast",.74,c[2])
    end
    if (r.destroyId or 0)>(old.destroyId or 0) and r.phase~="intermission" and r.phase~="ended" and r.phase~="rivalVictory" then
        cue(r.lastDestroy=="heavy" and "bossexplosion" or "explosion","destruction",r.lastDestroy=="heavy" and .62 or .34,r.lastDestroy=="heavy" and 1.05 or 1.2)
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
                cue(A.Ready[id] or "shield","ui",.35,A.Ready[id] and 1 or 1.7); break
            end
        end
        if r.maxHull and r.hull/r.maxHull<.3 and now-state.lastLow>=4 then
            state.lastLow=now; cue("lowhull","alert",.64,1)
        end
    end
    -- Highest priority first: warnings and casts precede automatic gun chatter.
    table.sort(out,function(x,y) return x.priority>y.priority end)
    return out
end
return A
