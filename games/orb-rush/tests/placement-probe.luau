-- Stress all 240 plans through actual materialization, initial field supply,
-- elevated destinations, reserved pickups, event waves and cutoff.
assert(game.PlaceId==130425295935465 and game.GameId==10780662936)
local folder=Instance.new("Folder"); folder.Name="Isolated placement stress"; folder.Parent=workspace
local map=__Arena.build(folder,stressArena,nil,true)
local cat=__FeaturePlacement.catalog(map,stressArena)
local modes=__Arcade.ModeOrder
local signatures={}; local attempts=0; local maxAttempt=0; local retry={}; local modeCounts={}
local minGap=math.huge
local modeChecks=0; local featureUses={}; local rejectionChecks=0; local waveOrbs=0
local function hit(kind) featureUses[kind]=(featureUses[kind] or 0)+1 end
local start=os.clock()
local testedSupply,testedElevated,testedWaves,testedPickups,recycledOrbs,interactionChecks,retirementChecks=0,0,0,0,0,0,0
local audit=cat.shortcutAudit
assert(audit.minimum==1.5 and audit.railSaving<audit.minimum and audit.ringSaving<audit.minimum and (not audit.shuttleSaving or audit.shuttleSaving<audit.minimum))
local qualified=({stadium=true,temple=true,reactor=true,harbor=true})[stressArena]==true
local expectedRings=qualified and 1 or 0
assert(#cat.rails==0 and #cat.rings==expectedRings and #cat.raised==0 and #cat.shortcuts==0)
assert((cat.bankCut~=nil)==qualified,"bank-cut admission changed")
local journeyEvidence={samples=0,minimum=0,maximum=0,mean=0}
local function assertRetired(built)
    assert(#built.rush.rails==0 and #built.identity.rings==expectedRings,"unqualified active shortcut")
    assert((built.bankCut~=nil)==qualified)
    if qualified then
        local ring=built.identity.rings[1]
        assert(ring.bankCut and ring.bankCut.audit.qualified and ring.entry==built.bankCut.entry and ring.landing==built.bankCut.landing)
        local terrace=built.folder:FindFirstChild("Bank return terrace")
        local divider=terrace and terrace:FindFirstChild("Return terrace divider")
        assert(divider and divider.CanCollide and divider:GetAttribute("OrbRushBankCut"))
        for _,part in ipairs(ring.parts) do assert(not part.CanCollide and not part.CanQuery and not part.CanTouch) end
    end
    for _,d in ipairs(built.folder:GetDescendants()) do
        assert((qualified or d.Name~="Launch ring") and d.Name~="Grind rail bed" and d.Name~="Timed shortcut bed" and d.Name~="Moving deck" and d.Name~="Shuttle terminal","retired shortcut still rendered")
    end
    if built.mechanism.config.kind=="shuttle" then
        assert(built.mechanism.retired and #built.mechanism.folder:GetChildren()==0 and not built.mechanism.deck)
    end
    retirementChecks+=1
end
local layoutFolder=Instance.new("Folder"); layoutFolder.Name="Full field stress"; layoutFolder.Parent=folder
local layoutOrbs=Instance.new("Folder"); layoutOrbs.Parent=folder
local current,clock,remaining,phase=nil,0,90,"PLAYING"
local field=__OrbField.create(layoutOrbs,Random.new(781),function() return current,phase,remaining,phase=="PLAYING" end,function() return clock end)
map.folder:Destroy()
for seed=1,240 do
    local mode=modes[(seed-1)%#modes+1]
    local plan,rejected=__FeaturePlacement.plan(cat,mode,Random.new(10007+seed*97),80)
    if not plan then
        local detail={}; for reason,n in pairs(rejected) do table.insert(detail,reason..":"..n) end
        error(stressArena.." seed "..seed.." "..mode.." no complete plan: "..table.concat(detail,","))
    end
    assert(__FeaturePlacement.check(plan.ledger))
    assert(#plan.pads==cat.padCount and #plan.rails==0 and #plan.rings==expectedRings and plan.capacity and #plan.seedGround==2 and not plan.shortcutAudit.qualified)
    assert((mode=="vault")==(plan.relay==nil))
    assert((mode=="vault" or mode=="haul")== (plan.charge~=nil))
    assert(#plan.powerSites==((mode=="coop" or mode=="power") and 3 or 0))
    if mode=="vault" then assert(#plan.legs==#cat.cfg.nodes+1 and plan.legs[1][1]==Vector3.zero and plan.legs[#plan.legs][2]==Vector3.zero) end
    local sig={}
    for i,p in ipairs(plan.pads) do
        table.insert(sig,tostring(p))
        for j,q in ipairs(plan.pads) do if i~=j then minGap=math.min(minGap,(p-q).Magnitude); assert((p-q).Magnitude>=15.999) end end
    end
    for _,pos in ipairs(plan.seedGround) do table.insert(sig,tostring(pos)) end
    local key=table.concat(sig,";"); signatures[key]=true
    for why,n in pairs(rejected) do retry[why]=(retry[why] or 0)+n end
    attempts+=plan.attempt; maxAttempt=math.max(maxAttempt,plan.attempt)
    modeCounts[mode]=(modeCounts[mode] or 0)+1
    local built=__Arena.build(layoutFolder,stressArena,nil,true)
    local valid,reason
    current,valid,reason=__RoundLayout.materialize(built,stressArena,mode,plan,Random.new(seed))
    assert(valid,stressArena.." seed "..seed.." "..tostring(reason))
    assertRetired(built)
    clock,remaining,phase=0,90,"PLAYING"
    __ArenaIdentity.step(built.identity,0)
    assert(__RushFeatures.spawnCapacity(built.rush,built,field,clock,remaining))
    __RushFeatures.spawnPowers(built.rush,built,field,clock,remaining)
    local expectedPowers=__RushRules.powerMode(mode) and 3 or 0
    assert(#built.rush.pickups==expectedPowers)
    local count,required=field.seed(60)
    assert(count==60 and required==#built.orbNodes+2,stressArena.." seed "..seed.." supply "..count.." required "..required.." expected "..(#built.orbNodes+2))
    testedSupply+=count; testedElevated+=#built.orbNodes; testedPickups+=expectedPowers+1
    for _,node in ipairs(built.orbNodes) do
        local found=false; for _,orb in ipairs(layoutOrbs:GetChildren()) do if orb:GetAttribute("Elevated") and (orb.Position-node.pos).Magnitude<.1 then found=true; break end end
        assert(found,stressArena.." seed "..seed.." lost elevated node")
    end
    local events=__RoundEvents.new(mode,seed)
    -- No collection on purpose: stress event pressure on a saturated field.
    for _,sec in ipairs({69,65,47,43,34,30,24,20,15,10,1,0}) do
        clock,remaining=90-sec,sec; __ArenaIdentity.step(built.identity,clock)
        __RoundEvents.step(events,sec,seed,built,Random.new(seed+sec),function(kind,spec,pos,n,turn)
            if kind=="wave" or kind=="final" then
                local added,center,recycled=field.wave(kind=="final" and {pattern=spec.style} or spec,pos,n,turn)
                assert(added==n and center,stressArena.." seed "..seed.." "..mode.." event "..sec.." placed "..added.."/"..n)
                testedWaves+=added; recycledOrbs+=recycled
            end
        end)
        __RushFeatures.spawnPowers(built.rush,built,field,clock,remaining)
        if remaining<=10 then __RushFeatures.clearPickups(built.rush); __RushFeatures.clearCapacity(built.rush) end
        assert(#layoutOrbs:GetChildren()<=90)
    end
    assert(not field.spawn() and #built.rush.pickups==0 and not built.rush.capacityPickup)
    field.clear(); built.folder:Destroy()
    if seed%24==0 then task.wait() end
end
field.destroy(); layoutOrbs:Destroy(); layoutFolder:Destroy()
local distinct=0; for _ in pairs(signatures) do distinct+=1 end
assert(distinct>=230,stressArena.." insufficient variety "..distinct)
assert(retirementChecks==240)
-- Exercise real route selection and bounded execution, including collision
-- checks. A lightweight runner model omits presentation, not path logic.
local up=Vector3.new(0,3,0)
local function routeCase(kind,context,startPos,goal,power,initialStuck)
    local model=Instance.new("Model"); model.Parent=folder
    local root=Instance.new("Part"); root.Anchored=true; root.CanCollide=false; root.CanQuery=false; root.Position=startPos; root.Parent=model; model.PrimaryPart=root
    local bot={id=101,pos=startPos,profile={speed=20},model=model,stuck=initialStuck or 0}
    if power then context.rush.powers[bot.id]=power end
    local chosen=__BotRoutes.choose(bot,goal,60,context,100,context.folder)
    if not chosen or chosen.kind~=kind then model:Destroy(); return false end
    local ray=__BotLaunch.params(context.folder)
    for step=0,160 do
        local now=100+step*.025
        if not __BotLaunch.step(bot,now,context.folder) then
            local dest,speed=__BotRoutes.route(bot,goal,60,context,now,context.folder)
            if step==0 and initialStuck then
                assert(dest and not bot.flight and bot.stuck==0,"new boarding approach inherited old stuck time")
            end
            if dest then
                local delta=dest-bot.pos
                if delta.Magnitude>.01 then
                    local nextPos=bot.pos+delta.Unit*math.min(delta.Magnitude,speed*.025)
                    assert(__BotLaunch.clearWalk(bot.pos,nextPos,ray),"bot route crossed geometry "..kind)
                    bot.pos=nextPos; model:PivotTo(CFrame.new(nextPos))
                end
            end
        end
        if bot.featureUses and bot.featureUses[kind] then
            if power then assert(power.used,"double jump not consumed") end
            model:Destroy(); hit(kind); return true
        end
        if bot.launchFall then break end
    end
    model:Destroy(); return false
end
-- Paired actual geometry/production bot flight integration, ordinary walking
-- baseline (not dash/jump), same carried start and first legal capture.
local function verifyBankCut(built)
    if not qualified then return end
    local cut=built.bankCut
    local ring=built.identity.rings[1]
    local spec=__RoutePlan.ReturnCut
    local dt=.025
    __ArenaIdentity.step(built.identity,0)
    local ray=__BotLaunch.params(built.folder)
    local goal=up
    assert(__BotLaunch.clearFlight(ring,built.folder),"cut flight obstructed")
    local min,max,sum=math.huge,-math.huge,0
    local function planar(v) return Vector3.new(v.X,0,v.Z) end
    for _,x in ipairs({-2,0,2}) do for _,z in ipairs({52,53,54}) do
        local start=cut.right*x+cut.outward*z+up
        local function walkTime(sign)
            local a=cut.right*(sign*(spec.half+spec.clearance))+cut.outward*(spec.depth+spec.thickness/2+spec.clearance)+up
            local b=cut.right*(sign*(spec.half+spec.clearance))+cut.outward*(spec.depth-spec.thickness/2-spec.clearance)+up
            local c=planar(b).Unit*8.99+up
            assert(__BotLaunch.clearWalk(start,a,ray) and __BotLaunch.clearWalk(a,b,ray) and __BotLaunch.clearWalk(b,c,ray),"walking bypass obstructed")
            return ((start-a).Magnitude+(a-b).Magnitude+(b-c).Magnitude)/20
        end
        local walk=math.min(walkTime(-1),walkTime(1))
        for _,carry in ipairs({6,12}) do
            local model=Instance.new("Model"); model.Parent=folder
            local root=Instance.new("Part"); root.Anchored=true; root.CanCollide=false; root.CanQuery=false; root.Position=start; root.Parent=model; model.PrimaryPart=root
            local bot={id=101,model=model,pos=start,profile={speed=20},nextDash=math.huge,stuck=0}
            local score=__Rules.new(); score.carry=carry
            local ch=__BotLaunch.choose(bot,goal,60,built.identity,100,built.folder,9)
            assert(ch and ch.ring==ring,"qualified cut not selected")
            local arrival
            for step=0,300 do
                local now=100+step*dt
                if __Arcade.bankTarget("solo",score.carry,60-step*dt,planar(bot.pos).Magnitude,bot.pos.Y,nil,false,12) then arrival=step*dt; break end
                if not __BotLaunch.step(bot,now,built.folder) then
                    local dest,launched=__BotLaunch.route(bot,goal,60-step*dt,built.identity,now,built.folder,9)
                    if not launched then
                        dest=dest or goal
                        local d=dest-bot.pos
                        if d.Magnitude>.001 then
                            local nextPos=bot.pos+d.Unit*math.min(d.Magnitude,20*dt)
                            assert(__BotLaunch.clearWalk(bot.pos,nextPos,ray),"walk crossed divider")
                            bot.pos=nextPos; model:PivotTo(CFrame.new(nextPos))
                        end
                    end
                end
                assert(not bot.launchFall and not bot.launchAborts,"cut traversal failed")
                assert(score.carry==carry and score.bank==0,"free score during route")
            end
            assert(arrival and bot.launchCount==1 and bot.launchLanded==1,"cut failed to reach legal bank capture")
            local saved=walk-arrival
            assert(saved>=1.5 and saved<=2.5,stressArena.." return saving outside target: "..saved)
            min=math.min(min,saved); max=math.max(max,saved); sum+=saved
            journeyEvidence.samples+=1
            model:Destroy()
        end
    end end
    journeyEvidence.minimum=min; journeyEvidence.maximum=max; journeyEvidence.mean=sum/journeyEvidence.samples
    assert(journeyEvidence.samples==18)
end
local function verifyBotRoutes(built)
    local mapFolder=built.folder
    local function context(device,pads,rails)
        return {folder=mapFolder,mechanism=device,pads=pads or {},rush={rails=rails or {},powers={}}}
    end
    __RushFeatures.updateRoutes(built.rush,0)
    for _,rail in ipairs(built.rush.rails) do
        assert(routeCase(rail.timed and "shortcut" or "grind",context(nil,nil,{rail}),rail.center-rail.axis*rail.half+up,rail.center+rail.axis*rail.half+up),"bot failed deliberate rail")
    end
    local speed,jump=false,false
    for _,pad in ipairs(built.pads) do
        for i=0,15 do
            local angle=i*math.pi/8; local dir=Vector3.new(math.cos(angle),0,math.sin(angle))
            if pad.kind=="speed" and not speed then
                speed=routeCase("speedPad",context(nil,{pad}),pad.pos+up,pad.pos+up+dir*22)
            elseif pad.kind=="jump" and not jump then
                local time=__BotLaunch.travelTime({entry=pad.pos,vertical=66})
                local goal=Vector3.new(pad.pos.X,0,pad.pos.Z)+dir*34*time+up
                jump=routeCase("jumpPad",context(nil,{pad}),pad.pos+up,goal)
            end
            if speed and jump then break end
        end
        if speed and jump then break end
    end
    -- Not every randomized pad has a useful target in every direction. The
    -- test requires a genuine traversal for at least one of each kind.
    assert(speed and jump,stressArena.." missing deliberate speed/jump pad traversal")
    hit("speedPadArena"); hit("jumpPadArena")
    local mech=built.mechanism
    __StageMechanics.step(mech,0,{})
    if mech.lane or mech.gate then
        local kind=mech.lane and mech.config.kind or "gate"; local success=false
        for _,sign in ipairs({-1,1}) do
            if routeCase(kind,context(mech),mech.origin+Vector3.new(0,3,(mech.lane and -8 or -5)*sign),mech.origin+Vector3.new(0,3,(mech.lane and 13 or 5)*sign)) then success=true; break end
        end
        assert(success,stressArena.." missing deliberate "..kind.." traversal")
        hit("mechanismArena")
    elseif mech.deck then
        local goal=Vector3.new(mech.deck.Position.X,mech.deckTop+2,mech.deck.Position.Z)
        local success=false
        for i=0,7 do
            local angle=i*math.pi/4
            local startPos=Vector3.new(goal.X,3,goal.Z)+Vector3.new(math.cos(angle)*6,0,math.sin(angle)*6)
            if routeCase("shuttle",context(mech),startPos,goal) then success=true; break end
        end
        assert(success,stressArena.." missing deliberate shuttle boarding")
        -- Start outside the deck but inside the usual six-stud staging
        -- point, with stuck time from a prior failed moving-target chase.
        local retry=false
        for i=0,7 do
            local angle=i*math.pi/4
            local startPos=Vector3.new(goal.X,3,goal.Z)+Vector3.new(math.cos(angle)*4.3,0,math.sin(angle)*4.3)
            if routeCase("shuttle",context(mech),startPos,goal,nil,1.3) then retry=true; break end
        end
        assert(retry,stressArena.." no recovered shuttle approach")
        hit("mechanismArena")
    end
end

-- Sample all six modes through actual materialization and reserved rewards.
for i,mode in ipairs(modes) do
    local built,valid,reason=__RoundLayout.build(folder,stressArena,mode,Random.new(i+3108),true)
    assert(valid,stressArena.." materialization "..mode.." "..tostring(reason))
    assert(__RoundLayout.valid(built,mode))
    -- Negative admission tests: actual missing devices, mistyped pads and
    -- missing reserved locations may never be accepted by the validator.
    local function removeLast(list)
        local saved=table.remove(list)
        assert(not __RoundLayout.valid(built,mode),"accepted incomplete feature list")
        table.insert(list,saved); rejectionChecks+=1
    end
    removeLast(built.pads); removeLast(built.spawns); removeLast(built.plan.seedGround)
    assertRetired(built)
    table.insert(built.rush.rails,{})
    assert(not __RoundLayout.valid(built,mode),"accepted unqualified rail")
    table.remove(built.rush.rails)
    table.insert(built.identity.rings,{})
    assert(not __RoundLayout.valid(built,mode),"accepted unqualified ring")
    table.remove(built.identity.rings); rejectionChecks+=2
    if qualified then
        local ring=table.remove(built.identity.rings); assert(not __RoundLayout.valid(built,mode),"accepted missing bank cut"); table.insert(built.identity.rings,ring)
        local divider=built.folder["Bank return terrace"]["Return terrace divider"]
        divider.CanCollide=false; assert(not __RoundLayout.valid(built,mode),"accepted absent divider collision"); divider.CanCollide=true
        rejectionChecks+=2
    end
    if mode=="vault" then removeLast(built.identity.legs) end
    if mode=="coop" or mode=="power" then removeLast(built.plan.powerSites) end
    for _,key in ipairs({"capacity","relay","charge"}) do
        if built.plan[key] then local old=built.plan[key]; built.plan[key]=nil; assert(not __RoundLayout.valid(built,mode),"accepted absent "..key); built.plan[key]=old; rejectionChecks+=1 end
    end
    local pad=built.pads[1]; local kind=pad.kind; pad.kind=kind=="speed" and "jump" or "speed"
    assert(not __RoundLayout.valid(built,mode),"accepted wrong pad type"); pad.kind=kind; rejectionChecks+=1
    local mech=built.mechanism; built.mechanism=nil; assert(not __RoundLayout.valid(built,mode),"accepted missing mechanism"); built.mechanism=mech; rejectionChecks+=1
    assert(__RoundLayout.valid(built,mode))
    if i==1 then verifyBankCut(built); verifyBotRoutes(built) end
    local orbs=Instance.new("Folder"); orbs.Parent=folder
    local remaining,phase=90,"PLAYING"
    local field=__OrbField.create(orbs,Random.new(i),function() return built,phase,remaining,phase=="PLAYING" end)
    assert(__RushFeatures.spawnCapacity(built.rush,built,field,0,90))
    __RushFeatures.spawnPowers(built.rush,built,field,0,90)
    assert(#built.rush.pickups==((mode=="power" or mode=="coop") and 3 or 0))
    local spawned=0; for j=1,60 do if field.spawn() then spawned+=1 end end
    assert(spawned==60,stressArena.." "..mode.." insufficient orb sites "..spawned)
    local before=#orbs:GetChildren()
    local added,center=field.wave({pattern="storm"},built.hotspots[1],12,0)
    assert(added==12 and center and #orbs:GetChildren()==before+12,stressArena.." "..mode.." incomplete event wave "..added)
    waveOrbs+=added
    -- Exercise the same live score operations against a real collected orb.
    local score=__Rules.new(); local other=__Rules.new()
    local upgrade=built.rush.capacityPickup.part
    assert(__RushFeatures.collectCapacity(built.rush,{{id=1,slot=1,s=score,pos=upgrade.Position}},1,function() end))
    assert(__Rules.capacity(score)==13 and not __Rules.upgradeCarry(score))
    local orb
    for _,candidate in ipairs(orbs:GetChildren()) do if not candidate:GetAttribute("Transport") then orb=candidate; break end end
    assert(orb,"no collectible")
    local value=__Rules.Orbs[orb:GetAttribute("Kind")]
    score.carry=13-value
    local contenders={{id=1,slot=1,s=score,pos=orb.Position},{id=2,slot=2,s=other,pos=orb.Position}}
    local serial=field.collect(contenders,0,2,function() end,function() end)
    assert(serial>=1 and score.carry==13 and orb.Parent==nil)
    local target=__Arcade.bankTarget(mode,score.carry,60,0,3,nil,false,13)
    assert(target=="primary")
    local team=__RushRules.newTeam()
    local amount,shared,coopCompleted,teamCompleted=__RoundScoring.deposit(mode,score,1,team,0,30)
    assert(amount==13 and score.bank==13 and score.fullHauls==1 and score.carry==0)
    assert(shared==(mode=="coop" and 13 or 0) and not coopCompleted and not teamCompleted)
    assert(__RoundScoring.deposit(mode,score,1,team,shared,30)==0,"double deposit")
    local wins,best=__RoundScoring.winners(mode,{[1]=score,[2]=other},{[1]="cyan",[2]="gold"},{cyan=0,gold=0},shared,30)
    if mode=="coop" then assert(#wins==0 and best==13) else assert(#wins==1 and wins[1]==1 and best==(mode=="haul" and 1 or 13)) end
    if mode=="haul" then assert(not __Arcade.bankTarget(mode,12,11,0,3,nil,false,13) and __Arcade.bankTarget(mode,12,10,0,3,nil,false,13)) end
    if mode=="vault" then
        assert(not __Arcade.bankTarget(mode,5,50,20,3,0,true,13))
        for elapsed=0,90,.5 do __ArenaIdentity.step(built.identity,elapsed) end
        assert(built.identity.position.Magnitude<.1,"vault did not return to center")
    end
    if mode=="coop" or mode=="power" then
        for _,pickup in ipairs(table.clone(built.rush.pickups)) do
            local id=10+#built.rush.pickups
            __RushFeatures.collectPowers(built.rush,{{id=id,slot=id,pos=pickup.part.Position}},1,function(c,kind) assert(c.id==id and kind==pickup.kind) end)
            assert(__RushFeatures.power(built.rush,id,1)==pickup.kind)
            assert(not __RushFeatures.power(built.rush,id,20))
        end
        assert(#built.rush.pickups==0)
    end
    if built.mechanism.deck then
        local transport
        for _,candidate in ipairs(orbs:GetChildren()) do if candidate:GetAttribute("Transport") then transport=candidate; break end end
        if transport then
            local old=transport.Position
            __StageMechanics.step(built.mechanism,built.mechanism.config.period*.5,{})
            field.stepTransport()
            assert((transport.Position-old).Magnitude>10,"transport reward did not move")
            local ground={id=31,slot=31,s=__Rules.new(),pos=Vector3.new(transport.Position.X,2.8,transport.Position.Z),magnet=true}
            field.collect({ground},0,32,function() end,function() end)
            assert(transport.Parent==orbs,"ground runner claimed deck reward")
            local aboard={id=32,slot=32,s=__Rules.new(),pos=transport.Position}
            field.collect({aboard},0,32,function() end,function() end)
            assert(transport.Parent==nil and aboard.s.carry>=3)
            hit("shuttleReward")
        end
    end
    -- Legacy rail/ring physical regressions remain in engine-probe's
    -- explicit hardware fixture. Production cannot contain those devices.
    local root=Instance.new("Part"); root.Anchored=true; root.Parent=folder
    -- Exercise the live player-device arbitration with intentionally
    -- overlapping fixtures, even though generated rounds prohibit overlap.
    local function state() return {dashUntil=0,padAt=0,launchAt=0,railAt=0,mechanicAt=0,boostUntil=0,boostStart=0,airUntil=0} end
    local emissions={}; local function emit(kind,...) table.insert(emissions,kind) end
    local humanoid={WalkSpeed=20,MoveDirection=Vector3.zero,ChangeState=function() end}
    local pad=built.pads[1]; local s=state()
    root.Position=pad.pos+up; root.AssemblyLinearVelocity=Vector3.new(54,0,0); s.dashUntil=401
    assert(not __RunnerDevices.step(built,root,humanoid,s,400,emit) and s.padAt==0 and #emissions==0)
    s.dashUntil=0; root.AssemblyLinearVelocity=Vector3.new(20,25,0)
    assert(not __RunnerDevices.step(built,root,humanoid,s,400.1,emit) and s.padAt==0)
    assert(#built.rush.rails==0 and #built.identity.rings==expectedRings)
    local power=__RushRules.grant("jump",404)
    assert(__RushRules.consumeJump(power,404.3,true,8,0) and not __RushRules.consumeJump(power,404.4,true,8,0))
    interactionChecks+=3
    root:Destroy()
    remaining=10
    assert(not field.spawn() and not __RushFeatures.spawnCapacity(built.rush,built,field,100,remaining))
    __RushFeatures.spawnPowers(built.rush,built,field,100,remaining)
    assert(#built.rush.pickups==0)
    phase="RESULTS"; remaining=90; assert(not field.spawn())
    modeChecks+=1
    field.clear(); orbs:Destroy(); built.folder:Destroy()
end
-- Raised target requiring a real second jump; geometry is intentionally
-- controlled so the power consumption and flight can be checked separately.
if stressArena=="sky" then
    local fixture=Instance.new("Folder"); fixture.Parent=folder
    local ground=Instance.new("Part"); ground.Anchored=true; ground.Size=Vector3.new(70,2,70); ground.Position=Vector3.new(0,-1,0); ground.Parent=fixture
    local deck=Instance.new("Part"); deck.Anchored=true; deck.Size=Vector3.new(5,1,5); deck.Position=Vector3.new(16,6.5,0); deck.Parent=fixture
    local ctx={folder=fixture,pads={},rush={rails={},powers={}}}
    assert(routeCase("doubleJump",ctx,Vector3.new(0,3,0),Vector3.new(16,9,0),__RushRules.grant("jump",100)),"bot failed double jump")
    fixture:Destroy()
end
folder:Destroy()
return "ORB_PLACEMENT_STRESS_PASS",stressArena,{layouts=240,distinct=distinct,modes=modeCounts,attempts=attempts,maxAttempt=maxAttempt,rejections=retry,minPadGap=minGap,shortcutAudit=audit,bankCut=cat.bankCut and cat.bankCut.audit or nil,journeyEvidence=journeyEvidence,retirementChecks=retirementChecks,catalog={pads=#cat.pads,rails=#cat.rails,shortcuts=#cat.shortcuts,rings=#cat.rings,raised=#cat.raised,vaults=#cat.vaults,sites=#cat.sites},materialized=246,initialOrbs=testedSupply,elevatedOrbs=testedElevated,scheduledOrbs=testedWaves,reservedPickups=testedPickups,recycled=recycledOrbs,interactionChecks=interactionChecks,modeChecks=modeChecks,rejectionChecks=rejectionChecks,waveOrbs=waveOrbs,featureUses=featureUses,seconds=os.clock()-start}
