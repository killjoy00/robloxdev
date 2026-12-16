-- Isolated engine construction probe. No SavePlaceAsync, persistence, players,
-- live match simulation, scoring changes or publication.
assert(game.PlaceId==130425295935465 and game.GameId==10780662936,"wrong place")
local folder=Instance.new("Folder"); folder.Name="OrbRushTrialEphemeralProbe"; folder.Parent=workspace
local names={"spark-orb","sun-orb","nova-orb","companion-head","companion-torso","companion-shoulder","companion-hand","companion-boot","companion-arm","companion-thigh","companion-shin"}
local loaded={}
local deadline=os.clock()+55
repeat
    for _,name in ipairs(names) do
        if not loaded[name] then
            local clone=__Imported.clone(name,folder,Vector3.new(0,100,0),5,9)
            if clone then
                local count=0
                for _,p in ipairs(clone:GetDescendants()) do
                    if p:IsA("MeshPart") then
                        count+=1; assert(not p.CanCollide and not p.CanTouch and not p.CanQuery)
                    end
                    assert(not p:IsA("LuaSourceContainer"),"untrusted script retained")
                end
                assert(count>0,name); loaded[name]=count; clone:Destroy()
            end
        end
    end
    local n=0; for _ in pairs(loaded) do n+=1 end
    if n==#names then break end
    task.wait(.35)
until os.clock()>=deadline
for _,name in ipairs(names) do assert(loaded[name],"asset not loadable: "..name) end
local lobby=__Arena.lobby(folder)
local parts,billboards,displays,prompts,floorLabels=0,0,0,0,0
for _,obj in ipairs(lobby.folder:GetDescendants()) do
    if obj:IsA("BasePart") then parts+=1
    elseif obj:IsA("BillboardGui") then billboards+=1
    elseif obj:IsA("SurfaceGui") then
        if obj.Name=="Floor label" then floorLabels+=1; assert(obj.Face==Enum.NormalId.Top and not obj.AlwaysOnTop)
        else displays+=1 end
    elseif obj:IsA("ProximityPrompt") then prompts+=1 end
end
assert(parts<=145 and billboards<=6 and displays==1 and prompts==3 and floorLabels==17,"lobby clutter or lost destinations")
local landmark=lobby.folder:FindFirstChild("Orb Rush landmark")
assert(landmark and landmark:FindFirstChild("Landmark orb") and landmark:FindFirstChild("Landmark plinth"),"missing focal landmark")
for _,part in ipairs(landmark:GetDescendants()) do
    if part:IsA("BasePart") then assert(not part.CanCollide and part.Position.Z<__Arena.Lobby.Z-28,"landmark overlaps playable plaza") end
end
assert(lobby.folder:FindFirstChild("OrbRushQueuePrompt",true) and lobby.folder:FindFirstChild("Queue sign",true))
assert(#lobby.checkpoints==11 and #lobby.activities.sprint.points==6 and lobby.activities.reflex==nil)
assert(lobby.folder:FindFirstChild("Lobby deck").CanCollide and lobby.spawn.CanCollide)
assert(lobby.board.Parent:IsA("SurfaceGui"))
local panel=lobby.board.Parent.Parent
assert(panel.Name=="Leaderboard screen" and panel.Position.Y-panel.Size.Y/2<=3,"leaderboard must be wall-mounted")
for _,name in ipairs({"Locker floor","Play floor","Match screen","Season screen","Champion screen","Champions sign","Arrival wing","Arrival accent"}) do
    assert(not lobby.folder:FindFirstChild(name,true),name.." reintroduced")
end
assert(not lobby.folder:FindFirstChild("Training") and not lobby.folder:FindFirstChild("reflex label",true))
assert(lobby.champion.Parent==lobby.board.Parent and lobby.championAvatar.Parent==lobby.board.Parent)
assert(not lobby.champion.Visible and not lobby.championAvatar.Visible and not lobby.championDivider.Visible and lobby.champion.Text=="","empty champion placeholder")
local practiceRoot=Instance.new("Part"); practiceRoot.Anchored=true; practiceRoot.Parent=folder
local practiceCharacter=Instance.new("Model"); practiceCharacter.Parent=folder
local practicePlayer={Character=practiceCharacter}
local practiceState={tutorial=3,queued=true,trial={next=1,best=0,finished=0},activityBests={},activity=__Arcade.activityStart("sprint",10,1,0)}
local practiceFX={FireClient=function() end}
local now=10
local finished={}
local function practiceAt(pos)
    practiceRoot.Position=pos; now+=1
    return __LobbyPractice.step(practicePlayer,practiceState,practiceRoot,{},lobby,function() return now end,function() error("unexpected reposition") end,function() return pos end,practiceFX,function(_,kind,elapsed) finished[kind]=elapsed end)
end
for _,pos in ipairs(lobby.activities.sprint.points) do practiceAt(pos) end
assert(practiceState.activity.finished==6 and finished.sprint==6 and practiceState.queued)
practiceState.activity=nil
for _,pos in ipairs(lobby.checkpoints) do practiceAt(pos) end
assert(practiceState.trial.finished==10 and finished.parkour==10 and practiceState.queued)
practiceRoot:Destroy(); practiceCharacter:Destroy()
-- Verify the open central approach from actual rotated part geometry.
local lobbyBlocks={}
for _,p in ipairs(lobby.folder:GetDescendants()) do
    if p:IsA("BasePart") and p.Transparency<.95 and __ClarityPlan.corridor(__ArenaClarity.bounds(p)) then
        table.insert(lobbyBlocks,p.Name)
    end
end
assert(#lobbyBlocks==0,"lobby sightline obstructions: "..table.concat(lobbyBlocks,", "))
assert(math.abs(lobby.podium[1].X-__ClarityPlan.podium[1])<.01)
-- Independently check a direct line to each fixed display and destination
-- from low, normal and elevated spawn eye heights, not only the central strip.
local sightTargets={}
for _,name in ipairs({"Leaderboard screen","Locker sign","Queue sign","Trial start","Trial finish","sprint label","Lobby main sign"}) do
    local target=lobby.folder:FindFirstChild(name,true)
    assert(target and target:IsA("BasePart"),name)
    table.insert(sightTargets,target)
end
local sightReport={}
for _,target in ipairs(sightTargets) do
    local clear=0; local blocked={}
    for _,height in ipairs({2.8,4.5,7}) do
        local from=lobby.spawn.Position+Vector3.new(0,height,0)
        local hit=__ArenaClarity.sightline(lobby.folder,from,target.Position,target)
        if not hit then clear+=1 else table.insert(blocked,hit.Name) end
    end
    assert(clear>=2,target.Name.." sightline obstructed: "..table.concat(blocked,", "))
    sightReport[target.Name]=clear
end
-- Negative control: invisible-to-physics decoration must still block vision.
local visualBlock=Instance.new("Part")
visualBlock.Name="Sightline negative control"; visualBlock.Anchored=true; visualBlock.CanCollide=false; visualBlock.CanTouch=false; visualBlock.CanQuery=false
local eye=lobby.spawn.Position+Vector3.new(0,4.5,0)
local target=sightTargets[1]
visualBlock.Size=Vector3.new(2,2,2); visualBlock.Position=(eye+target.Position)/2; visualBlock.Parent=lobby.folder
assert(__ArenaClarity.sightline(lobby.folder,eye,target.Position,target)==visualBlock,"noncolliding visual blocker missed")
visualBlock:Destroy()
local mapReport={}
local Tags=game:GetService("CollectionService")
for _,id in ipairs(__Rules.Maps) do
    local map=__Arena.build(folder,id,nil,nil,true) -- explicit legacy hardware regression fixture
    local topology=map.topology; local spec=__ArenaLayoutPlan.Maps[id]
    assert(topology.name==spec.name and #topology.decks==#spec.decks,id.." wrong authored topology")
    local ray=RaycastParams.new(); ray.FilterType=Enum.RaycastFilterType.Include; ray.FilterDescendantsInstances={map.folder}; ray.RespectCanCollide=true
    local routeChecks=0
    for _,deck in ipairs(topology.decks) do
        local hit=workspace:Raycast(deck.pos+Vector3.new(0,6,0),Vector3.new(0,-12,0),ray)
        assert(hit and hit.Instance==deck.part and math.abs(hit.Position.Y-deck.pos.Y)<.05,id.." missing physical deck")
        for _,ramp in ipairs(deck.ramps) do
            local previous=0
            for i=0,12 do
                local p=ramp.base:Lerp(ramp.top,i/12)
                local h=workspace:Raycast(p+Vector3.new(0,10,0),Vector3.new(0,-18,0),ray)
                assert(h and math.abs(h.Position.Y-p.Y)<1,id.." unsupported ramp sample")
                if i>0 then assert(math.abs(h.Position.Y-previous)<1.5,id.." ramp discontinuity") end
                previous=h.Position.Y; routeChecks+=1
            end
        end
    end
    for _,node in ipairs(map.orbNodes) do
        local h=workspace:Raycast(node.pos+Vector3.new(0,6,0),Vector3.new(0,-12,0),ray)
        assert(h and math.abs(node.pos.Y-h.Position.Y-2)<.65,id.." unreachable elevated orb node")
    end
    local solids=__ArenaClarity.solids(map.folder,map.mechanism)
    if map.mechanism.deck then
        local found=false
        for _,entry in ipairs(solids) do if entry.part==map.mechanism.deck then
            found=true
            assert(entry.bounds.x==map.mechanism.origin.X and entry.bounds.hx>=map.mechanism.deck.Size.X/2+map.mechanism.sweepHalf)
        end end
        assert(found,"missing continuous shuttle envelope")
    end
    local blockers={}
    for _,zone in ipairs(__ArenaClarity.zones(map)) do
        local blocker=__ArenaClarity.obstruction(zone,solids)
        if blocker then table.insert(blockers,zone.name..":"..blocker.Name) end
    end
    assert(#blockers==0,id.." blocked protected areas: "..table.concat(blockers,", "))
    assert(__ArenaClarity.scenicModel(map.scenery),id.." scenery intrudes onto field")
    for _,obj in ipairs(map.folder:GetDescendants()) do
        if obj:IsA("BasePart") and obj.CanCollide then
            assert(obj.Name~="Cargo stack" and obj.Name~="Ruined stone gate" and obj.Name~="Research block" and obj.Name~="Reactor housing" and obj.Name~="Track divider" and obj.Name~="Cargo container",id.." legacy decorative collision")
        end
    end
    -- Moving vault visual ring must stay out of the route and ground pad headroom.
    for _,pos in ipairs(map.vaults) do
        __Arena.setVault(map,pos)
        assert(map.activeVault and map.activeVault.Parent==map.folder)
        for _,p in ipairs(map.activeVault:GetDescendants()) do if p:IsA("BasePart") then assert(not p.CanCollide and not p.CanQuery and not p.CanTouch) end end
    end
    -- Exercise the actual mechanism through its cycle, not simply its
    -- construction pose. Every protected volume is checked at each step.
    local route=map.mechanism
    local phaseChecks=0
    local viewChecks,clearViews,sceneryBlocks=0,0,0
    local rider,history
    if route.deck then
        assert(not Tags:HasTag(route.deck,"OrbRushInterpolate") and not Tags:HasTag(route.strip,"OrbRushInterpolate"),"physical deck has smoothing proxy tag")
        rider=Instance.new("Part"); rider.Anchored=true; rider.CanCollide=false
        __StageMechanics.step(route,0,{})
        rider.Position=route.deck.Position+Vector3.new(0,3.5,0)
        history={accepted=rider.Position,windowPos=rider.Position}
    end
    local targets={}
    for _,pad in ipairs(map.pads) do table.insert(targets,pad.pos) end
    table.insert(targets,Vector3.zero)
    for _,vault in ipairs(map.vaults) do table.insert(targets,vault) end
    local period=route.config.period
    for sample=0,48 do
        local elapsed=period*sample/48
        __StageMechanics.step(route,elapsed,{})
        if rider then
            __StageMechanics.carry(route,rider,history)
            assert((rider.Position-(route.deck.Position+Vector3.new(0,3.5,0))).Magnitude<.05,"shuttle passenger separated")
            assert((rider.Position-history.accepted).Magnitude<.05 and (rider.Position-history.windowPos).Magnitude<.05,"shuttle movement credit differs")
        end
        local currentSolids=__ArenaClarity.solids(map.folder)
        for _,zone in ipairs(__ArenaClarity.zones(map)) do
            local block=__ArenaClarity.obstruction(zone,currentSolids)
            assert(not block,id.." mechanism phase "..sample.." obstructs "..zone.name..(block and (" : "..block.Name) or ""))
            phaseChecks+=1
        end
        if sample%12==0 then
            -- Four actual mechanism phases + repeat at cycle end. Sample the
            -- camera following a runner at three approach distances, two
            -- zooms and four bearings. Structural occlusion is reported,
            -- not silently classified as a decorative defect.
            local visible=__ArenaClarity.visibleParts(map.folder)
            for _,target in ipairs(targets) do
                local nearClear=0
                for _,direction in ipairs({Vector3.xAxis,-Vector3.xAxis,Vector3.zAxis,-Vector3.zAxis}) do
                    for _,distance in ipairs({4,9,14}) do
                        local runner=target+direction*distance+Vector3.new(0,3,0)
                        for _,zoom in ipairs({7,16}) do
                            local eye=runner+direction*zoom+Vector3.new(0,4,0)
                            if math.abs(eye.X)<=55 and math.abs(eye.Z)<=55 then
                                viewChecks+=1
                                local aim=target+Vector3.new(0,1.2,0)
                                local avatar=runner+Vector3.new(0,1,0)
                                local hit=__ArenaClarity.sightlineParts(visible,eye,aim,nil)
                                local bodyHit=__ArenaClarity.sightlineParts(visible,eye,avatar,nil)
                                local decor=function(p) return Tags:HasTag(p,"OrbRushCameraRelief") end
                                if __ArenaClarity.sightlineParts(visible,eye,aim,nil,decor) or __ArenaClarity.sightlineParts(visible,eye,avatar,nil,decor) then sceneryBlocks+=1 end
                                if not hit and not bodyHit then
                                    clearViews+=1
                                    if zoom==7 then nearClear+=1 end
                                end
                            end
                        end
                    end
                end
                assert(nearClear>0,id.." no clear near-camera approach to "..tostring(target).." at "..elapsed)
            end
        end
    end
    if rider then rider:Destroy() end
    if route.gate then
        local occupant=Instance.new("Part"); occupant.Anchored=true; occupant.Position=route.origin+Vector3.new(0,3,0)
        __StageMechanics.step(route,route.config.open+.1,{occupant})
        assert(not route.gate.CanCollide and route.displayStatus=="SAFE HOLD","occupied gate closed")
        __StageMechanics.step(route,route.config.open+.2,{})
        assert(route.gate.CanCollide and route.displayStatus=="CLOSED","unoccupied gate did not close")
        occupant:Destroy()
    end
    assert(sceneryBlocks==0,id.." decorative sightline intrusion")
    local expected=({stadium=5,sky=5,temple=4,reactor=5,frost=4,harbor=4})[id]
    assert(#map.pads==expected,id.." pad count")
    mapReport[id]={pads=#map.pads,moved=map.padMoves,vaultMoves=map.vaultMoves,spawnMoves=map.spawnMoves,protected=#map.pads+4+#map.spawns,obstructions=#blockers,phaseChecks=phaseChecks,viewChecks=viewChecks,clearViews=clearViews,sceneryBlocks=sceneryBlocks}
    local rush=__RushFeatures.build(map,"power")
    assert(#rush.rails==2,id.." missing routes")
    local testRider=Instance.new("Part"); testRider.Anchored=true; testRider.Parent=folder
    local dummyHum={}
    local solids=__ArenaClarity.solids(map.folder,map.mechanism)
    for _,rail in ipairs(rush.rails) do
        assert(not rail.line.CanCollide and not rail.line.CanQuery)
        assert(__RushFeatures.railAt(rush,rail.center+Vector3.new(0,3,0),rail.axis)==rail)
        for i=-rail.half,rail.half do
            local p=rail.center+rail.axis*i
            assert(not __ArenaClarity.obstruction({x=p.X,y=0,z=p.Z,radius=1.8,height=5.2},solids),id.." rail blocked")
        end
        testRider.Position=rail.center+Vector3.new(0,3,0)
        testRider.AssemblyLinearVelocity=rail.axis*20
        local runnerState={dashUntil=0,railAt=0,boostUntil=0,boostStart=0}
        assert(__RushFeatures.ride(rush,testRider,dummyHum,runnerState,5)==rail)
        assert(dummyHum.WalkSpeed==34 and math.abs(runnerState.boostUntil-5.3)<.001,"rail speed window")
        assert(__RushFeatures.ride(rush,testRider,dummyHum,runnerState,5.2)==rail and runnerState.boostStart==5 and math.abs(runnerState.boostUntil-5.5)<.001,"contiguous boost interval lost")
        assert(not __RushFeatures.railAt(rush,testRider.Position,rail.cross),"directional bot rail check changed")
        runnerState.railRide=nil; testRider.AssemblyLinearVelocity=rail.cross*20; runnerState.railAt=0
        assert(__RushFeatures.ride(rush,testRider,dummyHum,runnerState,7)==rail,"diagonal human rail entry failed")
    end
    testRider:Destroy()
    __RushFeatures.updateRoutes(rush,9)
    assert(not rush.rails[2].active and not __RushFeatures.railAt(rush,rush.rails[2].center+Vector3.new(0,3,0),rush.rails[2].axis))
    __RushFeatures.updateRoutes(rush,18); assert(rush.rails[2].active)
    local collectFolder=Instance.new("Folder"); collectFolder.Parent=folder
    local field=__OrbField.create(collectFolder,Random.new(12),function() return map,"PLAYING",60,true end)
    __RushFeatures.spawnPowers(rush,map,field,1,90); assert(#rush.pickups==3,id.." power pickups")
    assert(#__RushFeatures.targets(rush)==3)
    for _,pickup in ipairs(rush.pickups) do
        for _,zone in ipairs(__ArenaClarity.zones(map)) do
            local delta=pickup.part.Position-Vector3.new(zone.x,0,zone.z)
            assert(zone.y>=3 or Vector3.new(delta.X,0,delta.Z).Magnitude>=zone.radius+1.5,id.." pickup overlaps protected site")
        end
    end
    local pickup=rush.pickups[1]; local got=nil
    local runner={id=1,slot=1,p=true,pos=pickup.part.Position}
    local before=#rush.pickups
    __RushFeatures.collectPowers(rush,{runner},1,function(c,kind) assert(c==runner); got=kind end)
    assert(got==pickup.kind and __RushFeatures.power(rush,1,1)==got and #rush.pickups==before-1)
    __RushFeatures.dropPower(rush,1); assert(not __RushFeatures.power(rush,1,1))
    __RushFeatures.clearPickups(rush); assert(#rush.pickups==0)
    __RushFeatures.spawnPowers(rush,map,field,40,10); assert(#rush.pickups==0,"final bank spawned powers")
    rush.mode="solo"; __RushFeatures.spawnPowers(rush,map,field,40,50); assert(#rush.pickups==0,"classic mode spawned powers"); rush.mode="power"
    local count=field.wave({pattern="storm"},map.hotspots[1],8,0)
    assert(count>0,id.." missing storm orbs")
    local start={}; for _,orb in ipairs(collectFolder:GetChildren()) do start[orb]=orb.Position end
    local now=workspace:GetServerTimeNow()
    for i=1,20 do field.stepStorm(now+i*.1) end
    local moving=0; for orb,pos in pairs(start) do if (orb.Position-pos).Magnitude>.1 then moving+=1 end end
    assert(moving>0,id.." storm did not move")
    field.clear(); assert(not field.stepStorm(now+3) and #collectFolder:GetChildren()==0)
    collectFolder:Destroy()
    mapReport[id].rails=#rush.rails; mapReport[id].stormMoved=moving; mapReport[id].powerPickups=before
    mapReport[id].topology=topology.name; mapReport[id].newDecks=#topology.decks; mapReport[id].routeChecks=routeChecks; mapReport[id].elevatedNodes=#map.orbNodes
    -- Full arena identity pass using the real map and swept obstacle set.
    if map.activeVault then map.activeVault:Destroy(); map.activeVault=nil end
    __StageMechanics.step(map.mechanism,0,{})
    local identity=__ArenaIdentity.build(map,id,"vault")
    local cfg=__IdentityRules.Config[id]
    assert(#identity.rings==cfg.count,id.." missing launch rings "..#identity.rings)
    assert(__ArenaClarity.scenicModel(identity.skyline),id.." skyline inside arena")
    assert(#identity.skyline:GetChildren()>=5,id.." missing skyline")
    local animationChecks=0; local changed=0
    for _,part in ipairs(identity.kinetics.parts) do
        assert(not part.CanCollide and not part.CanTouch and not part.CanQuery)
        local base=part.CFrame; local pivot=part:GetAttribute("ScenePivot"); local phase=part:GetAttribute("ScenePhase")
        local moved=false
        for j=0,48 do
            local x,y,z,rx,ry,rz,alpha=__ArenaMotion.sample(part:GetAttribute("SceneMotion"),j*.5,phase,j>=30)
            part.CFrame=CFrame.new(pivot+Vector3.new(x,y,z))*CFrame.Angles(rx,ry,rz)*CFrame.new(-pivot)*base
            assert(__ArenaClarity.scenicPart(part),id.." animated scenery entered play")
            if (part.Position-base.Position).Magnitude>.1 or part.CFrame~=base or (alpha and math.abs(alpha-part.Transparency)>.05) then moved=true end
            animationChecks+=1
        end
        part.CFrame=base
        if moved then changed+=1 end
    end
    assert(changed==#identity.kinetics.parts,id.." static animation part")
    mapReport[id].animatedParts=changed; mapReport[id].animationChecks=animationChecks
    local raised=0; for _,ring in ipairs(identity.rings) do if ring.entry.Y>1 then raised+=1 end end
    if id=="sky" then assert(raised>=1,"sky missing elevated launch") end
    assert(#identity.legs>=3,id.." too few vault legs")
    local prev=nil; local checked,travel=0,0
    local geometry=__ArenaClarity.solids(map.folder,map.mechanism)
    for n=0,360 do
        local elapsed=n/4
        local pos=__ArenaIdentity.step(identity,elapsed)
        assert(not __ArenaClarity.obstruction({x=pos.X,y=0,z=pos.Z,radius=9,height=7},geometry),id.." vault enters obstacle")
        for _,pad in ipairs(map.pads) do
            if pad.pos.Y<4 then assert(Vector3.new(pos.X-pad.pos.X,0,pos.Z-pad.pos.Z).Magnitude>=10.9,id.." vault intersects pad") end
        end
        if prev then local d=(pos-prev).Magnitude; assert(d<3.5,id.." vault teleported "..d); travel+=d end
        if elapsed>=80 then assert(pos.Magnitude<.01,id.." final vault not at center") end
        prev=pos; checked+=1
    end
    assert(travel>65,id.." vault route too short")
    -- New ring/skyline art must preserve at least one clear camera approach
    -- to every pad and sampled vault position with final signals active.
    local sightChecks=0
    for _,elapsed in ipairs({0,18,36,54,72,80}) do
        local pos=__ArenaIdentity.step(identity,elapsed)
        __StageMechanics.step(map.mechanism,elapsed,{},elapsed>=75)
        local visible=__ArenaClarity.visibleParts(map.folder)
        local approachTargets={pos}
        for _,pad in ipairs(map.pads) do table.insert(approachTargets,pad.pos) end
        for _,target in ipairs(approachTargets) do
            local clear=0
            for _,direction in ipairs({Vector3.xAxis,-Vector3.xAxis,Vector3.zAxis,-Vector3.zAxis}) do
                local runner=target+direction*4+Vector3.new(0,3,0)
                local eye=runner+direction*7+Vector3.new(0,4,0)
                if math.abs(eye.X)<=55 and math.abs(eye.Z)<=55 then
                    sightChecks+=1
                    local avatar=runner+Vector3.new(0,1,0)
                    if not __ArenaClarity.sightlineParts(visible,eye,target+Vector3.new(0,1.4,0),nil) and not __ArenaClarity.sightlineParts(visible,eye,avatar,nil) then clear+=1 end
                end
            end
            assert(clear>0,id.." no clear new-art camera approach at "..tostring(target).." t="..elapsed)
        end
    end
    mapReport[id].identitySightChecks=sightChecks
    -- Floor composition checks: reject the old decorative layers and check
    -- separated static feature envelopes instead of only collision.
    local decorative=0
    for _,p in ipairs(map.folder:GetDescendants()) do
        if p:IsA("BasePart") then
            assert(not string.find(p.Name,"Grand Prix asphalt") and not string.find(p.Name,"Route direction") and p.Name~="Vault track" and p.Name~="Launch landing" and p.Name~="Grid line",id.." redundant floor graphics")
            if not p.CanCollide and p.Transparency<.9 and p.Position.Y<.25 and p.Position.Y>=0 and math.abs(p.Position.X)<52 and math.abs(p.Position.Z)<52 then decorative+=1 end
        end
    end
    assert(not map.folder:FindFirstChild("Signature field inlays") and not map.topology.folder:FindFirstChild("Arena-specific route markings"))
    local gap=math.huge
    for i,ring in ipairs(identity.rings) do
        for _,pad in ipairs(map.pads) do
            if math.abs(ring.entry.Y-pad.pos.Y)<3 then
                local d=(Vector3.new(ring.entry.X-pad.pos.X,0,ring.entry.Z-pad.pos.Z)).Magnitude
                assert(d>=7.95,id.." ring overlaps pad"); gap=math.min(gap,d-6.1)
            end
        end
        for j,other in ipairs(identity.rings) do if i~=j then assert((Vector3.new(ring.entry.X-other.entry.X,0,ring.entry.Z-other.entry.Z)).Magnitude>=12.95,id.." rings too close") end end
        for _,rail in ipairs(rush.rails) do
            local delta=ring.entry-rail.center
            if ring.entry.Y<3 then assert(math.abs(delta:Dot(rail.axis))>=rail.half+4.95 or math.abs(delta:Dot(rail.cross))>=5.95,id.." ring overlaps rail") end
        end
        if ring.entry.Y<3 then assert(math.abs(ring.entry.X-map.mechanism.origin.X)>=18.95 or math.abs(ring.entry.Z-map.mechanism.origin.Z)>=12.95,id.." ring overlaps dynamic lane") end
    end
    mapReport[id].groundGraphics=decorative; mapReport[id].ringPadGap=math.floor(gap*10)/10
    local ringRider=Instance.new("Part"); ringRider.Anchored=true; ringRider.Parent=folder
    local humanoid={ChangeState=function() end}
    __ArenaIdentity.step(identity,0)
    for _,ring in ipairs(identity.rings) do
        for _,part in ipairs(ring.parts) do assert(not part.CanCollide and not part.CanQuery and not part.CanTouch) end
        ringRider.Position=ring.entry+Vector3.new(0,3,0)
        ringRider.AssemblyLinearVelocity=-ring.direction*20
        local rs={dashUntil=0,boostUntil=0,boostStart=0}
        assert(not __ArenaIdentity.launch(identity,ringRider,humanoid,rs,1),"backwards ring launch")
        ringRider.AssemblyLinearVelocity=ring.direction*20
        local chosen,impulse=__ArenaIdentity.launch(identity,ringRider,humanoid,rs,1)
        assert(chosen==ring and impulse.Y==cfg.vertical and humanoid.WalkSpeed==34 and math.abs(rs.boostUntil-(1+(cfg.glide or 1.25)))<.01,id.." ring did not launch")
        assert(not __ArenaIdentity.launch(identity,ringRider,humanoid,rs,1.1),"ring cooldown")
    end
    ringRider:Destroy()
    -- Real bot AI, not just a mocked velocity or a direct launch call.
    -- Start behind each ring with a valuable goal ahead of its landing.
    local botFolder=Instance.new("Folder"); botFolder.Parent=folder
    local orbs=Instance.new("Folder"); orbs.Parent=folder
    local used=0; local flightSteps=0; local raisedUsed=0
    for _,ring in ipairs(identity.rings) do
        local start=ring.entry-ring.direction*4+Vector3.new(0,3,0)
        local target=ring.landing+ring.direction*3+Vector3.new(0,2,0)
        local bot=__Bots.create(botFolder,1,start)
        local score=__Rules.new(); score.carry=12
        local single={open=true,rings={ring}}
        assert(__BotLaunch.choose(bot,target,60,single,100,map.folder),id.." no useful ring route "..tostring(ring.entry))
        assert(not __BotLaunch.choose(bot,target,60,{open=false,rings={ring}},100,map.folder),"closed ring chosen")
        assert(not __BotLaunch.choose(bot,start-ring.direction*20,60,single,100,map.folder),"backwards route chosen")
        assert(not __BotLaunch.choose(bot,start,60,single,100,map.folder,9),"ring detour for bank already in capture")
        local previous=start; local airborne=false
        for i=0,50 do
            local t=100+i*.05
            __Bots.step(bot,score,orbs,target,60,t,.05,map.folder,"solo",nil,nil,nil,single)
            assert((bot.pos-previous).Magnitude<=4.5,id.." bot teleported")
            previous=bot.pos
            if bot.flight then airborne=true; flightSteps+=1 end
            if bot.launchLanded then break end
        end
        assert(airborne and bot.launchCount==1 and bot.launchLanded==1 and not bot.launchAborts and not bot.flight,id.." bot failed to complete ring "..tostring(ring.entry))
        assert((Vector3.new(bot.pos.X,0,bot.pos.Z)-ring.landing).Magnitude<1.2,id.." wrong bot landing")
        assert(score.carry==12 and score.bank==0,"launch altered score")
        used+=1; if ring.entry.Y>1 then raisedUsed+=1 end
        bot.model:Destroy()
    end
    -- Use real spawned collectibles, normal target scoring and authoritative
    -- pickup/deposit functions. No forced launchPlan, no synthetic bank goal.
    local field=__OrbField.create(orbs,Random.new(51),function() return map,"PLAYING",60,true end)
    local targetLaunches=0; local testedTargets=0
    for _,ring in ipairs(identity.rings) do
        local start=ring.entry-ring.direction*4+Vector3.new(0,3,0)
        local spot=ring.landing+ring.direction*3+Vector3.new(0,2.1,0)
        local orb=field.spawn("purple",spot,false)
        if orb then
            local bot=__Bots.create(botFolder,2,start)
            local score=__Rules.new()
            if __BotLaunch.choose(bot,spot,60,identity,200,map.folder) then
                testedTargets+=1
                for i=0,60 do
                    local t=200+i*.05
                    __Bots.step(bot,score,orbs,Vector3.zero,60,t,.05,map.folder,"solo",nil,nil,nil,identity)
                    field.collect({{id=bot.id,bot=bot,pos=bot.pos,s=score,slot=1}},0,1,function() end,function() end)
                    if bot.launchLanded and score.carry==5 then break end
                end
                assert(bot.launchCount and bot.launchCount>0 and bot.launchLanded and score.carry==5,id.." failed purposeful orb flight"
                    ..string.format(" [dist=%.1f sight=%s persona=%s objective=%s launches=%s landed=%s carry=%d pos=%s spot=%s flightDur=%.2f]",
                        (Vector3.new(spot.X,0,spot.Z)-Vector3.new(start.X,0,start.Z)).Magnitude,tostring(bot.persona and bot.persona.sight),tostring(bot.persona and bot.persona.key),
                        tostring(bot.objective),tostring(bot.launchCount),tostring(bot.launchLanded),score.carry,tostring(bot.pos),tostring(spot),__BotLaunch.travelTime(ring)))
                assert(score.bank==0 and score.collected==1,id.." orb accounting changed")
                targetLaunches+=1
            end
            bot.model:Destroy()
            field.clear()
        end
    end
    -- Representative unforced collection and banking decisions on the actual
    -- map from two normal spawn locations, including elevated pickups.
    local placed=0
    for _=1,60 do if field.spawn() then placed+=1 end end
    for _,node in ipairs(map.orbNodes) do field.spawn("purple",node.pos,true) end
    assert(placed>=48,id.." insufficient separated orb supply "..placed)
    local orbList=orbs:GetChildren(); local minimum=math.huge; local count=0
    for i,p in ipairs(orbList) do
        assert(field.clearSpot(map,p.Position,p:GetAttribute("Elevated"),p),id.." pickup placed on other gameplay geometry")
        for j=i+1,#orbList do minimum=math.min(minimum,(p.Position-orbList[j].Position).Magnitude); count+=1 end
    end
    assert(minimum>=4.79,id.." stacked orbs")
    mapReport[id].supply=placed; mapReport[id].orbSpacing=math.floor(minimum*10)/10; mapReport[id].orbPairs=count
    local stats={cyan={sum=0,n=0},gold={sum=0,n=0},purple={sum=0,n=0}}
    for _,p in ipairs(orbList) do local s=stats[p:GetAttribute("Kind")]; s.sum+=Vector3.new(p.Position.X,0,p.Position.Z).Magnitude; s.n+=1 end
    local means={}
    for k,s in pairs(stats) do assert(s.n>0,id.." missing orb tier"); means[k]=s.sum/s.n end
    assert(means.cyan<means.gold and means.gold<means.purple,id.." rarity distance inversion")
    mapReport[id].rarityMean=means
    local upgrade=assert(__RushFeatures.spawnCapacity(rush,map,field,400,60))
    local position=upgrade.part.Position
    local score=__Rules.new()
    assert(Vector3.new(position.X,0,position.Z).Magnitude>=45 and #__RushFeatures.targets(rush)>0)
    assert(__RushFeatures.collectCapacity(rush,{{id=1,slot=1,s=score,pos=position}},400,function() end))
    assert(__Rules.capacity(score)==13 and not rush.capacityPickup)
    assert(not __RushFeatures.spawnCapacity(rush,map,field,405,60))
    mapReport[id].capacityDistance=Vector3.new(position.X,0,position.Z).Magnitude
    local runners={__Bots.create(botFolder,1,map.spawns[1]),__Bots.create(botFolder,2,map.spawns[7])}
    local scores={__Rules.new(),__Rules.new()}
    local serial=0; local clock=300
    for tick=1,280 do
        local t=clock+tick*.10; local contenders={}
        __ArenaIdentity.step(identity,tick*.10)
        __StageMechanics.step(map.mechanism,tick*.10,{},false)
        for j,bot in ipairs(runners) do
            __Bots.step(bot,scores[j],orbs,Vector3.zero,math.max(.1,28-tick*.10),t,.1,map.folder,"solo",nil,nil,nil,identity,map)
            table.insert(contenders,{id=bot.id,bot=bot,pos=bot.pos,s=scores[j],slot=j})
        end
        serial=field.collect(contenders,serial,2,function() end,function() end)
        for j,bot in ipairs(runners) do
            if Vector3.new(bot.pos.X,0,bot.pos.Z).Magnitude<=__Rules.BankRadius and bot.pos.Y<8 then __Rules.deposit(scores[j]) end
        end
        if tick%10==0 then task.wait(.06) end
    end
    local earned=scores[1].collected+scores[2].collected
    local banked=scores[1].bank+scores[2].bank
    assert(earned>0 and banked>0,id.." normal bots failed collection or deposit: collected="..earned.." banked="..banked.." carry="..scores[1].carry..","..scores[2].carry.." positions="..tostring(runners[1].pos)..","..tostring(runners[2].pos))
    local organic=(runners[1].launchCount or 0)+(runners[2].launchCount or 0)
    local movementUses={}
    for _,bot in ipairs(runners) do
        for kind,n in pairs(bot.featureUses or {}) do movementUses[kind]=(movementUses[kind] or 0)+n end
        bot.model:Destroy()
    end
    mapReport[id].ordinaryFeatureUses=movementUses
    field.clear()
    orbs:Destroy(); botFolder:Destroy()
    mapReport[id].targetLaunches=targetLaunches; mapReport[id].targetCases=testedTargets; mapReport[id].ordinaryLaunches=organic; mapReport[id].ordinaryBanked=banked; mapReport[id].ordinaryCollected=earned
    mapReport[id].botLaunches=used; mapReport[id].botFlightSteps=flightSteps; mapReport[id].botRaisedLaunches=raisedUsed
    if cfg.period>0 then __ArenaIdentity.step(identity,cfg.open+.1); assert(not identity.open,id.." timed ring never closes") end
    __ArenaIdentity.step(identity,75); assert(identity.open and identity.final)
    __RushFeatures.updateRoutes(rush,80,true); assert(rush.rails[2].active,"final shortcut closed")
    local donor,recipient,enemy=__Rules.new(),__Rules.new(),__Rules.new()
    donor.carry=9; recipient.carry=8
    local scores={[1]=donor,[2]=recipient,[3]=enemy}; local teams={[1]="cyan",[2]="cyan",[3]="gold"}
    local positions={[2]=Vector3.new(4,3,0),[3]=Vector3.new(2,3,0)}
    local from=Vector3.new(0,3,0)
    local clear=function() return false end
    local blocked=function() return true end
    assert(__ArenaIdentity.relayCandidate(identity,"teams",teams,scores,1,from,positions,100,clear)==2)
    assert(__ArenaIdentity.relay(identity,"teams",teams,scores,1,3,from,positions[3],100,clear)==0)
    assert(__ArenaIdentity.relay(identity,"teams",teams,scores,1,2,from,positions[2],100,blocked)==0)
    assert(__ArenaIdentity.relay(identity,"teams",teams,scores,1,2,from,positions[2],100,clear)==4)
    assert(donor.carry==5 and recipient.carry==12 and recipient.bank==0)
    recipient.carry=0; assert(__ArenaIdentity.relay(identity,"teams",teams,scores,1,2,from,positions[2],101,clear)==0)
    assert(__ArenaIdentity.relay(identity,"teams",teams,scores,1,2,from,positions[2],103,clear)==5)
    donor.carry=2; recipient.carry=12; assert(__Rules.upgradeCarry(recipient))
    assert(__ArenaIdentity.relayCandidate(identity,"teams",teams,scores,1,from,positions,110,clear)==2)
    assert(__ArenaIdentity.relay(identity,"teams",teams,scores,1,2,from,positions[2],110,clear)==1 and recipient.carry==13)
    mapReport[id].launchRings=#identity.rings; mapReport[id].raisedRings=raised; mapReport[id].skylineParts=#identity.skyline:GetChildren(); mapReport[id].vaultLegs=#identity.legs; mapReport[id].vaultChecks=checked; mapReport[id].vaultTravel=math.floor(travel)
    map.folder:Destroy()
end
-- Real engine negative control: power range is longer but never through a wall,
-- and standard pickup radius and capacity remain enforced.
do
    local fixture=Instance.new("Folder"); fixture.Parent=folder
    local floor=Instance.new("Part"); floor.Size=Vector3.new(50,2,50); floor.Position=Vector3.new(25,-1,25); floor.Anchored=true; floor.Parent=fixture
    local wall=Instance.new("Part"); wall.Size=Vector3.new(8,6,1); wall.Position=Vector3.new(24,3,20); wall.Anchored=true; wall.Parent=fixture
    local collectFolder=Instance.new("Folder"); collectFolder.Parent=folder
    local map={folder=fixture}
    local field=__OrbField.create(collectFolder,Random.new(1),function() return map,"PLAYING",60,true end)
    local orb=assert(field.spawn("gold",Vector3.new(24,2.1,24),false))
    local runner={id=1,slot=1,p=true,pos=Vector3.new(24,3,16),s=__Rules.new(),magnet=true}
    local calls=0
    local function picked() calls+=1 end
    assert(field.collect({runner},0,1,function() end,picked)==0 and calls==0,"magnet through wall")
    wall:Destroy(); runner.magnet=false
    assert(field.collect({runner},0,1,function() end,picked)==0 and calls==0,"normal radius expanded")
    runner.magnet=true; runner.s.carry=10
    assert(field.collect({runner},0,1,function() end,picked)==0 and calls==0,"magnet exceeded capacity")
    runner.s.carry=0
    assert(field.collect({runner},0,1,function() end,picked)==1 and calls==1 and runner.s.carry==3 and orb.Parent==nil,"magnet failed to claim clear pickup")
    field.clear(); collectFolder:Destroy(); fixture:Destroy()
end
-- Verify actual seeded round generation, with no lost required features.
local variation={}
for _,id in ipairs(__Rules.Maps) do
    local previous=nil; local distinct=false; local randomLayouts=0
    for seed=1,2 do
        local map,valid=__RoundLayout.build(folder,id,seed==1 and "solo" or "vault",Random.new(7123+seed))
        assert(valid,id.." invalid generated layout")
        if map.layoutRng then randomLayouts+=1 end
        local positions={}
        for i,pad in ipairs(map.pads) do
            if pad.pos.Y<1 then
                table.insert(positions,tostring(pad.pos))
                for j,other in ipairs(map.pads) do if i~=j and other.pos.Y<1 and map.layoutRng then assert((pad.pos-other.pos).Magnitude>=15.99,id.." randomized pad overlap") end end
            end
        end
        local event=__ArenaClarity.eventSite(map,Random.new(seed+40),{Vector3.zero},nil,3)
        if event then
            for _,pad in ipairs(map.pads) do if pad.pos.Y<3 then assert((Vector3.new(pad.pos.X,0,pad.pos.Z)-event).Magnitude>=10.99,id.." event on pad") end end
        end
        local signature=table.concat(positions,";")
        if previous and signature~=previous then distinct=true end
        previous=signature; map.folder:Destroy()
    end
    assert(distinct and randomLayouts==2,id.." failed to randomize both layouts")
    variation[id]=randomLayouts
end
local orbFolder=Instance.new("Folder"); orbFolder.Name="Trial collectible roots"; orbFolder.Parent=folder
local pool=__OrbPool.create(orbFolder,3)
for _,kind in ipairs({"cyan","gold","purple"}) do
    local orb=pool.acquire(kind,Vector3.new(0,100,0),false)
    assert(orb:IsA("BasePart") and orb:GetAttribute("Kind")==kind)
    local art=orb:FindFirstChild("Orb jewel")
    assert(orb.Transparency==1 and art and art:FindFirstChild("Polished jewel core"),"missing jewel "..kind)
    assert(#art:GetChildren()==({cyan=3,gold=15,purple=17})[kind] and art:GetAttribute("JewelStyle"))
    local cf,size=art:GetBoundingBox()
    assert((cf.Position-orb.Position).Magnitude<.4 and math.max(size.X,size.Y,size.Z)<3.7,"jewel outside collection envelope")
    local old=orb:GetAttribute("Generation")
    pool.release(orb)
    local new=pool.acquire(kind,Vector3.new(12,103,-7),true)
    assert(new==orb and new:GetAttribute("Generation")>old and new:GetAttribute("Elevated")==true)
    assert((orb.Position-Vector3.new(12,103,-7)).Magnitude<.01)
    for _,p in ipairs(new:GetDescendants()) do if p:IsA("BasePart") then
        assert(not p.CanCollide and not p.CanQuery and not p.CanTouch and p:FindFirstChildOfClass("WeldConstraint"))
        local offset=p:GetAttribute("OrbRushOrbOffset")
        assert(offset and (p.Position-(new.CFrame*offset).Position).Magnitude<.1,"pooled jewel offset")
    end end
    pool.release(new)
end
assert(#orbFolder:GetChildren()==0 and pool.ledger.total==3)
local bots=Instance.new("Folder"); bots.Parent=folder
local styles,armor={},{ }
for i=1,6 do
    local pos=Vector3.new(i*12,100,0)
    local bot=__BotPresentation.create(bots,i,pos)
    assert(bot.head.art and bot.body.art and #bot.eyes==2 and bot.mouth)
    local style=bot.model:GetAttribute("OrbRushBotStyle"); assert(style and not styles[style]); styles[style]=true
    assert(#bot.accents>=1 and #bot.accents<=2)
    local colored=0
    for _,mesh in ipairs(bot.body.art:GetChildren()) do if mesh:IsA("MeshPart") and mesh.Color==bot.color then colored+=1; armor[style]=mesh end end
    assert(colored>=1,"bot lacks distinct armor "..style)
    for _,side in ipairs(bot.sides) do assert(side.shoulder.art and side.gauntlet.art and side.boot.art and side.upper.art and side.thigh.art and side.shin.art and side.badge) end
    local cf=CFrame.new(pos+Vector3.new(1,0,2))*CFrame.Angles(0,1,0)
    bot.model:PivotTo(cf)
    __BotPresentation.animate(bot,cf,true,.1,100)
    __BotPresentation.pose(bot,"victory",100)
    __BotPresentation.animate(bot,cf,false,.1,101)
    -- Victory arms come forward and up, never swing behind the body (front is -Z);
    -- every style but the bow lifts a hand above the hips.
    local highest=-math.huge
    for _,side in ipairs(bot.sides) do
        local hand=cf:PointToObjectSpace(side.gauntlet.part.Position)
        assert(hand.Z<=.15,"victory arm behind bot "..i)
        highest=math.max(highest,hand.Y)
    end
    if i~=5 then assert(highest>0,"victory arms not raised on bot "..i) end
    for _,p in ipairs(bot.model:GetDescendants()) do if p:IsA("BasePart") then
        assert(not p.CanCollide and not p.CanQuery and not p.CanTouch)
    end end
    bot.model:SetAttribute("OrbRushTeam","cyan")
    __BotPresentation.animate(bot,cf,false,.1,101.1)
    assert(bot.nameLabel.TextColor3==bot.chest.Color:Lerp(Color3.new(1,1,1),.15),"team nameplate mismatch")
    assert(bot.eyes[1].Transparency==0 and bot.eyes[2].Transparency==0 and bot.visor.Transparency==0)
    assert(armor[style].Color==bot.color,"team color erased personal armor")
    local face=bot.visor.CFrame:PointToObjectSpace(bot.eyes[1].Position); assert(face.Z<-.17,"eye inside visor")
    bot.model:Destroy()
end
folder:Destroy()
return "ORB_POLISH_ENGINE_PASS",game.PlaceVersion,loaded,{parts=parts,billboards=billboards,displays=displays,prompts=prompts,orbs=3,bots=6,corridorBlockers=#lobbyBlocks,floorLabels=floorLabels,sightlines=sightReport,maps=mapReport,randomLayouts=variation}
