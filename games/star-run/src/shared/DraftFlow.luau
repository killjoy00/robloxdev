-- Versioned opt-in flow policy. Legacy, daily, training and saved runs stay unchanged.
local F={}
F.Version=1
F.Policies={
    -- Keep the early build-up intact, then leave increasingly long combat windows.
    balanced={early={3,4,5,6,7,8,10,12},ramp=4,cap=44,gaps={2.8,4.5,6.0}},
    relaxed={early={3,4,5,6,7,9,12,16},ramp=6,cap=60,gaps={3.2,5.5,7.5}},
}
function F.need(level,policy)
    local p=F.Policies[policy]
    if not p then return math.min(12,level+2) end
    return p.early[level] or math.min(p.cap,p.early[#p.early]+(level-#p.early)*p.ramp)
end
function F.interval(level,policy)
    local p=F.Policies[policy]
    if not p then return 0 end
    return p.gaps[level<=4 and 1 or level<=9 and 2 or 3]
end
function F.enable(s,policy)
    if s.t~=0 or s.dailyDay or s.firstFlight or s.draftFlow or not s.parityProgression or not F.Policies[policy] then return false end
    s.draftFlow=policy;s.draftFlowVersion=F.Version;s.lastDraftAt=-1000;s.need=F.need(s.level,policy)
    -- Keep experience-based score and wing/drone power separate from actual card picks.
    s.earnedLevel=s.level;s.earnedXP=0;s.earnedNeed=3
    return true
end
function F.earn(s,xp)
    if not s.earnedLevel then return end
    s.earnedXP+=xp
    while s.earnedNeed<12 and s.earnedXP>=s.earnedNeed do
        s.earnedXP-=s.earnedNeed;s.earnedLevel+=1;s.earnedNeed+=1
    end
    if s.earnedXP>=s.earnedNeed then
        local n=math.floor(s.earnedXP/s.earnedNeed);s.earnedXP-=n*s.earnedNeed;s.earnedLevel+=n
    end
end
function F.routePick(s)
    if s.earnedLevel then s.earnedLevel+=1 end
end
function F.ready(s)
    if s.xp<s.need then return false end
    if not F.Policies[s.draftFlow] then return true end
    return s.t-(s.lastDraftAt or -1000)>=F.interval(s.level,s.draftFlow) and (s.beam or 0)<=0
end
function F.consume(s)
    s.xp-=s.need;s.level+=1
    if F.Policies[s.draftFlow] then s.need=F.need(s.level,s.draftFlow);s.lastDraftAt=s.t
    else s.need=math.min(12,s.need+1) end
end
function F.wait(s)
    if not F.Policies[s.draftFlow] or s.xp<s.need then return 0 end
    return math.max(0,F.interval(s.level,s.draftFlow)-(s.t-(s.lastDraftAt or -1000)),s.beam or 0)
end
-- Release admission is intentionally legacy. Pacing variants remain available
-- to the deterministic research harness and to existing saved policy versions;
-- they must not be silently enrolled in competitive or normal simulator runs.
function F.releasePolicy()
    return nil
end
-- Count the currently displayed choice plus already earned, immediately
-- available legacy upgrades. Route gifts do not raise the legacy XP cost.
function F.queued(s)
    if s.phase~="draft" then return 0 end
    if s.firstFlight or s.draftFlow or s.mode=="archive" then return 1 end
    local remaining=math.max(0,math.floor(s.xp or 0))
    local need=math.max(1,math.floor(s.need or 1))
    local n=1+math.max(0,math.floor(s.routePicks or 0))
    while need<12 and remaining>=need do
        remaining-=need;n+=1;need+=1
    end
    if need>=12 and remaining>=need then
        remaining-=need;n+=1+math.floor(remaining/12)
    end
    return n
end
-- A draft receipt binds a UI action to the displayed hand, not merely its
-- level/card ID. Rerolls and removes can generate a different hand at one level.
function F.request(s,request)
    if not s or s.phase~="draft" or type(request)~="table" or request.serial~=(s.draftSerial or 0) then return false end
    return request.id==nil or type(request.id)=="string"
end
return F
