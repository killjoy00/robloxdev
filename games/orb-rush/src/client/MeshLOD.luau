-- True locally swapped mesh resolutions. Server high-detail models are never
-- moved or destroyed. A coarse template is cloned only when needed.
local Tags=game:GetService("CollectionService")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local Content=game:GetService("ContentProvider")
local Rules=require(RS.Shared.MeshLodRules)
local LOD={}
function LOD.create(world)
    local localFolder=Instance.new("Folder"); localFolder.Name="Orb Rush coarse architecture"; localFolder.Parent=workspace
    local entries={}
    local nextScan=0
    local prepared={}
    local function templateReady(template)
        if not template:IsA("Model") then return false end
        local count=0
        for _,p in ipairs(template:GetDescendants()) do if p:IsA("MeshPart") then count+=1 end end
        if count==0 or count~=template:GetAttribute("OrbRushTemplateParts") then return false end
        local status=prepared[template]
        if status=="ready" then return true end
        if status=="loading" or (type(status)=="number" and os.clock()<status) then return false end
        prepared[template]="loading"
        task.spawn(function()
            local failed=false
            local ok=pcall(function()
                Content:PreloadAsync({template},function(_,assetStatus)
                    if assetStatus~=Enum.AssetFetchStatus.Success then failed=true end
                end)
            end)
            prepared[template]=(ok and not failed and template.Parent) and "ready" or os.clock()+15
        end)
        return false
    end
    local function restore(e)
        for part,old in pairs(e.hidden or {}) do if part.Parent then part.LocalTransparencyModifier=old end end
        e.hidden={}
        if e.proxy then e.proxy:Destroy(); e.proxy=nil end
    end
    local function swap(model,e,templates)
        local key=model:GetAttribute("OrbRushLODKey")
        local target=model:GetAttribute("OrbRushLODSize")
        local frame=model:GetAttribute("OrbRushLODFrame")
        local template=key and templates:FindFirstChild(key.."-low")
        if not template or typeof(target)~="Vector3" or typeof(frame)~="CFrame" or not templateReady(template) then return false end
        local originals={}
        local cameraRelief=false
        for _,p in ipairs(model:GetDescendants()) do
            if p:IsA("MeshPart") then
                if p.CanCollide or p.CanTouch or p.CanQuery or not p.Anchored then return false end
                table.insert(originals,p)
                if Tags:HasTag(p,"OrbRushCameraRelief") then cameraRelief=true end
            end
        end
        if #originals~=(model:GetAttribute("OrbRushLODParts") or -1) then return false end
        local proxy=template:Clone()
        local _,size=proxy:GetBoundingBox()
        if size.X<=0 or size.Y<=0 or size.Z<=0 then proxy:Destroy(); return false end
        local scale=Rules.scale({target.X,target.Y,target.Z},{size.X,size.Y,size.Z})
        proxy:ScaleTo(proxy:GetScale()*scale)
        local cf=proxy:GetBoundingBox()
        proxy.WorldPivot=CFrame.new(cf.Position)
        local _,coarseSize=proxy:GetBoundingBox()
        -- Keep the foundation on the same ground plane even if the coarse
        -- silhouette is slightly shorter than the original.
        proxy:PivotTo(frame+Vector3.new(0,(coarseSize.Y-target.Y)/2,0))
        local tint=model:GetAttribute("OrbRushLODTint")
        for _,p in ipairs(proxy:GetDescendants()) do
            if p:IsA("MeshPart") then
                p.LocalTransparencyModifier=0; p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
                if cameraRelief then Tags:AddTag(p,"OrbRushCameraRelief") end
                if tint and not p:FindFirstChildOfClass("SurfaceAppearance") then p.Color=p.Color:Lerp(tint,.38) end
            end
        end
        proxy.Name=model.Name.." coarse"; proxy.Parent=localFolder
        for _,p in ipairs(originals) do e.hidden[p]=p.LocalTransparencyModifier; p.LocalTransparencyModifier=1 end
        e.proxy=proxy
        return true
    end
    local self={}
    function self.update(t,focus,low)
        if t<nextScan then return end
        nextScan=t+.40
        local templates=RS:FindFirstChild("OrbRushCoarseMeshes")
        for template in pairs(prepared) do if not template.Parent then prepared[template]=nil end end
        local found={}
        for _,model in ipairs(Tags:GetTagged("OrbRushMeshLOD")) do
            if model:IsA("Model") and model:IsDescendantOf(world) then
                local frame=model:GetAttribute("OrbRushLODFrame")
                if frame then found[model]=focus and (frame.Position-focus).Magnitude or 0 end
            end
        end
        for model,e in pairs(entries) do
            if found[model]==nil then restore(e); entries[model]=nil end
        end
        for model,distance in pairs(found) do
            local e=entries[model]
            if not e then e={hidden={}}; entries[model]=e end
            -- If a streaming update changes membership, restore and try again.
            if e.proxy then
                local count=0
                for _,p in ipairs(model:GetDescendants()) do if p:IsA("MeshPart") then
                    count+=1
                    if e.hidden[p]==nil then restore(e); break end
                end end
                if count~=(model:GetAttribute("OrbRushLODParts") or -1) then restore(e) end
            end
            if Rules.coarse(distance,e.proxy~=nil,low,UIS.TouchEnabled) then
                if not e.proxy and templates then swap(model,e,templates) end
            elseif e.proxy then restore(e) end
        end
    end
    function self.destroy()
        for _,e in pairs(entries) do restore(e) end
        table.clear(entries); table.clear(prepared); localFolder:Destroy()
    end
    return self
end
return LOD
