-- Visual-only interpolation of server-owned, anchored scenery and bot parts.
-- Never change the source CFrame, collisions, or scoring position.
local Tags=game:GetService("CollectionService")
local P=require(game:GetService("ReplicatedStorage").Shared.PresentationRules)
local I={}
function I.create(world)
    local folder=Instance.new("Folder"); folder.Name="Orb Rush interpolated visuals"; folder.Parent=workspace
    local entries={}
    local nextScan=0
    local function remove(p,e)
        if p.Parent then p.LocalTransparencyModifier=e.old end
        e.proxy:Destroy(); entries[p]=nil
    end
    local function add(p)
        if entries[p] or not p.Archivable then return end
        local proxy=p:Clone()
        if not proxy then return end
        for _,child in ipairs(proxy:GetChildren()) do
            if not (child:IsA("SurfaceAppearance") or child:IsA("Decal") or child:IsA("Texture")) then child:Destroy() end
        end
        for _,tag in ipairs(Tags:GetTags(proxy)) do Tags:RemoveTag(proxy,tag) end
        proxy.Name="Visual "..p.Name; proxy.Anchored=true; proxy.CanCollide=false; proxy.CanQuery=false; proxy.CanTouch=false; proxy.CastShadow=false
        proxy.LocalTransparencyModifier=0; proxy.Parent=folder
        entries[p]={proxy=proxy,old=p.LocalTransparencyModifier}
        p.LocalTransparencyModifier=1
    end
    local self={}
    function self.update(dt,t,focus,quality,motion)
        local enabled=motion and quality.avatarDistance>48 and focus~=nil
        if t>=nextScan or not enabled then
            nextScan=t+.5
            local count=0
            for p,e in pairs(entries) do
                if not enabled or not p:IsDescendantOf(world) or (p.Position-focus).Magnitude>quality.avatarDistance+10 then remove(p,e)
                else count+=1 end
            end
            if enabled then
                for _,p in ipairs(Tags:GetTagged("OrbRushInterpolate")) do
                    if count>=160 then break end
                    if p:IsA("BasePart") and p:IsDescendantOf(world) and not entries[p] and p.Transparency<1 and (p.Position-focus).Magnitude<quality.avatarDistance then
                        add(p); if entries[p] then count+=1 end
                    end
                end
            end
        end
        local alpha=P.smoothAlpha(dt,17)
        for p,e in pairs(entries) do
            if not p.Parent then remove(p,e) else
                local proxy=e.proxy
                local target=p.CFrame
                proxy.CFrame=(target.Position-proxy.Position).Magnitude>12 and target or proxy.CFrame:Lerp(target,alpha)
                if proxy.Color~=p.Color then proxy.Color=p.Color end
                if proxy.Transparency~=p.Transparency then proxy.Transparency=p.Transparency end
            end
        end
    end
    return self
end
return I
