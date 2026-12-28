local R=require("../src/shared/Rules")
local P=require("../src/shared/Profile")
local s=R.new()
assert(R.collect(s,"purple") and R.collect(s,"purple") and s.carry==10)
assert(not R.collect(s,"gold") and not R.collect(s,"invalid"))
assert(R.collect(s,"cyan") and R.collect(s,"cyan") and s.carry==12)
assert(not R.collect(s,"cyan"))
assert(R.deposit(s)==12 and s.bank==12 and s.carry==0 and R.deposit(s)==0)
assert(s.collected==4 and s.deposits==1 and s.largest==12)
assert(R.collect(s,"gold") and R.lose(s)==3 and s.bank==12 and s.carry==0 and s.lost==3)
assert(R.lose(s)==0)
local t=R.new(); assert(R.collect(t,"gold")); R.deposit(t)
local w,b=R.winners({[100]=s,[200]=t})
assert(#w==1 and w[1]==100 and b==12)
t.bank=12; w,b=R.winners({[200]=t,[100]=s})
assert(#w==2 and w[1]==100 and w[2]==200)
w,b=R.winners({[1]=R.new()}); assert(#w==0 and b==0)
local ranked=R.ranking({[200]=t,[100]=s,[-1]=R.new()})
assert(ranked[1].id==100 and ranked[2].id==200 and ranked[3].id==-1)
assert(R.RoundSeconds==90 and R.Intermission==15 and R.Capacity==12)
assert(R.stage(90)=="SCRAMBLE" and R.stage(76)=="SCRAMBLE")
assert(R.stage(75)=="COMPETE" and R.stage(31)=="COMPETE")
assert(R.stage(30)=="ORB RUSH" and R.stage(11)=="ORB RUSH")
assert(R.stage(10)=="FINAL BANK" and R.stage(0)=="FINAL BANK")
assert(R.canSpawn(11) and not R.canSpawn(10))
assert(R.kind(.69,60)=="cyan" and R.kind(.70,60)=="gold" and R.kind(.94,60)=="purple")
assert(R.kind(.44,30)=="cyan" and R.kind(.45,30)=="gold" and R.kind(.82,30)=="purple")
assert(R.dashReady(5,5,true) and not R.dashReady(4.99,5,true) and not R.dashReady(8,5,false))
local chosen,counts=R.mapVote({[1]="sky",[2]="sky",[3]="bad",[4]="temple"},"stadium")
assert(chosen=="sky" and counts.sky==2 and counts.temple==1 and counts.stadium==0)
assert(R.mapVote({},"stadium")=="sky" and R.mapVote({},"temple")=="reactor" and R.mapVote({},"harbor")=="stadium")
assert(R.mapVote({[1]="stadium",[2]="temple"},"stadium")=="temple")
local legacy=P.normalize(25)
assert(legacy.best==0 and legacy.rounds==0 and legacy.version==6)
local p=P.apply(nil,"round-1",s,true)
assert(p.best==12 and p.rounds==1 and p.wins==1 and p.points==12 and p.orbs==5 and p.deposits==1 and p.largest==12)
local dup=P.apply(p,"round-1",s,true)
assert(dup.rounds==1 and dup.points==12 and dup.wins==1)
local second=P.apply(dup,"round-2",t,false)
assert(second.rounds==2 and second.wins==1 and second.points==24 and second.best==12)
local better=R.new(); better.bank=31; better.largest=12
assert(P.apply(second,"round-3",better,false).best==31)
assert(P.normalize({best=-3,wins="x",rounds=2.9}).best==0)
assert(P.normalize({best=-3,wins="x",rounds=2.9}).rounds==2)
assert(P.public(second).receipts==nil)
do
    local Epoch=require("../src/shared/StorageEpoch")
    assert(Epoch.profileNamespace=="OrbRushHotBankProfiles_v1" and Epoch.soloNamespace=="OrbRushHotBankSoloBest_v1")
    assert(Epoch.profileNamespace~="OrbRushProfiles_v1" and Epoch.soloNamespace~="OrbRushSoloBest_v1")
    assert(Epoch.careerKey(123)=="career:p:123")
    assert(Epoch.soloScope("global",20)=="all" and Epoch.soloScope("weekly",20)=="week_20")
    local fresh=P.normalize(nil)
    assert(fresh.best==0 and fresh.soloBest==0 and next(fresh.soloWeeks)==nil and fresh.points==0 and fresh.rounds==0)
    assert(fresh.wins==0 and fresh.largest==0 and #fresh.receipts==0 and not fresh.tutorialDone)
    local paid=R.new(); paid.carry=10; assert(R.deposit(paid,true)==15)
    local receipt={kind="round",id="fresh-solo",score=paid,won=true,day=140,week=20,mode="solo"}
    local current=P.applyOperation(fresh,receipt)
    assert(current.best==15 and current.soloBest==15 and current.soloWeeks["20"]==15 and current.points==15)
    assert(P.applyOperation(current,receipt).points==15)
    print("ORB_FRESH_STORAGE_EPOCH_PASS")
end
print("Orb Rush: capacity, banking, forfeited carry, stages, odds, ranking, votes, dash cooldown and profile receipt migration passed")

local M=require("../src/shared/Match")
local L=require("../src/shared/Layout")
assert(M.isActive("PLAYING",89.99,90) and not M.isActive("PLAYING",90,90))
assert(not M.isActive("COUNTDOWN",1,3) and M.remaining(89.01,90)==1 and M.remaining(90.1,90)==0)
local eventMarks={}
for sec=90,0,-1 do local e=M.nextEvent(eventMarks,sec); if e then assert(sec==e.at) end end
for _,e in ipairs(M.Events) do assert(eventMarks[e.at]) end
local skipped={}
assert(M.nextEvent(skipped,19).at==20 and not M.nextEvent(skipped,19))
assert(M.nextEvent({},10)==nil)
assert(M.supply(6)==60 and M.supply(9)==75 and M.supply(15)==105 and M.supply(20)==105)
assert(R.MaxPlayers==15 and M.MaxSupply==M.supply(R.MaxPlayers))
local a,b,c=R.new(),R.new(),R.new()
local contestants={{slot=1,s=a,distance=3},{slot=2,s=b,distance=3},{slot=3,s=c,distance=3}}
for serial=0,11 do assert(M.claim(contestants,"cyan",serial,3).slot==serial%3+1) end
assert(M.claim(contestants,"unknown",0,3)==nil)
a.carry=12; assert(M.claim(contestants,"purple",0,3).slot==2)
contestants[3].distance=2; assert(M.claim(contestants,"purple",0,3).slot==3)
contestants[2].distance=10; contestants[3].distance=10; assert(M.claim(contestants,"cyan",0,3)==nil)
local prof=M.BotProfiles[1]
assert(not M.shouldBank(R.new(),prof,50,2))
local score=R.new(); score.carry=7
assert(M.shouldBank(score,prof,45,3) and M.shouldBank(score,prof,10,50))
assert(not M.shouldBank(score,prof,40,60))
assert(M.targetUtility(prof,score,"purple",10,30,60)>-math.huge)
assert(M.targetUtility(prof,score,"purple",50,50,1)==-math.huge)
score.carry=11; assert(M.targetUtility(prof,score,"gold",1,10,60)==-math.huge)
assert(M.tutorialStep(0,false,true)==0 and M.tutorialStep(0,true,true)==1)
assert(M.tutorialStep(1,true,true)==2 and M.tutorialStep(2,false,false)==2)
for _,v in ipairs({{280,230,true},{300,280,true},{320,568,true},{360,640,true},{390,780,true},{568,280,true},{640,320,true},{844,350,true},{768,1024,true},{1280,720,false},{1920,1080,false}}) do
    local w,h,touch=v[1],v[2],v[3]; local layout=L.plan(w,h,touch)
    for key,value in pairs(layout) do
        if type(value)=="table" then assert(L.fits(value,w,h),key.." outside "..w.."x"..h) end
    end
    for _,key in ipairs({"mute","careerButton","queueButton","scoreButton","dash"}) do
        local rect=layout[key]; assert(rect.w>=44 and rect.h>=44,key.." below touch minimum")
    end
    assert(not L.overlap(layout.top,layout.mute))
    assert(not L.overlap(layout.top,layout.result))
    assert(not L.overlap(layout.mute,layout.careerButton))
    assert(not L.overlap(layout.careerButton,layout.queueButton))
    assert(not L.overlap(layout.mute,layout.scoreButton))
    assert(not L.overlap(layout.top,layout.dash))
    assert(not L.overlap(layout.lead,layout.dash))
    assert(not L.overlap(layout.toast,layout.dash),"toast covers dash")
    if layout.short then assert(layout.lead.h>=119,"short scoreboard hides standings") end
    assert(not L.overlap(layout.top,layout.guide))
    assert(not L.overlap(layout.dash,layout.guide))
    if layout.guideInLobby then assert(not L.overlap(layout.vote,layout.guide)) end
end
print("ORB_MATCH_AND_VIEWPORT_PASS")
require("./balance-sim").report()

local C=require("../src/shared/Career")
local zero=P.normalize(nil)
assert(C.progress(zero).level==1 and C.progress(zero).needed==300)
assert(C.progress({points=299}).level==1 and C.progress({points=300}).level==2)
assert(C.progress({points=899}).level==2 and C.progress({points=900}).level==3)
assert(not C.canEquip(zero,"trail","nova") and C.canEquip(zero,"trail","classic"))
assert(not C.canEquip(zero,"garbage","classic") and not C.canEquip(zero,"title","nova"))
local earned=P.normalize({version=2,rounds=2,points=200,wins=1,best=115})
assert(C.progress(earned).level==2 and earned.best==115 and earned.title=="rookie")
local equip={kind="equip",id="equip-1",slot="trail",item="ember"}
local selected=P.applyOperation(earned,equip)
assert(selected.trail=="ember" and selected.rounds==2 and selected.points==200)
local locked=P.applyOperation(selected,{kind="equip",id="equip-2",slot="trail",item="prism"})
assert(locked.trail=="ember" and not table.find(locked.receipts,"equip-2"))
assert(P.applyOperation(selected,equip).trail=="ember" and #P.applyOperation(selected,equip).receipts==1)
assert(P.normalize({trail="prism",title="legend"}).trail=="classic")
local day,week=C.periods(0)
assert(day==0 and week==0)
assert(select(2,C.periods(4*86400))==1) -- Monday 1970-01-05
local matchScore={bank=100,collected=20,deposits=6,largest=12}
local m1={kind="round",id="mission-1",score=matchScore,won=false,day=100,week=14}
local m2={kind="round",id="mission-2",score=matchScore,won=false,day=100,week=14}
local first=P.applyOperation(zero,m1)
assert(first.challengeXP==0 and first.daily["100"].rounds==1)
local second=P.applyOperation(first,m2)
assert(second.challengeXP==250 and second.rounds==2 and second.points==200)
local read=P.public(second,100,14)
assert(read.daily[1].done and read.daily[2].done and read.daily[3].done)
assert(not read.weekly[1].done and read.progress.xp==550)
assert(P.applyOperation(second,m2).challengeXP==250 and P.applyOperation(second,m2).rounds==2)
local tomorrow=P.applyOperation(second,{kind="round",id="mission-3",score=matchScore,won=false,day=101,week=14})
assert(tomorrow.daily["101"].rounds==1 and tomorrow.weekly["14"].rounds==3 and tomorrow.challengeXP==250)
local late=P.applyOperation(tomorrow,{kind="round",id="mission-4",score=matchScore,won=false,day=100,week=14})
assert(late.daily["100"].rounds==3 and late.challengeXP==250)
local future=P.applyOperation(late,{kind="round",id="mission-5",score=matchScore,won=false,day=104,week=15})
assert(future.daily["100"]==nil and future.daily["104"].rounds==1 and future.weekly["15"].rounds==1)
assert(P.public(future,105,15).daily[1].value==0)
local levelTwo=C.unlockedBetween(zero,earned)
assert(#levelTwo==3 and table.find(levelTwo,"Circuit Runner outfit") and table.find(levelTwo,"Ember trail") and table.find(levelTwo,"Orb Runner title"))
assert(C.milestones(second)[1].done and C.milestones(second)[3].done)
print("ORB_CAREER_COSMETICS_MISSIONS_PASS")

local Modes=require("../src/shared/Modes")
assert(#R.Maps==6 and R.mapVote({[1]="harbor"},"stadium")=="harbor")
assert(Modes.choose({})=="solo" and Modes.choose({[1]="teams",[2]="solo"})=="solo")
assert(Modes.choose({[1]="teams",[2]="teams",[3]="solo"})=="teams")
assert(Modes.team(1)=="cyan" and Modes.team(2)=="gold" and Modes.team(3)=="cyan")
local sides={[10]="cyan",[20]="gold",[30]="cyan",[40]="gold"}
local teamScores={[10]={bank=8},[20]={bank=10},[30]={bank=6},[40]={bank=1}}
local winners,best,totals,winning=Modes.winners(teamScores,sides,{cyan=0,gold=0})
assert(best==14 and totals.cyan==14 and totals.gold==11 and #winners==2 and winning.cyan and not winning.gold)
assert(winners[1]==10 and winners[2]==30)
local tied,points,_,flags=Modes.winners(teamScores,sides,{cyan=0,gold=3})
assert(points==14 and #tied==4 and flags.cyan and flags.gold)
assert(#Modes.winners({[10]={bank=0}},sides)==0)
assert(Modes.canBank(8,3,nil,3,false))
assert(not Modes.canBank(10,3,3,3,false))
assert(Modes.canBank(25,3,6,3,true) and not Modes.canBank(25,3,6.1,3,true))
assert(not Modes.canBank(25,3,2,10,true))
local trial={next=1,best=0,finished=0}
local unchanged,completed=Modes.checkpoint(trial,3,4,10)
assert(unchanged==trial and not completed)
trial=Modes.checkpoint(trial,1,4,10)
assert(trial.next==2 and trial.start==10)
trial=Modes.checkpoint(trial,2,4,11)
assert(trial.next==3)
trial=Modes.checkpoint(trial,3,4,12)
trial,completed=Modes.checkpoint(trial,4,4,14)
assert(completed and trial.best==4 and trial.finished==4 and trial.next==1)
trial=Modes.checkpoint(trial,1,4,20)
trial=Modes.checkpoint(trial,2,4,21)
trial=Modes.checkpoint(trial,3,4,22)
trial,completed=Modes.checkpoint(trial,4,4,26)
assert(completed and trial.best==4)
assert(C.seasonFor(2026,12)==2026*4+3)
local index,theme=C.seasonFor(2026,12)
assert(theme.id=="neon" and select(2,C.seasonFor(2027,1)).id=="winter")
local seasonal={kind="round",id="season1",score={bank=300,collected=20,deposits=25,largest=12},won=false,season=index}
local sa=P.applyOperation(zero,seasonal)
assert(sa.seasonPoints[tostring(index)]==300 and not C.canEquip(sa,"trail","neon"))
local sb=P.applyOperation(sa,{kind="round",id="season2",score={bank=200,collected=20,deposits=17,largest=12},won=false,season=index})
assert(sb.earned.neon and C.canEquip(sb,"trail","neon") and not C.canEquip(sb,"trail","winter"))
assert(P.applyOperation(sb,seasonal).seasonPoints[tostring(index)]==500)
assert(P.public(sb,0,0,index).season.done)
local sc=P.applyOperation(sb,{kind="equip",id="season-equip",slot="trail",item="neon"})
assert(sc.trail=="neon" and P.normalize(sc).trail=="neon")
local sd=P.applyOperation(sc,{kind="round",id="new-season",score={bank=20,collected=4,deposits=2,largest=12},won=false,season=index+1})
assert(sd.earned.neon and sd.seasonPoints[tostring(index+1)]==20 and sd.trail=="neon")
assert(P.normalize({version=3,best=99}).celebration=="burst")
assert(C.canEquip({points=900},"celebration","rings") and not C.canEquip(zero,"celebration","rings"))
local celebrated=P.applyOperation(P.normalize({points=900}),{kind="equip",id="equip-rings",slot="celebration",item="rings"})
assert(celebrated.celebration=="rings" and P.normalize(celebrated).celebration=="rings")
assert(P.normalize({celebration="prism"}).celebration=="burst")
print("ORB_TEAMS_RELAY_TRIAL_SEASON_CELEBRATION_PASS")

local ls1=P.applyOperation(zero,{kind="round",id="solo-best-1",score={bank=100,collected=12,deposits=9,largest=12},won=false,week=20,mode="solo"})
assert(ls1.soloBest==100 and ls1.soloWeeks["20"]==100)
local ls2=P.applyOperation(ls1,{kind="round",id="team-best",score={bank=300,collected=30,deposits=25,largest=12},won=true,week=20,mode="teams"})
assert(ls2.best==300 and ls2.soloBest==100 and ls2.soloWeeks["20"]==100)
local ls3=P.applyOperation(ls2,{kind="round",id="solo-best-2",score={bank=80,collected=10,deposits=7,largest=12},won=false,week=21,mode="solo"})
assert(ls3.soloBest==100 and ls3.soloWeeks["21"]==80 and ls3.soloWeeks["20"]==100)
local ls4=P.applyOperation(ls3,{kind="round",id="solo-best-3",score={bank=150,collected=18,deposits=13,largest=12},won=false,week=24,mode="solo"})
assert(ls4.soloBest==150 and ls4.soloWeeks["24"]==150 and ls4.soloWeeks["20"]==nil and ls4.soloWeeks["21"]==nil)
assert(P.normalize(ls4).soloWeeks["24"]==150 and P.normalize({best=1000}).soloBest==0)
print("ORB_RANKING_RECONCILIATION_PASS")

-- Four-mode rules, actual deposit accounting and bounded lobby activity state.
local A=require("../src/shared/Arcade")
assert(A.choose({})=="solo")
assert(A.choose({[1]="vault",[2]="vault",[3]="haul"})=="vault")
assert(A.choose({[1]="haul",[2]="vault"})=="solo")
assert(A.choose({[1]="haul",[2]="bad"})=="haul")
local h=R.new()
h.carry=12; assert(R.deposit(h)==12 and h.fullHauls==1)
h.carry=11; assert(R.deposit(h)==11 and h.fullHauls==1 and h.bank==23)
h.carry=12; R.lose(h); assert(h.fullHauls==1)
local h2=R.new(); h2.carry=12; R.deposit(h2); h2.carry=12; R.deposit(h2)
assert(A.objective("solo",h)==23 and A.objective("haul",h)==1)
assert(A.rank("haul",{[1]=h,[2]=h2})[1].id==2)
local equal=R.new(); equal.carry=12; R.deposit(equal)
local hw,bestHaul=A.winners("haul",{[1]=h,[2]=equal})
assert(#hw==2 and bestHaul==1)
assert(#A.winners("haul",{[1]={bank=40,fullHauls=0}})==0)
for _,case in ipairs({{90,0,20},{71,0,1},{70,1,20},{51,1,1},{50,2,20},{31,2,1},{30,3,20},{11,3,1},{10,0,10},{0,0,0}}) do
    assert(A.vaultLeg(case[1])==case[2] and A.vaultSeconds(case[1])==case[3])
end
for _,e in ipairs(M.Events) do
    local spec=A.Events[e.at]; assert(spec)
    for turn=0,3 do
        local seen={}
        for i=1,e.count do
            local x,z=A.formation(spec.pattern,i,e.count,turn)
            assert(math.abs(x)<=13 and math.abs(z)<=13)
            local key=string.format("%.3f,%.3f",x,z)
            assert(not seen[key]); seen[key]=true
        end
    end
end
assert(A.canCharge(false,10,20,4,3,12))
assert(not A.canCharge(true,10,20,4,3,12))
assert(not A.canCharge(false,20,20,4,3,25))
assert(not A.canCharge(false,10,20,4.6,3,12))
assert(not A.canCharge(false,10,20,4,4.1,12))
assert(not A.canCharge(false,10,20,4,3,10))
assert(A.activityStart("bad",0,1,0)==nil)
local sprint=A.activityStart("sprint",10,1,0)
assert(#sprint.order==6 and sprint.deadline==40)
local wrong,done=A.activityHit(sprint,2,11); assert(wrong==sprint and not done)
for i=1,6 do sprint,done=A.activityHit(sprint,i,10+i) end
assert(done and sprint.finished==6 and sprint.best==6 and sprint.start==nil and sprint.next==0)
assert(A.activityHit(sprint,6,20)==sprint)
assert(A.activityStart("reflex",20,1234,3)==nil,"retired Reflex Grid")
do
    local best=P.normalize({rounds=7,points=50})
    best=P.applyOperation(best,{kind="arcade_best",activity="sprint",ms=8400})
    best=P.applyOperation(best,{kind="arcade_best",activity="sprint",ms=10000})
    best=P.applyOperation(best,{kind="arcade_best",activity="sprint",ms=7200})
    best=P.applyOperation(best,{kind="arcade_best",activity="parkour",ms=21000})
    best=P.applyOperation(best,{kind="arcade_best",activity="reflex",ms=1000})
    best=P.applyOperation(best,{kind="arcade_best",activity="parkour",ms=120001})
    assert(best.arcadeBests.sprint==7200 and best.arcadeBests.parkour==21000 and best.arcadeBests.reflex==nil)
    assert(best.rounds==7 and best.points==50 and best.challengeXP==0)
    assert(P.normalize(best).arcadeBests.sprint==7200)
end
assert(P.normalize({version=4,best=99,trail="classic"}).aura=="none")
assert(not C.canEquip(zero,"aura","pulse"))
local high=P.normalize({points=1800})
assert(C.progress(high).level==4 and C.canEquip(high,"aura","pulse"))
local aura=P.applyOperation(high,{kind="equip",id="aura-equip",slot="aura",item="pulse"})
assert(aura.aura=="pulse" and P.normalize(aura).aura=="pulse" and P.public(aura).aura=="pulse")
assert(P.applyOperation(aura,{kind="equip",id="aura-locked",slot="aura",item="spectrum"}).aura=="pulse")
assert(P.normalize({aura="halo"}).aura=="none")
print("ORB_ARCADE_MODES_EVENTS_ACTIVITIES_AURAS_PASS")

assert(A.bankTarget("solo",3,60,8,3,nil,false)=="primary")
assert(A.bankTarget("solo",3,60,18,3,5,true)=="relay")
assert(A.bankTarget("teams",3,60,18,3,5,true)=="relay")
assert(A.bankTarget("vault",3,60,18,3,5,true)==nil)
assert(A.bankTarget("vault",3,60,8,3,5,true)=="primary")
assert(A.bankTarget("haul",11,11,2,3,nil,false)==nil)
assert(A.bankTarget("haul",12,11,2,3,nil,false)=="primary")
assert(A.bankTarget("haul",11,10,2,3,nil,false)=="primary")
assert(A.bankTarget("haul",12,11,20,3,5,true)=="relay")
assert(A.bankTarget("solo",0,10,0,3,nil,false)==nil)
assert(A.bankTarget("solo",3,10,0,8,nil,false)==nil)
print("ORB_MODE_DEPOSIT_ELIGIBILITY_PASS")

-- New experience policies and v6 migration.
local E=require("../src/shared/Experience")
local prefs=E.settings({sound=false,music=true,largeText=true,unrecognized=true})
assert(prefs.sound==false and prefs.music==true and prefs.motion==true and prefs.largeText and prefs.unrecognized==nil)
assert(E.tutorial(0,"bank")==0 and E.tutorial(0,"pickup")==1)
assert(E.tutorial(1,"bank")==1 and E.tutorial(1,"dash")==1 and E.tutorial(1,"boost")==2)
assert(E.tutorial(2,"dash")==2 and E.tutorial(2,"bank")==3 and E.tutorial(3,"pickup")==3)
assert(E.practiceCarry(0)==0 and E.practiceCarry(1)==1 and E.practiceCarry(2)==1 and E.practiceCarry(3)==0)
assert(E.practiceBoostContact(3.5,3) and not E.practiceBoostContact(3.6,3) and not E.practiceBoostContact(0,5))
assert(not E.bankAdvice("haul",11,11) and E.bankAdvice("haul",12,11))
assert(E.canDeposit("haul",11,10) and not E.canDeposit("haul",11,11))
assert(not E.canDeposit("solo",0,10) and E.bankAdvice("vault",7,60))
-- Late-round guidance: carried orbs point to the bank in the last 20 s (guidance only).
assert(E.BankHurrySeconds==20 and E.bankHurry("solo",4,15,12) and E.bankHurry("solo",1,20,12))
assert(not E.bankHurry("solo",4,25,12) and not E.bankHurry("solo",0,15,12))
assert(not E.bankHurry("haul",4,15,12) and E.bankHurry("haul",12,15,12)) -- Full Haul still banks only full loads
assert(type(E.BankTip)=="string" and string.find(E.BankTip,"GOLD BANK",1,true))
local hints={mode="solo",carry=1,capacity=12,seconds=60,coopBank=8,coopGoal=30,teamGoal={hauls=1,count=1},vaultMoving=true,vaultETA=4}
for _,id in ipairs({"solo","teams","vault","haul","coop","power"}) do
    hints.mode=id; assert(#E.roundHint(hints,0)>0,id)
end
hints.mode="haul"; hints.seconds=10; assert(string.find(E.roundHint(hints,0),"partial scores",1,true))
hints.mode="solo"; hints.seconds=60; hints.carry=12; hints.relayPos=true; hints.relayUntil=2
assert(string.find(E.roundHint(hints,0),"either vault",1,true))
for seed=1,100 do
    local plan=E.eventPlan(seed); local names={}
    for _,at in ipairs({65,43,30,20}) do
        assert(plan[at] and not names[plan[at].name])
        names[plan[at].name]=true
    end
end
for _,pattern in ipairs({"cross","double"}) do
    local seen={}
    for i=1,12 do
        local x,z=E.eventOffset(pattern,i,12)
        assert(math.abs(x)<=13 and math.abs(z)<=13)
        local key=string.format("%.3f,%.3f",x,z)
        assert(not seen[key]); seen[key]=true
    end
end
local function close(a,b) assert(math.abs(a-b)<.001,tostring(a).." vs "..tostring(b)) end
close(E.travelBudget(10,11,0,0,0,0),20)
close(E.travelBudget(10,11,10.4,0,10.1,0),20+.3*34)
close(E.travelBudget(10,11,10.4,10.7,10.1,10.2),20+.3*34+.3*14)
close(E.travelBudget(10,11,11.3,11.3,11.1,11.1),20)
local fresh=P.normalize(nil)
assert(not fresh.tutorialDone and fresh.settings.sound)
assert(P.normalize({version=5,rounds=2}).tutorialDone)
local trained=P.applyOperation(fresh,{kind="tutorial"})
assert(trained.tutorialDone and trained.rounds==0)
local configured=P.applyOperation(trained,{kind="settings",key="motion",value=false})
assert(P.normalize(configured).settings.motion==false and P.public(configured).settings.motion==false)
assert(P.applyOperation(configured,{kind="settings",key="unknown",value=true}).settings.unknown==nil)
assert(P.applyOperation(configured,{kind="settings",key="motion",value=123}).settings.motion==false)
assert(not C.canEquip(fresh,"title","arcade"))
local qualified=P.normalize({points=900})
assert(C.canEquip(qualified,"title","arcade") and not C.canEquip(qualified,"title","solar_master"))
assert(C.collectionRows(qualified)[1].done)
local allSeasons=P.normalize({earned={winter=true,bloom=true,solar=true,neon=true}})
assert(C.canEquip(allSeasons,"title","season_master"))
assert(P.normalize({title="season_master",earned={winter=true}}).title=="rookie")
print("ORB_EXPERIENCE_EVENTS_TUTORIAL_SETTINGS_COLLECTIONS_PASS")

-- Deterministic traversal mechanisms and bespoke animation envelopes.
local Mechanic=require("../src/shared/MechanicRules")
local Pose=require("../src/shared/MotionPose")
for _,id in ipairs(R.Maps) do
    local cfg=Mechanic.Config[id]
    assert(cfg and cfg.label and cfg.period>0 and cfg.open<=cfg.period)
    assert(Mechanic.cycle(cfg,0)==true)
    assert(Mechanic.cycle(cfg,cfg.period)==true)
    if cfg.open<cfg.period then assert(Mechanic.cycle(cfg,cfg.open)==false) end
    if cfg.kind=="shuttle" then
        local previous=Mechanic.shuttle(cfg,0)
        assert(previous==-12 and Mechanic.shuttle(cfg,cfg.period)==-12)
        for i=1,math.floor(cfg.period*30) do
            local x=Mechanic.shuttle(cfg,i/30)
            assert(x>=-12 and x<=12 and math.abs(x-previous)<.4)
            previous=x
        end
        assert(math.abs(Mechanic.shuttle(cfg,cfg.period*.5)-12)<.001)
    end
end
assert(Mechanic.gateOpen(true,false) and Mechanic.gateOpen(false,true) and not Mechanic.gateOpen(false,false))
assert(Mechanic.onDeck(0,3,0,4,3.5) and not Mechanic.onDeck(4,3,0,4,3.5))
assert(not Mechanic.onDeck(0,5,0,4,3.5) and not Mechanic.onDeck(0,0,0,4,3.5))
assert(Mechanic.inLane(0,3,9) and not Mechanic.inLane(0,3,11) and not Mechanic.inLane(4,3,0))
local neutral=Pose.sample(0,0,nil,0)
assert(neutral.root[1]==0 and neutral.ls[1]==0 and neutral.rh[1]==0)
local run=Pose.sample(20,math.pi/2,nil,0)
assert(run.ls[1]>.4 and run.rs[1]<-.4 and run.lh[1]<-.2)
local dash=Pose.sample(20,0,"dash",.18)
assert(dash.root[1]<-.4 and dash.ls[1]>.6 and dash.rs[1]>.6)
local bankPose=Pose.sample(0,0,"bank",.29)
assert(bankPose.ls[1]<-.8 and bankPose.rs[1]<-.8)
local victory=Pose.sample(0,0,"victory",1)
assert(victory.ls[1]<-.8 and victory.rs[1]<-.8)
for event,duration in pairs(Pose.Duration) do
    local ended=Pose.sample(0,0,event,duration)
    assert(ended.root[1]==0 and ended.ls[1]==0,event)
    for i=0,20 do
        local offsets=Pose.sample(54,i,event,i/20*duration)
        for _,axes in pairs(offsets) do
            for _,axis in ipairs(axes) do assert(axis==axis and math.abs(axis)<3,event) end
        end
    end
end
print("ORB_POLISH_MECHANICS_AND_POSES_PASS")

-- Development-only presentation policy. Gameplay constants stay unchanged.
local PresentationRules=require("../src/shared/PresentationRules")
local function near(a,b) assert(math.abs(a-b)<.0001,tostring(a).." vs "..tostring(b)) end
near(PresentationRules.smoothAlpha(0,10),0)
local x=PresentationRules.smoothAlpha(1/60,10)
near(1-(1-x)^2,PresentationRules.smoothAlpha(1/30,10))
assert(PresentationRules.cameraFov(70,20,false,false,false,false)==70)
assert(PresentationRules.cameraFov(70,20,true,false,false,true)>PresentationRules.cameraFov(70,20,false,false,false,true))
assert(PresentationRules.cameraFov(70,54,false,true,false,true)<=95)
assert(PresentationRules.cameraFov(70,0,false,false,true,true)>70)
local desktop=PresentationRules.effectBudget(false,false,true)
local mobile=PresentationRules.effectBudget(true,false,true)
local low=PresentationRules.effectBudget(true,true,true)
local quiet=PresentationRules.effectBudget(true,true,false)
assert(desktop.hz>mobile.hz and mobile.hz>low.hz)
assert(low.avatarDistance<mobile.avatarDistance and low.orbDistance<mobile.orbDistance)
assert(quiet.auraCount==0 and quiet.particles<=low.particles)
assert(PresentationRules.shotDuration("intro",.3)==0)
assert(PresentationRules.shotDuration("intro",1.3)<1.3)
assert(PresentationRules.shotDuration("results",8)==2.15)
local a,b,c=PresentationRules.musicMix("PLAYING",true,90,true)
assert(a==0 and b==1 and c==0)
a,b,c=PresentationRules.musicMix("PLAYING",true,20,true)
assert(a==0 and b==1 and c==.5)
a,b,c=PresentationRules.musicMix("PLAYING",true,10,true)
assert(c==1)
a,b,c=PresentationRules.musicMix("PLAYING",true,0,false)
assert(a==0 and b==0 and c==0)
assert(P.normalize(nil).settings.lowGraphics==false)
local lowProfile=P.applyOperation(P.normalize(nil),{kind="settings",key="lowGraphics",value=true})
assert(P.normalize(lowProfile).settings.lowGraphics==true)
assert(R.BaseSpeed==20 and R.DashSpeed==54 and R.DashDuration==.30 and R.DashCooldown==3)
print("ORB_DEVELOPMENT_PRESENTATION_POLICY_PASS")

-- Development-only route and presentation contracts, not balance tests.
local RoutePlan=require("../src/shared/RoutePlan")
for _,id in ipairs(R.Maps) do
    local connectors=RoutePlan.connectors(id)
    assert(#connectors==(id=="sky" and 4 or 2),id)
    for _,link in ipairs(connectors) do
        if link.bridge then
            assert(id=="sky" and link.size[3]>=6 and math.abs(link.bridge[1])==42)
        else
            local from,to=link.from,link.to
            assert(math.abs(from[1])>=29 and math.abs(to[1])>=36)
            assert(math.abs(from[3])<=52 and math.abs(to[3])<=52 and link.width>=5)
            local run=math.sqrt((to[1]-from[1])^2+(to[3]-from[3])^2)
            assert(run>0 and (to[2]-from[2])/run<.5,id.." connector too steep")
        end
    end
end
for _,e in ipairs(M.Events) do
    assert(M.previewEvent({},e.at+4)==e)
    assert(M.previewEvent({},e.at+5)==nil)
    assert(M.previewEvent({},e.at)==nil)
    assert(M.previewEvent({[e.at]=true},e.at+2)==nil)
end
for _,id in ipairs({"sky","harbor"}) do
    local cfg=Mechanic.Config[id]
    assert(Mechanic.shuttleStatus(cfg,0)=="BOARD")
    assert(Mechanic.shuttleStatus(cfg,cfg.period*.25)=="ARRIVING")
    assert(Mechanic.shuttleStatus(cfg,cfg.period*.52)=="BOARD")
    assert(Mechanic.shuttleStatus(cfg,cfg.period*.75)=="ARRIVING")
end
local turnPose=Pose.sample(0,0,nil,0,1,1)
local brakePose=Pose.sample(0,0,nil,0,-1,-1)
assert(turnPose.root[1]<0 and turnPose.root[3]>0)
assert(brakePose.root[1]>0 and brakePose.root[3]<0)
print("ORB_ROUTE_PREVIEW_MECHANISM_MOTION_CONTRACT_PASS")

-- Test the actual shared pool ledger, without Roblox or gameplay execution.
local Ledger=require("../src/shared/PoolLedger")
local created,destroyed=0,0
local function create() created+=1; return {serial=created} end
local pool=Ledger.new(5,{"cyan","gold","purple"},function(item)
    assert(not item.destroyed); item.destroyed=true; destroyed+=1
end)
local one=pool.take("cyan",create)
local two=pool.take("gold",create)
local three=pool.take("purple",create)
local four=pool.take("gold",create)
local five=pool.take("purple",create)
assert(pool.total==5 and pool.activeCount()==5 and pool.idle==0)
assert(pool.take("cyan",create)==nil,"must not evict an active item")
assert(pool.release(one) and not pool.release(one),"duplicate release")
assert(pool.take("cyan",create)==one and created==5,"same-kind reuse")
assert(pool.release(two))
local six=pool.take("cyan",create)
assert(six~=two and two.destroyed and destroyed==1)
assert(pool.total==5 and pool.activeCount()==5)
assert(pool.release(three) and pool.release(four) and pool.release(five))
pool.destroyIdle()
assert(pool.total==2 and pool.idle==0 and pool.activeCount()==2)
assert(not one.destroyed and not six.destroyed)
assert(pool.release(one) and pool.release(six))
pool.destroyIdle(); assert(pool.total==0 and destroyed==created)
-- Under repeated changing rarity composition, total cannot exceed the cap.
local many=Ledger.new(90,{"cyan","gold","purple"},function(item) assert(not item.destroyed); item.destroyed=true end)
for i=1,25 do
    local batch={}
    local kind=({"cyan","gold","purple"})[(i-1)%3+1]
    for _=1,90 do table.insert(batch,many.take(kind,create)) end
    assert(many.total==90 and many.activeCount()==90 and not many.take(kind,create))
    for _,item in ipairs(batch) do assert(many.release(item)) end
    assert(many.idle==90 and many.activeCount()==0)
end
for _,v in ipairs({{280,230},{300,280},{360,440},{390,780},{844,350},{1280,720}}) do
    local plan=L.plan(v[1],v[2],true)
    assert(L.fits(plan.vote,v[1],v[2]))
    assert(plan.expandedVote==(v[2]>=440))
    local cardH=plan.expandedVote and 110 or 44
    local footer=plan.expandedVote and 162 or 96
    assert(52+cardH<=footer and footer+14<=plan.vote.h)
end
print("ORB_POOL_HARD_CAP_AND_BALLOT_LAYOUT_PASS")

local Form=require("../src/shared/EventFormation")
for _,pattern in ipairs({"lanes","ring","spiral","trail","cross","double"}) do
    for i=1,12 do
        local x,z=Form.offset(pattern,i,12,0)
        local x1,z1=Form.offset(pattern,i,12,1)
        assert(math.abs(x1+z)<1e-5 and math.abs(z1-x)<1e-5,"formation rotation")
        assert(x==x and z==z and math.abs(x)<30 and math.abs(z)<30)
    end
end
local Demo=require("../src/shared/TutorialDemo")
assert(not Demo.sample(0,0,true).carry and Demo.sample(0,2,true).carry)
assert(Demo.sample(2,0,true).carry and not Demo.sample(2,2,true).carry)
assert(Demo.sample(2,2.2,true).transfer==1)
assert(Demo.sample(1,.7,true).progress==0 and Demo.sample(1,1.3,true).progress==1 and Demo.sample(1,1.3,true).carry)
for step=0,2 do
    local still=Demo.sample(step,0,false)
    for _,t in ipairs({0,1,3,10,100}) do
        local sample=Demo.sample(step,t,false)
        assert(sample.progress==still.progress and sample.stride==still.stride and sample.transfer==still.transfer)
    end
end
print("ORB_SHARED_FORMATION_AND_TRAINING_DEMO_PASS")

-- Signature art development: test the actual articulated choreography and
-- the exact header geometry consumed by HudLayout, not Roblox gameplay.
local Choreo=require("../src/shared/RunnerChoreography")
for _,event in ipairs({"dash","bank","jump","land","victory"}) do
    assert(Choreo.envelope(event,0)==0 and Choreo.envelope(event,1)==0)
    local maximum,previous=0,0
    for i=0,1000 do
        local weight=Choreo.envelope(event,i/1000)
        assert(weight>=0 and weight<=1 and math.abs(weight-previous)<.05,event)
        maximum=math.max(maximum,weight); previous=weight
    end
    assert(maximum>.98,event)
end
for i=0,200 do
    local phase=i/200*2*math.pi
    local z,lift=Choreo.foot(phase,1)
    assert(math.abs(z)<=.831 and lift>=0 and lift<=.481)
    local hip,knee,d=Choreo.leg(-1.94+lift,z,.99,1.01)
    local actualY=-.99*math.cos(hip)-1.01*math.cos(hip+knee)
    local actualZ=-.99*math.sin(hip)-1.01*math.sin(hip+knee)
    local desired=math.sqrt((-1.94+lift)^2+z*z)
    assert(math.abs(actualY-(-1.94+lift)*d/desired)<.0001,"hip/knee vertical solve")
    assert(math.abs(actualZ-z*d/desired)<.0001,"hip/knee forward solve")
    assert(knee<=0 and knee>=-math.pi and hip==hip)
end
local idleZ,idleLift=Choreo.foot(3.2,0)
assert(idleZ==0 and idleLift==0)
local leftZ,leftLift=Choreo.foot(.58*2*math.pi-.00001,1)
local rightZ,rightLift=Choreo.foot(.58*2*math.pi+.00001,1)
assert(math.abs(leftZ-rightZ)<.001 and math.abs(leftLift-rightLift)<.001)
for _,v in ipairs({{280,230,true},{320,230,true},{360,260,true},{390,270,true},{390,390,true},{390,440,true},{390,780,true},{844,350,true},{1280,720,false},{1920,1080,false}}) do
    local plan=L.plan(v[1],v[2],v[3])
    local header=L.header(plan.short)
    assert(header.captionY+header.captionH<=header.numberY)
    assert(header.numberY+header.numberH<=header.meterY)
    assert(header.meterY+header.meterH<=header.hintY)
    assert(header.hintY+header.hintH<=plan.top.h)
    assert(L.fits(plan.vote,v[1],v[2]) and L.fits(plan.guide,v[1],v[2]))
    assert(not L.overlap(plan.guide,plan.dash),"guide covers dash at "..v[1].."x"..v[2])
    if plan.voteOverlay then assert(plan.vote.y==54) else assert(plan.vote.y>=plan.mute.y+plan.mute.h) end
    if plan.expandedVote then assert(52+55+51<=162 and 162+14<=plan.vote.h) end
end
print("ORB_ARTICULATED_GAIT_AND_HUD_COMPOSITION_PASS")

-- Environment v4 presentation contracts: no simulated matches or balancing.
local LODRules=require("../src/shared/MeshLodRules")
for _,setting in ipairs({{false,false},{false,true},{true,true},{true,false}}) do
    local low,touch=setting[1],setting[2]
    local close,far=LODRules.thresholds(low,touch)
    assert(close<far)
    assert(not LODRules.coarse(close,false,low,touch))
    assert(not LODRules.coarse(close,true,low,touch))
    assert(LODRules.coarse(far,false,low,touch))
    assert(LODRules.coarse((close+far)/2,true,low,touch))
    assert(not LODRules.coarse((close+far)/2,false,low,touch))
end
assert(LODRules.scale({8,6,4},{4,4,2})==1.5)
local seen={}
for personality=1,6 do
    local pose=Choreo.victory(personality,.45)
    local signature=string.format("%.3f/%.3f/%.3f/%.3f/%.3f",pose.left,pose.right,pose.leftElbow,pose.rightElbow,pose.body)
    assert(not seen[signature],"duplicate victory style"); seen[signature]=true
    for _,endpoint in ipairs({0,1}) do for _,v in pairs(Choreo.victory(personality,endpoint)) do assert(v==0) end end
    for i=0,200 do
        local phase=i/200*2*math.pi
        local z,lift=Choreo.foot(phase,1,personality)
        assert(math.abs(z)<1 and lift>=0 and lift<.60)
        local sample=Choreo.runSample(phase,.8,.2,-.2,i/200,"victory",personality,5)
        assert(sample.pitch==sample.pitch and math.abs(sample.pitch)<1)
    end
end
local Screen=require("../src/shared/ScreenComposition")
local p0=P.normalize(nil)
-- Monetization: catalog references, purchase/bundle ownership, migration and
-- selection persistence, with zero scoring or permanent grant from raw data.
do
    local keys,items,passIds={},{},{}
    for _,offer in ipairs(C.Offers) do
        assert(not keys[offer.id] and offer.price>0 and #offer.items>=1); keys[offer.id]=true
        assert(type(offer.passId)=="number" and offer.passId>0 and not passIds[offer.passId]); passIds[offer.passId]=true
        for _,pair in ipairs(offer.items) do
            assert(C.item(pair[1],pair[2]).premium); items[pair[1]..":"..pair[2]]=true
            assert(not C.canEquip(p0,pair[1],pair[2]))
            local entitled=C.withAccess(p0,{[offer.id]=true})
            assert(C.canEquip(entitled,pair[1],pair[2]))
        end
    end
    local n=0; for _ in pairs(items) do n+=1 end; assert(n==8 and #C.Offers==11)
    local saved=P.applyOperation({rounds=9,points=250,premium={void_bundle=true}},{kind="premium_choice",id="premium-1",slot="outfit",item="void_knight"})
    assert(saved.premium==nil and saved.outfit=="original" and saved.premiumSelection.outfit=="void_knight")
    assert(not C.canEquip(saved,"outfit","void_knight"))
    local applied=C.withAccess(saved,{void_bundle=true})
    assert(applied.outfit=="void_knight" and C.canEquip(applied,"trail","void_ribbon") and C.canEquip(applied,"celebration","galaxy"))
    local public=P.public(applied); assert(public.outfit=="void_knight" and public.premium.void_bundle)
    assert(C.withAccess(saved,{}).outfit=="original")
    local free=P.applyOperation(saved,{kind="equip",id="free-selection",slot="outfit",item="original"})
    assert(free.premiumSelection.outfit==nil and free.rounds==9 and free.points==250)
    assert(P.applyOperation(free,{kind="premium_choice",id="premium-1",slot="outfit",item="void_knight"}).premiumSelection.outfit==nil,"replayed premium selection must not override later free equip")
    assert(C.xp(saved)==C.xp(applied))
    local invalid=P.applyOperation(saved,{kind="premium_choice",id="premium-invalid",slot="outfit",item="invalid"})
    assert(invalid.premiumSelection.outfit=="void_knight")
    assert(#C.featured(0)==5 and #C.featured(604800)==5 and C.featured(0)[2].id~=C.featured(604800)[2].id)
end
for _,slot in ipairs(Screen.Slots) do
    local unlocked,total=Screen.collection(p0,slot)
    assert(unlocked>=1 and unlocked<=total)
end
assert(Screen.nextUnlock(p0).level==2 and C.item(Screen.nextUnlock(p0).slot,Screen.nextUnlock(p0).id))
local _,join=Screen.lobby(false,0,"WAITING"); assert(join=="Skip & join")
local _,leave=Screen.lobby(true,3,"INTERMISSION"); assert(leave=="Sit out")
local summary=Screen.result({points=45,collected=30,largest=12},{xp=100})
assert(summary.banked==45 and summary.orbs==30 and summary.largest==12 and summary.xp==100)
assert(Screen.result(nil,nil)==nil)
assert(Screen.personalLine("YOU #4  •  9 pts",{xp=9,late=true})=="YOU #4  •  9 pts  •  JOINED LATE  •  +9 XP")
assert(Screen.personalLine("YOU #1  •  9 pts",{xp=59,won=true})=="YOU #1  •  9 pts  •  +59 XP")
assert(Screen.personalLine("",{xp=9,late=true})=="JOINED LATE  •  +9 XP" and Screen.personalLine("",{xp=9,won=true})=="VICTORY  •  +9 XP" and Screen.personalLine("",{xp=9})=="COMPLETED  •  +9 XP")
assert(Screen.personalLine("YOU #2",nil)=="YOU #2")
do
    local Registry=require("../src/shared/ModeRegistry")
    local snapshot={phase="PLAYING",inMatch=true,wasParticipant=true,bank=16,objective=16,carry=5,capacity=13,fullHauls=2,profile={best=108,progress={level=3}}}
    local playing=Screen.matchHeader(snapshot,Registry.get("power"),12)
    assert(playing.bankCaption=="BANKED" and playing.bank=="16" and playing.carryCaption=="CARRY +1" and playing.carry=="5 / 13")
    snapshot.phase="RESULTS"; snapshot.inMatch=false
    local result=Screen.matchHeader(snapshot,Registry.get("power"),12)
    assert(result.bankCaption=="PERSONAL BEST" and result.bank=="108")
    assert(result.carryCaption=="ROUND SCORE" and result.carry=="16")
    local metrics=Screen.result({points=16,collected=14,largest=8},{xp=20})
    assert(metrics.banked==16 and metrics.orbs==14 and metrics.largest==8)
    snapshot.wasParticipant=false
    local spectator=Screen.matchHeader(snapshot,Registry.get("power"),12)
    assert(spectator.carryCaption=="CAREER LEVEL" and spectator.carry=="3")
    snapshot.phase="PLAYING"; snapshot.inMatch=true; snapshot.capacity=12
    local haul=Screen.matchHeader(snapshot,Registry.get("haul"),12)
    assert(haul.bankCaption=="FULL HAULS" and haul.bank=="2" and haul.carryCaption=="CARRY")
    snapshot.phase="RESULTS"; snapshot.inMatch=false; snapshot.wasParticipant=true; snapshot.objective=2
    local haulResult=Screen.matchHeader(snapshot,Registry.get("haul"),12)
    assert(haulResult.bank=="108" and haulResult.carry=="2")
end
for _,v in ipairs({{280,230},{320,390},{390,440},{390,499},{390,500},{390,550},{844,350},{1280,720},{1920,1080}}) do
    local layout=L.plan(v[1],v[2],true)
    if layout.expandedResult then
        assert(layout.result.h>=256 and 169+54<=layout.result.h-24)
    end
    if layout.lobbyDetail then assert(layout.vote.h>=218 and 181+29<=layout.vote.h) end
    assert(L.fits(layout.result,v[1],v[2]) and L.fits(layout.vote,v[1],v[2]))
    assert(not L.overlap(layout.top,layout.result))
end
print("ORB_ENVIRONMENT_LOD_PERSONALITY_UI_PASS")

-- Trial feedback: the optional dock and training controls are intentionally
-- independent of the old, much larger automatic ballot geometry.
local Ballot=require("../src/shared/TrialBallot")
for _,v in ipairs({{280,230,true},{300,280,true},{320,390,true},{390,780,true},{568,280,true},{844,350,true},{768,1024,true},{1280,720,false},{1920,1080,false}}) do
    local w,h,touch=v[1],v[2],v[3]
    local b=Ballot.plan(w,h,touch)
    assert(L.fits(b.dock,w,h) and L.fits(b.panel,w,h))
    assert(b.dock.h==116 and b.dockRows==2 and b.dockCols==4 and b.dock.w/4-8>=44 and b.panel.h>=168 and b.cardHeight>=44)
    assert(L.fits(b.context,w,h) and not L.overlap(b.context,b.dock) and b.replacesDock)
    assert(b.headerHeight==62 and b.rows*b.cols==3 and b.rowY+b.rows*b.cardHeight+(b.rows-1)*6+4==b.footerY)
    assert(b.footerY+8==b.panel.h)
    assert(L.fits(b.guide,w,h) and L.fits(b.dash,w,h))
    assert(not L.overlap(b.guide,b.dock)) -- obsolete lobby training dash is never shown
    if not b.replacesDock then assert(not L.overlap(b.panel,b.dock)) end
    assert(b.panel.w<=940 and b.dock.w<=460)
end
assert(Ballot.stateText({phase="INTERMISSION",queued=true,voteStage="arena"})=="Map vote")
assert(Ballot.stateText({phase="INTERMISSION",queued=true,voteStage="mode"})=="Mode vote")
assert(R.MapVoteSeconds==8 and R.ModeVoteSeconds==7 and R.MapVoteSeconds+R.ModeVoteSeconds==R.Intermission)
assert(R.voteStage(7.999,8,15)=="arena" and R.voteStage(8,8,15)=="mode" and R.voteStage(14.999,8,15)=="mode" and R.voteStage(15,8,15)==nil)
-- Breather: no ballot for the first VoteBreather seconds of intermission.
assert(R.VoteBreather==3 and R.voteStage(2.999,11,18,3)==nil and R.voteStage(3,11,18,3)=="arena" and R.voteStage(11,11,18,3)=="mode" and R.voteStage(18,11,18,3)==nil)
assert(Ballot.dockStatus({phase="RESULTS",queued=true},5,0,8,15,3)=="Voting in 8s")
assert(Ballot.dockStatus({phase="PLAYING",queued=true},30,0,8,15,3)=="Next match ~0:56")
-- Phone ballot (touch, landscape): compact cards, not a full-screen panel.
for _,v in ipairs({{568,280},{640,320},{733,313},{749,330},{844,350},{874,360}}) do
    local b=Ballot.plan(v[1],v[2],true)
    assert(b.compact and b.cols==3 and b.cardHeight<=104 and b.panel.w<=560,"phone ballot not compact at "..v[1].."x"..v[2])
    assert(b.panel.h/v[2]<=.66 and (b.panel.w*b.panel.h)/(v[1]*v[2])<=.5,"phone ballot covers too much at "..v[1].."x"..v[2])
end
assert(not Ballot.plan(1280,720,false).compact and not Ballot.plan(768,1024,true).compact and Ballot.plan(1280,720,false).cardHeight>104)
for _,previous in ipairs(R.Maps) do
    for seed=1,60 do
        local state=seed
        local offers=R.ballotMaps(previous,function(n) state=(state*48271)%2147483647; return state%n+1 end)
        assert(#offers==3 and not table.find(offers,previous))
        assert(offers[1]~=offers[2] and offers[1]~=offers[3] and offers[2]~=offers[3])
        local winner,counts=R.mapBallotVote({a=offers[2],b=offers[2],c=previous},offers)
        assert(winner==offers[2] and counts[offers[2]]==2 and counts[previous]==nil)
        assert(R.mapBallotVote({},offers)==offers[1])
        assert(R.mapBallotVote({a=offers[1],b=offers[2]},offers)==offers[1])
    end
end
local initial=R.ballotMaps(nil,function(n) return n end)
assert(#initial==3 and initial[1]=="stadium")
print("ORB_TIMED_BALLOT_PASS")
assert(Ballot.stateText({phase="PLAYING",queued=true})=="Queued")
assert(Ballot.stateText({phase="WAITING",queued=false})=="")
assert(Ballot.dockStatus({phase="WAITING",queued=false},0,0,6,15)=="")
assert(Ballot.dockStatus({phase="INTERMISSION",queued=true,voteStage="arena"},13,6,6,15)=="Map vote • 6s")
assert(Ballot.dockStatus({phase="COUNTDOWN",queued=true},3,0,6,15)=="Match starts in 3s")
assert(Ballot.dockStatus({phase="RESULTS",queued=true},6,0,6,15)=="Voting in 6s")
assert(Ballot.dockStatus({phase="PLAYING",queued=false},30,0,6,15)=="")
assert(Ballot.dockStatus({phase="PLAYING",queued=true},30,0,6,15)=="Next match ~0:51")
assert(Ballot.dockStatus({phase="INTERMISSION",queued=true},17,0,8,15,3)=="Next match in 17s")
for _,mode in ipairs(A.ModeOrder) do assert(Ballot.modeNames[mode] and Ballot.modeGoals[mode]) end
print("ORB_COMPACT_TRIAL_BALLOT_PASS")
do
    local Q=require("../src/shared/QueueRules")
    -- Auto-join: new players start queued and stay queued until they sit out.
    local s={}
    Q.fresh(s); assert(s.queued and s.autoJoin)
    Q.nextRound(s); assert(s.queued and s.autoJoin)
    Q.join(s,false); assert(not s.queued and not s.autoJoin)
    Q.nextRound(s); assert(not s.queued)
    Q.join(s,true); assert(s.queued and s.autoJoin)
    -- Profile "Repeat" off: play the queued round, then stay out.
    Q.setAuto(s,false,false); assert(s.queued and not s.autoJoin)
    Q.nextRound(s); assert(not s.queued)
    Q.setAuto(s,true,false); assert(not s.queued and s.autoJoin)
    Q.join(s,true); Q.nextRound(s); assert(s.queued and s.autoJoin)
    Q.setAuto(s,false,true); assert(not s.queued and not s.autoJoin)
    Q.join(s,true); Q.setAuto(s,true,false); Q.join(s,false); assert(not s.queued and not s.autoJoin)
    -- Idle rounds (nothing banked, still at spawn) sit the player out.
    local R2=require("../src/shared/Rules")
    Q.fresh(s); assert(Q.idle(s,R2.new(),2) and not s.queued and not s.autoJoin)
    local drifted=R2.new(); drifted.collected=3 -- orbs drifted into a still player
    Q.fresh(s); assert(Q.idle(s,drifted,0) and not s.queued)
    Q.fresh(s); assert(not Q.idle(s,R2.new(),40) and s.queued and s.autoJoin) -- ran around, banked nothing
    local banked=R2.new(); banked.bank=4
    Q.fresh(s); assert(not Q.idle(s,banked,1) and s.queued)
    Q.fresh(s); assert(not Q.idle(s,nil,0) and not Q.idle(s,R2.new(),nil) and s.queued)
    -- Browsing the locker/shop delays the round start for that player only.
    Q.fresh(s); assert(Q.ready(s)); s.browsing=true; assert(not Q.ready(s) and s.queued); s.browsing=false; assert(Q.ready(s))
    Q.join(s,false); assert(not Q.ready(s))
    local carry=R.new(); assert(R.capacity(carry)==12 and R.upgradeCarry(carry) and R.capacity(carry)==13)
    -- Pickups stack one at a time up to the ceiling.
    local stack=R.new(); for _=1,R.MaxCapacity-R.Capacity do assert(R.upgradeCarry(stack)) end
    assert(R.capacity(stack)==R.MaxCapacity and R.MaxCapacity==18 and not R.upgradeCarry(stack))
    carry.carry=12; assert(R.collect(carry,"cyan") and not R.collect(carry,"cyan"))
    assert(A.bankTarget("haul",12,50,0,3,nil,false,13)==nil and A.bankTarget("haul",13,50,0,3,nil,false,13)=="primary")
    assert(E.canDeposit("haul",13,50,13) and not E.canDeposit("haul",12,50,13))
    assert(R.deposit(carry)==13 and carry.fullHauls==1 and R.capacity(R.new())==12)
end
do
    local Rush=require("../src/shared/RushRules")
    assert(A.choose({[1]="coop"})=="coop" and A.choose({[1]="power"})=="power")
    assert(A.choose({[1]="coop",[2]="power"})=="solo")
    assert(Rush.coopGoal(6)==180 and Rush.coopWon(180,180) and not Rush.coopWon(179,180))
    local team=Rush.newTeam()
    assert(not Rush.teamDeposit(team,1,11) and team.hauls==0)
    for _=1,3 do assert(not Rush.teamDeposit(team,1,12)) end
    assert(Rush.teamDeposit(team,2,12) and team.complete and not Rush.teamDeposit(team,3,12))
    local jump=Rush.grant("jump",1)
    assert(not Rush.consumeJump(jump,2,false,4,0) and not Rush.consumeJump(jump,2,true,19,0))
    assert(Rush.consumeJump(jump,2,true,6,0) and not Rush.consumeJump(jump,3,true,6,0))
    assert(Rush.active(Rush.grant("magnet",1),8.99)=="magnet" and Rush.active(Rush.grant("magnet",1),9)==nil)
    assert(Rush.shortcut(0) and not Rush.shortcut(8) and Rush.shortcut(18))
    assert(Rush.onRail(0,1,3,8) and Rush.onRail(0,2.3,3,8) and not Rush.onRail(0,2.5,3,8))
    local magnetCandidates={{slot=1,distance=8,s=R.new(),pickupRadius=Rush.MagnetRadius},{slot=2,distance=4,s=R.new()}}
    assert(M.claim(magnetCandidates,"gold",0,2)==magnetCandidates[2])
    assert(M.claim({magnetCandidates[1]},"gold",0,2)==magnetCandidates[1])
    magnetCandidates[1].s.carry=11
    assert(M.claim({magnetCandidates[1]},"gold",0,2)==nil)
    assert(C.item("celebration","fireworks") and C.item("celebration","crown"))
    print("ORB_RUSH_EXPANSION_RULES_PASS")
    local I=require("../src/shared/IdentityRules")
    for _,id in ipairs(R.Maps) do
        local cfg=I.Config[id]; assert(cfg and cfg.count>=2 and cfg.relay>=8)
        assert(I.ringsOpen(cfg,76,true))
    end
    for legs=3,5 do
        local leg,u,moving=I.vaultPhase(0,legs); assert(leg==1 and u==0 and not moving)
        leg,u,moving=I.vaultPhase(80,legs); assert(leg==legs and u==1 and not moving)
        for t=0,90,.25 do local l,a=I.vaultPhase(t,legs); assert(l>=1 and l<=legs and a>=0 and a<=1) end
    end
    local donor,receiver=R.new(),R.new(); donor.carry=9; receiver.carry=8
    assert(I.transfer("solo","cyan","cyan",donor,receiver,10,0,0,4,8,true)==0)
    assert(I.transfer("teams","cyan","gold",donor,receiver,10,0,0,4,8,true)==0)
    assert(I.transfer("teams","cyan","cyan",donor,receiver,10,11,0,4,8,true)==0)
    assert(I.transfer("teams","cyan","cyan",donor,receiver,10,0,0,9,8,true)==0)
    assert(I.transfer("teams","cyan","cyan",donor,receiver,10,0,0,4,8,false)==0)
    assert(I.transfer("teams","cyan","cyan",donor,receiver,10,0,0,4,8,true)==4)
    assert(donor.carry==5 and receiver.carry==12 and donor.bank+receiver.bank==0 and donor.collected+receiver.collected==0)
    receiver.carry=0; assert(I.transfer("coop",nil,nil,donor,receiver,20,0,0,4,8,true)==5)
    assert(donor.carry==0 and receiver.carry==5)
    assert(I.musicPressure(50,false,false)==0 and I.musicPressure(50,true,false)==.66 and I.musicPressure(50,false,true)==.32 and I.musicPressure(15,false,false)==1)
    assert(P.normalize(nil).deposit=="pulse" and P.normalize({deposit="crown"}).deposit=="pulse")
    local deposit=P.applyOperation(P.normalize({points=2000}),{kind="equip",id="deposit-equip",slot="deposit",item="shockwave"})
    assert(deposit.deposit=="shockwave" and P.public(deposit).deposit=="shockwave")
    assert(P.applyOperation(deposit,{kind="equip",id="deposit-locked",slot="deposit",item="crown"}).deposit=="shockwave")
    print("ORB_ARENA_IDENTITY_RULES_PASS")
end

-- Actual geometry checks in engine smoke complement this pure boundary policy.
local Clarity=require("../src/shared/ClarityPlan")
assert(Clarity.outside(83,0,12,9))
assert(not Clarity.outside(64,0,8,4))
assert(Clarity.outside(0,-80,10,15))
local zone={x=0,y=0,z=0,radius=7,height=8}
assert(Clarity.intersectsZone(zone,{x=5,y=2,z=0,hx=1,hy=2,hz=1}))
assert(not Clarity.intersectsZone(zone,{x=5,y=.12,z=0,hx=1,hy=.1,hz=1}))
assert(not Clarity.intersectsZone(zone,{x=10,y=2,z=0,hx=1,hy=1,hz=1}))
assert(Clarity.corridor({x=0,y=2,z=185,hx=3,hy=2,hz=2}))
assert(not Clarity.corridor({x=-34,y=1.5,z=185,hx=4,hy=1.5,hz=3}))
assert(not Clarity.corridor({x=0,y=.02,z=185,hx=8,hy=.02,hz=48}))
assert(Clarity.vaults[3][3]==24)
local initialDeck={x=-12,y=2.6,z=40,hx=4,hy=.5,hz=3.5}
local oppositeTerminal={x=12,y=0,z=40,radius=7,height=8}
assert(not Clarity.intersectsZone(oppositeTerminal,initialDeck))
local envelope=Clarity.sweepX(initialDeck,0,12)
assert(Clarity.intersectsZone(oppositeTerminal,envelope))
assert(not Clarity.intersectsZone({x=30,y=0,z=40,radius=7,height=8},envelope))
assert(Clarity.segmentBox(-3,0,0,3,0,0,1,1,1))
assert(Clarity.segmentBox(0,0,0,0,0,0,1,1,1))
assert(not Clarity.segmentBox(-3,2,0,3,2,0,1,1,1))
assert(not Clarity.segmentBox(-3,0,0,-2,0,0,1,1,1))
assert(Clarity.segmentBox(3,0,0,-3,0,0,1,1,1))
print("ORB_CLARITY_GEOMETRY_POLICY_PASS")

-- Audit the authoritative scoring contract across all mode/capacity/time edges.
do
    local S=require("../src/shared/RoundScoring")
    local Rush=require("../src/shared/RushRules")
    local audited=0
    for _,mode in ipairs(A.ModeOrder) do
        for _,capacity in ipairs({12,13}) do
            for carry=0,capacity do for _,remaining in ipairs({90,11,10,1}) do
                local score=R.new(); score.capacity=capacity; score.carry=carry
                local expected=carry>0 and (mode~="haul" or carry==capacity or remaining<=10)
                assert((A.bankTarget(mode,carry,remaining,0,3,nil,false,capacity)~=nil)==expected)
                assert(not A.bankTarget(mode,carry,remaining,20,8,0,true,capacity))
                assert((A.bankTarget(mode,carry,remaining,20,3,0,true,capacity)~=nil)==(expected and mode~="vault"))
                if expected then
                    local amount,shared=S.deposit(mode,score,1,Rush.newTeam(),0,30)
                    assert(amount==carry and score.bank==carry and score.carry==0)
                    assert(score.fullHauls==(carry==capacity and 1 or 0))
                    assert(shared==(mode=="coop" and carry or 0))
                    assert(S.deposit(mode,score,1,nil,shared,30)==0)
                end
                audited+=1
            end end
        end
    end
    local goal=Rush.newTeam(); local scores={[1]=R.new(),[2]=R.new(),[3]=R.new()}
    scores[1].carry=12; local _,_,_,done=S.deposit("teams",scores[1],1,goal,0,0); assert(not done)
    scores[1].carry=12; local _,_,_,done=S.deposit("teams",scores[1],1,goal,0,0); assert(not done)
    scores[2].capacity=13; scores[2].carry=13; local _,_,_,done=S.deposit("teams",scores[2],2,goal,0,0); assert(done and goal.complete)
    scores[3].bank=25
    local win,best=S.winners("teams",scores,{[1]="cyan",[2]="cyan",[3]="gold"},{gold=12,cyan=0},0,0); assert(#win==3 and best==37)
    local coop=R.new(); coop.carry=13; coop.capacity=13
    local _,shared,done=S.deposit("coop",coop,1,nil,17,30); assert(shared==30 and done)
    coop.carry=1; local _,shared,done=S.deposit("coop",coop,1,nil,shared,30); assert(shared==31 and not done)
    local win=S.winners("coop",{[1]=coop,[2]=R.new()},{},{},shared,30); assert(#win==2)
    print("ORB_ALL_MODE_AUDIT_PASS",audited)
end

-- Arrival-aware timing and round receipt accounting are the live rules.
do
    local Rush=require("../src/shared/RushRules")
    local Roster=require("../src/shared/RoundRoster")
    assert(Rush.shortcutWait(7.5,.4)==0)
    assert(math.abs(Rush.shortcutWait(7.5,.6)-9.9)<.001)
    assert(Rush.shortcutWait(74.9,.2)==0)
    local journey,wait=Rush.shortcutJourney(0,7,24,7,20)
    assert(wait==0 and journey<1.9)
    local later,w=Rush.shortcutJourney(8,7,24,7,20)
    assert(w>9 and later>1.9)
    local scores={[3]=R.new(),[5]=R.new()}; local seats={[3]=1,[5]=2}; local teams={[3]="cyan",[5]="gold"}; local departed={cyan=0,gold=0}; local receipts={}
    scores[3].bank=17; scores[3].carry=8; scores[3].capacity=13
    Roster.leave(scores,seats,teams,departed,receipts,3,11,"PLAYING",20,{spawn=1,nextDash=22,autoJoin=true})
    assert(not scores[3] and departed.cyan==17 and receipts[3].score.carry==0 and receipts[3].score.lost==8)
    assert(not Roster.rejoin(scores,seats,teams,departed,receipts,3,11,"PLAYING",21,false))
    local receipt=Roster.rejoin(scores,seats,teams,departed,receipts,3,11,"PLAYING",22,true)
    assert(receipt and scores[3].bank==17 and scores[3].capacity==13 and departed.cyan==0 and receipt.autoJoin)
    assert(not Roster.rejoin(scores,seats,teams,departed,receipts,3,11,"PLAYING",23,true))
    Roster.leave(scores,seats,teams,departed,receipts,3,11,"PLAYING",25,{spawn=1})
    assert(not Roster.rejoin(scores,seats,teams,departed,receipts,3,11,"PLAYING",45,true) and departed.cyan==17)
    Roster.leave(scores,seats,teams,departed,receipts,5,11,"COUNTDOWN",1,{spawn=1})
    assert(not receipts[5] and not scores[5])
    print("ORB_JOURNEY_AND_ROSTER_PASS")
end

-- Analytics are bounded, deduplicated, mode-segmented and non-blocking.
local Telemetry=require("../src/shared/TelemetryPolicy")
local emitted,diagnostics={},{}
local tracker=Telemetry.new(function(_,...) table.insert(emitted,{...}) end,function(...) table.insert(diagnostics,{...}) end)
local runner={}; local fakePlayer={}
assert(tracker.first(fakePlayer,runner,"first_bank","haul",2,"sky"))
assert(not tracker.first(fakePlayer,runner,"first_bank","haul",2,"sky") and #emitted==1)
assert(emitted[1][1]=="orb_first_bank" and emitted[1][3]=="haul" and emitted[1][4]=="2" and emitted[1][5]=="sky")
for i=1,4 do
    assert(tracker.enter(fakePlayer,runner,"shortcut",1,i*2,"solo",1,"stadium"))
    assert(not tracker.enter(fakePlayer,runner,"shortcut",1,i*2,"solo",1,"stadium"))
    assert(tracker.exit(fakePlayer,runner,i*2+1,"finished"))
    assert(not tracker.exit(fakePlayer,runner,i*2+1,"finished"))
end
assert(not tracker.enter(fakePlayer,runner,"grind",1,12,"solo",1,"stadium") and #emitted==9)
assert(tracker.enter(fakePlayer,runner,"jump",2,15,"coop",8,"sky"))
assert(tracker.exit(fakePlayer,runner,16,"landed"))
assert(emitted[10][4]=="7+" and emitted[11][5]=="sky:jump:landed")
assert(tracker.diagnostic("supply_shortfall",0,"solo",1,"stadium","refill",2))
assert(not tracker.diagnostic("supply_shortfall",9,"solo",1,"stadium","refill",2))
assert(tracker.diagnostic("supply_shortfall",10,"solo",1,"stadium","refill",2) and #diagnostics==2)
local broken=Telemetry.new(function() error("sink unavailable") end,function() error("sink unavailable") end)
assert(broken.first(fakePlayer,{},"first_round","solo",1,"stadium"))
local steps={}
local onboarding=Telemetry.new(function() end,function() end,function(_,step,name) table.insert(steps,{step,name}) end)
local newcomer={}
assert(onboarding.onboard(fakePlayer,newcomer,1) and not onboarding.onboard(fakePlayer,newcomer,1))
assert(not onboarding.onboard(fakePlayer,newcomer,0) and not onboarding.onboard(fakePlayer,newcomer,7))
assert(onboarding.onboard(fakePlayer,newcomer,6) and #steps==2 and steps[2][2]=="Started Second Match")
assert(#Telemetry.Onboarding==6 and not tracker.onboard(fakePlayer,{},1))
assert(Telemetry.new(function() end,function() end,function() error("down") end).onboard(fakePlayer,{},2))
print("ORB_BOUNDED_TELEMETRY_PASS")

local RouteCapture=require("../src/shared/RushRules")
assert(RouteCapture.toCapture(4,9)==0 and RouteCapture.toCapture(19,9)==10 and RouteCapture.toCapture(19,6)==13 and RouteCapture.toCapture(19)==19)

-- Every registered mode exposes the same complete contract.
do
    local Registry=require("../src/shared/ModeRegistry")
    assert(#Registry.order==6,"six registered modes")
    for _,id in ipairs(Registry.order) do
        local mode=Registry.get(id)
        for _,method in ipairs({"canDeposit","scoreDeposit","rank","onTick","primaryBank","bankTarget","objective","winners","individualWinners","roundHint","hud","hudBank","finalStage","personalResult","resultText","finishSuccess","liveSuffix","liveScore","roundGoal","sameSide","bankAdvice","botBankAdvice","botFallback","guidanceVaultName"}) do
            assert(type(mode[method])=="function",id.." missing "..method)
        end
        assert(type(mode.bankCaption)=="string" and type(mode.podiumSuffix)=="string")
        assert(mode.onTick(80,10).finalBank,"final bank tick "..id)
    end
end

-- Team and co-op rounds keep their shared score beside the hot-bank countdown.
do
    local Registry=require("../src/shared/ModeRegistry")
    local Hot=require("../src/shared/HotBank")
    local s={playing=true,inMatch=true,team="cyan",teamScores={cyan=153,gold=126},coopBank=451,coopGoal=180}
    local teams,coop=Registry.get("teams"),Registry.get("coop")
    local text,color=teams.liveScore(s); assert(text=="CYAN 153 : 126" and color=="cyan")
    s.team="gold"; text,color=teams.liveScore(s); assert(text=="GOLD 126 : 153" and color=="gold")
    local vault,vaultColor=coop.liveScore(s); assert(vault=="VAULT 451/180" and vaultColor=="coop")
    for _,id in ipairs({"solo","vault","haul","power"}) do assert(Registry.get(id).liveScore(s)==nil,id.." has no shared score") end
    s.inMatch=false; assert(teams.liveScore(s)==nil and coop.liveScore(s)==nil)
    s.inMatch=true; s.playing=false; assert(teams.liveScore(s)==nil and coop.liveScore(s)==nil)
    local line,active=Hot.hudText(72,text); assert(line=="GOLD 126 : 153 • HOT x1.5" and active)
    line,active=Hot.hudText(70,text); assert(line=="GOLD 126 : 153 • HOT 10s" and not active)
    line,active=Hot.hudText(8,text); assert(line=="GOLD 126 : 153" and not active)
    assert(Hot.hudText(70)=="HOT IN 10s" and Hot.hudText(72)=="HOT x1.5 • 1s" and Hot.hudText(8)=="")
end

-- Event ballot is UTC-stable, excludes off-ballot votes, and defaults to Solo
-- on every tie, including a tie between Team and Event.
do
    local A=require("../src/shared/Arcade")
    for i,id in ipairs({"vault","haul","coop","power"}) do
        local start=(i-1)*7200
        assert(A.eventMode(start)==id and A.eventMode(start+7199)==id)
        local order=A.ballotOrder(id); assert(#order==3 and order[1]=="solo" and order[2]=="teams" and order[3]==id)
        assert(A.chooseBallot({[1]=id},id)==id)
        assert(A.chooseBallot({[1]=id,[2]="teams"},id)=="solo")
        for _,other in ipairs(A.EventModes) do if other~=id then assert(A.chooseBallot({[1]=other},id)=="solo") end end
    end
    assert(A.eventMode(28800)=="vault")
end
-- Exact clock boundaries and raw-load conservation under the new payout rule.
do
    local H=require("../src/shared/HotBank")
    local S=require("../src/shared/RoundScoring")
    local Rush=require("../src/shared/RushRules")
    for _,remaining in ipairs(H.starts) do
        local start=90-remaining
        assert(not H.active("PLAYING",start-.001,90,"primary"))
        assert(H.active("PLAYING",start,90,"primary"))
        assert(H.active("PLAYING",start+3.999,90,"primary"))
        assert(not H.active("PLAYING",start+4,90,"primary"))
        assert(not H.active("PLAYING",start,90,"relay"))
        assert(not H.active("RESULTS",start,90,"primary"))
    end
    assert(H.payout(1,true)==1 and H.payout(3,true)==4 and H.payout(5,true)==7 and H.payout(13,true)==19)
    local function score(c,cap)
        local s=R.new(); s.carry=c; s.capacity=cap or 12; return s
    end
    local s=score(5)
    local amount,_,_,_,hot,raw=S.depositAt("solo",s,1,nil,0,0,"PLAYING",15,90,"primary")
    assert(amount==7 and hot and raw==5 and s.bank==7 and s.largest==5 and s.carry==0)
    s=score(5); assert(S.depositAt("solo",s,1,nil,0,0,"PLAYING",15,90,"relay")==5 and s.bank==5)
    s=score(5); assert(S.depositAt("vault",s,1,nil,0,0,"PLAYING",15,90,"relay")==0 and s.carry==5)
    assert(S.depositAt("vault",s,1,nil,0,0,"PLAYING",15,90,"primary")==7 and s.bank==7)
    s=score(12); assert(S.depositAt("haul",s,1,nil,0,0,"PLAYING",15,90,"primary")==18 and s.fullHauls==1 and s.bank==18 and s.largest==12)
    s=score(11); assert(S.depositAt("haul",s,1,nil,0,0,"PLAYING",15,90,"primary")==0 and s.carry==11)
    local team=Rush.newTeam()
    local a,b=score(12),score(12)
    assert(S.depositAt("teams",a,1,team,0,0,"PLAYING",15,90,"primary")==18 and team.hauls==1)
    assert(S.depositAt("teams",b,2,team,0,0,"PLAYING",30,90,"primary")==18 and team.hauls==2)
    local _,best=S.winners("teams",{[1]=a,[2]=b},{[1]="cyan",[2]="cyan"},{},0,0)
    assert(best==36)
    s=score(12); local paid,shared,done=S.depositAt("coop",s,1,nil,17,30,"PLAYING",15,90,"primary")
    assert(paid==18 and shared==35 and done and s.bank==18)
    s=score(7); assert(S.depositAt("solo",s,1,nil,0,0,"PLAYING",90,90,"primary")==0 and s.carry==7)
    assert(S.depositAt("solo",s,1,nil,0,0,"RESULTS",15,90,"primary")==0 and s.carry==7)
    -- Simulate a phase/deadline race: even with an earlier hot sample, the
    -- final arbitration timestamp is at the deadline, and must reject it.
    assert(H.active("PLAYING",75,90,"primary"))
    assert(S.depositAt("solo",s,1,nil,0,0,"PLAYING",90,90,"primary")==0)
    print("ORB_HOT_BANK_CONTRACT_PASS")
end

-- Model-based elimination of current shortcut families: even perfect
-- alignment and no waiting fail the 1.5 s carried-return target.
do
    local Route=require("../src/shared/RoutePlan")
    local Identity=require("../src/shared/IdentityRules")
    local Mechanics=require("../src/shared/MechanicRules")
    local Rush=require("../src/shared/RushRules")
    for _,id in ipairs(R.Maps) do
        local a=Route.reviewShortcuts(Identity.Config[id],Mechanics.Config[id],R.BaseSpeed,Rush.RailSpeed,R.BankRadius,196.2,Mechanics.ShuttleHalfTravel)
        assert(a.minimum==1.5 and not a.qualified and a.railSaving>1.2 and a.railSaving<1.5 and a.ringSaving>0 and a.ringSaving<1.5)
        if id=="sky" or id=="harbor" then assert(a.shuttleSaving and a.shuttleSaving<0) end
        local cut=Route.cutAudit(Identity.Config[id].vertical,196.2,R.BaseSpeed,Rush.RailSpeed,R.BankRadius,Identity.Config[id].glide or 1.25)
        assert(cut.qualified and cut.minimum>=1.5 and cut.maximum<=2.5 and cut.mean<=2.5,id)
        assert(Route.cutWalk(Route.ReturnCut,0,52,R.BankRadius,0)>52-R.BankRadius)
        local short=table.clone(Route.ReturnCut); short.half=5
        local trip=Route.cutTrip(short,0,52,Identity.Config[id].vertical,196.2,R.BaseSpeed,Rush.RailSpeed,R.BankRadius,1.25,0)
        assert(trip.saving<1.5,"short divider cannot qualify")
    end
    print("ORB_BANK_SHORTCUT_MODEL_PASS")
end

-- Robot playstyles: six distinct strategies, bounded speeds, soft contest
-- penalties that never forbid competition, and mode-aware banking/pacing.
do
    local P=require("../src/shared/BotPersonas")
    local H=require("../src/shared/HotBank")
    assert(#P.List==6)
    local keys,speedSum={},0
    for i,p in ipairs(P.List) do
        assert(p.index==i and not keys[p.key] and P.ByKey[p.key]==p); keys[p.key]=true
        assert(p.speed>=15 and p.speed<R.BaseSpeed,"robots never outrun players")
        assert(p.think>=.5 and p.think<=1 and p.glance>=.2 and p.glance<=.5 and p.sight>=24 and p.depth>=1 and p.depth<=3)
        assert(p.contest>0 and p.contest<=1 and p.commit>0 and p.margin>=2)
        assert(p.aim>=0 and p.aim<=8 and p.notice>=0 and p.notice<=1)
        local profile=P.profile(i); assert(profile.speed==p.speed and profile.persona==p and profile.threshold==p.bankAt)
        speedSum+=p.speed
    end
    assert(speedSum/6>=16 and speedSum/6<=18.67,"speeds never exceed the previous average")
    for _,key in ipairs({"sweeper","hunter","hotshot","banker","chaser","hauler"}) do assert(keys[key]) end
    -- Strategic differences, not just numbers: each specialist leads its trait.
    local function most(field) local best; for _,p in ipairs(P.List) do if not best or p[field]>best[field] then best=p end end; return best.key end
    assert(most("value")=="hunter" and most("hotPlan")=="hotshot" and most("events")=="chaser" and most("fill")=="hauler" and most("contest")=="sweeper")
    local function least(field) local best; for _,p in ipairs(P.List) do if not best or p[field]<best[field] then best=p end end; return best.key end
    assert(least("bankAt")=="banker" and most("margin")=="banker")
    -- Perception: purple and announced events stand out.
    local sweeper,hunter=P.ByKey.sweeper,P.ByKey.hunter
    assert(P.notices(sweeper,sweeper.sight-1,"cyan") and not P.notices(sweeper,sweeper.sight+1,"cyan"))
    assert(P.notices(sweeper,sweeper.sight*1.3,"purple") and P.notices(sweeper,200,"cyan",true,true) and not P.notices(sweeper,200,"cyan",true,false))
    -- Contest: committed rivals who arrive first are avoided, never forbidden.
    for _,p in ipairs(P.List) do
        local lose=P.contestFactor(p,2,1,true,false); local tie=P.contestFactor(p,2,2,true,false); local win=P.contestFactor(p,2,3,true,false)
        assert(lose>0 and lose<=tie and tie<=win and win<=1)
        assert(P.contestFactor(p,2,nil)==1 and P.contestFactor(p,2,5,false,false)==1)
        assert(P.contestFactor(p,2,1,true,true)<lose or p.contest<.2,"teammates leave each other's targets")
        assert(P.crowdFactor(p,0)==1 and P.crowdFactor(p,3)<1 and P.crowdFactor(p,3)>0)
    end
    -- Players get room: orbs near a player are left to them.
    assert(P.playerRoom(2,1,6)<.2 and P.playerRoom(2,2.4,6)<.2,"player first or about as soon")
    assert(P.playerRoom(1,3,10)==.5 and P.playerRoom(1,1,P.RoomRadius+1)==1)
    assert(P.contestFactor(hunter,2,1,true,false)>P.contestFactor(sweeper,2,1,true,false),"hunters still contest")
    -- Routes: more value per second is better; full loads get a bonus.
    local hauler=P.ByKey.hauler
    assert(P.routeRate(hauler,5,2,3,12,12,false)>P.routeRate(hauler,5,2,3,11,12,false))
    assert(P.routeRate(sweeper,3,1,2,6,12,false)>P.routeRate(sweeper,3,2,2,6,12,false))
    assert(P.routeRate(hunter,5,2,2,8,12,false)/P.routeRate(hunter,1,2,2,8,12,false)>P.routeRate(sweeper,5,2,2,8,12,false)/P.routeRate(sweeper,1,2,2,8,12,false))
    assert(P.fits(11,12,"cyan") and not P.fits(11,12,"gold") and P.fits(10,13,"gold"))
    -- Banking reasons.
    local banker=P.ByKey.banker
    assert(P.bankReason(banker,0,12,3,60,1,false)==nil)
    assert(P.bankReason(banker,3,12,3,5,1,false)=="time")
    assert(P.bankReason(banker,12,12,3,60,1,false)=="full")
    assert(P.bankReason(banker,banker.bankAt,12,3,60,1,false)=="threshold")
    assert(P.bankReason(sweeper,sweeper.bankAt-1,12,3,60,1,false)==nil and P.bankReason(sweeper,sweeper.bankAt-1,12,3,60,nil,false)=="nothing_fits")
    assert(P.bankReason(P.ByKey.hotshot,5,12,3,60,1,true)=="hot" and P.bankReason(sweeper,5,12,3,60,1,true)==nil)
    assert(P.bankReason(sweeper,6,12,1,60,1,false)=="passing")
    assert(P.bankReason(hauler,9,12,1,60,1,true)==nil,"haulers finish the load")
    -- Player-like vision and turning preference.
    assert(P.visible(P.NearSense-1,-1),"what is right beside you is seen")
    assert(P.visible(20,1) and P.visible(20,0) and not P.visible(20,-.5),"200 degree cone ahead, nothing behind")
    assert(P.headingFactor(1)==1 and math.abs(P.headingFactor(-1)-.78)<1e-9 and P.headingFactor(0)<1 and P.headingFactor(0)>.78)
    assert(P.MemorySeconds>=3 and P.MemorySeconds<=8)
    -- Hot timing: only within the attention span, with a personal estimate.
    -- Window opens at 60 s remaining; a robot 4 s from the bank at 64 s.
    assert(P.hotArrival(P.ByKey.hotshot,64,4,0),"the specialist plans 4 s ahead")
    assert(not P.hotArrival(sweeper,64,4,0),"others are not watching the countdown that far ahead")
    assert(not P.hotArrival(P.ByKey.hotshot,64,4,-1) and P.hotArrival(P.ByKey.hotshot,64,4,1),"arrival estimates are imperfect")
    assert(P.hotArrival(sweeper,61,1.5,0) and P.hotArrival(sweeper,73,1,0),"an open or imminent window is noticed")
    for _,p in ipairs(P.List) do assert(p.hotSense>=1 and p.hotSense<=8 and p.hotError>=0 and p.hotError<.5) end
    assert(most("hotSense")=="hotshot" and least("hotError")=="hotshot")
    -- Hot staging only for the hot-bank specialist, only near a window.
    local hot=P.ByKey.hotshot
    assert(P.stagingBudget(sweeper,62,9)==nil and P.stagingBudget(hot,62,2)==nil)
    local budget=P.stagingBudget(hot,62,8); assert(budget and budget>2 and budget<2+H.duration)
    assert(P.stagingBudget(hot,73,8)==0 and P.stagingBudget(hot,80,8)~=nil and P.stagingBudget(hot,90,8)==nil)
    -- Co-op pacing: free up to a fair share; beyond it only with human effort.
    assert(P.coopMayBank(100,12,180,6,0,0,45,100),"no humans: play normally")
    assert(P.coopMayBank(12,12,180,6,1,0,45,100),"deposit fits inside the fair share")
    assert(not P.coopMayBank(25,12,180,6,1,0,45,100),"a deposit may not overshoot the share")
    assert(not P.coopMayBank(40,6,180,6,1,0,45,150),"idle human: no carrying past the share")
    assert(P.coopMayBank(40,6,180,6,1,20,45,150),"contributing human: help")
    assert(P.coopMayBank(40,6,180,6,1,0,45,180),"goal already met")
    -- Every seated human counts, even one who is not a valid contender this
    -- tick (respawning, reset, lag-rejected), so pacing never switches off.
    local seatedHumans,seatedBank=P.coopTally({[7]=true},{[7]={bank=12},[-10001]={bank=40}})
    assert(seatedHumans==1 and seatedBank==12 and P.coopTally({},{})==0)
    assert(not P.coopMayBank(40,6,180,6,seatedHumans,0,45,150),"an absent-this-tick human keeps pacing on")
    -- Five robots alone can never fill a six-seat vault.
    local total=0
    for _=1,5 do local bank=0; while P.coopMayBank(bank,4,180,6,1,0,45,0) do bank+=H.payout(4,true) end; total+=bank end
    assert(total<180)
    print("ORB_BOT_PERSONA_PASS")
end
do
    -- Arena outlines: every authored gameplay site stays inside its arena's
    -- walkable outline with room to spare, and the floor triangulation
    -- covers exactly the outline.
    local Shape=require("../src/shared/ArenaShape")
    local Layout=require("../src/shared/ArenaLayoutPlan")
    local Identity=require("../src/shared/IdentityRules")
    local Mechanics=require("../src/shared/MechanicRules")
    local function need(id,x,z,m,what)
        local got=Shape.margin(id,x,z)
        assert(got>=m,string.format("%s %s at %.1f,%.1f has %.2f < %.2f",id,what,x,z,got,m))
    end
    local function box(id,x0,x1,z0,z1,m,what)
        for i=0,8 do for j=0,8 do need(id,x0+(x1-x0)*i/8,z0+(z1-z0)*j/8,m,what) end end
    end
    local seen={}
    for id in pairs(Layout.Maps) do
        assert(Shape.has(id),"missing outline "..id); seen[id]=true
        need(id,0,0,12,"bank")
        for i=0,11 do need(id,27*math.cos(i*math.pi/6),27*math.sin(i*math.pi/6),4,"spawn") end
        for _,v in ipairs({{-15,-20},{15,-20},{0,24}}) do need(id,v[1],v[2],11,"vault stop") end
        for _,spec in ipairs(Layout.Maps[id].decks) do
            local name,x,z,w,d,_,axis,run=table.unpack(spec)
            if axis=="x" then box(id,x-w/2-run,x+w/2+run,z-d/2,z+d/2,1,name) else box(id,x-w/2,x+w/2,z-d/2-run,z+d/2+run,1,name) end
        end
        for _,h in ipairs(Layout.Maps[id].hotspots) do need(id,h[1],h[2],6,"event hotspot") end
        local cfg=Identity.Config[id]
        for _,n in ipairs(cfg.nodes) do need(id,n[1],n[3],6,"vault leg") end
        for _,r in ipairs(cfg.rings) do
            for k=-10,10,2 do need(id,r[1]+r[3]*k,r[2]+r[4]*k,3,"flight ring lane") end
        end
        local mech=Mechanics.Config[id]
        if mech.kind=="shuttle" then
            -- Legacy shuttle fixture: full deck sweep at its terminal row.
            box(id,mech.x-Mechanics.ShuttleHalfTravel-4,mech.x+Mechanics.ShuttleHalfTravel+4,mech.z-3.5,mech.z+3.5,1,"shuttle sweep")
        else
            box(id,mech.x-5,mech.x+5,mech.z-11,mech.z+11,1,"mechanism lane")
        end
        -- Bank-cut runway: seeds near the edge, the terrace wall row and
        -- both measured walking bypasses (RoutePlan.ReturnCut geometry).
        if id~="sky" and id~="frost" then
            local s=id=="harbor" and 1 or -1
            box(id,-3.5,3.5,s*51,s*55.6,.2,"bank cut seeds")
            box(id,-31.6,31.6,s*38,s*43,.5,"bank cut wall row")
            for side=-1,1,2 do for t=0,10 do
                local u=t/10
                need(id,side*(31.6*u+2*(1-u)),s*(43.3*u+54*(1-u)),1.6,"bank cut bypass")
            end end
        end
        -- Floor triangles exactly tile the outline.
        local sum=0
        for _,t in ipairs(Shape.triangles(id)) do
            local a,b,c=t[1],t[2],t[3]
            local area=((b[1]-a[1])*(c[2]-a[2])-(b[2]-a[2])*(c[1]-a[1]))/2
            assert(area>0,"inverted floor triangle "..id)
            sum+=area
        end
        assert(math.abs(sum-Shape.area(id))<1e-6,"floor coverage "..id)
        assert(Shape.area(id)>.75*114*114,"arena too small "..id)
        -- Outward normals point away from the interior.
        for _,e in ipairs(Shape.edges(id)) do
            local mx,mz=(e.a[1]+e.b[1])/2,(e.a[2]+e.b[2])/2
            assert(Shape.inside(id,mx-e.nx*.3,mz-e.nz*.3) and not Shape.inside(id,mx+e.nx*.3,mz+e.nz*.3),"edge normal "..id)
        end
        -- Every arena has its own silhouette.
        assert(not Shape.inside(id,55,55) or not Shape.inside(id,-55,-55) or not Shape.inside(id,55,-55),"square corners "..id)
        assert(Shape.boxClear(id,70,70,3,3,.2) and not Shape.boxClear(id,0,0,3,3,.2))
    end
    for _,id in ipairs({"stadium","sky","temple","reactor","frost","harbor"}) do assert(seen[id]) end
    print("ORB_ARENA_SHAPE_PASS")
end

-- Launch readiness: join-source tags, the acquisition event and the results invite slot.
do
    local J=require("../src/shared/JoinSource")
    assert(J.parse(nil)==nil and J.parse("")==nil and J.parse("   ")==nil)
    assert(J.parse("yt_trailer")=="yt_trailer" and J.parse("YT_Trailer")=="yt_trailer")
    assert(J.parse("invite_results")=="invite_results" and J.parse("short-1")=="short-1")
    assert(J.parse("src=short1&v=2")=="short1" and J.parse("v=2&src=discord")=="discord")
    assert(J.parse('{"src":"tiktok","room":2}')=="tiktok" and J.parse('{"src": "Short2"}')=="short2")
    assert(J.parse('{"room":2}')=="other" and J.parse("a=1")=="other")
    assert(J.parse("has space")=="other" and J.parse(string.rep("a",33))=="other" and J.parse(string.rep("a",201))=="other")
    assert(J.parse("src=")=="other" and J.parse(string.rep("a",32))==string.rep("a",32))
    local Telemetry=require("../src/shared/TelemetryPolicy")
    local sent={}
    local t=Telemetry.new(function(_,...) table.insert(sent,{...}) end,function() end)
    local st={}
    assert(t.joinSource({},st,"short1",3) and not t.joinSource({},st,"short1",3) and #sent==1)
    assert(sent[1][1]=="orb_join_source" and sent[1][2]==1 and sent[1][3]=="lobby" and sent[1][4]=="3" and sent[1][5]=="short1")
    assert(not t.joinSource({},{},nil,1) and #sent==1)
    local L=require("../src/shared/Layout")
    for _,v in ipairs({{280,230,true},{300,280,true},{320,390,true},{320,568,true},{360,640,true},{390,780,true},{568,280,true},{640,320,true},{844,350,true},{768,1024,true},{1280,720,false},{1920,1080,false}}) do
        local layout=L.plan(v[1],v[2],v[3])
        local r=layout.resultInvite
        assert(L.fits(r,v[1],v[2]),"results invite outside "..v[1].."x"..v[2])
        assert(r.w>=44 and r.h>=44,"results invite below touch minimum")
        assert(not L.overlap(r,layout.top),"results invite covers the header")
        if layout.resultInviteInside then
            assert(r.x>=layout.result.x and r.x+r.w<=layout.result.x+layout.result.w and r.y>=layout.result.y and r.y+r.h<=layout.result.y+layout.result.h)
        else
            assert(not L.overlap(r,layout.result) and r.w>=200,"results invite overlaps the results card")
        end
    end
    assert(not L.plan(1280,720,false).resultInviteInside and L.plan(280,230,true).resultInviteInside)
    print("ORB_LAUNCH_READINESS_PASS")
end

-- Mobile header: landscape phones get the slim one-row header, inside Roblox's
-- top bar strip when it fits there, otherwise at the top of the HUD.
do
    local L=require("../src/shared/Layout")
    for _,v in ipairs({{568,280},{640,320},{733,313},{750,332},{844,350},{844,389}}) do
        local w,h=v[1],v[2]
        local fallback=L.plan(w,h,true)
        assert(fallback.slim and not fallback.topInBar and fallback.top.h==L.SlimHeight)
        assert((fallback.top.y+fallback.top.h)/h<=.18,"slim header covers too much at "..w.."x"..h)
        assert(fallback.minimapY>=fallback.top.y+fallback.top.h and fallback.scoreButton.y>=fallback.top.y+fallback.top.h)
        local bar={x=164,y=0,w=w-180,h=58}
        local inBar=L.plan(w,h,true,bar)
        assert(inBar.topInBar and inBar.top.h==L.SlimHeight and inBar.top.w>=300)
        assert(inBar.top.x>=bar.x and inBar.top.x+inBar.top.w<=bar.x+bar.w and inBar.top.y>=bar.y and inBar.top.y+inBar.top.h<=bar.y+bar.h)
        assert(inBar.scoreButton.y<=8 and inBar.minimapY<=60,"HUD does not reclaim the header's space")
        for _,key in ipairs({"result","vote","guide","dash","toast","lead","resultInvite"}) do assert(L.fits(inBar[key],w,h),key) end
        assert(not L.overlap(inBar.result,inBar.resultInvite) or inBar.resultInviteInside)
        -- A top bar strip too small for the header keeps it in the HUD.
        assert(not L.plan(w,h,true,{x=164,y=0,w=240,h=58}).topInBar)
        assert(not L.plan(w,h,true,{x=164,y=0,w=500,h=36}).topInBar)
    end
    -- Desktop and tablet: the roomier one-row header (64, was 104), in the HUD.
    for _,v in ipairs({{1280,720,false},{1920,1080,false},{1024,768,true},{768,1024,true}}) do
        for _,bar in ipairs({false,{x=164,y=0,w=v[1]-300,h=58}}) do
            local p=L.plan(v[1],v[2],v[3],bar or nil)
            assert(not p.slim and not p.topInBar and p.top.h==L.HeaderHeight and p.top.h<104*.65 and p.top.w<=500 and p.top.y==6)
        end
    end
    local mid=L.header(false)
    assert(not mid.slim and mid.captionY+mid.captionH<=mid.numberY and mid.numberY+mid.numberH<=mid.meterY and mid.stageY+mid.stageH<=mid.meterY)
    assert(mid.timerY+mid.timerH<=mid.stageY and mid.meterY+mid.meterH<=L.HeaderHeight and mid.numberSize>mid.timerSize)
    local header=L.header(true)
    assert(header.slim and header.captionY+header.captionH<=header.numberY and header.numberY+header.numberH<=header.meterY)
    assert(header.stageY+header.stageH<=header.meterY and header.meterY+header.meterH<=L.SlimHeight and header.timerY+header.timerH<=header.stageY)
    print("ORB_SLIM_HEADER_PASS")
end

-- Locker celebration previews: every celebration replays its podium effect,
-- stays inside the preview frame and within the preview's part pools.
do
    local Career=require("../src/shared/Career")
    local C=require("../src/shared/CelebrationPreview")
    local base=#C.events("burst")
    for _,item in ipairs(Career.Celebrations) do
        local events=C.events(item.id)
        if item.id~="burst" then assert(#events>base,"celebration "..item.id.." has no own effect") end
        local most={ball=0,ring=0}
        local seen=0
        for i=0,math.floor(C.Period*100) do
            local count={ball=0,ring=0}
            for _,s in ipairs(C.sample(events,i/100)) do
                count[s.kind]+=1; seen+=1
                assert(math.abs(s.pos[1])<=5.5 and math.abs(s.pos[3])<=5.5 and s.pos[2]>=0 and s.pos[2]<=6.5,"preview spark outside frame: "..item.id)
                assert(s.transparency>=0 and s.transparency<=1 and s.size>0 and s.size<=10)
            end
            most.ball=math.max(most.ball,count.ball); most.ring=math.max(most.ring,count.ring)
        end
        assert(seen>0 and most.ball<=C.Balls and most.ring<=C.Rings,item.id.." exceeds preview pools")
        assert(#C.sample(events,C.Period-.01)==0,"celebration must finish before the loop restarts: "..item.id)
    end
    assert(C.lift(0)==0 and C.lift(1)==1 and C.lift(C.Period-.01)==0 and C.lift(.55)==1)
    print("ORB_CELEBRATION_PREVIEW_PASS")
end

-- Fast first round: only a queue made up entirely of new players skips the
-- ballot. Mixed, returning, still-loading and failed-read queues all vote.
do
    local Q=require("../src/shared/QueueRules")
    local Rules=require("../src/shared/Rules")
    local function player(rounds,extra)
        local st={loaded=true,present=true,committed=P.normalize({rounds=rounds})}; Q.fresh(st)
        for k,v in pairs(extra or {}) do st[k]=v end
        return st
    end
    local new,back=player(0),player(3)
    assert(not Q.firstRound({}) and Q.firstRound({new}) and Q.firstRound({player(0),player(0),player(0)}))
    assert(not Q.firstRound({back}) and not Q.firstRound({new,back}) and not Q.firstRound({back,player(0),player(0)}))
    -- One finished round this session is enough, before the save lands.
    assert(not Q.firstRound({player(0,{finishedMatch=true})}))
    -- Sitting out: a veteran in the lobby doesn't hold up the new players.
    assert(Q.firstRound({new,player(9,{queued=false})}) and not Q.firstRound({player(0,{queued=false})}))
    -- Unknown is not new: a career still loading, or one that failed to load.
    assert(not Q.firstRound({new,player(0,{loaded=false})}) and not Q.firstRound({player(0,{loadError=true})}))
    -- Someone behind a loading screen or in the shop neither starts nor blocks.
    assert(not Q.firstRound({player(0,{present=false})}) and Q.firstRound({new,player(0,{present=false})}))
    assert(not Q.firstRound({player(0,{browsing=true})}) and Q.firstRound({new,player(0,{browsing=true})}))
    assert(not Q.firstRound({new,player(4,{present=false})}))
    -- The match loop waits for a queued player who is here with a settled read.
    assert(Q.waiting(new) and Q.waiting(back) and Q.waiting(player(0,{loadError=true})))
    assert(not Q.waiting(player(0,{present=false})) and not Q.waiting(player(0,{loaded=false})) and not Q.waiting(player(0,{queued=false})))
    assert(Q.ready(new) and not Q.ready(player(0,{present=false})))
    assert(table.find(Rules.Maps,Rules.FirstArena) and Rules.CountdownSeconds==3)
    -- Worst case after someone else's round: the breather, then the countdown.
    assert(Rules.VoteBreather==3 and Rules.VoteBreather+Rules.CountdownSeconds<8)
    print("ORB_FAST_FIRST_ROUND_PASS")
end

-- Badges: exact conditions, arena history saved compatibly, awards that can
-- fail without reaching the match.
do
    local B=require("../src/server/BadgeAwards")
    local Rules=require("../src/shared/Rules")
    local S=require("../src/shared/RoundScoring")
    local function has(keys,...)
        local want={...}
        assert(#keys==#want,"unexpected badges: "..table.concat(keys,","))
        for _,key in ipairs(want) do assert(table.find(keys,key),"missing badge "..key) end
    end
    has(B.deposit(0,false,50)); has(B.deposit(5,false,50),"first_bank")
    has(B.deposit(7,true,58),"first_bank","hot_bank")
    has(B.deposit(5,false,1.01),"first_bank"); has(B.deposit(5,false,1),"first_bank","last_second")
    has(B.deposit(5,false,.01),"first_bank","last_second"); has(B.deposit(5,false,0))
    -- Through the real scoring gate, on the same clock it uses.
    local function bank(t,target)
        local s=Rules.new(); s.carry=4
        local amount,_,_,_,hot=S.depositAt("solo",s,1,nil,0,0,"PLAYING",t,90,target)
        return B.deposit(amount,hot,90-t)
    end
    has(bank(40,"primary"),"first_bank"); has(bank(15,"primary"),"first_bank","hot_bank"); has(bank(15,"relay"),"first_bank")
    has(bank(89.2,"primary"),"first_bank","last_second"); has(bank(88.9,"primary"),"first_bank"); has(bank(90,"primary"))
    -- Arena history.
    assert(next(P.normalize(nil).arenas)==nil and next(P.normalize({version=6,rounds=40,wins=9}).arenas)==nil)
    local dirty=P.normalize({arenas={stadium=true,sky=1,moon=true}})
    assert(dirty.arenas.stadium and not dirty.arenas.sky and not dirty.arenas.moon)
    local career=P.normalize({version=6,rounds=7,points=500})
    for i,id in ipairs(Rules.Maps) do
        has(B.finish(false,career))
        local score=Rules.new(); score.bank=3
        local entry={kind="round",id="arena-"..i,score=score,won=false,day=1,week=1,mode="solo",map=id}
        career=P.applyOperation(career,entry)
        assert(career.arenas[id] and P.normalize(career).arenas[id])
        career=P.applyOperation(career,entry)
    end
    assert(career.rounds==13 and career.points==518)
    has(B.finish(false,career),"all_arenas"); has(B.finish(true,career),"first_win","all_arenas")
    has(B.finish(true,P.normalize(nil)),"first_win"); has(B.finish(false,P.normalize(nil)))
    -- Rounds recorded without an arena (older servers) still apply.
    assert(next(P.applyOperation(nil,{kind="round",id="old",score=Rules.new(),won=false,mode="solo"}).arenas)==nil)
    -- Awards.
    assert(#B.List==5)
    local list={{key="a",id=11},{key="none",id=0}}
    local calls,waits,reports,down={},{},0,false
    local queue=B.new(list,function(user,id) table.insert(calls,user..":"..id); if down then error("offline") end; return false end,
        function(fn) fn() end,function(n) table.insert(waits,n) end,function() reports+=1 end)
    local st={}
    assert(not queue.earn(st,7,"none") and not queue.earn(st,7,"unknown") and #calls==0 and st.badges==nil)
    assert(queue.earn(st,7,"a") and calls[1]=="7:11" and not queue.earn(st,7,"a") and #calls==1)
    down=true
    local other={}
    assert(queue.earn(other,8,"a") and #calls==1+B.Attempts and #waits==B.Attempts-1 and reports==1)
    down=false
    assert(queue.earn(other,8,"a") and #calls==2+B.Attempts and not queue.earn(other,8,"a"))
    -- A request still in flight is not repeated, and earning never waits on it.
    local held={}
    local slow=B.new(list,function() end,function(fn) table.insert(held,fn) end,function() end,function() end)
    local mid={}
    assert(slow.earn(mid,9,"a") and not slow.earn(mid,9,"a") and #held==1)
    -- Every live badge has its own real ID, small enough to be exact in Luau.
    local seen={}
    for _,badge in ipairs(B.List) do
        assert(badge.id>0 and badge.id<2^53 and badge.id%1==0 and not seen[badge.id],"bad badge ID "..badge.key)
        seen[badge.id]=true
    end
    assert(#B.List==5)
    print("ORB_BADGE_RULES_PASS")
end

-- Jump in: a late arrival takes a robot's seat. One robot, one player, no
-- points moved to the newcomer and none lost or copied in any mode.
do
    local Roster=require("../src/shared/RoundRoster")
    local Rules=require("../src/shared/Rules")
    local Modes=require("../src/shared/Modes")
    local Arcade=require("../src/shared/Arcade")
    local Scoring=require("../src/shared/RoundScoring")
    local Registry=require("../src/shared/ModeRegistry")
    local function match(mode)
        local m={scores={},seats={},teams={},departed={cyan=0,gold=0},bots={}}
        for seat,id in ipairs({101,-1,-2,-3,-4,-5}) do
            local s=Rules.new(); s.bank=id>0 and 40 or 10-id*7; s.fullHauls=id>0 and 2 or -id; s.carry=5; s.collected=30
            m.scores[id]=s; m.seats[id]=seat; if id<0 then m.bots[id]={} end
            if Registry.get(mode).teamPlay then m.teams[id]=Modes.team(seat) end
        end
        function m.take(id,left,phase)
            return Roster.takeOver(m.scores,m.seats,m.teams,m.departed,m.bots,id,phase or "PLAYING",left or 60,function(s) return Arcade.objective(mode,s) end)
        end
        function m.count() local n=0; for _ in pairs(m.scores) do n+=1 end; return n end
        return m
    end
    for _,mode in ipairs(Arcade.ModeOrder) do
        local m=match(mode); local team=Registry.get(mode).teamPlay
        local before=team and Modes.totals(m.scores,m.teams,m.departed)
        local human=table.clone(m.scores[101]); local others={}
        for id,s in pairs(m.scores) do others[id]=s.bank end
        local robot=m.take(202)
        assert(robot and robot<0 and not m.scores[robot] and not m.bots[robot] and not m.seats[robot] and not m.teams[robot])
        local s=m.scores[202]
        assert(s.bank==0 and s.carry==0 and s.collected==0 and s.fullHauls==0 and Rules.capacity(s)==Rules.Capacity and s.late==true)
        assert(m.count()==6 and m.scores[101].bank==human.bank and m.scores[101].carry==human.carry)
        for id,bank in pairs(others) do if id~=robot then assert(m.scores[id].bank==bank) end end
        if team then
            local after=Modes.totals(m.scores,m.teams,m.departed)
            assert(after.cyan==before.cyan and after.gold==before.gold,"team total moved in "..mode)
            -- One human on cyan already, so the newcomer evens up gold.
            assert(m.teams[101]~=m.teams[202])
        else
            assert(robot==-1 and m.departed.cyan==0 and m.departed.gold==0) -- lowest score goes first
        end
        -- Same seat, seats still unique.
        local used={}; for _,seat in pairs(m.seats) do assert(not used[seat]); used[seat]=true end; assert(#used==6)
        -- Two players asking at once get different robots; asking twice does nothing.
        local second=m.take(303); assert(second and second~=robot and m.count()==6 and not m.take(202) and not m.take(101))
        assert(m.take(304) and m.take(305) and m.take(306) and next(m.bots)==nil)
        assert(not m.take(307) and not m.scores[307] and m.count()==6)
        if team then local last=Modes.totals(m.scores,m.teams,m.departed); assert(last.cyan==before.cyan and last.gold==before.gold) end
    end
    -- Exactly one robot left, two players: the second gets nothing.
    local m=match("solo"); for id in pairs(m.bots) do if id~=-3 then m.bots[id]=nil; m.scores[id]=nil; m.seats[id]=nil end end
    assert(m.take(1)==-3 and m.take(2)==nil and m.scores[2]==nil and m.seats[2]==nil)
    -- The end of the round, and every phase that is not play.
    m=match("solo")
    assert(not m.take(1,19.99) and not m.take(1,0) and not m.take(1,-1) and m.count()==6 and not m.scores[1])
    for _,phase in ipairs({"WAITING","INTERMISSION","COUNTDOWN","RESULTS"}) do assert(not m.take(1,60,phase)) end
    assert(m.take(1,20) and Roster.canTakeOver("PLAYING",20,false,m.bots) and not Roster.canTakeOver("PLAYING",20,true,m.bots) and not Roster.canTakeOver("PLAYING",60,false,{}))
    -- A reconnecting player's seat is not on offer, and late survives a drop-out.
    m=match("solo"); local receipts={}
    Roster.leave(m.scores,m.seats,m.teams,m.departed,receipts,101,3,"PLAYING",10,{spawn=1})
    for id=1,5 do assert(m.take(id) and m.seats[id]~=1) end
    assert(not m.take(6))
    local back=Roster.rejoin(m.scores,m.seats,m.teams,m.departed,receipts,101,3,"PLAYING",20,true)
    assert(back and m.seats[101]==1 and m.scores[101].bank==40 and not m.scores[101].late)
    m.scores[2].bank=9
    Roster.leave(m.scores,m.seats,m.teams,m.departed,receipts,2,3,"PLAYING",30,{spawn=1})
    assert(Roster.rejoin(m.scores,m.seats,m.teams,m.departed,receipts,2,3,"PLAYING",31,true) and m.scores[2].late and m.scores[2].bank==9)
    -- Points only: XP points, orbs, deposits, seasons and those goals count.
    -- No round, win, best, leaderboard score, match goal or arena.
    local C=require("../src/shared/Career")
    local score=Rules.new(); score.bank=33; score.collected=20; score.deposits=4; score.largest=12; score.late=true
    for _,mode in ipairs(Arcade.ModeOrder) do
        local entry={kind="round",id="late-"..mode,score=score,won=true,late=true,day=5,week=2,season=8,mode=mode,map="sky"}
        local p=P.applyOperation(P.normalize({rounds=2,wins=1,best=20,soloBest=20,points=100}),entry)
        assert(p.points==133 and p.orbs==20 and p.deposits==4 and p.largest==12)
        assert(p.rounds==2 and p.wins==1 and p.best==20 and p.soloBest==20 and next(p.soloWeeks)==nil and next(p.arenas)==nil)
        assert(p.daily["5"].rounds==0 and p.daily["5"].points==33 and p.weekly["2"].orbs==20 and p.seasonPoints["8"]==33)
        assert(C.xp(p)-p.challengeXP-C.xp(P.normalize({rounds=2,wins=1,points=100}))==33,"a late round is worth its points only")
        assert(P.applyOperation(p,entry).points==133)
        entry=table.clone(entry); entry.late=nil; entry.id="full-"..mode
        local full=P.applyOperation(p,entry); assert(full.rounds==3 and full.wins==2 and full.best==33 and full.arenas.sky and full.daily["5"].rounds==1)
    end
    assert(Scoring and Rules.JumpInSeconds==20)
    print("ORB_JUMP_IN_PASS")
end
do -- Beat my score: Duo Comet for both friends, once each, decided by the server.
    local R=require("../src/server/ReferralReward"); local C=require("../src/shared/Career"); local Screen=require("../src/shared/ScreenComposition")
    assert(R.inviter({ReferredByPlayerId=42},7)==42)
    for _,bad in ipairs({{},{ReferredByPlayerId=0},{ReferredByPlayerId=-3},{ReferredByPlayerId=7},{ReferredByPlayerId="42"},{ReferredByPlayerId=1.5},{ReferredByPlayerId=0/0},{ReferredByPlayerId=math.huge}}) do assert(R.inviter(bad,7)==nil) end
    assert(R.inviter(nil,7)==nil and R.inviter(false,7)==nil)
    local empty=P.normalize(nil); assert(R.newcomer(empty) and not empty.duo)
    for _,raw in ipairs({{rounds=1},{points=3},{orbs=2},{duo=true}}) do assert(not R.newcomer(P.normalize(raw)),"returning players are not newcomers") end
    local function visit(raw,id) local p=P.normalize(raw); return {committed=p,loaded=true,loadError=false,newcomer=R.newcomer(p),invitedBy=id} end
    local st=visit(nil,42); assert(R.claim(st)==42 and R.claim(st)==nil,"one claim per newcomer")
    st.invitedBy=43; assert(R.claim(st)==nil,"join data read again cannot pay twice")
    assert(R.claim(visit(nil,nil))==nil and R.claim(visit({rounds=1},42))==nil and R.claim(visit({duo=true},42))==nil)
    st=visit(nil,42); st.loaded=false; assert(R.claim(st)==nil); st.loaded=true; assert(R.claim(st)==42,"waits for the career to load")
    st=visit(nil,42); st.loadError=true; assert(R.claim(st)==nil,"a failed load is never treated as new")
    -- Saved once, changes nothing else, and survives saving and loading.
    local before=P.normalize({rounds=9,wins=2,points=400,trail="ember",receipts={"a"}})
    local after=P.applyOperation(before,R.Entry); local again=P.applyOperation(after,R.Entry)
    assert(after.duo and again.duo and C.xp(after)==C.xp(before) and after.trail=="ember" and #again.receipts==1)
    assert(P.normalize(after).duo==true and P.normalize({duo="yes"}).duo==nil and P.public(after).duo==true and P.public(before).duo==false)
    local round={kind="round",id="r1",score=require("../src/shared/Rules").new(),won=false,mode="solo",map="sky"}
    assert(P.applyOperation(after,round).duo==true)
    -- Looks only: it can be worn only once earned, and no pass or level grants it.
    local equip={kind="equip",id="e1",slot="trail",item="duo"}
    assert(P.applyOperation(before,equip).trail=="ember" and P.applyOperation(after,equip).trail=="duo")
    assert(P.normalize({trail="duo"}).trail=="classic" and P.normalize({trail="duo",duo=true}).trail=="duo")
    local item=C.item("trail","duo"); assert(item.referral and not item.level and not item.premium and C.offerFor("trail","duo")==nil)
    assert(not C.canEquip(P.normalize({points=1e8}),"trail","duo"))
    for _,offer in ipairs(C.Offers) do for _,pair in ipairs(offer.items) do assert(pair[2]~="duo") end end
    -- An absent inviter goes through the normal save queue against their own record.
    local absent=R.absent(42,P.normalize(nil)); assert(absent.id==42 and absent.loaded and #absent.pending==1 and absent.pending[1]~=R.Entry)
    assert(P.applyOperation({rounds=30,points=5000},absent.pending[1]).points==5000)
    assert(Screen.inviteLabel(true,false)=="Invite" and Screen.inviteLabel(false,true)=="Invite friends" and Screen.inviteLabel(false,false)=="Invite • Get Duo Comet")
    print("ORB_DUO_COMET_PASS")
end
