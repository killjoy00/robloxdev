-- Shared experience policy: predictable server movement, rotating events, guidance,
-- onboarding, and persistent preference normalization. No Roblox services.
local R=if script then require(script.Parent.Rules) else require("./Rules")
local E={}
E.Settings={sound=true,music=true,motion=true,minimap=true,largeText=false,lowGraphics=false}
function E.settings(raw)
    local out={}
    for key,default in pairs(E.Settings) do
        if type(raw)=="table" and type(raw[key])=="boolean" then out[key]=raw[key] else out[key]=default end
    end
    return out
end
E.EventPool={
    {name="ORB LANES",pattern="lanes"},{name="ORBIT SHOWER",pattern="ring"},
    {name="RUSH SPIRAL",pattern="spiral"},{name="GOLD TRAIL",pattern="trail"},
    {name="CROSS CURRENT",pattern="cross"},{name="DOUBLE CLUSTER",pattern="double"},
}
-- Keep original event windows, count and value sequence. Rotate formations without repeats.
function E.eventPlan(seed)
    local pool=table.clone(E.EventPool)
    local out={}
    local n=math.max(1,math.floor(seed or 1))%2147483647
    for _,at in ipairs({65,43,30,20}) do
        n=(n*48271)%2147483647
        local index=n%#pool+1
        out[at]=table.remove(pool,index)
    end
    return out
end
function E.eventOffset(pattern,i,n)
    if pattern=="cross" then
        local a=(i-1)%4*math.pi/2
        local radius=3.4+math.floor((i-1)/4)*3.4
        return math.cos(a)*radius,math.sin(a)*radius
    elseif pattern=="double" then
        local side=i%2==0 and 1 or -1
        local group=math.ceil(i/2)
        local a=group*math.pi*2/math.ceil(n/2)
        return side*6+math.cos(a)*3.2,math.sin(a)*3.2
    end
    return nil,nil
end
function E.bankAdvice(mode,carry,remaining,capacity)
    if carry<=0 then return false end
    if mode=="haul" then return carry==(capacity or R.Capacity) or remaining<=10 end
    return carry>=7 or remaining<=10
end
function E.canDeposit(mode,carry,remaining,capacity)
    return carry>0 and (mode~="haul" or carry==(capacity or R.Capacity) or remaining<=10)
end
function E.tutorial(step,signal)
    if step==0 and signal=="pickup" then return 1 end
    if step==1 and signal=="boost" then return 2 end
    if step==2 and signal=="bank" then return 3 end
    return step
end
-- Prioritize immediate objectives over ambient arena/event descriptions.
function E.roundHint(s,now)
    local relay=s.relayPos and now<(s.relayUntil or 0)
    local bank=relay and "Bank at either vault" or "Bank your carry"
    if s.mode=="vault" then
        if s.seconds<=10 then return "FINAL VAULT • center bank" end
        return s.vaultMoving and ("Follow moving vault • "..(s.vaultETA or 0).."s") or ("Bank here • moves in "..(s.vaultETA or 0).."s")
    elseif s.mode=="haul" then
        if s.seconds<=10 then return "FINAL BANK • partial scores, full loads win" end
        return s.carry==s.capacity and ("FULL LOAD • "..bank) or ("Fill to "..s.capacity.." • full loads win")
    elseif s.seconds<=10 then
        return s.carry>0 and ("FINAL BANK • "..bank) or "FINAL BANK • collect and bank"
    elseif s.carry==s.capacity then
        return "FULL LOAD • "..bank
    elseif s.mode=="coop" then
        return "SHARED VAULT • "..s.coopBank.."/"..s.coopGoal..(s.coopBank>=s.coopGoal and " filled" or "")
    elseif s.mode=="teams" and s.teamGoal and not s.teamGoal.complete then
        return "TEAM • "..math.min(3,s.teamGoal.hauls).."/3 loads • "..math.min(2,s.teamGoal.count).."/2 runners"
    elseif s.power and now<(s.powerUntil or 0) then
        local names={magnet="MAGNET • collect nearby",jump="DOUBLE JUMP • jump again",dash="QUICK DASH • faster recharge"}
        return (names[s.power] or "POWER").." • "..math.ceil(s.powerUntil-now).."s"
    elseif relay then return "RELAY OPEN • bank at either vault"
    elseif s.carry>=10 then return "Almost full • bank soon"
    elseif s.mode=="power" and #(s.powerTargets or {})>0 then return "POWER RUSH • pick up a power"
    elseif s.eventName and s.eventName~="" then return s.eventName.." • collect and bank"
    elseif s.eventPreview then return s.eventPreview.name.." • incoming "..math.max(0,math.ceil(s.eventPreview.untilAt-now)).."s"
    elseif s.mode=="teams" then return "TEAM RUSH • bank together"
    elseif s.mode=="power" then return "POWER RUSH • bank points"
    else return "SOLO RUSH • collect and bank" end
end
-- Practice is isolated from competitive scoring and queue intent.
function E.practiceCarry(step)
    return (step==1 or step==2) and 1 or 0
end
function E.practiceBoostContact(distance,height)
    return distance<3.6 and math.abs(height-3)<1.6
end
function E.speed(now,dashEnd,boostEnd)
    return now<dashEnd and R.DashSpeed or (now<boostEnd and 34 or R.BaseSpeed)
end
-- Integrate the actual ability windows rather than applying the last instantaneous
-- speed to the entire sample; avoids rejecting legitimate boost/dash transitions.
function E.travelBudget(from,to,dashEnd,boostEnd,dashStart,boostStart)
    local function overlap(a,b,c,d) return math.max(0,math.min(b,d)-math.max(a,c)) end
    local duration=math.max(0,to-from)
    local dash=overlap(from,to,dashStart or from,dashEnd)
    local boost=overlap(from,to,boostStart or from,boostEnd)
    local both=overlap(math.max(from,dashStart or from),math.min(to,dashEnd),boostStart or from,boostEnd)
    return duration*R.BaseSpeed+dash*(R.DashSpeed-R.BaseSpeed)+(boost-both)*(34-R.BaseSpeed)
end
return E
