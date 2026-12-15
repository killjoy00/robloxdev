-- Polished close-range collectible display. Rotate the actual jewel meshes
-- locally, never the authoritative root. No orbiting filler cubes.
local Rules=require(game:GetService("ReplicatedStorage").Shared.Rules)
local Tween=game:GetService("TweenService")
local A={}
-- Local ground cues (no scoring authority): a soft glow pool under each orb,
-- a faint tether down to the floor for raised orbs, a sky beam over rare
-- purple orbs and a short pop ring when an orb appears nearby.
local glowColor={cyan=Color3.fromRGB(40,200,255),gold=Color3.fromRGB(255,150,0),purple=Color3.fromRGB(140,50,255)}
local glowSize={cyan=2.1,gold=2.8,purple=3.2}
local glowFade={cyan=.9,gold=.84,purple=.82}
A.GlowLimit=72; A.PopLimit=4
local function mapFolder()
    local world=workspace:FindFirstChild("Orb Rush World")
    return world and world:FindFirstChild("Maps")
end
local function floorBelow(position,maps)
    if not maps then return nil end
    local params=RaycastParams.new(); params.FilterType=Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances={maps}; params.RespectCanCollide=true
    local hit=workspace:Raycast(position,Vector3.new(0,-14,0),params)
    return hit and hit.Position
end
local function cuePart(name,shape,size,color,transparency,parent)
    local p=Instance.new("Part"); p.Name=name; p.Shape=shape; p.Size=size; p.Material=Enum.Material.Neon; p.Color=color
    p.Transparency=transparency; p.Anchored=true; p.CanCollide=false; p.CanQuery=false; p.CanTouch=false; p.CastShadow=false
    p.Parent=parent
    return p
end
local keys={cyan="spark-orb",gold="sun-orb",purple="nova-orb"}
local function release(entry)
    for _,connection in ipairs(entry.connections) do connection:Disconnect() end
    for p,old in pairs(entry.hidden) do if p.Parent then p.LocalTransparencyModifier=old end end
    entry.proxy:Destroy()
end
local function make(root,parent)
    local key=keys[root:GetAttribute("Kind")]
    local model=root:FindFirstChild("Orb jewel") or (key and root:FindFirstChild("Imported "..key))
    if not model or not model:IsA("Model") then return nil end
    local original={}
    for _,p in ipairs(model:GetDescendants()) do if p:IsA("BasePart") then table.insert(original,p) end end
    if #original==0 or #original>20 then return nil end
    local proxy=model:Clone()
    if not proxy then return nil end
    local n=0; local parts={}
    for _,p in ipairs(proxy:GetDescendants()) do
        if p:IsA("BasePart") then
            n+=1; p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
            p.LocalTransparencyModifier=0
            table.insert(parts,{part=p,offset=p:GetAttribute("OrbRushOrbOffset") or root.CFrame:ToObjectSpace(p.CFrame)})
            for _,child in ipairs(p:GetChildren()) do
                if not (child:IsA("SurfaceAppearance") or child:IsA("Decal") or child:IsA("Texture")) then child:Destroy() end
            end
        end
    end
    if n~=#original then proxy:Destroy(); return nil end
    proxy.WorldPivot=root.CFrame
    proxy.Name="Animated "..key
    proxy.Parent=parent
    local hidden={}
    for _,p in ipairs(original) do hidden[p]=p.LocalTransparencyModifier; p.LocalTransparencyModifier=1 end
    local entry={proxy=proxy,parts=parts,hidden=hidden,generation=root:GetAttribute("Generation"),source=model,count=n,dirty=false,connections={}}
    local function changed(p)
        if p:IsA("BasePart") then entry.dirty=true end
    end
    -- A partially streamed model can gain/lose mesh pieces without changing
    -- its Generation or parent. Rebuild the whole local jewel together.
    entry.connections={model.DescendantAdded:Connect(changed),model.DescendantRemoving:Connect(changed)}
    return entry
end
function A.create(parent)
    local folder=Instance.new("Folder"); folder.Name="Local polished collectibles"; folder.Parent=parent
    local entries={}
    local blocked={}
    local function unmark(root)
        local mark=blocked[root]
        if not mark then return end
        for p,old in pairs(mark.original) do if p.Parent then p.LocalTransparencyModifier=old end end
        mark.ring:Destroy(); blocked[root]=nil
    end
    local function markBlocked(root)
        local generation=root:GetAttribute("Generation")
        local mark=blocked[root]
        if mark and mark.generation~=generation then unmark(root); mark=nil end
        if not mark then
            local ring=Instance.new("BillboardGui"); ring.Name="Won't fit ring"; ring.Adornee=root
            ring.Size=UDim2.fromScale(3.2,3.2); ring.AlwaysOnTop=false; ring.MaxDistance=90; ring.Parent=folder
            local frame=Instance.new("Frame"); frame.Name="Capacity ring"; frame.Size=UDim2.fromScale(1,1)
            frame.BackgroundTransparency=1; frame.Parent=ring
            local corner=Instance.new("UICorner"); corner.CornerRadius=UDim.new(.5,0); corner.Parent=frame
            local stroke=Instance.new("UIStroke"); stroke.Color=Color3.fromRGB(148,157,176); stroke.Thickness=2; stroke.Transparency=.15; stroke.Parent=frame
            mark={ring=ring,generation=generation,original={}}; blocked[root]=mark
        end
        local function dim(p)
            if mark.original[p]==nil then mark.original[p]=p.LocalTransparencyModifier end
            p.LocalTransparencyModifier=math.max(mark.original[p],.58)
        end
        dim(root)
        for _,p in ipairs(root:GetDescendants()) do if p:IsA("BasePart") then dim(p) end end
    end
    local cues=Instance.new("Folder"); cues.Name="Local orb ground cues"; cues.Parent=parent
    local grounds={} -- [root]={generation,parts}
    local seen={} -- [root]=generation, for spawn pops
    local primed=false
    local pops=0
    local function dropGround(root)
        local g=grounds[root]
        if g then for _,p in ipairs(g.parts) do p:Destroy() end; grounds[root]=nil end
    end
    local function buildGround(root,kind,maps)
        local position=root.Position
        local floor=floorBelow(position,maps)
        if not floor then return {generation=root:GetAttribute("Generation"),parts={}} end
        local color=glowColor[kind]; local d=glowSize[kind]
        local parts={}
        local pool=cuePart("Orb floor glow",Enum.PartType.Cylinder,Vector3.new(.04,d,d),color,glowFade[kind],cues)
        pool.CFrame=CFrame.new(floor+Vector3.new(0,.05,0))*CFrame.Angles(0,0,math.pi/2)
        table.insert(parts,pool)
        local gap=position.Y-floor.Y
        if gap>3.2 then
            local tether=cuePart("Raised orb tether",Enum.PartType.Block,Vector3.new(.09,gap-1.1,.09),color,.72,cues)
            tether.CFrame=CFrame.new(floor+Vector3.new(0,(gap-1.1)/2,0))
            table.insert(parts,tether)
        end
        if kind=="purple" then
            local a0=Instance.new("Attachment"); a0.Position=Vector3.new(0,0,0); a0.Parent=pool
            local a1=Instance.new("Attachment"); a1.Parent=pool; a1.WorldPosition=floor+Vector3.new(0,22,0)
            local beam=Instance.new("Beam"); beam.Name="Rare orb beacon"; beam.Attachment0=a0; beam.Attachment1=a1
            beam.Color=ColorSequence.new(color); beam.LightEmission=1; beam.LightInfluence=0; beam.FaceCamera=true; beam.Segments=1
            beam.Width0=.85; beam.Width1=.15
            beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.30),NumberSequenceKeypoint.new(.7,.80),NumberSequenceKeypoint.new(1,1)})
            beam.Parent=pool
        end
        return {generation=root:GetAttribute("Generation"),parts=parts}
    end
    local function pop(root,kind)
        if pops>=A.PopLimit then return end
        pops+=1
        local ring=cuePart("Orb spawn pop",Enum.PartType.Cylinder,Vector3.new(.08,1,1),glowColor[kind],.25,cues)
        ring.CFrame=CFrame.new(root.Position)*CFrame.Angles(0,0,math.pi/2)
        local d=(glowSize[kind] or 3)*1.8
        local t=Tween:Create(ring,TweenInfo.new(.45,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=Vector3.new(.04,d,d),Transparency=1})
        t.Completed:Once(function() ring:Destroy(); pops-=1 end); t:Play()
    end
    local candidates={}
    local nextScan=0
    local self={}
    function self.update(orbs,focus,t,quality,motion,remainingCapacity)
        if t>=nextScan then
            nextScan=t+.25; table.clear(candidates)
            if focus then
                for _,root in ipairs(orbs:GetChildren()) do
                    if root:IsA("BasePart") and keys[root:GetAttribute("Kind")] then
                        local distance=(root.Position-focus).Magnitude
                        table.insert(candidates,{root=root,distance=distance})
                    end
                end
                table.sort(candidates,function(a,b) return a.distance<b.distance end)
            end
        end
        local maps=mapFolder()
        local groundAlive={}
        local glows=0
        local alive={}
        local blockedAlive={}
        local animated=0
        local cap=quality.avatarDistance<=48 and 5 or (quality.avatarDistance<=72 and 10 or 14)
        local range=math.min(quality.orbDistance,quality.avatarDistance<=48 and 24 or 40)
        local labelled,lit,sparkled=0,0,0
        for _,candidate in ipairs(candidates) do
            local root=candidate.root
            if root.Parent~=orbs then continue end
            local kind=root:GetAttribute("Kind")
            if not keys[kind] then continue end
            local distance=focus and (root.Position-focus).Magnitude or math.huge
            local cannotFit=remainingCapacity~=nil and (Rules.Orbs[kind] or 0)>remainingCapacity
            local generation=root:GetAttribute("Generation")
            if primed and seen[root]~=generation and motion and distance<quality.orbDistance then pop(root,kind) end
            seen[root]=generation
            if glows<A.GlowLimit and distance<quality.orbDistance+40 then
                local g=grounds[root]
                if g and g.generation~=generation then dropGround(root); g=nil end
                if not g then g=buildGround(root,kind,maps); grounds[root]=g end
                for _,p in ipairs(g.parts) do p.LocalTransparencyModifier=cannotFit and .7 or 0 end
                groundAlive[root]=true; glows+=1
            end
            if cannotFit then
                if entries[root] then release(entries[root]); entries[root]=nil end
                markBlocked(root); blockedAlive[root]=true
            else unmark(root) end
            local light=root:FindFirstChildOfClass("PointLight")
            if light then
                light.Enabled=not cannotFit and kind~="cyan" and distance<range and lit<2
                if light.Enabled then lit+=1 end
                light.Brightness=.28+(motion and .07*(.5+.5*math.sin(t*2.2+root.Position.X*.23)) or .03)
            end
            local emitter=root:FindFirstChildWhichIsA("ParticleEmitter",true)
            if emitter then
                emitter.Enabled=not cannotFit and kind=="purple" and motion and distance<14 and quality.particles>.3 and sparkled<1
                if emitter.Enabled then sparkled+=1 end
            end
            local tag=root:FindFirstChild("Orb value")
            if tag and tag:IsA("BillboardGui") then
                tag.Enabled=not cannotFit and distance<15 and labelled<2
                if tag.Enabled then labelled+=1 end
            end
            if not cannotFit and motion and distance<range and animated<cap then
                local e=entries[root]
                if e then
                    local valid=not e.dirty and e.generation==root:GetAttribute("Generation") and e.source.Parent==root
                    if valid then for p in pairs(e.hidden) do if not p:IsDescendantOf(e.source) then valid=false; break end end end
                    if not valid then release(e); entries[root]=nil; e=nil end
                end
                if not e then e=make(root,folder); entries[root]=e end
                if e then
                    animated+=1; alive[root]=true
                    local phase=t+root.Position.X*.071+root.Position.Z*.053
                    local lift=math.sin(phase*2.3)*.12
                    local yaw=phase*(kind=="cyan" and .75 or (kind=="gold" and .92 or .58))
                    local tilt=kind=="purple" and .12*math.sin(phase*1.4) or .04*math.sin(phase*2)
                    local frame=CFrame.new(root.Position+Vector3.new(0,lift,0))*CFrame.Angles(tilt,yaw,tilt*.4)
                    -- Explicit part offsets, not a stale streamed Model pivot.
                    for _,piece in ipairs(e.parts) do piece.part.CFrame=frame*piece.offset end
                end
            end
        end
        for root,e in pairs(entries) do if not alive[root] then release(e); entries[root]=nil end end
        for root in pairs(grounds) do if not groundAlive[root] then dropGround(root) end end
        for root in pairs(seen) do if root.Parent~=orbs then seen[root]=nil end end
        if focus then primed=true end
        for root in pairs(blocked) do if not blockedAlive[root] then unmark(root) end end
    end
    function self.destroy()
        for _,e in pairs(entries) do release(e) end
        for root in pairs(blocked) do unmark(root) end
        for root in pairs(grounds) do dropGround(root) end
        table.clear(entries); folder:Destroy(); cues:Destroy()
    end
    return self
end
return A
