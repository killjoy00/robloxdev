-- Async path requests for elevated/blocked targets. The match loop never yields.
local Pathfinding=game:GetService("PathfindingService")
local Nav={}
function Nav.reset(bot)
    bot.nav={generation=(bot.nav and bot.nav.generation or 0)+1}
end
function Nav.destination(bot,goal,now,needsPath)
    local nav=bot.nav
    if not nav then Nav.reset(bot); nav=bot.nav end
    if not nav.goal or (goal-nav.goal).Magnitude>3 then
        Nav.reset(bot); nav=bot.nav; nav.goal=goal
    end
    if not needsPath and not nav.path and not nav.pending then return goal,false end
    if nav.path then
        while nav.index<=#nav.path do
            local waypoint=nav.path[nav.index]
            local delta=waypoint-bot.pos
            if Vector3.new(delta.X,0,delta.Z).Magnitude>1.25 then return waypoint,false end
            nav.index+=1
        end
        return goal,false
    end
    if not nav.pending and now>=(nav.retryAt or 0) then
        nav.pending=true; nav.retryAt=now+1.4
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
            else nav.failed=true end
            path:Destroy()
        end)
    end
    return goal,nav.failed==true
end
return Nav
