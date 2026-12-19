-- Robot navigation: asynchronous paths, path following with corner cutting,
-- local steering with a remembered detour side, and progress monitoring.
-- The match loop never yields; path requests complete in their own thread.
local Pathfinding=game:GetService("PathfindingService")
local Nav={}
local function planar(v) return Vector3.new(v.X,0,v.Z) end
Nav.Bounds=55
function Nav.params(bot,folder)
    if bot.rayFolder~=folder or not bot.rayParams then
        local p=RaycastParams.new(); p.FilterType=Enum.RaycastFilterType.Include
        p.FilterDescendantsInstances={folder}; p.RespectCanCollide=true
        bot.rayParams=p; bot.rayFolder=folder
    end
    return bot.rayParams
end
function Nav.reset(bot)
    bot.nav={generation=(bot.nav and bot.nav.generation or 0)+1}
end
-- Straight walkable segment at runner height with ground underneath.
function Nav.clear(a,b,ray)
    local delta=b-a
    if planar(delta).Magnitude<.05 then return true end
    if workspace:Raycast(a,delta,ray) then return false end
    local steps=math.max(1,math.ceil(planar(delta).Magnitude/4))
    for j=1,steps do
        local p=a:Lerp(b,j/steps)
        local hit=workspace:Raycast(p+Vector3.new(0,2,0),Vector3.new(0,-8,0),ray)
        if not hit or math.abs(hit.Position.Y-(p.Y-3))>1.6 then return false end
    end
    return true
end
-- Returns the next point to walk toward and whether a needed path failed.
-- A small goal drift keeps the path: chasing a slowly moving orb or vault
-- must not throw away the route every tick.
function Nav.destination(bot,goal,now,needsPath,folder)
    local nav=bot.nav
    if not nav then Nav.reset(bot); nav=bot.nav end
    if nav.goal then
        local drift=(goal-nav.goal).Magnitude
        local tolerance=math.max(3,.18*planar(goal-bot.pos).Magnitude)
        if drift>tolerance then Nav.reset(bot); nav=bot.nav end
    end
    nav.goal=nav.goal or goal
    if not needsPath and not nav.path and not nav.pending then return goal,false end
    if nav.path then
        while nav.index<=#nav.path do
            local waypoint=nav.path[nav.index]
            if planar(waypoint-bot.pos).Magnitude>1.25 then break end
            nav.index+=1
        end
        -- Corner cutting: skip a waypoint when the one after it is directly
        -- walkable at the same level. Checked at most a few times a second.
        if folder and nav.index<#nav.path and now>=(nav.cutAt or 0) then
            nav.cutAt=now+.35
            local after=nav.path[nav.index+1]
            if math.abs(after.Y-bot.pos.Y)<1.2 and Nav.clear(bot.pos,after,Nav.params(bot,folder)) then nav.index+=1 end
        end
        if nav.index<=#nav.path then return nav.path[nav.index],false end
        return goal,false
    end
    if not nav.pending and now>=(nav.retryAt or 0) then
        nav.pending=true; nav.retryAt=now+1.4; nav.requests=(nav.requests or 0)+1
        bot.pathRequests=(bot.pathRequests or 0)+1
        local start=bot.pos-Vector3.new(0,2.5,0)
        local finish=Vector3.new(goal.X,math.max(.5,goal.Y-1.5),goal.Z)
        task.spawn(function()
            local path=Pathfinding:CreatePath({AgentRadius=1.5,AgentHeight=4,AgentCanJump=false,WaypointSpacing=4})
            local ok=pcall(function() path:ComputeAsync(start,finish) end)
            if bot.nav~=nav then path:Destroy(); return end
            nav.pending=false
            if ok and path.Status==Enum.PathStatus.Success then
                nav.path={}; nav.index=1
                for _,w in ipairs(path:GetWaypoints()) do table.insert(nav.path,w.Position+Vector3.new(0,2.5,0)) end
                nav.failed=false
            else
                nav.failed=true
                bot.pathFailures=(bot.pathFailures or 0)+1
            end
            path:Destroy()
        end)
    end
    return goal,nav.failed==true
end
-- One movement step toward `dest`. Probes a fan of headings; a detour keeps
-- its side for a moment so a robot rounds an obstacle instead of flipping
-- left/right against it. Returns the new position or nil when boxed in.
Nav.TurnRate=4 -- radians per second while running (players carry momentum)
Nav.Personal=2.4 -- runners are solid: keep this much room from another runner
-- Turn the running heading toward `desired` no faster than a runner can, and
-- slow down through sharp turns. Returns the new heading and a speed scale.
function Nav.turn(bot,desired,dt)
    local heading=bot.heading
    if not heading or heading.Magnitude<.5 then return desired,1 end
    local dot=math.clamp(heading:Dot(desired),-1,1)
    local angle=math.acos(dot)
    local scale=.45+.55*math.max(0,dot)
    local limit=Nav.TurnRate*dt
    if angle<=limit then return desired,scale end
    local sign=heading:Cross(desired).Y>=0 and 1 or -1
    return CFrame.Angles(0,sign*limit,0):VectorToWorldSpace(heading),scale
end
local function probe(bot,dir,distance,ray,now,side,keepOut,keepRadius,others)
    local current=bot.pos
    for _,turn in ipairs({0,.65*side,-.65*side,1.3*side,-1.3*side,2.1*side,-2.1*side,math.pi}) do
        local rotated=CFrame.Angles(0,turn,0):VectorToWorldSpace(dir)
        local candidate=current+rotated*distance
        local hit=workspace:Raycast(candidate+Vector3.new(0,10,0),Vector3.new(0,-24,0),ray)
        local rise=hit and hit.Position.Y-(current.Y-3)
        local inside=keepOut and planar(candidate-keepOut).Magnitude<keepRadius and planar(candidate-keepOut).Magnitude<planar(current-keepOut).Magnitude+.01
        -- Do not step into another runner (no ghosting through crowds).
        if not inside and others then
            for _,o in ipairs(others) do
                local gap=planar(candidate-o).Magnitude
                if gap<Nav.Personal and gap<planar(current-o).Magnitude then inside=true; break end
            end
        end
        if hit and not inside and rise<2.5 and rise>-3.5 and math.abs(candidate.X)<Nav.Bounds and math.abs(candidate.Z)<Nav.Bounds then
            local wall=workspace:Raycast(current,rotated*(distance+.7),ray)
            if not wall or wall.Normal.Y>.35 then
                if turn~=0 and turn~=math.pi then bot.steerSide=turn>0 and 1 or -1; bot.steerUntil=now+1.1 end
                return Vector3.new(candidate.X,hit.Position.Y+3,candidate.Z)
            end
        end
    end
    return nil
end
-- `keepOut` (optional) is a circle centre the runner must not enter, e.g.
-- an automatic-capture bank while deliberately holding a co-op load.
function Nav.step(bot,dest,distance,folder,now,dt,keepOut,keepRadius,others)
    local diff=planar(dest-bot.pos)
    if diff.Magnitude<.01 then return bot.pos end
    local ray=Nav.params(bot,folder)
    local side=(now<(bot.steerUntil or 0) and bot.steerSide) or (bot.id%2==0 and 1 or -1)
    local dir,scale=Nav.turn(bot,diff.Unit,dt or .1)
    -- Never orbit a nearby target because of the turn limit.
    if diff.Magnitude<distance*1.5 then dir,scale=diff.Unit,1 end
    local nextPos=probe(bot,dir,distance*scale,ray,now,side,keepOut,keepRadius,others)
    -- Boxed in along the current heading: fall back to the direct fan.
    if not nextPos and dir~=diff.Unit then nextPos=probe(bot,diff.Unit,distance*.6,ray,now,side,keepOut,keepRadius,others) end
    -- Hemmed in by other runners: squeeze past rather than freeze.
    if not nextPos and others then nextPos=probe(bot,diff.Unit,distance*.6,ray,now,side,keepOut,keepRadius) end
    if nextPos then
        local moved=planar(nextPos-bot.pos)
        if moved.Magnitude>.01 then bot.heading=moved.Unit end
    end
    return nextPos
end
-- Progress toward the current objective. A robot that has not closed at least
-- 1.5 studs of distance for a while first asks for a path, then gives up the
-- objective. Purposeful waiting (staging) is excluded by the caller.
function Nav.progress(bot,key,distance,now)
    local p=bot.progress
    if not p or p.key~=key then
        bot.progress={key=key,best=distance,at=now,level=0}
        return 0
    end
    if distance<p.best-1.5 then p.best=distance; p.at=now; p.level=0; return 0 end
    local idle=now-p.at
    if idle>3.4 then p.level=2 elseif idle>1.5 then p.level=math.max(p.level,1) end
    return p.level
end
return Nav
