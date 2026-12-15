-- Soft local contact shadows under runners (robots and avatars). The place
-- renders without global shadows, so without these runners look pasted onto
-- the floor. Presentation only: no collision, query or scoring effect.
local Players=game:GetService("Players")
local G={}
G.Range=70
local function disc(parent)
    local p=Instance.new("Part"); p.Name="Runner contact shadow"; p.Shape=Enum.PartType.Cylinder
    p.Size=Vector3.new(.04,3.2,3.2); p.Material=Enum.Material.SmoothPlastic; p.Color=Color3.fromRGB(8,10,18)
    p.Transparency=.6; p.Anchored=true; p.CanCollide=false; p.CanQuery=false; p.CanTouch=false; p.CastShadow=false
    p.Parent=parent
    return p
end
-- Shadow size and strength fade with height above the floor.
function G.shape(height)
    local h=math.max(0,height-2.6)
    return math.clamp(3.4-h*.14,1.6,3.4),math.clamp(.6+h*.03,.6,.92)
end
function G.create(parent)
    local folder=Instance.new("Folder"); folder.Name="Local runner shadows"; folder.Parent=parent
    local entries={}
    local params=RaycastParams.new(); params.FilterType=Enum.RaycastFilterType.Include
    local last
    local self={}
    function self.update(focus,t)
        local dt=last and math.clamp(t-last,0,.1) or 0; last=t
        local world=workspace:FindFirstChild("Orb Rush World")
        local maps=world and world:FindFirstChild("Maps")
        local alive={}
        if maps and focus then
            params.FilterDescendantsInstances={maps}
            local runners={}
            local bots=world:FindFirstChild("Bots")
            if bots then for _,b in ipairs(bots:GetChildren()) do if b:IsA("Model") then table.insert(runners,b) end end end
            for _,player in ipairs(Players:GetPlayers()) do if player.Character then table.insert(runners,player.Character) end end
            for _,model in ipairs(runners) do
                local pos=model:GetPivot().Position
                if (pos-focus).Magnitude<G.Range then
                    local hit=workspace:Raycast(pos,Vector3.new(0,-14,0),params)
                    if hit then
                        local e=entries[model]
                        if not e then e={part=disc(folder),pos=hit.Position}; entries[model]=e end
                        -- Robots step at 10 Hz; ease the shadow so it glides with
                        -- their interpolated bodies instead of ticking.
                        local alpha=dt>0 and (1-math.exp(-dt*14)) or 1
                        e.pos=e.pos:Lerp(hit.Position,alpha)
                        local size,fade=G.shape(pos.Y-hit.Position.Y)
                        e.part.Size=Vector3.new(.04,size,size); e.part.Transparency=fade
                        e.part.CFrame=CFrame.new(e.pos+Vector3.new(0,.06,0))*CFrame.Angles(0,0,math.pi/2)
                        alive[model]=true
                    end
                end
            end
        end
        for model,e in pairs(entries) do if not alive[model] then e.part:Destroy(); entries[model]=nil end end
    end
    function self.destroy() folder:Destroy(); table.clear(entries) end
    return self
end
return G
