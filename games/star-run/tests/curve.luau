-- The solo campaign must climb steadily: no first-boss wall, no solved game after one win.
local Run=require("../src/shared/Run")
local Curve=Run.Curve
local Checkpoint=require("../src/shared/Checkpoint")
local Sim=require("./career_sim")
local function solo(seed,hangar)
    local s=Run.new(seed or 77,hangar or {},"vanguard","rookie",nil,"standard",true)
    assert(Run.enableExpeditions(s) and Run.configureCurve(s));return s
end
-- Every sector asks for more than the one before it.
for i=2,4 do
    local a,b=Curve.Sectors[i-1],Curve.Sectors[i]
    assert(b.health>a.health and b.damage>a.damage and b.bossHp>a.bossHp)
end
local s=solo()
assert(s.curve==1 and s.draftFlow=="balanced" and Run.stage(s).bossHp==Curve.Sectors[1].bossHp and Run.snapshot(s).curve==1)
assert(not Run.configureCurve(s),"curve applies once")
-- Standardized and existing flights keep their original tables.
local original=Run.Campaign.Worlds[1]
local daily=Run.newDaily("2026-12-22");assert(not Run.configureCurve(daily) and Run.stage(daily).bossHp==original.bossHp)
local training=Run.newFirstFlight(5,true);assert(not Run.configureCurve(training) and training.draftFlow==nil)
local convoy=Run.new(9,{},"vanguard","rookie",nil,"standard",true)
assert(Run.configureConvoy(convoy,{{id=1,shipId="vanguard",pilotId="rookie"},{id=2,shipId="vanguard",pilotId="rookie"}}) and not Run.configureCurve(convoy))
local old=Run.new(77,{},"vanguard","rookie",nil,"standard",true);Run.step(old,.1)
assert(not Run.configureCurve(old) and Run.stage(old).damage==original.damage,"never rewrite a flight in progress")
old=Checkpoint.decode(Checkpoint.encode(old));assert(old.curve==nil and Run.stage(old).bossHp==original.bossHp)
-- Suspend and resume keeps the curve; a mismatched version is rejected.
for _=1,60 do if s.phase=="combat" then Run.step(s,.1) end end
local back=Checkpoint.decode(Checkpoint.encode(s));assert(back.curve==1 and Run.stage(back).damage==Curve.Sectors[1].damage)
s.curve=99;assert(not pcall(Checkpoint.decode,Checkpoint.encode(s)));s.curve=1
-- The busier opening is for new solo flights only, survives a save, and its extra wings never pay.
local Opening=Run.Opening
assert(back.opening==Opening.Version and daily.opening==nil and training.opening==nil and convoy.opening==nil and old.opening==nil)
assert(Opening.waves(old)==Opening.Original and Opening.boost(old)==0 and Opening.boost(solo())==Opening.Boost.time)
local busy=solo(5);busy.weaponRanks={}
for _=1,23 do Run.step(busy,.1) end
local extras=0
for _,e in ipairs(busy.enemies) do if e.noReward then extras+=1;e.hp=0 end end
local kills,xp=busy.kills,busy.earnedXP
Run.step(busy,.1);assert(extras>=3 and busy.kills==kills and busy.earnedXP==xp,"extra wings give no kills or XP")
-- Difficulty settings still stack on top, and Endless continues upward from the last sector.
local hard=solo();hard.difficulty="hard";assert(Run.stage(hard).bossHp>Run.stage(solo()).bossHp)
local deep=solo();deep.mode="endless";deep.endlessDepth=1;assert(Run.stage(deep).bossHp>Curve.Sectors[4].bossHp)
-- Whole careers with human mistakes. Bounds are wide: they catch a wall or a void, not noise.
local runs=24
local band={{1,2},{3,5},{6,10},{11,16},{17,24}}
local depth,count,wins={0,0,0,0,0},{0,0,0,0,0},{0,0,0,0,0}
local reached,paid,paidWin,winners,progress,total=0,0,0,0,0,0
local careers=10
for i=1,careers do
    local previous
    Sim.career("typical",i,runs,function(r)
        if r.run==1 and r.depth>=.6 then reached+=1 end
        if r.run<=3 then paid+=r.cores/(3*careers) end
        if r.win then winners+=1;paidWin+=r.cores end
        if previous then total+=1;if previous.record or r.bought>0 then progress+=1 end end
        previous=r
        for b,v in ipairs(band) do if r.run>=v[1] and r.run<=v[2] then depth[b]+=r.depth;count[b]+=1;wins[b]+=r.win and 1 or 0 end end
    end)
end
for b in ipairs(band) do depth[b]/=count[b];wins[b]/=count[b] end
print(string.format("CURVE depth %.2f %.2f %.2f %.2f %.2f  wins %.2f %.2f %.2f %.2f %.2f  boss on run 1 %d/%d  early pay %.0f  win pay %.0f  progress %d/%d",depth[1],depth[2],depth[3],depth[4],depth[5],wins[1],wins[2],wins[3],wins[4],wins[5],reached,careers,paid,paidWin/math.max(1,winners),progress,total))
for b=2,#band do assert(depth[b]>depth[b-1] and depth[b]-depth[b-1]<1.2,"difficulty slope broke between run bands "..(b-1).." and "..b) end
assert(reached>=careers*.5,"first run should usually reach the first boss")
assert(wins[1]<=.1 and wins[3]<.35 and wins[5]>.35 and wins[5]<.98,"wins should arrive gradually")
assert(progress>=total*.95,"every run should earn an upgrade or a new best")
-- A newcomer who never presses an ability should still see most of sector 1.
local cast=Run.cast;Run.cast=function() return false end
local times={}
for i=1,24 do table.insert(times,Sim.play(solo(i*7919+3),.15,i).seconds) end
Run.cast=cast;table.sort(times)
print(string.format("CURVE hands-off pilot lasts %.0f / %.0f / %.0f s",times[3],times[12],times[22]))
assert(times[12]>=44,"sector 1 overwhelms a pilot who never presses an ability")
return true
