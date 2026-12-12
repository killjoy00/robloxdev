local Run=require("../src/shared/Run")
local Profile=require("../src/shared/Profile")
local Progression=require("../src/shared/Progression")
local A=require("../src/shared/AudioPlan")
local C,M=Run.Campaign,Run.Meta
local p=Profile.clean(nil)
assert(not p.firstFlightSeen and not p.firstFlightRewarded and Progression.next(p,C,M).title=="First Flight")
assert(not Profile.apply(p,"firstFlight","malformed",15))
local skipped=Profile.apply(p,"firstFlightSkip","skip",true)
assert(skipped.firstFlightSeen and not skipped.firstFlightRewarded and skipped.cores==0)
local completed=Profile.apply(skipped,"firstFlight","recover",true)
assert(completed.cores==15 and completed.firstFlightSeen and completed.firstFlightRewarded and completed.firstFlightReceipt=="recover")
assert(completed.stats.finishedRuns==0 and completed.stats.totalKills==0 and completed.stats.maxWorld==0 and not completed.rivalActive)
assert(Profile.apply(completed,"firstFlight","recover",true).cores==15)
assert(Profile.apply(completed,"firstFlight","replay",true).cores==15 and Profile.apply(completed,"firstFlight","replay",true).firstFlightReceipt=="recover")
local legacy=Profile.clean({cores=17,stats={finishedRuns=3}})
assert(legacy.firstFlightSeen and legacy.firstFlightRewarded and Profile.apply(legacy,"firstFlight","old",true).cores==17)
assert(Progression.next(completed,C,M).tab=="upgrades")
local first=assert(Progression.starter(completed,M));assert(first.id=="hull" and first.cost==7)
local starter=assert(Profile.apply(completed,"purchase","starter-hull",first.id));assert(starter.cores==8 and starter.hangar.hull==1)
local second=assert(Progression.starter(starter,M));assert(second.id=="damage" and second.cost==7)
local upgraded=assert(Profile.apply(starter,"purchase","starter-weapon",second.id));assert(upgraded.cores==1 and upgraded.hangar.damage==1 and not Progression.starter(upgraded,M))
for _,u in ipairs(M.Hangar) do
    local group,page=Progression.upgradeLocation(M,u.id)
    local items={};for _,v in ipairs(M.Hangar) do if v.group==M.Groups[group] then table.insert(items,v.id) end end
    local index=assert(table.find(items,u.id));assert(math.ceil(index/3)==page)
end
assert(not Progression.starter(legacy,M))
assert(#Progression.unlocks(skipped,completed,C,M)==1)
local after=Profile.clean(completed);after.stats.maxWorld=1
local entries=Progression.unlocks(completed,after,C,M)
assert(#entries>=1 and entries[1].id=="kestrel")
assert(#Progression.unlocks(after,after,C,M)==0)
-- No reward transaction may accept a tutorial result as a campaign reward.
assert(not Profile.apply(p,"reward","forged",{firstFlight=true,cores=15}))
-- Same initial flight mechanics and identical seeded opening (before the special beats).
local tutorial=Run.newFirstFlight(77,true)
local regular=Run.new(77,{},"vanguard","rookie",nil,"standard",true);regular.need=1000000
assert(tutorial.phase=="guide" and not Run.cast(tutorial,"aegis"))
assert(not Run.guide(tutorial,"aegis"));assert(not Run.guide(regular,"continue"))
local time=tutorial.t;Run.step(tutorial,1);assert(tutorial.t==time)
assert(Run.guide(tutorial,"continue"))
for i=1,120 do Run.step(tutorial,.1);Run.step(regular,.1) end
assert(tutorial.kills==regular.kills and tutorial.openerIndex==regular.openerIndex and tutorial.rng==regular.rng)
-- Lethal ordinary damage must actually end First Flight, not pin hull at one.
local lethal=Run.newFirstFlight(17,true);assert(Run.guide(lethal,"continue"))
lethal.hull=1;lethal.shield=0;lethal.guard=0
lethal.bullets={{id=99999,kind="chaff",x=0,z=11.4,vx=0,vz=15,damage=1000,source="scout"}}
Run.step(lethal,.1)
assert(lethal.hull==0 and lethal.phase=="ended" and lethal.reason=="Ship destroyed","training damage must remain lethal")
-- All nine combinations with both guided-defense and skip-defense paths, across seeded runs.
local total=0
for _,seed in ipairs({41,77,135,271}) do
for _,defend in ipairs({false,true}) do
    for first=1,3 do
        for second=1,3 do
            local s=Run.newFirstFlight(seed,true)
            assert(Run.guide(s,"continue"))
            local prompts,drafts,hadBoss,hadSecondBeam=0,0,false,false
            local hadEjection,hadWing=false,false
            local hadAegis=false
            local minHull=s.hull
            for tick=1,900 do
                if s.phase=="ended" then break end
                if s.phase=="guide" then
                    prompts+=1;assert(s.guideBeat=="aegis" and s.beam>0)
                    assert(not Run.guide(s,"bogus"))
                    assert(Run.guide(s,defend and "aegis" or "continue"))
                    if defend then assert(s.guard>0);hadAegis=true end
                elseif s.phase=="draft" then
                    drafts+=1;assert(#s.offers==3 and not Run.reroll(s) and not Run.banish(s,s.offers[1]))
                    local choice=s.offers[drafts==1 and first or second]
                    assert(Run.choose(s,choice))
                elseif s.phase=="evolution" then
                    assert(Run.evolve(s,Run.Arsenal.Evolutions[s.evolutionWeapon][1].id))
                elseif s.phase=="ejection" then
                    hadEjection=true;assert(Run.reward(s)==nil and s.hull==0 and s.guideEjectTime>0)
                    Run.step(s,.1)
                else
                    assert(s.phase=="combat")
                    if s.guideStage==5 and s.beam>0 then
                        hadSecondBeam=true
                        if defend and s.cooldowns.aegis<=0 then assert(Run.cast(s,"aegis")) end
                    end
                    Run.step(s,.1)
                end
                if s.phase=="combat" or s.phase=="guide" or s.phase=="draft" then minHull=math.min(minHull,s.hull) end
                if s.boss then hadBoss=true end
                if s.guideWingSent then hadWing=true;assert(s.guideWing and s.guideWeapon) end
            end
            assert(minHull>=s.maxHull*.30,"training hull too low before scripted ending: "..tostring(minHull).." seed "..seed)
            assert(prompts==1 and drafts==2 and hadBoss and hadSecondBeam and hadEjection and hadWing and hadAegis==defend,"tutorial beats")
            assert(s.phase=="ended" and s.guideBeat=="ejection" and s.t>=67 and s.t<=74 and s.hull==0 and s.stageClears==0 and not s.win and s.cores==15,"scripted ending")
            assert(Run.reward(s).firstFlight and Run.reward(s).cores==15 and Run.reward(s).maxWorld==nil)
            local snap=Run.snapshot(s);assert(snap.firstFlight and snap.guideBeat=="ejection" and snap.results and snap.results.totalTaken>0)
            assert((snap.results.taken.training_overload or 0)>0 and snap.guideDefense==(defend and "blocked" or "hit") and snap.guideDefenseAt>0,"training outcome")
            total+=1
        end
    end
end
end
local replay=Run.newFirstFlight(12,false);assert(replay.firstFlightRecovery==false)
local ordinary=Run.new(12,{},"vanguard","rookie",nil,"standard",true);assert(not Run.snapshot(ordinary).firstFlight)
local r={phase="combat",world=2,beam=0,boss=false,rival={},enemies={{rival=true}}}
local a,b=A.mix(r);assert(b>a and a>0)
local normal=A.engineGain({phase="combat"});assert(normal<.03 and A.engineGain({phase="combat",beam=1})<normal)
print("Player experience: "..total.." first-flight paths, real opener, one-time recovery and migration, unlock deltas, encounter mix and quiet engine passed")
require("./expeditions")
require("./continuation")
require("./starport")
require("./career")
require("./convoy_ii")
require("./typography")
require("./flight_layout")
require("./player_experience")
require("./flow_and_achievements")
require("./journey")
return true
