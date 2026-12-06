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
return F
