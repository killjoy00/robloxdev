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
assert(R.mapVote({},"stadium")=="sky" and R.mapVote({},"temple")=="stadium")
assert(R.mapVote({[1]="stadium",[2]="temple"},"stadium")=="temple")
local legacy=P.normalize(25)
assert(legacy.best==25 and legacy.rounds==0 and legacy.version==2)
local p=P.apply(25,"round-1",s,true)
assert(p.best==25 and p.rounds==1 and p.wins==1 and p.points==12 and p.orbs==5 and p.deposits==1 and p.largest==12)
local dup=P.apply(p,"round-1",s,true)
assert(dup.rounds==1 and dup.points==12 and dup.wins==1)
local second=P.apply(dup,"round-2",t,false)
assert(second.rounds==2 and second.wins==1 and second.points==24 and second.best==25)
local better=R.new(); better.bank=31; better.largest=12
assert(P.apply(second,"round-3",better,false).best==31)
assert(P.normalize({best=-3,wins="x",rounds=2.9}).best==0)
assert(P.normalize({best=-3,wins="x",rounds=2.9}).rounds==2)
assert(P.public(second).receipts==nil)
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
assert(M.supply(6)==60 and M.supply(20)==76)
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
for _,v in ipairs({{320,568,true},{360,640,true},{390,780,true},{568,280,true},{640,320,true},{844,350,true},{768,1024,true},{1280,720,false},{1920,1080,false}}) do
    local w,h,touch=v[1],v[2],v[3]; local layout=L.plan(w,h,touch)
    for key,value in pairs(layout) do
        if type(value)=="table" then assert(L.fits(value,w,h),key.." outside "..w.."x"..h) end
    end
    for _,key in ipairs({"mute","careerButton","scoreButton","dash"}) do
        local rect=layout[key]; assert(rect.w>=44 and rect.h>=44,key.." below touch minimum")
    end
    assert(not L.overlap(layout.top,layout.mute))
    assert(not L.overlap(layout.top,layout.result))
    assert(not L.overlap(layout.mute,layout.careerButton))
    assert(not L.overlap(layout.mute,layout.scoreButton))
    assert(not L.overlap(layout.top,layout.dash))
    assert(not L.overlap(layout.top,layout.guide))
    assert(not L.overlap(layout.dash,layout.guide))
    if layout.guideInLobby then assert(not L.overlap(layout.vote,layout.guide)) end
end
print("ORB_MATCH_AND_VIEWPORT_PASS")
require("./balance-sim").report()
