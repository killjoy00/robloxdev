local RS=game:GetService("ReplicatedStorage")
local ModeRegistry=require(RS.Shared.ModeRegistry)
local Rules=require(RS.Shared.Rules)
local Match=require(RS.Shared.Match)
local Nav=require(script.Parent:WaitForChild("BotNavigation"))
local Launch=require(script.Parent:WaitForChild("BotLaunch"))
local Routes=require(script.Parent:WaitForChild("BotRoutes"))
local Bots={}
local Visual=require(script.Parent:WaitForChild("BotPresentation"))
Bots.create=Visual.create
Bots.pose=Visual.pose
function Bots.animateIdle(bot,now)
    Visual.animate(bot,bot.model:GetPivot(),false,0,now)
end
local function planar(v) return Vector3.new(v.X,0,v.Z) end
function Bots.step(bot,score,orbs,bank,remaining,now,dt,mapFolder,mode,power,teamGoal,pickups,identity,map,captureRadius,bankContext)
    if not bot.model.Parent then return end
    local animate=bot.headless and function() end or Visual.animate
    if Launch.step(bot,now,mapFolder) or Launch.fall(bot,now,dt,mapFolder) then
        animate(bot,bot.model:GetPivot(),false,dt,now)
        return
    end
    local toBank=planar(bank-bot.pos).Magnitude
    local profile=bot.profile
    local shouldBank=(bot.banking and score.carry>0) or Match.shouldBank(score,profile,toBank,remaining)
    if bankContext and bankContext.primary and Routes.hotBankIntent(score,profile,toBank,bankContext.remaining,captureRadius or Rules.BankRadius) then shouldBank=true end
    local modePolicy=ModeRegistry.get(mode)
    shouldBank=modePolicy.botBankAdvice(shouldBank,score,remaining,teamGoal)
    if shouldBank and not bot.banking then
        -- Abandon an uncommitted collection detour, not a committed traversal.
        if bot.featurePlan and bot.featurePlan.phase=="approach" then Routes.cancel(bot,now,"bank_intent") end
        if bot.launchPlan then Launch.cancel(bot) end
    end
    if shouldBank then bot.target=nil; bot.banking=true else bot.banking=false end
    if bot.target and (bot.target.Parent~=orbs or bot.target:GetAttribute("Generation")~=bot.targetGeneration) then bot.target=nil; bot.retarget=0; Nav.reset(bot) end
    local pursuingElevation=bot.target and bot.target.Parent and bot.target:GetAttribute("Elevated") and bot.nav and not bot.nav.failed and now<(bot.elevationUntil or 0)
    local committing=(bot.featurePlan or bot.launchPlan) and bot.target and bot.target.Parent==orbs
    if not shouldBank and ((now>=bot.retarget and not pursuingElevation and not committing) or not bot.target or not bot.target.Parent) then
        bot.retarget=now+profile.think
        local best,utility=nil,-math.huge
        if bot.target and bot.target.Parent and bot.target:GetAttribute("Elevated") and bot.elevationUntil and now>=bot.elevationUntil and (bot.pos-bot.target.Position).Magnitude>Rules.PickupRadius then
            bot.avoid[bot.target]={untilTime=now+5,generation=bot.targetGeneration}
        end
        for _,orb in ipairs(orbs:GetChildren()) do
            local kind=orb:GetAttribute("Kind")
            local blocked=bot.avoid[orb]
            if not blocked or blocked.generation~=orb:GetAttribute("Generation") or blocked.untilTime<=now then
                local dist=planar(orb.Position-bot.pos).Magnitude+math.abs(orb.Position.Y-bot.pos.Y)*2
                local u=Match.targetUtility(profile,score,kind,dist,planar(orb.Position-bank).Magnitude,remaining)
                if u>utility then best,utility=orb,u end
            end
        end
        if best~=bot.target then
            Nav.reset(bot)
            bot.elevationUntil=best and best:GetAttribute("Elevated") and now+4 or nil
        end
        bot.target=best; bot.targetGeneration=best and best:GetAttribute("Generation") or nil
        for orb,entry in pairs(bot.avoid) do if orb.Parent~=orbs or now>=entry.untilTime or entry.generation~=orb:GetAttribute("Generation") then bot.avoid[orb]=nil end end
        if not best and score.carry>0 and modePolicy.botFallback(remaining) then shouldBank=true; bot.banking=true end
    end
    local goal=shouldBank and bank or (bot.target and bot.target.Parent and bot.target.Position or bank)
    local elevated=not shouldBank and bot.target and bot.target.Parent and bot.target:GetAttribute("Elevated")
    if not shouldBank and not power and score.carry<=6 and remaining>15 and pickups then
        local nearest,distance=nil,12
        for _,pickup in ipairs(pickups) do
            if (pickup.kind~="capacity" or Rules.capacity(score)<Rules.MaxCapacity) and pickup.part.Parent then
                local d=(pickup.part.Position-bot.pos).Magnitude
                if d<distance then nearest,distance=pickup.part,d end
            end
        end
        if nearest then goal=nearest.Position; elevated=false end
    end
    -- A production bank is a floor-level scoring zone. Exact-point route
    -- callers (e.g. traversal acceptance) do not supply a capture radius.
    local bankRadius=shouldBank and (captureRadius or 0) or 0
    local routeGoal=bankRadius>0 and bank+Vector3.new(0,3,0) or goal
    local featureGoal,featureSpeed,featureFlight
    if not bot.directOnly then featureGoal,featureSpeed,featureFlight=Routes.route(bot,routeGoal,remaining,map,now,mapFolder,bankRadius) end
    if featureFlight then Nav.reset(bot); Visual.pose(bot,"jump",now); animate(bot,bot.model:GetPivot(),false,dt,now); return end
    local ringGoal,launched
    if not bot.directOnly and not featureGoal then ringGoal,launched=Launch.route(bot,routeGoal,remaining,identity,now,mapFolder,bankRadius) end
    if launched then
        Nav.reset(bot); Visual.pose(bot,"jump",now); animate(bot,bot.model:GetPivot(),false,dt,now); return
    end
    local dest,failed
    if featureGoal then dest,failed=featureGoal,false
    elseif ringGoal then
        -- The ring route has already checked its approach/support. Walk
        -- directly through the staging point and through the hoop.
        dest,failed=ringGoal,false
    else dest,failed=Nav.destination(bot,goal,now,elevated==true or bot.pos.Y>4.8 or bot.stuck>.65) end
    if failed and elevated and bot.target then bot.avoid[bot.target]={untilTime=now+8,generation=bot.targetGeneration}; bot.target=nil; bot.retarget=0; Nav.reset(bot); return end
    local diff=planar(dest-bot.pos)
    if diff.Magnitude<.35 then animate(bot,bot.model:GetPivot(),false,dt,now); return end
    local dir=diff.Unit
    local speed=profile.speed
    -- Faster bots occasionally dash along the same routes as players.
    if not ringGoal and not featureGoal and now>=bot.nextDash and diff.Magnitude>18 then
        bot.nextDash=now+(power=="dash" and 1.2 or profile.dash); bot.boostUntil=now+.28
    end
    if featureSpeed then speed=featureSpeed elseif (bot.boostUntil or 0)>now then speed=39 elseif (bot.laneUntil or 0)>now then speed=34 end
    local distance=math.min(speed*dt,diff.Magnitude)
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Include; params.FilterDescendantsInstances={mapFolder}; params.RespectCanCollide=true
    -- Avoid walls and steep geometry; ramps are followed by sampling ground height.
    local current=bot.pos
    local bestPos=nil
    local turns=bot.id%2==0 and {0,.65,-.65,1.3,-1.3,2.1,-2.1,math.pi} or {0,-.65,.65,-1.3,1.3,-2.1,2.1,math.pi}
    for _,turn in ipairs(turns) do
        local rotated=CFrame.Angles(0,turn,0):VectorToWorldSpace(dir)
        local candidate=current+rotated*distance
        local hit=workspace:Raycast(candidate+Vector3.new(0,10,0),Vector3.new(0,-24,0),params)
        if hit and hit.Position.Y-(current.Y-3)<2.5 and hit.Position.Y-(current.Y-3)>-3.5 and math.abs(candidate.X)<55 and math.abs(candidate.Z)<55 then
            local wall=workspace:Raycast(current,rotated*(distance+.7),params)
            if not wall or wall.Normal.Y>.35 then
                bestPos=Vector3.new(candidate.X,hit.Position.Y+3,candidate.Z); break
            end
        end
    end
    local progress=bestPos and (diff.Magnitude-planar(dest-bestPos).Magnitude) or 0
    if progress<distance*.12 then bot.stuck+=dt else bot.stuck=math.max(0,bot.stuck-dt*2) end
    if featureGoal and bot.stuck>.65 then Routes.cancel(bot,now,"stuck") end
    if ringGoal and bot.stuck>.65 then Launch.cancel(bot); bot.launchReady=now+2; bot.launchThink=now+2 end
    if bot.stuck>1.8 then
        if bot.target then bot.avoid[bot.target]={untilTime=now+5,generation=bot.targetGeneration}; bot.target=nil; bot.retarget=0 end
        Nav.reset(bot); bot.stuck=0
    end
    if not bestPos then bot.retarget=0; animate(bot,bot.model:GetPivot(),false,dt,now); return end
    local facing=planar(bestPos-current)
    bot.pos=bestPos
    if facing.Magnitude>.001 then
        local cf=CFrame.lookAt(bestPos,bestPos+facing)
        bot.model:PivotTo(cf)
        animate(bot,cf,true,dt,now)
    end
end
return Bots
