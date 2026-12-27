-- Roblox-native, server-authoritative, bounded events. No personal strings or client event ingestion.
local Analytics=game:GetService("AnalyticsService")
local Players=game:GetService("Players")
local Metrics=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("FlightMetrics"))
local T={}
local function emit(player,fn)
    if game:GetService("RunService"):IsStudio() or player.Parent~=Players then return end
    task.defer(function() pcall(fn) end)
end
function T.event(player,name,value,fields)
    emit(player,function() Analytics:LogCustomEvent(player,name,value or 1,fields) end)
end
local function report(player,t,event)
    if event then
        t.revision+=1
        T.event(player,event)
    end
end
-- One event per session with the cleaned link tag, such as yt_trailer. No identifiers.
function T.joinSource(player,source)
    T.event(player,"JoinSource",1,{[Enum.AnalyticsCustomFieldKeys.CustomField01.Name]="Source - "..source})
end
function T.cast(player,s)
    local t=s.telemetry
    if not t or s.simulator or s.practice then return end
    report(player,t,Metrics.mark(t.metrics,"FirstAbilityActivated"))
end
function T.confirmed(player,s,operation,alreadySeen)
    local t=s.telemetry
    if not t or s.practice or s.simulator then return end
    report(player,t,Metrics.outcome(t.metrics,operation,s.run,alreadySeen))
end
function T.start(player,s)
    local t=s.telemetry
    if not t or s.simulator or s.practice then return end
    report(player,t,Metrics.start(t.metrics,s.run.firstFlight))
end
function T.observe(player,s)
    if not s.ready or s.loading or s.blocked or s.practice or s.simulator then return end
    local t=s.telemetry
    if not t then
        t={joined=os.clock(),metrics=Metrics.clean(s.profile.metrics),revision=0,saved=0}
        s.telemetry=t
        T.event(player,"SessionReady")
        report(player,t,Metrics.visit(t.metrics,math.floor(os.time()/86400)))
    end
    local r=s.run
    if not r or not s.runId or s.unsavedStart then return end
    if not r.firstFlight and r.world==1 and r.mode=="campaign" then
        if r.boss or r.stageClears>0 then report(player,t,Metrics.mark(t.metrics,"FirstBossReached")) end
        if r.stageClears>0 then report(player,t,Metrics.mark(t.metrics,"FirstBossDefeated")) end
    end
    if t.runId~=s.runId then
        t.runId=s.runId;t.mode=r.firstFlight and "Training" or s.coop and "Convoy" or r.dailyDay and "Daily" or "Solo"
        t.finished=false;t.stage=0;t.started=os.clock()
        -- Read before settlement adds this flight to the total.
        t.runNumber=(s.profile.stats.finishedRuns or 0)+1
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
        if t.mode=="Solo" then
            local keys=Enum.AnalyticsCustomFieldKeys
            local fields={
                [keys.CustomField01.Name]="Run - "..Metrics.runBand(t.runNumber),
                [keys.CustomField02.Name]="Difficulty - "..tostring(r.difficulty),
                [keys.CustomField03.Name]="Ship - "..tostring(r.shipId),
            }
            -- Averages read directly as sectors cleared and win rate.
            T.event(player,"SoloRunSectors",math.min(4,r.stageClears),fields)
            T.event(player,"SoloRunWinRate",r.win and 1 or 0,fields)
        end
    end
end
function T.disconnect(player,s)
    local t=s.telemetry
    if not t or t.closed then return end
    t.closed=true
    if game:GetService("RunService"):IsStudio() then return end
    pcall(function() Analytics:LogCustomEvent(player,"SessionSeconds",math.max(0,math.floor(os.clock()-t.joined))) end)
    if s.run and s.run.phase~="ended" and not s.suspended and not s.simulator then
        pcall(function() Analytics:LogCustomEvent(player,t.mode and t.mode.."Disconnected" or "FlightDisconnected",1) end)
    end
end
return T
