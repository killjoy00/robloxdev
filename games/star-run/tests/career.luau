-- End-to-end pure simulation and profile acceptance, without Roblox service mocks.
local Run=require("../src/shared/Run")
local Profile=require("../src/shared/Profile")
local FlightStore=require("../src/shared/FlightStore")
local Checkpoint=require("../src/shared/Checkpoint")
local Modes=Run.Modes
local Meta=Run.Meta
local Career=Profile.Career
local Convoy=Run.Convoy
local day="2026-12-04"
assert(Modes.validDay(day) and Modes.validDay("2028-02-29") and not Modes.validDay("2026-02-29") and not Modes.validDay("2026-13-01"))
assert(Modes.seed(day)==20261204*31+1741)
local d1,d2=Modes.daily(day,Meta),Modes.daily(day,Meta)
assert(d1.seed==d2.seed and d1.ship==d2.ship and d1.pilot==d2.pilot and d1.grade==d2.grade)
assert(d1.ship~="lancer" and d1.pilot~="daredevil")
for _,u in ipairs(Meta.Hangar) do assert(d1.hangar[u.id]==d2.hangar[u.id] and d1.hangar[u.id]>=0 and d1.hangar[u.id]<=u.max) end
for _,id in ipairs({"cores","stipend","bounty","module_salvage","clean_clear"}) do assert(d1.hangar[id]==0) end
local a,b=Run.newDaily(day,d1),Run.newDaily(day,d2)
assert(not Run.enableExpeditions(a) and not Run.setDifficulty(a,"hard") and a.rival==nil)
for _=1,100 do Run.step(a,.1);Run.step(b,.1) end
assert(a.rng==b.rng and a.t==b.t and a.kills==b.kills and a.hull==b.hull)
local saved=Checkpoint.pack("daily",1,a,0)
local restored=Checkpoint.restore(saved)
assert(restored.dailyDay==day and restored.dailyVersion==Modes.Version and restored.difficulty=="normal")
assert(Modes.score({stageClears=4,kills=20,level=8,win=true,hull=19.5})==45480)
local normal=Run.new(41,{},"vanguard","rookie",nil,"standard",true)
local hard=Run.new(41,{},"vanguard","rookie",nil,"standard",true)
local insane=Run.new(41,{},"vanguard","rookie",nil,"standard",true)
assert(Run.setDifficulty(hard,"hard") and Run.setDifficulty(insane,"insane"))
assert(Run.stage(hard).bossHp>Run.stage(normal).bossHp and Run.stage(insane).bossHp>Run.stage(hard).bossHp)
assert(Run.stage(normal).spawn==Run.stage(insane).spawn and Modes.reward(100,"hard")==125 and Modes.reward(100,"insane")==160)
for _=1,18 do Run.step(normal,.1);Run.step(hard,.1);Run.step(insane,.1) end
assert(not Run.setDifficulty(normal,"hard"))
local p=FlightStore.claim({cores=31,stats={clearedRuns=3,finishedRuns=3}}, "owner",100)
assert(p.legacyScavenger and Meta.pilotOwned(p,"scavenger"))
assert(not Meta.pilotOwned(Profile.clean(nil),"scavenger"))
local function finishDaily(profile,id,day,points,pay)
    local run=Run.newDaily(day)
    run.phase="ended";run.cores=pay;run.kills=points;run.seenEnemies={scout=true}
    local row=Career.summary(run,id,day);row.score=points
    local record=Checkpoint.pack(id,1,run,0)
    local start=assert(FlightStore.save(profile,"owner",record,true))
    local value={record=row,seen=run.seenEnemies,cores=pay}
    local settled=assert(FlightStore.settle(start,"owner","dailyReward",id,value))
    assert(FlightStore.settle(settled,"owner","dailyReward",id,value).cores==settled.cores)
    return settled
end
p=finishDaily(p,"a",day,100,12)
-- Each day also pays its streak bonus: 25, then 50, then 75.
assert(p.cores==43+25 and p.dailyDays==1 and p.dailyRecords[day].best==100 and p.history[1].cores==12+25)
p=finishDaily(p,"b",day,150,20)
assert(p.cores==43+25 and p.dailyRecords[day].best==150 and p.dailyRecords[day].completed==2 and p.history[1].cores==0)
p=finishDaily(p,"c","2026-12-05",200,13)
p=finishDaily(p,"d","2026-12-06",250,7)
assert(p.cores==63+25+50+75 and p.dailyDays==3 and p.stats.finishedRuns==3 and #p.history==4 and p.discovery["enemy:scout"])
assert(Career.styleOwned(p,"spectrum",false) and not Career.styleOwned(p,"royal",false))
for _,id in ipairs({"arctic","ember","eclipse"}) do assert(Career.styleOwned(p,id,true) and not Career.styleOwned(p,id,false)) end
assert(not Profile.apply(p,"style","bad",{ship="vanguard",style="royal",verifiedPremium=false}))
p=assert(Profile.apply(p,"style","paint",{ship="vanguard",style="spectrum",verifiedPremium=false}))
p=assert(Profile.apply(p,"preference","sound",{key="music",value=0}))
p=assert(Profile.apply(p,"preference","access",{key="reduced",value=true}))
p=assert(Profile.apply(p,"preference","diff",{key="difficulty",value="insane"}))
assert(not Profile.apply(p,"preference","wrong",{key="ship",value="lancer"}))
p=Profile.clean(p)
assert(p.settings.music==0 and p.settings.reduced and p.settings.difficulty=="insane" and p.styles.vanguard=="spectrum" and p.discovery["enemy:scout"] and p.history[1].day=="2026-12-06")
assert(Profile.apply(p,"hopRecord","hop",9000).bestHop==9000)
local q={}
assert(Convoy.join(q,1) and Convoy.join(q,2) and Convoy.join(q,3) and Convoy.join(q,4))
assert(not Convoy.join(q,1) and not Convoy.join(q,5) and Convoy.canLaunch(q,1) and not Convoy.canLaunch(q,2))
local run=Run.new(9,{},"vanguard","rookie",nil,"standard",true)
assert(Run.configureConvoy(run,{{id=1,shipId="vanguard",pilotId="rookie"},{id=2,shipId="kestrel",pilotId="ace"},{id=3,shipId="bulwark",pilotId="engineer"},{id=4,shipId="haven",pilotId="rookie"}}))
assert(run.coopSize==4 and run.expeditions and Run.stage(run).bossHp>Run.Campaign.Worlds[1].bossHp and not Run.pause(run,true) and not Run.setSpeed(run,3))
assert(not Run.convoyCast(run,1,"aegis") and not Run.convoyCast(run,2,"mend") and Run.convoyCast(run,2,"aegis") and not Run.convoyCast(run,2,"aegis"))
run.hull=20;assert(Run.convoyCast(run,4,"mend") and run.hull>20)
for _=1,28 do Run.step(run,.1) end
assert(Convoy.member(run.convoy,2).cooldown<13)
-- Wings may use instantaneous Pulse/Arc/Lance fire instead of homing projectiles.
assert(#run.friendly>0 or (run.results.dealt.wing_pulse or 0)>0 or (run.results.dealt.convoy_escort or 0)>0)
assert(Run.convoyLeave(run,1) and Convoy.captain(run.convoy,2) and not Run.convoyCast(run,2,"aegis"))
run.phase="ended";run.stageClears=4;run.win=true
local row=Career.summary(run,"convoy:2",day);row.mode="coop";row.role="Captain"
local coop=assert(FlightStore.mutate(p,"owner","coopReward","convoy:2",{record=row,seen=run.seenEnemies,cores=Convoy.reward(run)}))
assert(coop.cores==p.cores+80 and coop.stats.finishedRuns==p.stats.finishedRuns and coop.bestCoop>0 and coop.history[1].mode=="coop")
assert(FlightStore.mutate(coop,"owner","coopReward","convoy:2",{record=row,cores=80}).cores==coop.cores)
print("Career: deterministic UTC challenge, one-payout replay, checkpoint day, difficulty, bounded history/discovery, legacy unlock, cosmetic/settings authority, lift records, four-pilot support/captain promotion and independent convoy receipts passed")
require("./looks")
return true
