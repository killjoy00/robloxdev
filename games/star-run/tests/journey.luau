-- Deterministic end-to-end engine journeys; never inject kills, hull or boss HP.
-- Combat advances at normal speed. Menu time is represented by a fixed allowance.
local Run=require("../src/shared/Run")
local Profile=require("../src/shared/Profile")
local Career=require("../src/shared/Career")
local Progression=require("../src/shared/Progression")
local L=require("../src/shared/StarportLayout")
local Meta=Run.Meta
local C=Run.Convoy
local seeds={41,77,135,271,543,1087,2149,4093}
local priority={arc=110,pulse=80,seeker=75,lance=70,mend=100,capacitor=90,nova=95,aegis=85,emp=65,hull=60,shield=58,regen=48,damage=55,munitions=50,targeting=52,autoloader=50,rate=55}
local function pick(s,reactive,buildPolicy)
    local choices=table.clone(s.offers)
    if reactive then
        table.sort(choices,function(a,b)
            local function score(id)
                if id=="repair" then return s.hull<s.maxHull*.6 and 150 or 0 end
                local rank=s.weaponRanks[id] or s.abilityRanks[id] or 0
                local weight=priority[id] or 20
                if buildPolicy=="defense" then
                    local spec=Run.Abilities.ById[id]
                    if id=="hull" or id=="shield" or id=="regen" or id=="armor" then weight+=70 end
                    if spec and (spec.role=="defense" or spec.role=="support" or spec.role=="control") then weight+=55 end
                end
                return weight+((rank>0 and rank<10) and 30 or 0)
            end
            local x,y=score(a),score(b);return x==y and a<b or x>y
        end)
    end
    for _,id in ipairs(choices) do if Run.choose(s,id) then return true end end
    return false
end
local function cast(s,reactive)
    if not reactive then return end
    for _,id in ipairs(table.clone(s.slots)) do
        if (s.cooldowns[id] or 0)<=0 then
            local spec=Run.Abilities.ById[id]
            local defense=(spec.role=="defense" or spec.role=="control")
            local support=spec.role=="support"
            local danger=s.beam>0 and s.beam<=1.2
            if not danger then for _,b in ipairs(s.bullets) do if math.abs(b.x)<6 and b.z>4 and b.z<14 then danger=true;break end end end
            if (defense and danger) or (support and (s.hull<s.maxHull*.72 or s.shield<s.maxShield*.5)) or (not defense and not support and #s.enemies>0) then Run.cast(s,id) end
        end
    end
    if s.convoy then
        for _,m in ipairs(s.convoy) do
            if m.active and not m.captain and not m.downed then
                for _,key in ipairs({"arc","weapons","shield","mend","barrage"}) do if m.points>0 then C.draft(s,m.id,key) end end
                for id in pairs(m.abilityRanks) do
                    if C.cooldown(m,id)<=0 and (#s.enemies>0) and (id=="barrage" or (id=="mend" and m.hull<m.maxHull*.75) or (id=="aegis" and (s.beam>0 or m.shield<m.maxShield*.5))) then Run.convoyCast(s,m.id,id) end
                end
                for _,other in ipairs(s.convoy) do if other.downed and m.rescues>0 then Run.convoyRescue(s,m.id,other.id) end end
            end
        end
    end
end
local Assist=require("../src/shared/FlightAssist")
local function play(s,reactive,budget,buildPolicy,automatic)
    local wall,decisions=0,0
    local firstDraft,firstBoss,firstSector=nil,nil,nil
    local draftCount=0;local lastDraft=nil;local tight=0
    while wall<budget and s.phase~="ended" do
        if automatic and s.phase=="draft" and Assist.apply(s,true)>0 then continue end
        local phase=s.phase
        if phase=="combat" or phase=="ejection" then
            if phase=="combat" then cast(s,reactive) end
            Run.step(s,.1);wall+=.1
            if s.boss and not firstBoss then firstBoss=s.t end
            if s.stageClears>=1 and not firstSector then firstSector=s.t end
        else
            decisions+=1;wall+=4
            if phase=="guide" then assert(Run.guide(s,s.guideBeat=="aegis" and reactive and "aegis" or "continue"))
            elseif phase=="draft" then
                firstDraft=firstDraft or s.t;draftCount+=1
                if lastDraft and s.t-lastDraft<2 then tight+=1 end;lastDraft=s.t
                assert(pick(s,reactive,buildPolicy),"no legal draft")
            elseif phase=="fusionSwap" then local options=Run.Drafts.swapTargets(s,s.pendingSwap,Run.Abilities);assert(options[1] and Run.resolveSwap(s,options[1]))
            elseif phase=="fusionChoice" then assert(Run.resolveFusion(s,"fuse"))
            elseif phase=="evolution" then assert(Run.evolve(s,Run.Arsenal.Evolutions[s.evolutionWeapon][1].id))
            elseif phase=="rivalIntro" or phase=="rivalVictory" then assert(Run.continueRival(s))
            elseif phase=="merchant" then assert(Run.merchant(s,"leave"))
            elseif phase=="signal" then assert(Run.signal(s,"ignore"))
            elseif phase=="intermission" then
                if #s.prototypeOffers>0 then
                    if reactive then assert(Run.prototype(s,s.prototypeOffers[1])) else assert(Run.skipPrototype(s)) end
                elseif #s.mutationOffers>0 then assert(Run.skipMutation(s))
                elseif s.expeditions and not s.pendingDestination then assert(Run.chooseDestination(s,s.routeOffers[1]))
                else assert(Run.advance(s)) end
            elseif phase=="campaignChoice" then assert(Run.continueCampaign(s,"finish"))
            else error("Unhandled phase "..phase) end
        end
        assert(s.hull>=0 and s.shield>=0 and #s.slots<=4)
    end
    local signature,rankSum={},0
    for kind,ranks in pairs({weapon=s.weaponRanks,active=s.abilityRanks,system=s.ranks}) do
        for id,rank in pairs(ranks) do
            if type(rank)=="number" and rank>0 then
                rankSum+=rank;table.insert(signature,kind..":"..id.."="..rank)
            end
        end
    end
    table.sort(signature)
    return {wall=wall,decisions=decisions,firstDraft=firstDraft,firstBoss=firstBoss,firstSector=firstSector,worlds=s.stageClears,ended=s.phase=="ended",win=s.win==true,death=s.phase=="ended" and s.hull<=0,cores=s.cores,kills=s.kills,level=s.level,seconds=s.t,drafts=draftCount,tight=tight,rankSum=rankSum,score=Run.Modes.score(s),earnedLevel=s.earnedLevel or s.level,build=table.concat(signature,";")}
end
local function buy(p,id,receipt)
    local price=assert(Meta.price(id,p.hangar[id]))
    if p.cores<price then return p,false end
    local next=assert(Profile.apply(p,"purchase",receipt,id));assert(next.cores==p.cores-price)
    return next,true
end
local function rollup(label,rows)
    local n=#rows;local sum={wall=0,seconds=0,worlds=0,cores=0,kills=0,level=0,decisions=0,drafts=0,tight=0}
    local ended,wins,bosses,drafts,firstDraft=0,0,0,0,0
    for _,r in ipairs(rows) do
        for k in pairs(sum) do sum[k]+=r[k] or 0 end
        ended+=r.ended and 1 or 0;wins+=r.win and 1 or 0;bosses+=r.firstBoss and 1 or 0
        if r.firstDraft then drafts+=1;firstDraft+=r.firstDraft end
    end
    print(string.format("JOURNEY %s n=%d ended=%d wins=%d boss=%d avg_worlds=%.2f avg_combat=%.1f avg_cores=%.1f avg_kills=%.1f avg_level=%.1f first_draft=%.1f (%d/%d) avg_decisions=%.1f avg_drafts=%.1f avg_tight=%.1f",label,n,ended,wins,bosses,sum.worlds/n,sum.seconds/n,sum.cores/n,sum.kills/n,sum.level/n,drafts>0 and firstDraft/drafts or 0,drafts,n,sum.decisions/n,sum.drafts/n,sum.tight/n))
end
local raw,starter,passive,veteran,coop={},{},{},{},{}
local sessionTotals={runs=0,worlds=0,wins=0,buys=0,cores=0}
for _,seed in ipairs(seeds) do
    local p=Profile.clean(nil)
    local training=Run.newFirstFlight(seed,true);local intro=play(training,true,110)
    assert(intro.ended and training.guideBeat=="ejection" and intro.cores==15)
    p=assert(Profile.apply(p,"firstFlight","train-"..seed,true));assert(p.cores==15)
    local naked=Run.new(seed,{},"vanguard","rookie",nil,"standard",true);Run.enableExpeditions(naked)
    table.insert(raw,play(naked,true,700))
    local bought; p,bought=buy(p,"hull","hull-"..seed);assert(bought);p,bought=buy(p,"damage","damage-"..seed);assert(bought)
    local s=Run.new(seed,p.hangar,"vanguard","rookie",nil,"standard",true);Run.enableExpeditions(s)
    table.insert(starter,play(s,true,700))
    local novice=Run.new(seed,p.hangar,"vanguard","rookie",nil,"standard",true);Run.enableExpeditions(novice)
    table.insert(passive,play(novice,false,700))
    -- Simulate 15 minutes of repeat attempts including training/menu/cinematic time.
    local remaining=900-intro.wall-15
    local attempt=0
    while remaining>40 do
        attempt+=1
        local nextRun=Run.new(seed+attempt*7919,p.hangar,"vanguard","rookie",nil,"standard",true);Run.enableExpeditions(nextRun)
        local result=play(nextRun,true,remaining);remaining-=result.wall+15
        if not result.ended then break end
        sessionTotals.runs+=1;sessionTotals.worlds+=result.worlds;sessionTotals.wins+=result.win and 1 or 0
        local reward=assert(Run.reward(nextRun));local rid="journey-"..seed.."-"..attempt
        reward.record=Career.summary(nextRun,rid,"2026-12-06");reward.seen=nextRun.seenEnemies
        p=assert(Profile.apply(p,"reward",rid,reward))
        assert(Profile.apply(p,"reward",rid,reward).cores==p.cores,"duplicate reward")
        for i=1,2 do
            local goal=Progression.recommendUpgrade(p,Meta);if not goal then break end
            p,bought=buy(p,goal.id,rid.."-buy-"..i);if bought then sessionTotals.buys+=1 end
        end
    end
    sessionTotals.cores+=p.cores
    -- No forced transitions: use legitimate fully trained profile for full-campaign stress.
    local ranks={};for _,u in ipairs(Meta.Hangar) do ranks[u.id]=u.max end
    local strong=Run.new(seed,ranks,"vanguard","rookie",nil,"standard",true);Run.enableExpeditions(strong)
    table.insert(veteran,play(strong,true,1800))
    local group=Run.new(seed,ranks,"vanguard","rookie",nil,"standard",true)
    assert(Run.configureConvoy(group,{{id=1,shipId="vanguard",pilotId="rookie"},{id=2,shipId="kestrel",pilotId="ace"},{id=3,shipId="bulwark",pilotId="engineer"},{id=4,shipId="haven",pilotId="rookie"}}))
    table.insert(coop,play(group,true,1800))
end
-- Run the same veteran seeds with opt-in server choices, preserving
-- manual execution of strategic hands. Do not change baseline matrix runs.
local automatic,manual,wins=0,0,0
for _,seed in ipairs(seeds) do
    local ranks={};for _,u in ipairs(Meta.Hangar) do ranks[u.id]=u.max end
    local assisted=Run.new(seed,ranks,"vanguard","rookie",nil,"standard",true)
    Run.enableExpeditions(assisted)
    local row=play(assisted,true,1800,nil,true)
    assert(row.ended and row.drafts>0)
    wins+=row.win and 1 or 0
    manual+=row.drafts
    automatic+=assisted.autoCount or 0
end
assert(automatic>0)
print("ASSIST veteran",#seeds,"manual",manual,"auto",automatic,"wins",wins)
local soloCompleted,coopCompleted=0,0
for _,r in ipairs(veteran) do if r.ended and r.win and r.worlds==4 then soloCompleted+=1 end end
for _,r in ipairs(coop) do if r.ended and r.win and r.worlds==4 then coopCompleted+=1 end end
assert(soloCompleted>0 and coopCompleted>0,"natural four-sector completion missing")
print(string.format("JOURNEY full four-sector completion solo=%d/%d convoy=%d/%d",soloCompleted,#veteran,coopCompleted,#coop))
rollup("fresh-reactive",raw);rollup("starter-reactive",starter);rollup("starter-passive",passive);rollup("veteran-solo",veteran);rollup("veteran-convoy",coop)
print(string.format("JOURNEY 15min n=%d completed_runs=%d total_worlds=%d wins=%d purchases=%d remaining_cores=%d",#seeds,sessionTotals.runs,sessionTotals.worlds,sessionTotals.wins,sessionTotals.buys,sessionTotals.cores))
-- Headless ordered contact + save receipt; no claim of actual physics or live leaderboard.
local state,event,elapsed
for i,pad in ipairs(L.Course) do
    assert(L.courseNearby(pad.x,pad.z) and L.courseContact(pad.x,pad.top+3,pad.z,true)==i)
    state,event,elapsed=L.courseStep(state,i,100+(i-1)*.8,false)
end
assert(event=="finish" and elapsed>6 and elapsed<7)
local h=assert(Profile.apply(Profile.clean(nil),"hopRecord","hop-1",math.floor(elapsed*1000+.5)))
assert(h.bestHop==6400 and Profile.apply(h,"hopRecord","hop-2",9000).bestHop==6400)
print("JOURNEY ordered Gravity Hop checkpoint and best-only profile receipt passed; live leaderboard not exercised")
-- Paired pacing evaluation with the same seeds, ranks, casting and draft policy.
for _,policy in ipairs({"legacy","balanced","relaxed"}) do
    local cases={fresh={},starter={},veteran={},convoy={}}
    for _,seed in ipairs(seeds) do
        local starterRanks={hull=1,damage=1}
        local ranks={};for _,u in ipairs(Meta.Hangar) do ranks[u.id]=u.max end
        for _,name in ipairs({"fresh","starter","veteran","convoy"}) do
            local s=Run.new(seed,name=="fresh" and {} or name=="starter" and starterRanks or ranks,"vanguard","rookie",nil,"standard",true)
            if name=="convoy" then
                assert(Run.configureConvoy(s,{{id=1,shipId="vanguard",pilotId="rookie"},{id=2,shipId="kestrel",pilotId="ace"},{id=3,shipId="bulwark",pilotId="engineer"},{id=4,shipId="haven",pilotId="rookie"}}))
            else Run.enableExpeditions(s) end
            if policy~="legacy" then assert(Run.enableDraftFlow(s,policy)) end
            table.insert(cases[name],play(s,true,1800))
        end
    end
    for _,name in ipairs({"fresh","starter","veteran","convoy"}) do rollup("FLOW-"..policy.."-"..name,cases[name]) end
    if policy=="balanced" then
        for _,name in ipairs({"veteran","convoy"}) do
            for _,row in ipairs(cases[name]) do assert(row.ended and row.win and row.worlds==4 and row.drafts<=60,"paced veteran completion or cadence regression") end
        end
        for _,row in ipairs(cases.starter) do assert(row.firstBoss and row.firstDraft<20,"starter onboarding regression") end
    end
end 
-- Expanded, paired experiment only. Do not enable this candidate on live
-- servers or persist it into real checkpoint records. Existing eight-seed
-- baseline above is retained unchanged for reproducibility.
local matrixSeeds=table.clone(seeds)
for i=1,24 do table.insert(matrixSeeds,7919*i+101) end
local policies={"legacy","balanced","earlylate","banked","moderate"}
assert(not Run.DraftFlow.Policies.earlylate)
Run.DraftFlow.Policies.earlylate={
    early={3,4,5,6,7,8,9,10,11,12,12,12},ramp=4,cap=44,
    gaps={1.2,3.2,6.0},
}
-- Separate XP cost from combat interruption: banked keeps the exact legacy
-- XP curve, while moderate uses an intermediate integer cap and ramp.
Run.DraftFlow.Policies.banked={
    early={3,4,5,6,7,8,9,10,11,12},ramp=0,cap=12,gaps={2.8,4.5,6.0},
}
Run.DraftFlow.Policies.moderate={
    early={3,4,5,6,7,8,9,10,11,12},ramp=2,cap=24,gaps={2.8,3.5,4.5},
}
local inputPolicies={"reactive","defense","passive"}
local populations={"fresh","starter","veteran","convoy"}
local totals,byShip={},{}
local function add(bucket,key,policy,row)
    bucket[key]=bucket[key] or {}
    bucket[key][policy]=bucket[key][policy] or {}
    table.insert(bucket[key][policy],row)
end
local function metrics(rows)
    local m={n=#rows,ended=0,wins=0,deaths=0,bosses=0,sectors=0,combat=0,drafts=0,tight=0,firstDraft=0,firstDraftN=0,firstBoss=0,firstSector=0,cores=0,rankSum=0,score=0,earnedLevel=0,worlds=0,builds={}}
    for _,row in ipairs(rows) do
        m.ended+=row.ended and 1 or 0;m.wins+=row.win and row.ended and 1 or 0
        m.deaths+=row.death and 1 or 0
        if row.firstBoss then m.bosses+=1;m.firstBoss+=row.firstBoss end
        if row.firstSector then m.sectors+=1;m.firstSector+=row.firstSector end
        if row.firstDraft then m.firstDraftN+=1;m.firstDraft+=row.firstDraft end
        m.combat+=row.seconds;m.drafts+=row.drafts;m.tight+=row.tight
        m.cores+=row.cores;m.rankSum+=row.rankSum;m.score+=row.score;m.earnedLevel+=row.earnedLevel;m.worlds+=row.worlds
        m.builds[row.build]=true
    end
    local diversity=0;for _ in pairs(m.builds) do diversity+=1 end
    return m,diversity
end
local function report(label,group)
    for _,policy in ipairs(policies) do
        local rows=assert(group[policy]);local m,diversity=metrics(rows);local n=m.n
        print(string.format("PACING_MATRIX %s %s n=%d ended=%d wins=%d deaths=%d first_boss=%d first_sector=%d avg_worlds=%.2f avg_combat=%.1f avg_drafts=%.1f drafts_per_combat_min=%.2f avg_tight=%.1f avg_first_draft=%.1f first_draft_n=%d avg_first_boss=%.1f avg_first_sector=%.1f avg_cores=%.1f avg_rank_sum=%.1f avg_score=%.1f avg_earned_level=%.1f unique_builds=%d",label,policy,n,m.ended,m.wins,m.deaths,m.bosses,m.sectors,m.worlds/n,m.combat/n,m.drafts/n,m.drafts/math.max(1,m.combat)*60,m.tight/n,m.firstDraft/math.max(1,m.firstDraftN),m.firstDraftN,m.firstBoss/math.max(1,m.bosses),m.firstSector/math.max(1,m.sectors),m.cores/n,m.rankSum/n,m.score/n,m.earnedLevel/n,diversity))
        if policy~="legacy" then
            local baseline=group.legacy
            assert(#baseline==n)
            local gained,lost,sectorGained,sectorLost,deltaDraft,deltaCombat,sameWinN,sameWinScore=0,0,0,0,0,0,0,0
            for i,row in ipairs(rows) do
                local prior=baseline[i]
                assert(row.seed==prior.seed and row.ship==prior.ship and row.input==prior.input)
                local a,b=prior.ended and prior.win,row.ended and row.win
                if b and not a then gained+=1 elseif a and not b then lost+=1 end
                if row.firstSector and not prior.firstSector then sectorGained+=1 elseif prior.firstSector and not row.firstSector then sectorLost+=1 end
                deltaDraft+=row.drafts-prior.drafts;deltaCombat+=row.seconds-prior.seconds
                if a and b then sameWinN+=1;sameWinScore+=row.score-prior.score end
            end
            print(string.format("PACING_PAIRED %s %s n=%d win_gained=%d win_lost=%d first_sector_gained=%d first_sector_lost=%d mean_delta_drafts=%.2f mean_delta_combat=%.2f paired_both_won=%d mean_score_delta_both_won=%.1f",label,policy,n,gained,lost,sectorGained,sectorLost,deltaDraft/n,deltaCombat/n,sameWinN,sameWinScore/math.max(1,sameWinN)))
        end
    end
end
local matrixRuns=0
for i,seed in ipairs(matrixSeeds) do
    for _,population in ipairs(populations) do
        local ship=(population=="fresh" or population=="starter") and "vanguard" or Run.Campaign.ShipOrder[(i-1)%#Run.Campaign.ShipOrder+1]
        local ranks={}
        if population=="starter" then ranks={hull=1,damage=1}
        elseif population=="veteran" then for _,u in ipairs(Meta.Hangar) do ranks[u.id]=u.max end
        elseif population=="convoy" then
            -- Match the actual production Convoy loadout, not maxed solo ranks.
            ranks=Meta.defaults();ranks.hull=4;ranks.shield=4;ranks.damage=4;ranks.fire_rate=3;ranks.ability_power=3;ranks.rerolls=2
        end
        for _,input in ipairs(inputPolicies) do
            for _,policy in ipairs(policies) do
                local s=Run.new(seed,table.clone(ranks),ship,"rookie",nil,"standard",true)
                if population=="convoy" then
                    assert(Run.configureConvoy(s,{{id=1,shipId=ship,pilotId="rookie"},{id=2,shipId="kestrel",pilotId="ace"},{id=3,shipId="bulwark",pilotId="engineer"},{id=4,shipId="haven",pilotId="rookie"}}))
                else Run.enableExpeditions(s) end
                if policy~="legacy" then assert(Run.enableDraftFlow(s,policy)) end
                local row=play(s,input~="passive",1800,input)
                row.seed=seed;row.ship=ship;row.input=input
                add(totals,population.."/"..input,policy,row)
                if population=="veteran" or population=="convoy" then
                    add(byShip,population.."/"..ship,policy,row)
                end
                matrixRuns+=1
            end
        end
    end
end
for _,population in ipairs(populations) do
    for _,input in ipairs(inputPolicies) do
        local key=population.."/"..input;report(key,totals[key])
    end
end
for _,population in ipairs({"veteran","convoy"}) do
    for _,ship in ipairs(Run.Campaign.ShipOrder) do
        local key=population.."/"..ship;report(key,byShip[key])
    end
end
assert(matrixRuns==32*4*3*#policies)
for _,policy in ipairs({"earlylate","banked","moderate"}) do Run.DraftFlow.Policies[policy]=nil end
print("PACING_MATRIX completed "..matrixRuns.." deterministic runs; candidate is test-only; no production eligibility or leaderboard rules changed")
return true
