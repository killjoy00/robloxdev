-- Bounded profile facts only. Never copy IDs to analytics or replicate these flags.
local M={}
local keys={"FirstFlightCompleted","FirstFlightSkipped","FirstAbilityActivated",
    "FirstBossReached","FirstBossDefeated","FirstPermanentUpgrade","ReturnedD1","ReturnedD7"}
function M.clean(value)
    local v=type(value)=="table" and value or {}
    local out={runs=0}
    if v.runs==1 or v.runs==2 then out.runs=v.runs end
    if type(v.day)=="number" and v.day%1==0 and v.day>0 and v.day<100000 then out.day=v.day end
    for _,key in ipairs(keys) do if v[key]==true then out[key]=true end end
    return out
end
function M.mark(m,key)
    if m[key] or not table.find(keys,key) then return nil end
    m[key]=true
    return key
end
function M.visit(m,day)
    if not m.day then m.day=day;return "ObservationStarted" end
    local age=day-m.day
    if age==1 or age==7 then return M.mark(m,"ReturnedD"..age) end
    return nil
end
function M.start(m,training)
    if training or m.runs>=2 then return nil end
    m.runs+=1
    return m.runs==2 and "SecondRunStarted" or "FirstRunStarted"
end
function M.outcome(m,operation,run,alreadySeen)
    -- Leaving an optional replay is not an onboarding skip.
    if operation=="firstFlightSkip" and not alreadySeen then return M.mark(m,"FirstFlightSkipped") end
    if operation=="firstFlight" and run and run.guideBeat=="ejection" then
        return M.mark(m,"FirstFlightCompleted")
    end
    if operation=="purchase" then return M.mark(m,"FirstPermanentUpgrade") end
    return nil
end
return M
