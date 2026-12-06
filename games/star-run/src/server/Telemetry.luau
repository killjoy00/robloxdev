-- Roblox-native, server-authoritative, bounded events. No personal strings or client event ingestion.
local Analytics=game:GetService("AnalyticsService")
local Players=game:GetService("Players")
local T={}
local function emit(player,fn)
    if game:GetService("RunService"):IsStudio() or player.Parent~=Players then return end
    task.defer(function() pcall(fn) end)
end
function T.event(player,name,value)
    emit(player,function() Analytics:LogCustomEvent(player,name,value or 1) end)
end
function T.observe(player,s)
    if not s.ready or s.loading or s.blocked or s.practice or s.simulator then return end
    local t=s.telemetry
    if not t then t={joined=os.clock(),firstSeen=s.profile.firstFlightSeen,runId=nil};s.telemetry=t;T.event(player,"SessionReady") end
    if not t.firstSeen and s.profile.firstFlightSeen then
        t.firstSeen=true;T.event(player,"FirstFlightResolved")
    end
    local r=s.run
    if not r or not s.runId or s.unsavedStart then return end
    if t.runId~=s.runId then
        t.runId=s.runId;t.mode=r.firstFlight and "Training" or s.coop and "Convoy" or r.dailyDay and "Daily" or "Solo"
        t.finished=false;t.stage=0;t.started=os.clock()
        T.event(player,t.mode.."Started")
        local startedId=t.runId
        emit(player,function() Analytics:LogFunnelStepEvent(player,"Flight",startedId,1,"Started") end)
    end
    local runId=t.runId
    if r.stageClears>t.stage then
        t.stage=r.stageClears;T.event(player,"SectorCleared",t.stage)
        local step=math.min(5,1+t.stage)
        emit(player,function() Analytics:LogFunnelStepEvent(player,"Flight",runId,step,"Sector "..(step-1)) end)
    end
    if r.phase=="ended" and not t.finished then
        t.finished=true;T.event(player,t.mode.."Finished")
        T.event(player,"FlightDurationSeconds",math.max(0,math.floor(r.t)))
        if r.win then T.event(player,t.mode.."Won") end
    end
end
function T.disconnect(player,s)
    local t=s.telemetry
    if not t then return end
    pcall(function() Analytics:LogCustomEvent(player,"SessionSeconds",math.max(0,math.floor(os.clock()-t.joined))) end)
    if s.run and s.run.phase~="ended" and not s.suspended and not s.simulator then
        pcall(function() Analytics:LogCustomEvent(player,t.mode and t.mode.."Disconnected" or "FlightDisconnected",1) end)
    end
end
return T
