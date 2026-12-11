-- Bounded, server-owned event policy. No identifiers in custom fields.
-- Sink is injectable; analytics failures never affect gameplay or scoring.
local T={}
local first={practice_pickup=true,practice_bank=true,first_pickup=true,first_bank=true,first_round=true}
local routes={grind=true,shortcut=true,speed=true,jump=true,launchRing=true,shuttle=true}
local reasons={finished=true,cancelled=true,landed=true,window=true,timeout=true,replaced=true}
function T.bucket(humans)
    return humans>=7 and "7+" or tostring(math.clamp(math.floor(humans),0,6))
end
function T.new(sink,diagnosticSink)
    local self={}; local lastDiagnostic={}
    local function emit(p,name,value,mode,humans,detail)
        pcall(sink,p,"orb_"..name,value,mode,T.bucket(humans),detail)
    end
    function self.first(p,st,event,mode,humans,arena)
        if not first[event] then return false end
        st.telemetryFirst=st.telemetryFirst or {}
        if st.telemetryFirst[event] then return false end
        st.telemetryFirst[event]=true
        emit(p,event,1,mode,humans,arena); return true
    end
    function self.exit(p,st,now,reason)
        local route=st.telemetryRoute
        if not route then return false end
        st.telemetryRoute=nil
        emit(p,"route_exit",math.clamp(now-route.at,0,90),route.mode,route.humans,route.arena..":"..route.kind..":"..(reasons[reason] and reason or "cancelled"))
        return true
    end
    function self.enter(p,st,kind,round,now,mode,humans,arena)
        if not routes[kind] then return false end
        local current=st.telemetryRoute
        if current and current.round==round and current.kind==kind then return false end
        if current then self.exit(p,st,now,"replaced") end
        if st.telemetryRound~=round then st.telemetryRound=round; st.telemetryCount=0 end
        if st.telemetryCount>=4 then return false end
        st.telemetryCount+=1
        st.telemetryRoute={kind=kind,round=round,at=now,mode=mode,humans=humans,arena=arena}
        emit(p,"route_enter",1,mode,humans,arena..":"..kind)
        return true
    end
    -- Server diagnostics are not misattributed to an arbitrary player.
    function self.diagnostic(event,now,mode,humans,arena,detail,value)
        if event~="layout_invalid" and event~="supply_shortfall" then return false end
        local key=event..":"..mode..":"..arena..":"..detail
        if now<(lastDiagnostic[key] or -math.huge)+10 then return false end
        lastDiagnostic[key]=now
        pcall(diagnosticSink,"orb_"..event,mode,T.bucket(humans),arena,detail,math.max(0,math.floor(value or 1)))
        return true
    end
    return self
end
return T
