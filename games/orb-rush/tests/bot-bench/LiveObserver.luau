-- Live-round observer for Studio acceptance (Server data model, during a
-- real Play round with a human). Samples the actual robot models and their
-- declared objectives; reads only. Paste into the Server command context:
--   return require(game.ServerStorage.OrbRushBotBench.LiveObserver).watch(20)
local Players=game:GetService("Players")
local HttpService=game:GetService("HttpService")
local O={}
local function flat(v) return Vector3.new(v.X,0,v.Z) end
-- Bots are found through the models in Workspace.OrbRush.Bots; their
-- server-side state is reached via the match loop's bot table when exposed.
local function botModels()
    local out={}
    for _,m in ipairs(workspace:GetDescendants()) do
        if m:IsA("Model") and m:GetAttribute("OrbRushPlaystyle") then table.insert(out,m) end
    end
    return out
end
function O.watch(seconds)
    local samples={}
    local rows={}
    local t0=os.clock()
    while os.clock()-t0<seconds do
        local players={}
        for _,p in ipairs(Players:GetPlayers()) do
            local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if root then table.insert(players,root.Position) end
        end
        local models=botModels()
        for _,m in ipairs(models) do
            local name=m.Name
            local row=rows[name] or {playstyle=m:GetAttribute("OrbRushPlaystyle"),path={},carry={},still=0,near=0,samples=0,distance=0,objectives={},changes=0}
            rows[name]=row
            local pos=m:GetPivot().Position
            if row.last then
                local moved=flat(pos-row.last).Magnitude
                row.distance+=moved
                if moved<.5 then row.still+=1 end
            end
            row.last=pos
            row.samples+=1
            local objective=m:GetAttribute("OrbRushObjective") or "?"
            row.objectives[objective]=(row.objectives[objective] or 0)+1
            if row.lastObjective and row.lastObjective~=objective then row.changes+=1 end
            row.lastObjective=objective
            local near=0
            for _,other in ipairs(models) do if other~=m and flat(other:GetPivot().Position-pos).Magnitude<=7 then near+=1 end end
            for _,p in ipairs(players) do if flat(p-pos).Magnitude<=7 then near+=1 end end
            if near>=2 then row.near+=1 end
            if row.samples%4==1 then
                table.insert(row.path,string.format("%d,%d",math.floor(pos.X+.5),math.floor(pos.Z+.5)))
                table.insert(row.carry,m:GetAttribute("OrbRushCarry") or 0)
            end
        end
        table.insert(samples,#models)
        task.wait(.5)
    end
    local out={seconds=seconds,bots={}}
    for name,row in pairs(rows) do
        out.bots[name]={playstyle=row.playstyle,samples=row.samples,stillShare=math.floor(row.still/math.max(1,row.samples-1)*100+.5)/100,
            crowdedShare=math.floor(row.near/math.max(1,row.samples)*100+.5)/100,distance=math.floor(row.distance),objectives=row.objectives,objectiveChanges=row.changes,path=table.concat(row.path," "),carry=table.concat(row.carry,",")}
    end
    return HttpService:JSONEncode(out)
end
return O
