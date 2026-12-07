-- Shared experience policy: predictable server movement, rotating events, guidance,
-- onboarding, and persistent preference normalization. No Roblox services.
local R=if script then require(script.Parent.Rules) else require("./Rules")
local E={}
E.Settings={sound=true,music=true,motion=true,minimap=true,largeText=false}
function E.settings(raw)
    local out={}
    for key,default in pairs(E.Settings) do
        local value=type(raw)=="table" and raw[key]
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
function E.bankAdvice(mode,carry,remaining)
    if carry<=0 then return false end
    if mode=="haul" then return carry==R.Capacity or remaining<=10 end
    return carry>=7 or remaining<=10
end
function E.canDeposit(mode,carry,remaining)
    return carry>0 and (mode~="haul" or carry==R.Capacity or remaining<=10)
end
function E.tutorial(step,signal)
    if step==0 and signal=="pickup" then return 1 end
    if step==1 and signal=="bank" then return 2 end
    if step==2 and signal=="dash" then return 3 end
    return step
end
function E.speed(now,dashEnd,boostEnd)
    return now<dashEnd and R.DashSpeed or (now<boostEnd and 34 or R.BaseSpeed)
end
-- Integrate the actual ability windows rather than applying the last instantaneous
-- speed to the entire sample; avoids rejecting legitimate boost/dash transitions.
function E.travelBudget(from,to,dashEnd,boostEnd)
    local duration=math.max(0,to-from)
    local dash=math.clamp(dashEnd-from,0,duration)
    local boost=math.clamp(boostEnd-from-dash,0,duration-dash)
    return dash*R.DashSpeed+boost*34+(duration-dash-boost)*R.BaseSpeed
end
function E.collectionStatus(profile)
    local result={}
    for _,set in ipairs({
        {id="starter",name="Arcade Essentials",level=3,reward="arcade"},
        {id="solar",name="Solar Collection",level=10,reward="solar_master"},
        {id="legend",name="Legend Collection",level=14,reward="legend_master"},
    }) do
        table.insert(result,set)
    end
    return result
end
return E
