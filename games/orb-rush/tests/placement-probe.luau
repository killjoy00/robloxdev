-- Stress all 240 plans through actual materialization, initial field supply,
-- elevated destinations, reserved pickups, event waves and cutoff.
assert(game.PlaceId==130425295935465 and game.GameId==10780662936)
local folder=Instance.new("Folder"); folder.Name="Isolated placement stress"; folder.Parent=workspace
local map=__Arena.build(folder,stressArena,nil,true)
local cat=__FeaturePlacement.catalog(map,stressArena)
local modes=__Arcade.ModeOrder
local signatures={}; local attempts=0; local maxAttempt=0; local retry={}; local modeCounts={}
local minGap=math.huge; local minShortcut=math.huge
local traversalChecks=0; local modeChecks=0; local featureUses={}; local rejectionChecks=0; local waveOrbs=0
local function hit(kind) featureUses[kind]=(featureUses[kind] or 0)+1 end
local start=os.clock()
local testedSupply,testedElevated,testedWaves,testedPickups,recycledOrbs,journeyCases,interactionChecks=0,0,0,0,0,0,0
local bankwardLayouts,bankwardLabels,bankwardSamples,bankwardWins,bankwardSaved=0,0,0,0,0
local function bankwardCheck(built,mode,seed)
    local first
    for i,spec in ipairs(built.plan.rings) do
        local ring=built.identity.rings[i]
        assert(ring.bankward==(spec.bankJourney~=nil))
        if spec.bankJourney and not first then first=i end
    end
    if not first then return end
    bankwardLayouts+=1
    local spec=built.plan.rings[first]; local info=spec.bankJourney; local ring=built.identity.rings[first]
    assert(info.baseline-info.travel>=.15)
    __ArenaIdentity.step(built.identity,0)
    assert(ring.purpose.Text==(mode=="vault" and "FLIGHT RING" or "BANK ROUTE"))
    __ArenaIdentity.step(built.identity,76)
    if mode=="vault" then assert(ring.purpose.Text=="FLIGHT RING") end
    __ArenaIdentity.step(built.identity,80)
    assert(ring.purpose.Text=="BANK ROUTE"); bankwardLabels+=1
    local ray=__BotLaunch.params(built.folder); local up=Vector3.new(0,3,0)
    assert(__BotLaunch.clearWalk(info.from+up,info.directEnd+up,ray))
    assert(__BotLaunch.clearWalk(info.from+up,ring.entry-ring.direction*3.2+up,ray))
    assert(__BotLaunch.clearWalk(ring.landing+up,info.exitEnd+up,ray))
    if seed<=18 then
        local runners=Instance.new("Folder"); runners.Parent=folder
        local empty=Instance.new("Folder"); empty.Parent=folder
        for _,carry in ipairs({6,12}) do
            local function run(direct)
                local bot=__Bots.create(runners,1,info.from+up)
                bot.profile=table.clone(bot.profile); bot.profile.speed=20; bot.nextDash=math.huge; bot.headless=true
                bot.banking=true; bot.directOnly=direct
                local score=__Rules.new(); score.carry=carry
                local one={open=true,rings={ring}}
                local elapsed
                for i=0,180 do
                    local t=i*.05
                    __Bots.step(bot,score,empty,Vector3.zero,9-t,100+t,.05,built.folder,mode,nil,nil,nil,one,nil,__Rules.BankRadius)
                    local radius=Vector3.new(bot.pos.X,0,bot.pos.Z).Magnitude
                    if __Arcade.bankTarget(mode,score.carry,9-t,radius,bot.pos.Y,nil,false,__Rules.capacity(score)) then elapsed=t+.05; break end
                    assert(not bot.launchFall and not bot.launchAborts,"bankward flight aborted")
                end
                local landed=(bot.launchLanded or 0)>0
                assert(score.carry==carry and score.bank==0,"traversal changed score")
                bot.model:Destroy()
                return elapsed,landed
            end
            local walk=run(true); local flight,landed=run(false)
            assert(walk and flight and landed,"bankward journey did not reach capture")
            assert(walk-flight>.049,"bankward ring did not beat walking")
            bankwardSamples+=1; bankwardWins+=1; bankwardSaved+=walk-flight
        end
        runners:Destroy(); empty:Destroy()
    end
    __ArenaIdentity.step(built.identity,0)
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
    assert(#plan.pads==cat.padCount and #plan.rails==2 and #plan.rings==cat.cfg.count and plan.capacity)
    if stressArena=="sky" then assert(plan.rings[1].raised,"raised Sky ring lost") end
    assert((mode=="vault")==(plan.relay==nil))
    assert((mode=="vault" or mode=="haul")== (plan.charge~=nil))
    assert(#plan.powerSites==((mode=="coop" or mode=="power") and 3 or 0))
    if mode=="vault" then assert(#plan.legs==#cat.cfg.nodes+1 and plan.legs[1][1]==Vector3.zero and plan.legs[#plan.legs][2]==Vector3.zero) end
    local sig={}
    for i,p in ipairs(plan.pads) do
        table.insert(sig,tostring(p))
        for j,q in ipairs(plan.pads) do if i~=j then minGap=math.min(minGap,(p-q).Magnitude); assert((p-q).Magnitude>=15.999) end end
    end
    for _,r in ipairs(plan.rails) do
        table.insert(sig,tostring(r.center)..tostring(r.axis))
        if r.timed then
            local saved=r.half*2*(1/20-1/34)
            minShortcut=math.min(minShortcut,saved); assert(saved>=.49)
            assert(plan.journey and r.journey==plan.journey)
            for _,elapsed in ipairs({0,6,7.8,8,17.8,74.8,75}) do
                local total,wait=__RushRules.shortcutJourney(elapsed,plan.journey.approach,r.half*2,plan.journey.exit,20)
                assert(total>=.7 and wait>=0)
                if elapsed==0 or elapsed>=75 then assert(plan.journey.baseline-total>=.24) end
                if elapsed==8 then assert(total>plan.journey.baseline) end
                journeyCases+=1
            end
        end
    end
    for _,r in ipairs(plan.rings) do table.insert(sig,tostring(r.entry)..tostring(r.direction)) end
    local key=table.concat(sig,";"); signatures[key]=true
    for why,n in pairs(rejected) do retry[why]=(retry[why] or 0)+n end
    attempts+=plan.attempt; maxAttempt=math.max(maxAttempt,plan.attempt)
    modeCounts[mode]=(modeCounts[mode] or 0)+1
    local built=__Arena.build(layoutFolder,stressArena,nil,true)
    local valid,reason
    current,valid,reason=__RoundLayout.materialize(built,stressArena,mode,plan,Random.new(seed))
    assert(valid,stressArena.." seed "..seed.." "..tostring(reason))
    -- Entry cues must remain paired with the actual authoritative devices.
    for _,rail in ipairs(built.rush.rails) do
        assert(#rail.endCues==2 and rail.endCues[1].direction~=rail.endCues[2].direction)
        for _,plate in ipairs(rail.ends) do assert(not plate.CanCollide and not plate.CanTouch and not plate.CanQuery) end
    end
    __RushFeatures.updateRoutes(built.rush,8,false)
    for _,rail in ipairs(built.rush.rails) do if rail.timed then
        assert(not rail.active and rail.endCues[1].label.Text=="×" and rail.endCues[2].label.Text=="×")
    end end
    __RushFeatures.updateRoutes(built.rush,0,false)
    for _,rail in ipairs(built.rush.rails) do assert(rail.active and rail.endCues[1].label.Text==rail.endCues[1].direction) end
    for _,ring in ipairs(built.identity.rings) do
        assert(ring.entryCue and ring.purpose and not ring.marker.CanCollide and not ring.marker.CanTouch and not ring.marker.CanQuery)
        if stressArena=="stadium" or stressArena=="sky" then
            assert(ring.landingMark and not ring.landingMark.CanCollide and not ring.landingMark.CanTouch and not ring.landingMark.CanQuery)
            assert((ring.landingMark.Position-ring.landing).Magnitude<.2)
        end
    end
    if stressArena=="stadium" or stressArena=="sky" then bankwardCheck(built,mode,seed) end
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
if stressArena=="stadium" or stressArena=="sky" then
    assert(bankwardLayouts>=192 and bankwardLabels==bankwardLayouts and bankwardSamples>=24 and bankwardWins==bankwardSamples,"bankward route coverage regressed")
end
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
    removeLast(built.pads); removeLast(built.spawns); removeLast(built.rush.rails); removeLast(built.identity.rings)
    if mode=="vault" then removeLast(built.identity.legs) end
    if mode=="coop" or mode=="power" then removeLast(built.plan.powerSites) end
    for _,key in ipairs({"capacity","relay","charge"}) do
        if built.plan[key] then local old=built.plan[key]; built.plan[key]=nil; assert(not __RoundLayout.valid(built,mode),"accepted absent "..key); built.plan[key]=old; rejectionChecks+=1 end
    end
    local pad=built.pads[1]; local kind=pad.kind; pad.kind=kind=="speed" and "jump" or "speed"
    assert(not __RoundLayout.valid(built,mode),"accepted wrong pad type"); pad.kind=kind; rejectionChecks+=1
    local mech=built.mechanism; built.mechanism=nil; assert(not __RoundLayout.valid(built,mode),"accepted missing mechanism"); built.mechanism=mech; rejectionChecks+=1
    assert(__RoundLayout.valid(built,mode))
    if i==1 then verifyBotRoutes(built) end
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
    -- Full rail traversal with real velocity integration, not merely entry.
    local root=Instance.new("Part"); root.Anchored=true; root.Parent=folder
    for _,rail in ipairs(built.rush.rails) do
        __RushFeatures.updateRoutes(built.rush,0)
        for _,sign in ipairs({-1,1}) do
            local runner={dashUntil=0,railAt=0,boostUntil=0,boostStart=0}
            local hum={}; local now=100
            root.Position=rail.center-rail.axis*rail.half*sign+rail.cross*1.7+Vector3.new(0,3,0)
            root.AssemblyLinearVelocity=rail.axis*sign*20
            local first=root.Position; local ended
            for step=1,100 do
                local ride,dir,reason=__RushFeatures.ride(built.rush,root,hum,runner,now)
                if reason then ended=reason; break end
                assert(ride==rail and dir:Dot(rail.axis)*sign>.99,"ride lost direction")
                local velocity=root.AssemblyLinearVelocity
                assert(Vector3.new(velocity.X,0,velocity.Z).Magnitude<=34.01)
                root.Position+=velocity*.025
                now+=.025
                if rail.timed and step==3 then __RushFeatures.updateRoutes(built.rush,9) end
            end
            assert(ended=="finish" and not runner.railRide and (root.Position-first):Dot(rail.axis)*sign>=2*rail.half-1)
            assert(math.abs((root.Position-rail.center):Dot(rail.cross))<.25)
            traversalChecks+=1
            __RushFeatures.updateRoutes(built.rush,0)
        end
        local runner={dashUntil=0,railAt=0,boostUntil=0,boostStart=0}; root.Position=rail.center+Vector3.new(0,3,0); root.AssemblyLinearVelocity=rail.axis*20
        assert(__RushFeatures.ride(built.rush,root,{},runner,200)==rail)
        root.AssemblyLinearVelocity=rail.axis*20+Vector3.new(0,30,0)
        local _,_,reason=__RushFeatures.ride(built.rush,root,{},runner,200.1)
        assert(reason=="jump" and not runner.railRide)
        traversalChecks+=1
        if rail.timed then
            __RushFeatures.updateRoutes(built.rush,9); runner.railAt=0; root.AssemblyLinearVelocity=rail.axis*20
            assert(not __RushFeatures.ride(built.rush,root,{},runner,201),"closed shortcut admitted new rider")
        end
    end
    local rail=built.rush.rails[1]
    __RushFeatures.updateRoutes(built.rush,0)
    local dashRunner={dashUntil=0,railAt=0,boostUntil=0,boostStart=0}
    root.Position=rail.center+up; root.AssemblyLinearVelocity=rail.axis*20
    assert(__RushFeatures.ride(built.rush,root,{},dashRunner,300)==rail)
    dashRunner.dashUntil=301
    local _,_,dashReason=__RushFeatures.ride(built.rush,root,{},dashRunner,300.1)
    assert(dashReason=="dash" and not dashRunner.railRide)
    traversalChecks+=1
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
    local fake=table.clone(built); fake.pads={{kind="jump",pos=rail.center}}
    s=state(); root.Position=rail.center+up; root.AssemblyLinearVelocity=rail.axis*20
    assert(__RunnerDevices.step(fake,root,humanoid,s,402,emit)=="rail" and s.padAt==0 and #emissions==1)
    s.dashUntil=403
    assert(__RunnerDevices.step(fake,root,humanoid,s,402.1,emit)=="railEnd" and not s.railRide and s.padAt==0)
    __ArenaIdentity.step(built.identity,0)
    local ring=built.identity.rings[1]
    s=state(); fake.pads={{kind="jump",pos=ring.entry}}
    root.Position=ring.entry+up; root.AssemblyLinearVelocity=ring.direction*20
    assert(__RunnerDevices.step(fake,root,humanoid,s,404,emit)=="launchRing" and #emissions==3)
    local before=root.AssemblyLinearVelocity
    assert(not __RunnerDevices.step(fake,root,humanoid,s,404.1,emit) and root.AssemblyLinearVelocity==before)
    local power=__RushRules.grant("jump",404)
    assert(__RushRules.consumeJump(power,404.3,true,8,0) and not __RushRules.consumeJump(power,404.4,true,8,0))
    interactionChecks+=7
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
return "ORB_PLACEMENT_STRESS_PASS",stressArena,{layouts=240,distinct=distinct,modes=modeCounts,attempts=attempts,maxAttempt=maxAttempt,rejections=retry,minPadGap=minGap,minShortcutSaving=minShortcut,catalog={pads=#cat.pads,rails=#cat.rails,shortcuts=#cat.shortcuts,rings=#cat.rings,raised=#cat.raised,vaults=#cat.vaults,sites=#cat.sites},bankwardLayouts=bankwardLayouts,bankwardLabels=bankwardLabels,bankwardSamples=bankwardSamples,bankwardWins=bankwardWins,bankwardSaved=bankwardSaved,materialized=246,initialOrbs=testedSupply,elevatedOrbs=testedElevated,scheduledOrbs=testedWaves,reservedPickups=testedPickups,recycled=recycledOrbs,journeyCases=journeyCases,interactionChecks=interactionChecks,modeChecks=modeChecks,traversals=traversalChecks,rejectionChecks=rejectionChecks,waveOrbs=waveOrbs,featureUses=featureUses,seconds=os.clock()-start}
