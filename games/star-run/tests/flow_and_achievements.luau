local Run=require("../src/shared/Run")
local Flow=Run.DraftFlow
local Modes=Run.Modes
local Profile=require("../src/shared/Profile")
local Checkpoint=require("../src/shared/Checkpoint")
local A=require("../src/shared/Achievements")
local Look=require("../src/shared/CombatLook")
local function count(t) local n=0;for _ in pairs(t) do n+=1 end;return n end
local p=Profile.clean(nil)
assert(count(A.eligible(p))==0)
p=assert(Profile.apply(p,"firstFlightSkip","skip-training",true));assert(not A.eligible(p).training)
p=assert(Profile.apply(p,"firstFlight","training",true));assert(A.eligible(p).training and p.cores==15)
assert(not A.eligible(Profile.clean({stats={finishedRuns=1}})).training,"grandfathered tutorial is not completion evidence")
local h=assert(Profile.apply(p,"hopRecord","hop",6000));assert(A.eligible(h).hop and not A.eligible(p).hop)
assert(not A.eligible(Profile.clean({bestHop=999})).hop)
local solo=Profile.clean({stats={finishedRuns=1,maxWorld=1}})
assert(A.eligible(solo).sector and not A.eligible(solo).campaign and not A.eligible(solo).convoy)
local veteran=Profile.clean({stats={finishedRuns=1,maxWorld=4}})
assert(A.eligible(veteran).campaign and A.eligible(veteran).sector)
local run=Run.new(41,{},"vanguard","rookie",nil,"standard",true)
local row=Profile.Career.summary(run,"convoy","2026-12-06");row.mode="coop";row.world=4;row.win=false
local loss=assert(Profile.apply(p,"coopReward","convoy",{record=row,cores=0}))
assert(not A.eligible(loss).convoy)
row.id="convoy-win";row.win=true
local win=assert(Profile.apply(loss,"coopReward","convoy-win",{record=row,cores=15}))
assert(A.eligible(win).convoy and not A.eligible(win).campaign)
win.history={};assert(A.eligible(Profile.clean(win)).convoy,"retain durable badge evidence after history eviction")
assert(A.eligible(Profile.clean({history={row}})).convoy,"retained historic win")
local dailyRun=Run.newDaily("2026-12-06")
local dailyRow=Profile.Career.summary(dailyRun,"daily-win","2026-12-06")
dailyRow.world=4;dailyRow.win=true
local dailyWin=assert(Profile.apply(Profile.clean(nil),"dailyReward","daily-win",{record=dailyRow,cores=15}))
assert(count(A.eligible(dailyWin))==0,"Daily wins must not qualify for solo campaign, training or Convoy badges")
local dailyAgain=assert(Profile.apply(dailyWin,"dailyReward","daily-win",{record=dailyRow,cores=15}))
assert(dailyAgain.cores==dailyWin.cores and count(A.eligible(dailyAgain))==0)
assert(not A.eligible(Profile.clean({stats={finishedRuns=1,maxWorld=0},firstFlightSeen=true})).training)
-- Test the production service adapter with injected failures; no Roblox award calls.
local function fakeService(fail,enabled,owned)
    local calls={};local has=owned
    local service={}
    function service:UserHasBadgeAsync(user,id)
        assert(user==42 and id==A.Specs.training.id);table.insert(calls,"has")
        if fail=="has" then error("unavailable") end
        return has
    end
    function service:GetBadgeInfoAsync(id)
        assert(id==A.Specs.training.id);table.insert(calls,"info")
        if fail=="info" then error("unavailable") end
        return {IsEnabled=enabled}
    end
    function service:AwardBadgeAsync(user,id)
        assert(user==42 and id==A.Specs.training.id);table.insert(calls,"award")
        if fail=="award" then error("unavailable") end
        if fail=="rejected" then return false end
        has=true;return true
    end
    return service,calls
end
for _,failure in ipairs({"has","info","award","rejected"}) do
    local service,calls=fakeService(failure,true,false)
    assert(not A.project(service,42,A.Specs.training.id))
    assert(#calls==(failure=="has" and 1 or failure=="info" and 2 or 3))
end
local disabled,disabledCalls=fakeService(nil,false,false)
assert(not A.project(disabled,42,A.Specs.training.id) and #disabledCalls==2)
local owned,ownedCalls=fakeService(nil,true,true)
assert(A.project(owned,42,A.Specs.training.id) and #ownedCalls==1)
local service,calls=fakeService(nil,true,false)
assert(A.project(service,42,A.Specs.training.id) and #calls==3)
assert(A.project(service,42,A.Specs.training.id) and #calls==4 and calls[4]=="has")
assert(count(A.Specs)==5)
local ids={}
for _,key in ipairs(A.Order) do local id=A.Specs[key].id;assert(id>0 and id<9007199254740992 and id%1==0 and not ids[id]);ids[id]=true end
assert(Run.enableDraftFlow(run,"balanced") and not Run.enableDraftFlow(run,"balanced"))
assert(run.need==3 and run.earnedLevel==1)
run.xp=15;Flow.earn(run,15);assert(run.earnedLevel==4 and run.earnedNeed==6 and run.earnedXP==3)
assert(Flow.ready(run));Flow.consume(run);assert(run.xp==12 and run.level==2 and run.need==4)
assert(not Flow.ready(run) and Flow.wait(run)>0)
run.t=4;run.beam=1;assert(not Flow.ready(run))
run.beam=0;assert(Flow.ready(run));Flow.consume(run);assert(run.level==3 and run.earnedLevel==4)
local before=Modes.score(run)
local restored=Checkpoint.restore(Checkpoint.pack("flow",1,run,0))
assert(restored.draftFlow=="balanced" and restored.earnedLevel==run.earnedLevel and restored.xp==run.xp and not Flow.ready(restored) and Modes.score(restored)==before)
local legacy=Run.new(41,{},"vanguard","rookie",nil,"standard",true);legacy.level=run.earnedLevel
assert(Modes.score(legacy)==before)
assert(not Run.enableDraftFlow(Run.newDaily("2026-12-06"),"balanced"))
assert(not Run.enableDraftFlow(Run.newFirstFlight(41,true),"balanced"))
local light=Look.projectile("chaff","enemy");local heavy=Look.projectile("ordnance","enemy")
local friendly=Look.projectile("rocket","friendly")
assert(light.color[1]>light.color[3] and friendly.color[3]>friendly.color[1] and heavy.size[1]>light.size[1])
assert(Look.projectile("chaff","enemy","ion").color[1]>Look.projectile("chaff","enemy","ion").color[3])
assert(Look.slot({{left=1,priority=5},{left=.2,priority=4}},"light")==nil)
assert(Look.slot({{left=1,priority=5},{left=.2,priority=1}},"shield")==2)
assert(Look.slot({{left=.2,priority=5},{left=0,priority=0}},"light")==2)
local yaw,bank=Look.motion(3,1,.1);assert(yaw>0 and bank>0 and yaw<=.32 and bank<=.22)
local guide={beam=1.8,guard=0,slots={"aegis","flak"},cooldowns={aegis=0,flak=0}}
local id,kind=Look.beamCounter(guide);assert(id=="aegis" and kind=="block")
guide.slots={"flak"};id,kind=Look.beamCounter(guide);assert(id==nil and kind=="No counter ready / destroy emitter")
guide.slots={"jammer"};id,kind=Look.beamCounter(guide);assert(id=="jammer" and kind=="wait")
guide.beam=1.4;id,kind=Look.beamCounter(guide);assert(id=="jammer" and kind=="interrupt")
guide.slots={"emp","aegis"};guide.cooldowns.emp=0;id,kind=Look.beamCounter(guide);assert(id=="emp" and kind=="interrupt")
guide.cooldowns.emp=5;id,kind=Look.beamCounter(guide);assert(id=="aegis" and kind=="block")
local outcome,success=Look.counterOutcome({lastBeam="fired",beamOutcome="blocked"});assert(outcome=="Beam blocked" and success)
outcome,success=Look.counterOutcome({lastBeam="cancelled"});assert(outcome=="Beam interrupted" and success)
outcome,success=Look.counterOutcome({lastBeam="fired",beamOutcome="hull"});assert(outcome=="Beam hit hull" and not success)
assert(Look.cardPayoff("flak",guide,Run.Abilities):find("not beams",1,true))
assert(Look.cardPayoff("pulse",{weaponRanks={pulse=2}},Run.Abilities):find("rank 5",1,true))
local beamRun=Run.new(41,{},"vanguard","rookie",nil,"standard",true)
beamRun.beam=1;beamRun.slots={"nova"};beamRun.abilityRanks.nova=1;beamRun.cooldowns.nova=0
assert(Run.cast(beamRun,"nova"));assert(Run.snapshot(beamRun).beamOutcome=="cancelled")
-- Legacy checkpoints have no new presentation fields; restore without migration.
local prior=Run.new(43,{},"vanguard","rookie",nil,"standard",true)
local decoded=Checkpoint.restore(Checkpoint.pack("legacy-presentation",1,prior,0))
assert(Run.snapshot(decoded).beamOutcome==nil)
-- Ranked and ordinary simulator admission stay on the exact pre-PR rules.
assert(Flow.releasePolicy()==nil)
local release=Run.new(77,{},"vanguard","rookie",nil,"standard",true)
assert(Run.configureReleaseFlow(release) and release.draftFlow==nil and release.earnedLevel==nil and release.need==3)
assert(not Run.configureReleaseFlow(restored),"never change an admitted policy in flight")
local queue={phase="draft",xp=40,need=5,routePicks=2,draftSerial=7}
assert(Flow.queued(queue)==8) -- current + two route gifts + five earned upgrades
assert(Flow.request(queue,{serial=7,id="arc"}) and not Flow.request(queue,{serial=6,id="arc"}))
assert(not Flow.request(queue,{serial=7,id={}}))
queue.draftSerial=8;assert(not Flow.request(queue,{serial=7}))
queue.phase="combat";assert(not Flow.request(queue,{serial=8}) and Flow.queued(queue)==0)
assert(Flow.queued({phase="draft",xp=37,need=12,routePicks=0})==4)
assert(Flow.queued({phase="draft",xp=50,need=8,draftFlow="balanced"})==1)
assert(Flow.queued({phase="draft",firstFlight=true,xp=100,need=3})==1)
-- Exercise real draft generation and reroll receipt changes.
local receipt=Run.new(89,{rerolls=2},"vanguard","rookie",nil,"standard",true)
receipt.xp=30
Run.step(receipt,.1)
assert(receipt.phase=="draft" and receipt.draftSerial==1)
local oldReceipt=receipt.draftSerial;local oldXP=receipt.xp
assert(Run.reroll(receipt) and receipt.draftSerial==oldReceipt+1 and receipt.xp==oldXP)
assert(not Flow.request(receipt,{serial=oldReceipt,id=receipt.offers[1]}))
local snap=Run.snapshot(receipt);assert(snap.draftSerial==receipt.draftSerial and snap.queuedDrafts==Flow.queued(receipt))
local receiptRestored=Checkpoint.restore(Checkpoint.pack("draft-receipt",1,receipt,0))
assert(receiptRestored.draftSerial==receipt.draftSerial and Flow.request(receiptRestored,{serial=receipt.draftSerial,id=receiptRestored.offers[1]}))
print("Draft queue: unchanged release progression, exact pending choices, stale hand rejection, reroll and checkpoint compatibility passed")
print("Combat coach: equipped counters, interrupt timing, block versus hit, card payoffs and legacy restore passed")
print("Combat flow: saved cadence, banked experience, daily/training compatibility, 5 badge predicates and visual effect priorities passed")

do
    local M=require("../src/shared/FlightMetrics")
    local m=M.clean(nil)
    assert(M.visit(m,20000)=="ObservationStarted" and not M.visit(m,20000))
    assert(M.visit(m,20001)=="ReturnedD1" and not M.visit(m,20001))
    assert(not M.visit(m,20006) and M.visit(m,20007)=="ReturnedD7")
    assert(not M.visit(m,20008) and not M.visit(m,19999))
    assert(not M.outcome(m,"firstFlightSkip",{},true) and not m.FirstFlightSkipped)
    assert(M.outcome(m,"firstFlightSkip")=="FirstFlightSkipped" and not m.FirstFlightCompleted)
    assert(not M.outcome(m,"firstFlight",{guideBeat="beam"}))
    assert(M.outcome(m,"firstFlight",{guideBeat="ejection"})=="FirstFlightCompleted")
    assert(not M.start(m,true) and M.start(m,false)=="FirstRunStarted")
    assert(M.mark(m,"FirstAbilityActivated") and not M.mark(m,"FirstAbilityActivated"))
    assert(M.outcome(m,"purchase")=="FirstPermanentUpgrade")
    local saved=Profile.clean({metrics=m})
    assert(not M.outcome(saved.metrics,"purchase"))
    assert(M.start(saved.metrics,false)=="SecondRunStarted" and not M.start(saved.metrics,false))
    assert(not M.visit(saved.metrics,20007) and saved.metrics.FirstFlightCompleted)
    local Assist=require("../src/shared/FlightAssist")
    assert(saved.settings.autoRoutine==false)
    assert(not Profile.apply(saved,"preference","wrong",{key="autoRoutine",value=1}))
    saved=assert(Profile.apply(saved,"preference","toggle",{key="autoRoutine",value=true}))
    assert(Profile.clean(saved).settings.autoRoutine)
    local r=Run.new(12,{},"vanguard","rookie",nil,"standard",true)
    r.level=7;r.phase="draft";r.offers={"armor","hull","coolant"}
    assert(not Assist.pick(r,false) and Assist.pick(r,true)=="armor")
    for _,key in ipairs({"firstFlight","dailyDay","convoy","curatedOffer"}) do
        r[key]=true;assert(not Assist.pick(r,true));r[key]=nil
    end
    for _,id in ipairs({"nova","arc","emp","pulse","boss_hunter","unknown"}) do
        r.offers[3]=id;assert(not Assist.pick(r,true))
    end
    r.offers[3]="coolant";r.ranks.coolant=3
    assert(not Assist.pick(r,true),"protect rank 5")
    r.ranks.coolant=6;assert(not Assist.pick(r,true),"protect rank 10")
    r.ranks.coolant=0
    local manual=Checkpoint.restore(Checkpoint.pack("manual",1,r,0))
    assert(Assist.apply(r,true)==1 and r.autoLast=="armor" and Run.choose(manual,"armor"))
    assert(manual.rng==r.rng and manual.ranks.armor==r.ranks.armor and r.phase==manual.phase)
    assert(Assist.apply(r,true)==0)
    local lesson=Run.newFirstFlight(15,true)
    assert(Run.guide(lesson,"continue") and Assist.lesson(Run.snapshot(lesson)))
    while lesson.phase=="combat" and lesson.t<18 do Run.step(lesson,.1) end
    assert(Run.guide(lesson,"aegis"))
    for _=1,26 do Run.step(lesson,.1) end
    local view=Run.snapshot(lesson)
    assert(view.beamOutcome=="blocked" and view.blockedBeamDamage>0)
    assert(string.find(Look.successText(view),"damage prevented"))
    print("Training block, protected auto picks, saved settings, milestones and UTC returns passed")
end
return true
