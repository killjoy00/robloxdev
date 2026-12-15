-- Intentional launch-ring navigation. Compare the walking route against an
-- approach + flight + exit route. A bot never teleports to a ring or through
-- solid geometry; flight is a bounded arc along the player ring's trajectory.
local R=require(game:GetService("ReplicatedStorage").Shared.RushRules)
local RoutePlan=require(game:GetService("ReplicatedStorage").Shared.RoutePlan)
local L={}
local function planar(v) return Vector3.new(v.X,0,v.Z) end
local function params(folder)
    local p=RaycastParams.new(); p.FilterType=Enum.RaycastFilterType.Include
    p.FilterDescendantsInstances={folder}; p.RespectCanCollide=true
    return p
end
local function surface(position,ray)
    local hit=workspace:Raycast(position+Vector3.new(0,2,0),Vector3.new(0,-5,0),ray)
    return hit and math.abs(hit.Position.Y-position.Y)<.65
end
local function clearWalk(a,b,ray)
    local length=(b-a).Magnitude
    if length<.01 then return true end
    if workspace:Raycast(a,b-a,ray) then return false end
    for j=0,math.ceil(length/2) do
        local p=a:Lerp(b,j/math.ceil(length/2))-Vector3.new(0,3,0)
        if not surface(p,ray) then return false end
    end
    return true
end
L.params=params; L.clearWalk=clearWalk
function L.travelTime(ring)
    local g=workspace.Gravity
    local h=ring.entry.Y-(ring.landing and ring.landing.Y or 0)
    if ring.secondAt then
        local first=ring.secondAt; h+=ring.vertical*first-.5*g*first^2
        local v=ring.secondVy or 48; local disc=v^2+2*g*h
        return disc>=0 and first+(v+math.sqrt(disc))/g or 0
    end
    local disc=ring.vertical^2+2*g*h
    return disc>=0 and (ring.vertical+math.sqrt(disc))/g or 0
end
local function flightHeight(ring,age)
    local g=workspace.Gravity
    if ring.secondAt and age>ring.secondAt then
        local s=ring.secondAt; local t=age-s
        return ring.vertical*s-.5*g*s^2+(ring.secondVy or 48)*t-.5*g*t^2
    end
    return ring.vertical*age-.5*g*age^2
end
function L.begin(bot,ring,now,kind)
    local duration=L.travelTime(ring)
    local entry=ring.entry+Vector3.new(0,3,0)
    bot.flight={ring=ring,origin=bot.pos,at=now,duration=duration,offset=bot.pos-entry,kind=kind or "ring"}
    bot.launchReady=now+duration+1.5; bot.launchCount=(bot.launchCount or 0)+1
    if kind=="ring" and not bot.routeStats then bot.routeStats={ring={chosen=1,completed=0,abandoned=0,predictedSaved=0}} end
    bot.boostUntil=0; bot.laneUntil=0; bot.stuck=0
end
function L.choose(bot,goal,remaining,state,now,folder,goalRadius)
    if not state or not state.open or now<(bot.launchReady or 0) or remaining<1.4 then return nil end
    local ray=params(folder)
    local speed=bot.profile.speed
    local direct=R.toCapture(planar(goal-bot.pos).Magnitude,goalRadius)
    if direct<13 then return nil end
    local baseline=direct/speed
    if bot.nextDash and now>=bot.nextDash and direct>18 then baseline-=.28*(39/speed-1) end
    local best,gain=nil,.10
    for _,ring in ipairs(state.rings) do
        local start=ring.entry+Vector3.new(0,3,0)
        local landing=ring.landing+Vector3.new(0,3,0)
        local approach=start-ring.direction*3.2
        local first=(bot.pos-approach).Magnitude
        local after=R.toCapture(planar(goal-landing).Magnitude,goalRadius)
        local flight=L.travelTime(ring)
        local bankExitClear=true
        if goalRadius and goalRadius>0 then
            local finish=Vector3.new(goal.X,landing.Y,goal.Z)
            local away=planar(landing-finish)
            if away.Magnitude>.01 then finish+=away.Unit*math.min(goalRadius,away.Magnitude) end
            bankExitClear=clearWalk(landing,finish,ray)
        end
        -- Only routes that save actual time, are close enough, are at the
        -- runner's current elevation and can be entered in the right direction.
        if first<=18 and math.abs(bot.pos.Y-start.Y)<1.5 and direct-after>=10
            and math.abs(goal.Y-landing.Y)<3.3 and first/speed+3.2/speed+flight+after/speed<remaining
            and bankExitClear and clearWalk(bot.pos,approach,ray) and clearWalk(approach,start,ray) then
            local walkBaseline=baseline
            if ring.bankCut and goalRadius==9 and planar(goal).Magnitude<.01 then
                local cut=ring.bankCut
                local x=planar(bot.pos):Dot(cut.right)
                local z=planar(bot.pos):Dot(cut.outward)
                if z>=RoutePlan.ReturnCut.depth+RoutePlan.ReturnCut.thickness/2 and math.abs(x)<RoutePlan.ReturnCut.half then
                    local detour=RoutePlan.cutWalk(RoutePlan.ReturnCut,x,z,goalRadius,0)/speed
                    if bot.nextDash and now>=bot.nextDash and direct>18 then detour-=.28*(39/speed-1) end
                    walkBaseline=math.max(walkBaseline,detour)
                end
            end
            local saved=walkBaseline-(first/speed+3.2/speed+flight+after/speed)
            if saved>gain then best={ring=ring,approach=approach,goal=goal,expires=now+2.8,stage=1,state=state,gain=saved}; gain=saved end
        end
    end
    return best
end
function L.cancel(bot)
    if bot.launchPlan and bot.routeStats and bot.routeStats.ring then bot.routeStats.ring.abandoned+=1 end
    bot.launchPlan=nil
end
function L.route(bot,goal,remaining,state,now,folder,goalRadius)
    local plan=bot.launchPlan
    if plan and (plan.state~=state or not state.open or now>=plan.expires or (plan.goal-goal).Magnitude>8 or remaining<1) then
        L.cancel(bot); plan=nil
    end
    if not plan and now>=(bot.launchThink or 0) then
        bot.launchThink=now+.4
        plan=L.choose(bot,goal,remaining,state,now,folder,goalRadius)
        bot.launchPlan=plan
        if plan then
            bot.routeStats=bot.routeStats or {}; local row=bot.routeStats.ring or {chosen=0,completed=0,abandoned=0,predictedSaved=0}; bot.routeStats.ring=row; row.chosen+=1; row.predictedSaved+=plan.gain
        end
    end
    if not plan then return nil,false end
    if plan.stage==1 and (bot.pos-plan.approach).Magnitude<=1.25 then plan.stage=2 end
    local ring=plan.ring
    local entry=ring.entry+Vector3.new(0,3,0)
    if plan.stage==2 and (bot.pos-entry).Magnitude<=1.25 then
        bot.launchPlan=nil
        L.begin(bot,ring,now,"ring")
        return nil,true
    end
    return plan.stage==1 and plan.approach or entry,false
end
local function blocked(a,b,ray)
    local diff=b-a
    if diff.Magnitude<.001 then return false end
    -- Test the torso and shoulder envelope, not only the center point.
    local flat=planar(diff)
    local right=flat.Magnitude>.01 and Vector3.new(flat.Z,0,-flat.X).Unit or Vector3.xAxis
    for _,offset in ipairs({Vector3.zero,Vector3.new(0,1.5,0),Vector3.new(0,-1.5,0),right*.8,-right*.8}) do
        if workspace:Raycast(a+offset,diff,ray) then return true end
    end
    return false
end
function L.clearFlight(ring,folder)
    local ray=params(folder); local duration=L.travelTime(ring)
    if duration<=0 or duration>1.6 then return false end
    local function pos(t) return ring.entry+ring.direction*((ring.speed or 34)*t)+Vector3.new(0,3+flightHeight(ring,t),0) end
    local last=pos(0)
    for i=1,math.ceil(duration/.035) do
        local t=math.min(duration,i*.035); local p=pos(t)
        if math.abs(p.X)>52 or math.abs(p.Z)>52 or blocked(last,p,ray) then return false end
        last=p
    end
    return surface(ring.landing,ray)
end
function L.step(bot,now,folder)
    local f=bot.flight
    if not f then return false end
    local ring=f.ring
    local t=math.clamp(now-f.at,0,f.duration)
    local alpha=t/f.duration
    local ray=params(folder)
    -- Preserve the actual entry offset initially, then converge onto the
    -- validated landing position. Integrate along short substeps on stalls.
    local function point(age)
        local u=age/f.duration
        local height=flightHeight(ring,age)
        return ring.entry+ring.direction*((ring.speed or 34)*age)+Vector3.new(0,3+height,0)+f.offset*(1-u)
    end
    local last=f.last or 0
    if ring.secondAt and t>=ring.secondAt and not f.secondUsed then
        local s=ring.secondAt
        if not R.consumeJump(ring.power,f.at+s,true,ring.entry.Y+3+flightHeight(ring,s),ring.vertical-workspace.Gravity*s) then
            local stats=bot.routeStats and bot.routeStats[f.kind]; if stats then stats.abandoned+=1 end
            bot.flight=nil; bot.launchFall={at=now,vy=0}; bot.launchReady=now+2; return true
        end
        f.secondUsed=true
    end
    local nextPos=bot.pos
    local failed=false
    local n=math.max(1,math.ceil((t-last)/.035))
    for j=1,n do
        local p=point(last+(t-last)*j/n)
        if math.abs(p.X)>55 or math.abs(p.Z)>55 or blocked(nextPos,p,ray) then failed=true; break end
        nextPos=p
    end
    if failed then
        -- A dynamic obstacle aborts flight into a real downward recovery.
        -- No scoring, extra impulse, or through-wall repositioning.
        bot.flight=nil; bot.launchAborts=(bot.launchAborts or 0)+1; bot.launchReady=now+2
        local stats=bot.routeStats and bot.routeStats[f.kind]; if stats then stats.abandoned+=1 end
        bot.pos=nextPos; bot.model:PivotTo(CFrame.lookAt(nextPos,nextPos+ring.direction))
        bot.launchFall={at=now,vy=0}
        return true
    end
    f.last=t
    if alpha>=1 then
        local hit=workspace:Raycast(nextPos+Vector3.new(0,2,0),Vector3.new(0,-8,0),ray)
        if hit and math.abs(hit.Position.Y-(nextPos.Y-3))<1 then
            nextPos=Vector3.new(nextPos.X,hit.Position.Y+3,nextPos.Z)
        else
            bot.launchFall={at=now,vy=0}
        end
        bot.flight=nil
        if not bot.launchFall then
            bot.launchLanded=(bot.launchLanded or 0)+1; bot.featureUses=bot.featureUses or {}; bot.featureUses[f.kind]=(bot.featureUses[f.kind] or 0)+1
            local stats=bot.routeStats and bot.routeStats[f.kind]; if stats then stats.completed+=1 end
        else local stats=bot.routeStats and bot.routeStats[f.kind]; if stats then stats.abandoned+=1 end end
    end
    bot.pos=nextPos; bot.model:PivotTo(CFrame.lookAt(nextPos,nextPos+ring.direction))
    return true
end
function L.fall(bot,now,dt,folder)
    if not bot.launchFall then return false end
    local f=bot.launchFall; f.vy=math.max(-80,f.vy-workspace.Gravity*dt)
    local ray=params(folder)
    local hit=workspace:Raycast(bot.pos,Vector3.new(0,f.vy*dt-3,0),ray)
    local pos=hit and hit.Position+Vector3.new(0,3,0) or bot.pos+Vector3.new(0,f.vy*dt,0)
    if hit then bot.launchFall=nil end
    bot.pos=pos
    bot.model:PivotTo(CFrame.new(pos)*bot.model:GetPivot().Rotation)
    return true
end
return L
