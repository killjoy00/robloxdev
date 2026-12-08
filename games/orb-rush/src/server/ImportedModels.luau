-- Approved original GLB model assets. Load once, sanitize, then clone.
-- No third-party assets, runtime EditableMesh toggle, or trusted asset scripts.
local AssetService=game:GetService("AssetService")
local RS=game:GetService("ReplicatedStorage")
local Tags=game:GetService("CollectionService")
local coarseTemplates=Instance.new("Folder"); coarseTemplates.Name="OrbRushCoarseMeshes"
coarseTemplates.Parent=RS
local M={}
M.IDs={vault=74170884871666,pylon=71464205988836,rare=131551747847737,["stadium-arch"]=98268719709051,["sky-engine"]=108861365191884,["temple-portal"]=117612421319371,["reactor-core"]=85274892876624,["frost-crystal"]=113375104022000,["harbor-crane"]=89631848598578,["runner-helmet"]=84089232876724,["runner-armor"]=95603377616346,["runner-shoulder"]=121530222536543,["runner-upper-arm"]=75919040633629,["runner-gauntlet"]=89069570183313,["runner-thigh"]=85680012349882,["runner-shin"]=98787235979114,["runner-boot"]=112809922927334,["vault-receiver"]=92317872230855,["arcade-gateway"]=81442503827228}
-- Verified environment-v4 model IDs; exact source receipts in mesh/environment-receipt.json.
M.EnvironmentIDs={["stadium-arch-low"]=114833502328741,["sky-engine-low"]=117889484060488,["temple-portal-low"]=126471911920842,["reactor-core-low"]=135723520923512,["frost-crystal-low"]=89622136080605,["harbor-crane-low"]=89077513397654,["transit-kiosk"]=112792033562108,["transit-kiosk-low"]=72686406448582,["temple-relic"]=119470649410699,["temple-relic-low"]=108310593256194,["utility-station"]=75714335541177,["utility-station-low"]=103237600007490}
for name,id in pairs(M.EnvironmentIDs) do M.IDs[name]=id end
M.TrialIDs={["spark-orb"]=105001026456879,["sun-orb"]=118640073175401,["nova-orb"]=70407693418724,["companion-head"]=97128870173580,["companion-torso"]=125550464365145,["companion-shoulder"]=87203164052420,["companion-hand"]=98868399875469,["companion-boot"]=98864871289310}
for name,id in pairs(M.TrialIDs) do M.IDs[name]=id end
M.ClarityIDs={["companion-arm"]=86174697187461,["companion-thigh"]=97435644547956,["companion-shin"]=81435199548405}
for name,id in pairs(M.ClarityIDs) do M.IDs[name]=id end
local cache={}
local ready=Instance.new("BindableEvent")
local loading=false
local nextAttempt=0
local function sanitize(loaded)
    local model=Instance.new("Model")
    local count=0
    for _,object in ipairs(loaded:GetDescendants()) do
        if object:IsA("MeshPart") and count<24 then
            local p=object:Clone()
            for _,child in ipairs(p:GetChildren()) do
                if not (child:IsA("SurfaceAppearance") or child:IsA("Decal") or child:IsA("Texture")) then child:Destroy() end
            end
            p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
            p.Parent=model; count+=1
        end
    end
    if count==0 then model:Destroy(); return nil end
    return model
end
function M.preload()
    local now=os.clock()
    if loading or now<nextAttempt then return end
    loading=true; nextAttempt=now+15
    task.spawn(function()
        local order={}
        for _,name in ipairs({"spark-orb","sun-orb","nova-orb","companion-head","companion-torso","companion-shoulder","companion-hand","companion-boot"}) do if M.TrialIDs[name] then table.insert(order,name) end end
        for _,name in ipairs({"companion-arm","companion-thigh","companion-shin"}) do table.insert(order,name) end
        for _,name in ipairs({"vault","pylon","rare","stadium-arch","sky-engine","temple-portal","reactor-core","frost-crystal","harbor-crane","runner-helmet","runner-armor","runner-shoulder","runner-upper-arm","runner-gauntlet","runner-thigh","runner-shin","runner-boot","vault-receiver","arcade-gateway"}) do table.insert(order,name) end
        local environment={}
        for name in pairs(M.EnvironmentIDs) do table.insert(environment,name) end
        table.sort(environment)
        for _,name in ipairs(environment) do table.insert(order,name) end
        for _,name in ipairs(order) do
            if cache[name] then continue end
            local id=M.IDs[name]
            local ok,loaded=pcall(function() return AssetService:LoadAssetAsync(id) end)
            if ok and loaded then
                local clean=sanitize(loaded); loaded:Destroy()
                if clean then
                    cache[name]=clean
                    if string.sub(name,-4)=="-low" then
                        local copy=clean:Clone(); copy.Name=name
                        copy:SetAttribute("OrbRushTemplateParts",#copy:GetChildren())
                        copy.Parent=coarseTemplates
                    end
                    ready:Fire(name); print("ORB_RUSH_MESH_READY",name,id,#clean:GetChildren())
                else warn("Orb Rush model contained no renderable MeshParts",name,id) end
            else warn("Orb Rush model unavailable; retaining procedural fallback",name,id) end
        end
        loading=false
    end)
end
function M.whenReady(name,parent,callback)
    if cache[name] then callback(); return end
    if not M.IDs[name] then return end
    local connection,cleanup
    local function disconnect()
        if connection then connection:Disconnect(); connection=nil end
        if cleanup then cleanup:Disconnect(); cleanup=nil end
    end
    connection=ready.Event:Connect(function(key)
        if key==name then disconnect(); if parent.Parent then callback() end end
    end)
    cleanup=parent.Destroying:Connect(disconnect)
end
function M.clone(name,parent,center,targetWidth,targetHeight,tint)
    local template=cache[name]
    if not template then return nil end
    local clone=template:Clone()
    clone.Name="Imported "..name
    local _,size=clone:GetBoundingBox()
    if size.X<=0 or size.Y<=0 or size.Z<=0 then clone:Destroy(); return nil end
    local scale=targetWidth/math.max(size.X,size.Z)
    if targetHeight then scale=math.min(scale,targetHeight/size.Y) end
    clone:ScaleTo(scale)
    local cf,bounds=clone:GetBoundingBox()
    local offset=center-cf.Position+Vector3.new(0,bounds.Y/2,0)
    clone:PivotTo(clone:GetPivot()+offset)
    if tint then
        for _,p in ipairs(clone:GetChildren()) do
            if p:IsA("MeshPart") and not p:FindFirstChildOfClass("SurfaceAppearance") then p.Color=p.Color:Lerp(tint,.38) end
        end
    end
    clone.Parent=parent
    return clone
end
-- Static scenic models only. Normalize the pivot before yaw, then publish
-- the exact oriented bounding frame for the client coarse replacement.
function M.landmark(name,parent,center,width,height,tint,yaw)
    local model=M.clone(name,parent,center,width,height,tint)
    if not model then return nil end
    local cf,size=model:GetBoundingBox()
    model.WorldPivot=CFrame.new(cf.Position)
    model:PivotTo(model:GetPivot()*CFrame.Angles(0,yaw or 0,0))
    model:SetAttribute("OrbRushLODKey",name)
    model:SetAttribute("OrbRushLODFrame",model:GetPivot())
    model:SetAttribute("OrbRushLODSize",size)
    model:SetAttribute("OrbRushLODParts",#model:GetChildren())
    model:SetAttribute("OrbRushLODTint",tint)
    Tags:AddTag(model,"OrbRushMeshLOD")
    return model
end
function M.attachOrb(root,kind)
    local name=({cyan="spark-orb",gold="sun-orb",purple="nova-orb"})[kind]
    if not name then return false end
    if root:FindFirstChild("Imported "..name) then return true end
    local art=M.clone(name,root,root.Position-Vector3.new(0,root.Size.Y*.62,0),root.Size.X*1.24,root.Size.Y*1.24)
    if not art then return false end
    -- Center on actual pickup position, independent of floor-aligned asset pivot.
    local cf=art:GetBoundingBox()
    art:PivotTo(art:GetPivot()+root.Position-cf.Position)
    for _,p in ipairs(art:GetChildren()) do
        if p:IsA("MeshPart") then
            p:SetAttribute("OrbRushOrbOffset",root.CFrame:ToObjectSpace(p.CFrame))
            p.Massless=true; p.Anchored=false
            local w=Instance.new("WeldConstraint"); w.Part0=root; w.Part1=p; w.Parent=p
        end
    end
    local old=root:FindFirstChild("Imported rare")
    if old then old:Destroy() end
    root.Transparency=1
    return true
end
function M.attachRare(root)
    -- This imported model is presentation-only. The original orb remains
    -- the sole authoritative collectible and distance-check position.
    if root:FindFirstChild("Imported rare") then return true end
    local model=M.clone("rare",root,root.Position-Vector3.new(0,root.Size.Y*.57,0),root.Size.X*1.16,root.Size.Y*1.25)
    if not model then return false end
    for _,p in ipairs(model:GetChildren()) do
        if p:IsA("MeshPart") then
            p:SetAttribute("OrbRushOrbOffset",root.CFrame:ToObjectSpace(p.CFrame))
            p.Massless=true; p.Anchored=false
            local w=Instance.new("WeldConstraint"); w.Part0=root; w.Part1=p; w.Parent=p
        end
    end
    root.Transparency=1
    return true
end
return M
