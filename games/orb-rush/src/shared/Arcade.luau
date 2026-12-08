-- Pure arcade additions. No service access; used by server, UI and tests.
local Rules=if script then require(script.Parent.Rules) else require("./Rules")
local A={}
A.ModeOrder={"solo","teams","vault","haul","coop","power"}
A.ModeInfo={
    solo={name="Solo Rush",goal="Bank the most points"},
    teams={name="Team Rush",goal="Bank together; 3 full loads by 2 teammates unlock a team magnet"},
    coop={name="Co-op Rush",goal="Fill the shared vault together before time expires"},
    power={name="Power Rush",goal="Bank the most points using temporary power-ups"},
    vault={name="Vault Hunt",goal="Intercept the moving vault; bank before it returns to center"},
    haul={name="Full Haul",goal="Bank full carry loads"},
}
A.Events={
    [65]={name="ORB LANES",pattern="lanes"},
    [43]={name="RELAY SHOWER",pattern="ring"},
    [30]={name="RUSH SPIRAL",pattern="spiral"},
    [20]={name="GOLD TRAIL",pattern="trail"},
}
function A.choose(votes)
    local counts={}
    for _,mode in ipairs(A.ModeOrder) do counts[mode]=0 end
    for _,mode in pairs(votes) do if counts[mode]~=nil then counts[mode]+=1 end end
    local winner="solo"
    for _,mode in ipairs(A.ModeOrder) do if counts[mode]>counts[winner] then winner=mode end end
    -- Any tied first place defaults to solo, even if nobody explicitly voted solo.
    local tied=0
    for _,mode in ipairs(A.ModeOrder) do if counts[mode]==counts[winner] then tied+=1 end end
    return tied>1 and "solo" or winner,counts
end
function A.objective(mode,s)
    return mode=="haul" and (s.fullHauls or 0) or s.bank
end
function A.rank(mode,scores)
    local rows={}
    for id,s in pairs(scores) do
        table.insert(rows,{id=id,bank=s.bank,collected=s.collected,largest=s.largest,objective=A.objective(mode,s),fullHauls=s.fullHauls or 0})
    end
    table.sort(rows,function(a,b) return a.objective==b.objective and a.id<b.id or a.objective>b.objective end)
    return rows
end
function A.winners(mode,scores)
    local rows=A.rank(mode,scores)
    local best=rows[1] and rows[1].objective or 0
    local ids={}
    if best>0 then for _,row in ipairs(rows) do if row.objective==best then table.insert(ids,row.id) else break end end end
    return ids,best
end
-- Center for the first 20 and final 10 seconds; three 20-second outer-vault legs.
-- At 90..71 center, 70..51 outer A, 50..31 outer B, 30..11 outer C, 10..0 center.
function A.vaultLeg(remaining)
    if remaining>70 or remaining<=10 then return 0 end
    if remaining>50 then return 1 end
    if remaining>30 then return 2 end
    return 3
end
function A.vaultSeconds(remaining)
    local leg=A.vaultLeg(remaining)
    if leg==0 then return remaining>70 and remaining-70 or remaining end
    return remaining-(70-leg*20)
end
-- Same planned number and value sequence as the old showers; only shape changes.
function A.formation(pattern,i,n,turn)
    local x,z
    if pattern=="lanes" then
        x=((i-1)%4-1.5)*3.4; z=(math.floor((i-1)/4)-.5)*5
    elseif pattern=="spiral" then
        local a=(i-1)*2.35; local r=2.8+i*.64
        x=math.cos(a)*r; z=math.sin(a)*r
    elseif pattern=="trail" then
        x=(i-1-(n-1)/2)*3.3; z=math.sin(i*.9)*3
    else
        local a=i*math.pi*2/n; local r=4+(i%2)*3
        x=math.cos(a)*r; z=math.sin(a)*r
    end
    local a=(turn or 0)*math.pi/2
    return x*math.cos(a)-z*math.sin(a),x*math.sin(a)+z*math.cos(a)
end
function A.bankTarget(mode,carry,remaining,primaryDistance,height,relayDistance,relayOpen,capacity)
    if carry<=0 or height>=8 or height<=-1 then return nil end
    if mode=="haul" and carry~=(capacity or Rules.Capacity) and remaining>10 then return nil end
    if primaryDistance<=Rules.BankRadius then return "primary" end
    if mode~="vault" and relayOpen and relayDistance and relayDistance<=6 then return "relay" end
    return nil
end
function A.canCharge(used,now,ends,dist,height,readyAt)
    return not used and now<ends and dist<=4.5 and math.abs(height)<=4 and readyAt>now
end
-- A lobby challenge is individual, session-only and has no competitive rewards.
A.Activities={
    sprint={name="Orb Sprint",count=6,limit=30,slots=6},
    reflex={name="Reflex Grid",count=8,limit=25,slots=6},
}
function A.activityStart(kind,now,seed,previous)
    local spec=A.Activities[kind]
    if not spec then return nil end
    local order={}
    if kind=="sprint" then
        for i=1,spec.slots do order[i]=i end
    else
        local value=seed%2147483647
        local last=0
        for i=1,spec.count do
            value=(value*48271)%2147483647
            local target=value%spec.slots+1
            if target==last then target=target%spec.slots+1 end
            order[i]=target; last=target
        end
    end
    return {kind=kind,order=order,next=1,start=now,deadline=now+spec.limit,best=previous or 0,finished=0}
end
function A.activityHit(run,slot,now)
    if not run or not run.start or now>=run.deadline or now<run.start or run.order[run.next]~=slot then return run,false end
    local out=table.clone(run)
    if out.next==#out.order then
        out.finished=now-out.start; out.best=out.best>0 and math.min(out.best,out.finished) or out.finished
        out.start=nil; out.next=0
        return out,true
    end
    out.next+=1
    return out,false
end
return A
