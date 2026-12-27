-- Daily streak, looks bought with Cores, ship mastery, packs and the kill count.
local Run=require("../src/shared/Run")
local Profile=require("../src/shared/Profile")
local Checkpoint=require("../src/shared/Checkpoint")
local Packs=require("../src/shared/CosmeticProduct")
local Modes=Run.Modes
local Campaign=Run.Campaign
local C=Profile.Career
local I=C.Identity
-- Day numbers step by one across months, years and leap days.
local t=1577880000 -- 2020-01-01 12:00
local previous
for i=0,3700 do
    local day=os.date("!%Y-%m-%d",t+i*86400)
    local n=Modes.dayNumber(day)
    assert(Modes.validDay(day) and (not previous or n==previous+1),day)
    previous=n
end
-- Daily streak: pays more each day in a row, once a day, and restarts after a missed day.
local function row(id,day,ship,world)
    return {id=id,day=day or "",date="2026-12-01",ship=ship or "vanguard",pilot="rookie",difficulty="normal",mode="campaign",world=world or 0,kills=10,score=50,cores=10,weapons={},abilities={}}
end
local function finish(p,id,day,world) return assert(Profile.apply(p,"dailyReward",id,{cores=10,record=row(id,day,"vanguard",world)})) end
local p=Profile.clean({firstFlightSeen=true,stats={finishedRuns=1}})
local expected=0
for i=1,9 do
    local day=string.format("2026-12-%02d",24+i);if i>7 then day=string.format("2027-01-%02d",i-7) end
    assert(C.streak(p,day)==i-1,"yesterday's streak still stands")
    local before=p.cores
    p=finish(p,"d"..i,day)
    local bonus=({25,50,75,100,150,200,300,300,300})[i]
    assert(p.cores-before==10+bonus and p.history[1].cores==10+bonus and C.streakCores(i)==bonus)
    assert(C.streak(p,day)==i and p.stats.bestStreak==i)
    local paid=p.cores
    assert(finish(p,"d"..i,day).cores==paid,"same result settled twice")
    p=finish(p,"again"..i,day);assert(p.cores==paid and C.streak(p,day)==i,"second Daily of the day pays nothing")
    assert(C.styleOwned(p,"streak",nil,"vanguard")==(i>=7))
end
assert(C.streak(p,"2027-01-04")==0,"missed a day")
local before=p.cores
p=finish(p,"back","2027-01-04");assert(p.cores-before==35 and C.streak(p,"2027-01-04")==1 and p.stats.bestStreak==9)
p=Profile.clean(p);assert(p.stats.bestStreak==9 and C.streak(p,"2027-01-05")==1 and C.styleOwned(p,"streak"))
assert(C.streakCores(0)==0)
-- Forged streaks are ignored because the streak is worked out from saved results.
assert(Profile.clean({stats={bestStreak=99,finishedRuns=1}}).stats.bestStreak==0)
-- Every look is well formed, reachable by exactly one rule, and has words for how to get it.
local seen={}
for _,id in ipairs(C.StyleOrder) do assert(C.Styles[id] and not seen[id],id);seen[id]=true end
local rules={"pack","cores","mastery","masters","stat","daily","coop","referral"}
local packed,sold={},0
local function check(key,spec)
    local found,slot,id=C.look(key);assert(found==spec,key)
    local n=0;for _,r in ipairs(rules) do if spec[r] then n+=1 end end
    if spec.mastery then assert(spec.target) end
    assert(n<=1,key.." has two ways to unlock")
    assert((n==0)==(I.requirement(spec)==""),key)
    assert(#spec.name<=22,key)
    if spec.pack then assert(Packs.Packs[spec.pack]);packed[spec.pack]=(packed[spec.pack] or 0)+1 end
    if spec.cores then sold+=1;assert(spec.cores>=300 and spec.cores<=5000 and spec.cores%1==0) end
    return slot,id
end
for id,spec in pairs(C.Styles) do assert(seen[id],id.." missing from StyleOrder");check("style:"..id,spec) end
for slot,list in pairs(I.Catalog) do
    local ids={}
    for _,spec in ipairs(list) do assert(not ids[spec.id]);ids[spec.id]=true;check(slot..":"..spec.id,spec) end
end
assert(packed.collection==15 and packed.cosmic==11 and packed.supporter==4 and sold==12)
assert(not C.look("style:nope") and not C.look("nope:none") and not C.look(5) and not C.look("style"))
for i,id in ipairs(I.Ships) do assert(id==Campaign.ShipOrder[i]) end
assert(#I.Ships==#Campaign.ShipOrder)
-- Packs: each unlocks its own looks, and the Supporter Pack unlocks all of them.
local new=Profile.clean(nil)
assert(C.styleOwned(new,"royal",{collection=true}) and not C.styleOwned(new,"nebula",{collection=true}))
assert(C.styleOwned(new,"nebula",{cosmic=true}) and not C.styleOwned(new,"royal",{cosmic=true}) and not C.styleOwned(new,"supernova",{cosmic=true,collection=true}))
for _,id in ipairs({"royal","nebula","supernova"}) do assert(C.styleOwned(new,id,{supporter=true}) and not C.styleOwned(new,id,{}) and not C.styleOwned(new,id,nil)) end
assert(I.owned(new,"title","supporter",{supporter=true}) and not I.owned(new,"title","supporter",{collection=true}))
assert(not Packs.owns({nonsense=true},"nonsense") and not Packs.owns({supporter=true},"nonsense"))
assert(Packs.fromPass(2108293053)=="collection" and not Packs.fromPass(0) and not Packs.fromPass(1))
-- A pack never unlocks something earned or bought with Cores.
for _,id in ipairs({"streak","master","cobalt","midnight"}) do assert(not C.styleOwned(new,id,true,"vanguard")) end
-- Buying with Cores: right price, once, puts it on, and survives a reload.
local rich=Profile.clean({cores=1000,firstFlightSeen=true})
assert(not Profile.apply(rich,"style","x",{ship="vanguard",style="cobalt"}))
local paid=assert(Profile.apply(rich,"lookPurchase","b1",{key="style:cobalt",ship="vanguard"}))
assert(paid.cores==700 and paid.looks["style:cobalt"] and paid.styles.vanguard=="cobalt")
assert(Profile.apply(paid,"lookPurchase","b1",{key="style:cobalt",ship="vanguard"}).cores==700,"retry charges once")
assert(not Profile.apply(paid,"lookPurchase","b2",{key="style:cobalt",ship="vanguard"}),"already owned")
for _,value in ipairs({{key="style:chrome",ship="vanguard"},{key="style:rally",ship="lancer"},{key="style:rally"},{key="style:royal",ship="vanguard"},{key="style:sunburst",ship="vanguard"},{key="title:supporter"},{key=7},{}}) do
    assert(not Profile.apply(paid,"lookPurchase","bad",value))
end
assert(not Profile.apply(paid,"lookPurchase","bad","style:rally"))
paid=assert(Profile.apply(paid,"lookPurchase","b3",{key="uniform:crimson"}))
paid=Profile.clean(paid)
assert(paid.cores==200 and paid.identity.uniform=="crimson" and I.effective(paid,nil).uniform=="crimson" and C.styleOwned(paid,"cobalt"))
local forged=Profile.clean({looks={["style:royal"]=true,["style:cobalt"]="yes",["style:chrome"]=true,junk=true,[3]=true}})
assert(next(forged.looks)=="style:chrome" and next(forged.looks,"style:chrome")==nil)
-- Ship mastery: counted per ship, once per run.
local m=Profile.clean({firstFlightSeen=true})
local function run(p,id,ship,world)
    return assert(Profile.apply(p,"reward",id,{cores=5,maxWorld=world,maxPrevented=0,maxSeeker=0,maxArc=0,swarm=0,kills=10,destroyed=26,beamsCancelled=0,record=row(id,nil,ship,world)}))
end
m=run(m,"r1","vanguard",3);m=run(m,"r1","vanguard",3)
assert(I.mastery(m,"vanguard").worlds==3 and I.mastery(m,"kestrel").worlds==0 and m.stats.totalKills==26)
assert(not C.styleOwned(m,"veteran",nil,"vanguard"))
m=run(m,"r2","vanguard",2);assert(C.styleOwned(m,"veteran",nil,"vanguard") and not C.styleOwned(m,"veteran",nil,"kestrel") and not C.styleOwned(m,"veteran"))
assert(I.requirement(C.Styles.master,m,"vanguard")=="Clear 25 Worlds with this ship. (5/25)")
for i=1,5 do m=run(m,"w"..i,"vanguard",4) end
assert(I.mastery(m,"vanguard").worlds==25 and I.mastery(m,"vanguard").wins==5 and I.mastered(m)==1)
assert(C.styleOwned(m,"master",nil,"vanguard") and C.styleOwned(m,"champion",nil,"vanguard") and I.owned(m,"title","master") and not I.owned(m,"title","fleet"))
assert(Profile.apply(m,"style","s",{ship="vanguard",style="master"}).styles.vanguard=="master")
m=Profile.clean(m);assert(I.mastery(m,"vanguard").worlds==25)
-- Saves from before mastery start from the runs still in their history.
local old=Profile.clean({history=m.history});assert(I.mastery(old,"vanguard").worlds==25)
assert(I.mastery(Profile.clean({history=m.history,mastery={vanguard={worlds=-4,wins=1},ghost={worlds=9}}}),"vanguard").worlds==0)
-- The kill count includes every ship destroyed. Scoring still uses its own count.
local s=Run.new(77,{},"vanguard","rookie",nil,"standard",true)
assert(Run.configureCurve(s))
local steps=0
while s.phase=="combat" and steps<900 or s.phase=="draft" do if s.phase=="draft" then assert(Run.choose(s,s.offers[1])) else Run.step(s,.1);steps+=1 end end
local snap=Run.snapshot(s)
assert(snap.destroyed==s.destroyed and s.destroyed>s.kills and s.kills>0)
assert(Checkpoint.restore((Checkpoint.pack("k",1,s,0))).destroyed==s.destroyed)
print(string.format("Looks: streak ladder, %d Core looks, 3 packs, ship mastery and full kill count (%d destroyed, %d scoring) passed",sold,s.destroyed,s.kills))
return true
