-- Robot runner step: objective (BotBrain) -> traversal choice (BotRoutes /
-- BotLaunch shortcuts) -> navigation (BotNavigation) -> movement. Robots move
-- through the same geometry, capacity, pickup and deposit rules as players.
local RS=game:GetService("ReplicatedStorage")
local ModeRegistry=require(RS.Shared.ModeRegistry)
local Nav=require(script.Parent:WaitForChild("BotNavigation"))
local Launch=require(script.Parent:WaitForChild("BotLaunch"))
local Routes=require(script.Parent:WaitForChild("BotRoutes"))
local Brain=require(script.Parent:WaitForChild("BotBrain"))
local Bots={}
local Visual=require(script.Parent:WaitForChild("BotPresentation"))
Bots.create=Visual.create
Bots.pose=Visual.pose
function Bots.animateIdle(bot,now)
    Visual.animate(bot,bot.model:GetPivot(),false,0,now)
end
local function planar(v) return Vector3.new(v.X,0,v.Z) end
function Bots.step(bot,score,orbs,bank,remaining,now,dt,mapFolder,mode,power,teamGoal,pickups,identity,map,captureRadius,bankContext,world)
    if not bot.model.Parent then return end
    local animate=bot.headless and function() end or Visual.animate
    if Launch.step(bot,now,mapFolder) or Launch.fall(bot,now,dt,mapFolder) then
        animate(bot,bot.model:GetPivot(),false,dt,now)
        return
    end
    local ctx={score=score,orbs=orbs,bank=bank,remaining=remaining,now=now,mode=mode,policy=ModeRegistry.get(mode),power=power,
        teamGoal=teamGoal,pickups=pickups,map=map,captureRadius=captureRadius,bankContext=bankContext,world=world}
    local plan=Brain.update(bot,ctx)
    -- Observable objective for QA/spectating; written only when it changes.
    if bot.objective~=plan.kind then bot.objective=plan.kind; bot.model:SetAttribute("OrbRushObjective",plan.kind) end
    if plan.banking and not bot.wasBanking then
        -- Abandon an uncommitted collection detour, not a committed traversal.
        if bot.featurePlan and bot.featurePlan.phase=="approach" then Routes.cancel(bot,now,"bank_intent") end
        if bot.launchPlan then Launch.cancel(bot) end
    end
    bot.wasBanking=plan.banking
    local goal=plan.goal
    -- Purposeful waiting (an announced shower or hot window) is not stalling.
    bot.waiting=plan.wait==true
    if plan.wait then
        bot.progress=nil
        animate(bot,bot.model:GetPivot(),false,dt,now)
        return
    end
    local elevated=plan.elevated==true
    -- A production bank is a floor-level scoring zone. Exact-point route
    -- callers (e.g. traversal acceptance) do not supply a capture radius.
    local bankRadius=plan.banking and (captureRadius or 0) or 0
    local routeGoal=bankRadius>0 and goal+Vector3.new(0,3,0) or (plan.route or goal)
    local featureGoal,featureSpeed,featureFlight
    if not bot.directOnly then featureGoal,featureSpeed,featureFlight=Routes.route(bot,routeGoal,remaining,map,now,mapFolder,bankRadius) end
    if featureFlight then Nav.reset(bot); Visual.pose(bot,"jump",now); animate(bot,bot.model:GetPivot(),false,dt,now); return end
    local ringGoal,launched
    if not bot.directOnly and not featureGoal then ringGoal,launched=Launch.route(bot,routeGoal,remaining,identity,now,mapFolder,bankRadius) end
    if launched then
        Nav.reset(bot); Visual.pose(bot,"jump",now); animate(bot,bot.model:GetPivot(),false,dt,now); return
    end
    -- Progress toward the objective (not toward an intermediate waypoint).
    local level=0
    if not featureGoal and not ringGoal and not plan.glance then
        local remainingDistance=math.max(0,planar(goal-bot.pos).Magnitude-bankRadius)+math.abs(goal.Y-bot.pos.Y)
        level=Nav.progress(bot,plan.key,remainingDistance,now)
    end
    local dest,failed
    if featureGoal then dest,failed=featureGoal,false
    elseif ringGoal then
        -- The ring route has already checked its approach/support. Walk
        -- directly through the staging point and through the hoop.
        dest,failed=ringGoal,false
    else dest,failed=Nav.destination(bot,goal,now,elevated or bot.pos.Y>4.8 or level>=1,mapFolder) end
    if failed and (elevated or level>=1) then
        Brain.fail(bot,ctx,"path"); Nav.reset(bot); bot.progress=nil
        animate(bot,bot.model:GetPivot(),false,dt,now); return
    end
    if level>=2 then
        Brain.fail(bot,ctx,"stuck"); Nav.reset(bot); bot.progress=nil
        if bot.featurePlan then Routes.cancel(bot,now,"stuck") end
        if bot.launchPlan then Launch.cancel(bot) end
    end
    local diff=planar(dest-bot.pos)
    if diff.Magnitude<.35 then animate(bot,bot.model:GetPivot(),false,dt,now); return end
    local speed=bot.profile.speed
    -- Like players, robots save the dash for rushing a load back to the bank.
    if plan.banking and not ringGoal and not featureGoal and now>=bot.nextDash and diff.Magnitude>18 then
        bot.nextDash=now+(power=="dash" and 1.2 or bot.profile.dash); bot.boostUntil=now+.28
    end
    if featureSpeed then speed=featureSpeed elseif (bot.boostUntil or 0)>now then speed=39 elseif (bot.laneUntil or 0)>now then speed=34 end
    if plan.glance then speed*=.8 end
    local distance=math.min(speed*dt,diff.Magnitude)
    local current=bot.pos
    local others
    for _,r in ipairs(world and world.runners or {}) do
        if r.id~=bot.id and planar(r.pos-bot.pos).Magnitude<6 then others=others or {}; table.insert(others,r.pos) end
    end
    local nextPos=Nav.step(bot,dest,distance,mapFolder,now,dt,plan.keepOut,(captureRadius or 9)+1.5,others)
    local progress=nextPos and (diff.Magnitude-planar(dest-nextPos).Magnitude) or 0
    if progress<distance*.12 then bot.stuck+=dt else bot.stuck=math.max(0,bot.stuck-dt*2) end
    if featureGoal and bot.stuck>.65 then Routes.cancel(bot,now,"stuck") end
    if ringGoal and bot.stuck>.65 then Launch.cancel(bot); bot.launchReady=now+2; bot.launchThink=now+2 end
    if not nextPos then bot.replanAt=0; animate(bot,bot.model:GetPivot(),false,dt,now); return end
    local facing=planar(nextPos-current)
    bot.pos=nextPos
    if facing.Magnitude>.001 then
        local cf=CFrame.lookAt(nextPos,nextPos+facing)
        bot.model:PivotTo(cf)
        animate(bot,cf,true,dt,now)
    end
end
return Bots
