-- Stress the exact production catalogue and planner against actual Roblox
-- collision geometry. Reuse the catalogue; do not create 240 visual worlds.
assert(game.PlaceId==130425295935465 and game.GameId==10780662936)
local folder=Instance.new("Folder"); folder.Name="Isolated placement stress"; folder.Parent=workspace
local map=__Arena.build(folder,stressArena,nil,true)
local cat=__FeaturePlacement.catalog(map,stressArena)
local modes=__Arcade.ModeOrder
local signatures={}; local attempts=0; local maxAttempt=0; local retry={}; local modeCounts={}
local minGap=math.huge; local minShortcut=math.huge
local start=os.clock()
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
        end
    end
    for _,r in ipairs(plan.rings) do table.insert(sig,tostring(r.entry)..tostring(r.direction)) end
    local key=table.concat(sig,";"); signatures[key]=true
    for why,n in pairs(rejected) do retry[why]=(retry[why] or 0)+n end
    attempts+=plan.attempt; maxAttempt=math.max(maxAttempt,plan.attempt)
    modeCounts[mode]=(modeCounts[mode] or 0)+1
end
local distinct=0; for _ in pairs(signatures) do distinct+=1 end
assert(distinct>=230,stressArena.." insufficient variety "..distinct)
map.folder:Destroy()
-- Sample all six modes through actual materialization and reserved rewards.
for i,mode in ipairs(modes) do
    local built,valid,reason=__RoundLayout.build(folder,stressArena,mode,Random.new(i+3108),true)
    assert(valid,stressArena.." materialization "..mode.." "..tostring(reason))
    assert(__RoundLayout.valid(built,mode))
    local orbs=Instance.new("Folder"); orbs.Parent=folder
    local field=__OrbField.create(orbs,Random.new(i),function() return built,"PLAYING",90,true end)
    assert(__RushFeatures.spawnCapacity(built.rush,built,field,0,90))
    __RushFeatures.spawnPowers(built.rush,built,field,0,90)
    assert(#built.rush.pickups==((mode=="power" or mode=="coop") and 3 or 0))
    local spawned=0; for j=1,60 do if field.spawn() then spawned+=1 end end
    assert(spawned==60,stressArena.." "..mode.." insufficient orb sites "..spawned)
    field.clear(); orbs:Destroy(); built.folder:Destroy()
end
folder:Destroy()
return "ORB_PLACEMENT_STRESS_PASS",stressArena,{layouts=240,distinct=distinct,modes=modeCounts,attempts=attempts,maxAttempt=maxAttempt,rejections=retry,minPadGap=minGap,minShortcutSaving=minShortcut,catalog={pads=#cat.pads,rails=#cat.rails,shortcuts=#cat.shortcuts,rings=#cat.rings,raised=#cat.raised,vaults=#cat.vaults,sites=#cat.sites},materialized=6,seconds=os.clock()-start}
