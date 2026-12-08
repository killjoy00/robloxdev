-- Atomic local visual assemblies. Authoritative parts, contact physics,
-- human character replication and scoring positions are never changed.
local Tags=game:GetService("CollectionService")
local P=require(game:GetService("ReplicatedStorage").Shared.PresentationRules)
local I={}
local MAX_PARTS=160
local function botOwner(part,world)
    local node=part.Parent
    while node and node~=world do
        if node:IsA("Model") and node:GetAttribute("OrbRushPersonality") then return node end
        node=node.Parent
    end
    return nil
end
function I.create(world)
    local folder=Instance.new("Folder"); folder.Name="Orb Rush interpolated visuals"; folder.Parent=workspace
    local groups={}
    local nextScan=0
    local function remove(key,g)
        for _,e in ipairs(g.parts) do
            if e.source.Parent then e.source.LocalTransparencyModifier=e.old end
        end
        if g.bot and key.Parent then key:SetAttribute("OrbRushLocalProxy",nil) end
        g.model:Destroy(); groups[key]=nil
    end
    local function add(key,spec)
        local model=Instance.new("Model"); model.Name="Visual assembly"; model.Parent=folder
        local g={model=model,parts={},root=spec.root,bot=spec.bot,cf=spec.root.CFrame}
        -- Stage every clone before hiding any source. A failed clone leaves
        -- the entire original assembly visible, not a half-replaced robot.
        for _,p in ipairs(spec.parts) do
            local proxy=p.Archivable and p:Clone()
            if not proxy then model:Destroy(); return end
            for _,child in ipairs(proxy:GetChildren()) do
                if not (child:IsA("SurfaceAppearance") or child:IsA("Decal") or child:IsA("Texture")) then child:Destroy() end
            end
            for _,tag in ipairs(Tags:GetTags(proxy)) do Tags:RemoveTag(proxy,tag) end
            proxy.Name="Visual "..p.Name; proxy.Anchored=true; proxy.CanCollide=false; proxy.CanQuery=false; proxy.CanTouch=false; proxy.CastShadow=false
            proxy.LocalTransparencyModifier=0; proxy.Parent=model
            table.insert(g.parts,{source=p,proxy=proxy,old=p.LocalTransparencyModifier,offset=spec.root.CFrame:ToObjectSpace(p.CFrame)})
        end
        if g.bot then
            g.outline=Instance.new("Highlight"); g.outline.Name="Proxy team outline"; g.outline.Adornee=model
            g.outline.DepthMode=Enum.HighlightDepthMode.Occluded; g.outline.FillTransparency=.96; g.outline.OutlineTransparency=.30; g.outline.Enabled=false; g.outline.Parent=model
            key:SetAttribute("OrbRushLocalProxy",true)
        end
        for _,e in ipairs(g.parts) do e.source.LocalTransparencyModifier=1 end
        groups[key]=g
    end
    local self={}
    function self.update(dt,t,focus,quality,motion,localRoot,state)
        local enabled=motion and quality.avatarDistance>48 and focus~=nil
        local localPos=localRoot and localRoot.Position
        -- A nearby physical platform must render exactly at its collision
        -- location; never smooth a deck that the local runner may be boarding.
        for key,g in pairs(groups) do
            if not enabled or not g.root:IsDescendantOf(world)
                or (g.root.Position-focus).Magnitude>quality.avatarDistance+10
                or (not g.bot and localPos and (g.root.Position-localPos).Magnitude<18) then
                remove(key,g)
            end
        end
        if enabled and t>=nextScan then
            nextScan=t+.5
            local found={}
            for _,p in ipairs(Tags:GetTagged("OrbRushInterpolate")) do
                if p:IsA("BasePart") and p:IsDescendantOf(world) and p.Transparency<1 then
                    local bot=botOwner(p,world)
                    if not bot then continue end -- physical mechanisms always use their native transform
                    local key=bot
                    local root=bot:FindFirstChild("HumanoidRootPart")
                    if root and (root.Position-focus).Magnitude<quality.avatarDistance
                        and (bot or not localPos or (root.Position-localPos).Magnitude>=18) then
                        local spec=found[key]
                        if not spec then spec={key=key,root=root,bot=bot~=nil,parts={},distance=(root.Position-focus).Magnitude}; found[key]=spec end
                        table.insert(spec.parts,p)
                    end
                end
            end
            local ordered={}
            for _,spec in pairs(found) do table.insert(ordered,spec) end
            table.sort(ordered,function(a,b)
                -- Small retention bias avoids rebuilding an assembly at equal distance.
                return a.distance-(groups[a.key] and 2 or 0)<b.distance-(groups[b.key] and 2 or 0)
            end)
            local used=0
            local keep={}
            for _,spec in ipairs(ordered) do
                if used+#spec.parts<=MAX_PARTS then keep[spec.key]=spec; used+=#spec.parts end
            end
            for key,g in pairs(groups) do
                local spec=keep[key]
                local same=spec and #spec.parts==#g.parts
                if same then
                    local wanted={}
                    for _,p in ipairs(spec.parts) do wanted[p]=true end
                    for _,e in ipairs(g.parts) do if not wanted[e.source] then same=false; break end end
                end
                if not same then remove(key,g) end
            end
            for key,spec in pairs(keep) do if not groups[key] then add(key,spec) end end
        end
        local alpha=P.smoothAlpha(dt,17)
        for key,g in pairs(groups) do
            local target=g.root.CFrame
            local desired=g.cf:Lerp(target,alpha)
            local delta=desired.Position-target.Position
            local maxLag=g.bot and 1.1 or .45
            if (target.Position-g.cf.Position).Magnitude>12 then desired=target
            elseif delta.Magnitude>maxLag then desired=desired+(delta.Unit*maxLag-delta) end
            g.cf=desired
            local valid=true
            for _,e in ipairs(g.parts) do
                if not e.source:IsDescendantOf(world) then valid=false; break end
            end
            if not valid then remove(key,g) else
                for _,e in ipairs(g.parts) do
                    local source,proxy=e.source,e.proxy
                    e.offset=e.offset:Lerp(target:ToObjectSpace(source.CFrame),alpha)
                    proxy.CFrame=g.cf*e.offset
                    if proxy.Color~=source.Color then proxy.Color=source.Color end
                    if proxy.Size~=source.Size then proxy.Size=source.Size end
                    if proxy.Transparency~=source.Transparency then proxy.Transparency=source.Transparency end
                end
                if g.outline then
                    local team=key:GetAttribute("OrbRushTeam")
                    g.outline.Enabled=state~=nil and state.inMatch==true and (team=="cyan" or team=="gold")
                    if g.outline.Enabled then
                        g.outline.OutlineColor=team=="cyan" and Color3.fromRGB(53,232,255) or Color3.fromRGB(255,205,70)
                        g.outline.FillColor=g.outline.OutlineColor
                    end
                end
            end
        end
    end
    return self
end
return I
