-- Read-only ephemeral task against the existing Orb Rush place context.
assert(game.PlaceId==130425295935465 and game.GameId==10780662936,"wrong place")
local folder=Instance.new("Folder"); folder.Name="OrbRushPolishEphemeralProbe"; folder.Parent=workspace
local deadline=os.clock()+25
local loaded={}
repeat
    for _,name in ipairs({"vault","pylon","rare"}) do
        if not loaded[name] then
            local clone=__Imported.clone(name,folder,Vector3.new(0,100,0),5,9)
            if clone then
                local meshCount=0
                for _,p in ipairs(clone:GetDescendants()) do
                    if p:IsA("MeshPart") then
                        meshCount+=1; assert(not p.CanCollide and not p.CanQuery and not p.CanTouch,"mesh collision")
                    end
                    assert(not p:IsA("LuaSourceContainer"),"script retained")
                end
                assert(meshCount>0,"no MeshParts")
                loaded[name]=meshCount; clone:Destroy()
            end
        end
    end
    if loaded.vault and loaded.pylon and loaded.rare then break end
    task.wait(.4)
until os.clock()>=deadline
assert(loaded.vault and loaded.pylon and loaded.rare,"missing mesh model: "..game:GetService("HttpService"):JSONEncode(loaded))
local counts={}
for _,id in ipairs({"stadium","sky","temple","reactor","frost","harbor"}) do
    local map=__Arena.build(folder,id)
    assert(map.mechanism and map.folder.Parent==folder,id)
    local meshCount=0
    for _,p in ipairs(map.folder:GetDescendants()) do if p:IsA("MeshPart") then meshCount+=1 end end
    assert(meshCount>=3,id.." mesh not integrated")
    local r=map.mechanism
    __StageMechanics.step(r,0,{})
    if r.gate then
        assert(not r.gate.CanCollide and r.active,"gate open")
        __StageMechanics.step(r,8,{})
        assert(r.gate.CanCollide and not r.active,"gate close")
        local dummy=Instance.new("Part"); dummy.Position=r.origin+Vector3.new(0,3,0)
        __StageMechanics.step(r,8,{dummy})
        assert(not r.gate.CanCollide and r.active,"gate occupied hold")
        dummy:Destroy()
    elseif r.deck then
        __StageMechanics.step(r,3,{})
        local from=r.deck.Position
        local dummy=Instance.new("Part"); dummy.Anchored=true; dummy.Position=from+Vector3.new(0,3.5,0); dummy.Parent=folder
        local st={accepted=dummy.Position,windowPos=dummy.Position}
        __StageMechanics.step(r,3.1,{dummy})
        assert(r.delta.Magnitude>0 and r.delta.Magnitude<3,"shuttle delta")
        local before=dummy.Position
        __StageMechanics.carry(r,dummy,st)
        assert((dummy.Position-before-r.delta).Magnitude<.01,"shuttle transport")
        assert((st.accepted-dummy.Position).Magnitude<.01,"transport credit")
        dummy:Destroy()
    else
        assert(r.active,"boost initially active")
        __StageMechanics.step(r,r.config.open+.2,{})
        assert(not r.active,"boost recharge")
    end
    counts[id]=meshCount
    map.folder:Destroy()
end
local orbFolder=Instance.new("Folder"); orbFolder.Parent=folder
local orb=__Arena.orb(orbFolder,"purple",Vector3.new(0,100,0))
assert(orb:IsA("BasePart") and orb:GetAttribute("Kind")=="purple")
assert(orb.Transparency==1 and orb:FindFirstChild("Imported rare"),"rare mesh not attached")
for _,p in ipairs(orb:GetDescendants()) do
    if p:IsA("MeshPart") then
        assert(not p.CanCollide and not p.CanQuery and p:FindFirstChildOfClass("WeldConstraint"),"rare mesh attachment")
    end
end
local pose=__MotionPose.sample(20,1,"dash",.18)
assert(pose.root[1]<-.3 and pose.ls[1]>.5,"dash pose")
folder:Destroy()
return "ORB_POLISH_ENGINE_PASS",game.PlaceVersion,loaded,counts
