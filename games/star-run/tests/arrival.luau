-- Who goes straight into First Flight, who doesn't, and the prompts that show once.
local A=require("../src/shared/Arrival")
local J=require("../src/shared/JoinSource")
local Run=require("../src/shared/Run")
local Profile=require("../src/shared/Profile")
local FlightStore=require("../src/shared/FlightStore")
local Checkpoint=require("../src/shared/Checkpoint")
local Layout=require("../src/shared/StarportLayout")
local Career=require("../src/shared/Career")
local Modes=require("../src/shared/FlightModes")
local Metrics=require("../src/shared/FlightMetrics")
local RunCard=require("../src/shared/RunCard")
local function session(change)
    local s={profile=Profile.clean(nil),joinedAt=0,ready=true,present=true}
    for k,v in pairs(change or {}) do s[k]=v end
    return s
end
-- A new pilot launches once the save, the device and the link wait are all done.
do
    local s=session({loading=true,ready=false,present=false})
    assert(A.step(s,5)==nil and not s.arrived)
    s.loading=false;assert(A.waiting(s) and A.step(s,5)==nil,"launched before the client was listening")
    s.ready=true;assert(A.step(s,5)==nil,"launched behind a loading screen or an ad")
    s.present=true;assert(A.step(s,1)==nil,"didn't wait for a Convoy invite")
    assert(A.step(s,A.LinkWait)=="fight" and s.arrived and not A.waiting(s))
    -- A marketing link has already said where they came from, so there's no wait.
    assert(A.step(session({source="yt_trailer"}),.1)=="fight")
    -- A device that never reports in still gets to play.
    local quiet=session({present=false});assert(A.step(quiet,A.PresentLimit-1)==nil and A.step(quiet,A.PresentLimit)=="fight")
    assert(Layout.launchIntent(session())=="firstFlight","the Starport button must match")
end
-- Everyone the brief leaves out gets the Starport, and is never launched later.
local flight=Run.newFirstFlight(5,true)
local saved=assert(FlightStore.save(FlightStore.claim(Profile.clean(nil),"a",0),"a",Checkpoint.pack("left",1,flight,0),true))
for name,s in pairs({
    returning=session({profile=Profile.clean({firstFlightSeen=true})}),
    veteran=session({profile=Profile.clean({stats={finishedRuns=1}})}),
    suspended=session({suspended=flight}),
    storedFlight=session({profile=saved}),
    failedLoad=session({loadFailed=true,practice=true}),
    unreadable=session({blocked=true}),
    invited=session({invited=true,source=A.ConvoyInvite}),
    rejoinedConvoy=session({run=Run.new(1,{},"vanguard","rookie",nil,"standard",true)}),
    leaving=session({closing=true}),
}) do
    assert(not A.waiting(s),name.." was held on the loading screen")
    assert(A.step(s,100)=="port",name.." was launched")
    s.profile=Profile.clean(nil);s.suspended=nil;s.run=nil;s.invited=false;s.loadFailed=nil;s.blocked=nil;s.closing=nil
    for now=101,140 do assert(A.step(s,now)==nil,name.." was launched later") end
end
-- Once per session: leaving the flight, however it ended, stays in the Starport.
do
    local s=session();assert(A.step(s,9)=="fight")
    s.run=flight;assert(A.step(s,10)==nil)
    s.run=nil;for now=11,60 do assert(A.step(s,now)==nil,"First Flight looped") end
end
-- Skipping marks First Flight as seen, so the next visit starts in the Starport.
do
    local p=assert(FlightStore.clearTraining(saved,"a","left",true))
    assert(p.firstFlightSeen and p.flight==nil and p.cores==0)
    assert(A.step(session({profile=Profile.clean(p)}),9)=="port")
    assert(Metrics.outcome(Metrics.clean(nil),"firstFlightSkip",nil,false)=="FirstFlightSkipped")
end
-- Leaving mid-flight: the saved flight waits on the button instead of relaunching.
do
    local s=session({profile=Profile.clean(saved),suspended=flight})
    assert(A.step(s,9)=="port" and Layout.launchIntent(s)=="resumeFlight")
end
-- Training saved on the old start panel continues without it.
do
    local old=Run.newFirstFlight(5,true);old.phase="guide"
    old=Checkpoint.decode(Checkpoint.encode(old))
    assert(old.phase=="guide" and old.guideBeat=="autopilot" and Run.guide(old,"continue") and old.phase=="combat")
end
-- Links: the Convoy invite survives cleaning, and nothing else counts as one.
assert(J.parse(A.ConvoyInvite)==A.ConvoyInvite and A.ConvoyInvite=="star-run-convoy-v1")
assert(J.parse("yt_trailer")=="yt_trailer" and J.parse("src=TikTok_1&x=2")=="tiktok_1" and J.parse('{"src":"yt_short"}')=="yt_short")
for _,none in ipairs({"","  "}) do assert(J.parse(none)==nil) end
assert(J.parse(nil)==nil and J.parse(5)==nil)
for _,odd in ipairs({"hello there!",string.rep("a",33),string.rep("b",400)}) do assert(J.parse(odd)=="other") end
-- One Convoy invite, after a first World 1 win and never for anyone who had one already.
local function reward(p,id,world,change)
    local s=Run.new(3,{},"vanguard","rookie",nil,"standard",true);s.stageClears=world;s.phase="ended";s.t=90
    local value={cores=5,destroyed=1,record=Career.summary(s,id,"2026-12-24")}
    for k in pairs({maxWorld=1,maxPrevented=1,maxSeeker=1,maxArc=1,swarm=1}) do value[k]=0 end
    value.maxWorld=world
    for k,v in pairs(change or {}) do value[k]=v end
    return assert(Profile.apply(p,"reward",id,value),"reward "..id.." was refused")
end
do
    local p=Profile.clean({firstFlightSeen=true});assert(p.convoyOffer==nil)
    p=reward(p,"lost",0);assert(p.convoyOffer==nil,"offered after a loss")
    p=reward(p,"won",1);assert(p.convoyOffer=="due" and Profile.clean(p).convoyOffer=="due")
    local s=session({profile=p,arrived=true});assert(A.offerConvoy(s))
    for _,busy in ipairs({"run","suspended","loading","busy","saving","blocked","closing","pendingPurchase","offered","invited","loadFailed"}) do
        s[busy]=true;assert(not A.offerConvoy(s),"offered during "..busy);s[busy]=nil
    end
    s.arrived=nil;assert(not A.offerConvoy(s))
    p=assert(Profile.apply(p,"convoyOffer","ask",true));assert(p.convoyOffer=="done")
    assert(Profile.apply(p,"convoyOffer","again",true)==nil,"offered twice")
    p=reward(p,"wonAgain",4);assert(p.convoyOffer=="done")
    s.arrived=true;s.profile=Profile.clean(p);assert(not A.offerConvoy(s),"offered again after rejoining")
    assert(Profile.apply(Profile.clean(nil),"convoyOffer","early",true)==nil)
end
assert(Profile.clean({stats={maxWorld=2}}).convoyOffer=="done" and Profile.clean({bestCoop=50}).convoyOffer=="done")
assert(Profile.clean({convoyOffer="junk"}).convoyOffer==nil)
-- The run card: right facts, and everything inside its edges on any screen.
do
    local s=Run.new(3,{},"vanguard","rookie",nil,"standard",true)
    s.t=754;s.world=3;s.stageClears=2;s.kills=100;s.weaponRanks.seeker=4;s.weaponRanks.arc=0
    assert(Run.snapshot(s).score==nil,"score is for finished runs")
    s.phase="ended";local r=Run.snapshot(s)
    assert(r.score==Modes.score(s))
    local card=RunCard.build(r)
    assert(card.ship=="vanguard" and card.title=="Vanguard" and card.stats[1][2]=="World 3" and card.stats[2][2]=="12:34")
    assert(card.stats[3][2]==RunCard.number(r.score) and RunCard.number(1234567)=="1,234,567" and RunCard.number(999)=="999" and RunCard.number(1000)=="1,000")
    local names={};for _,w in ipairs(card.weapons) do names[w.id]=w.detail end
    assert(names.pulse and names.seeker=="Rank 4" and not names.arc)
    local spec=Run.Arsenal.Evolutions.seeker[1];r.evolutions.seeker=spec.id
    for _,w in ipairs(RunCard.build(r).weapons) do if w.id=="seeker" then assert(w.detail==spec.name) end end
    r.mode="endless";r.endlessDepth=7;assert(RunCard.build(r).stats[1][2]=="Endless 7")
    r.mode="archive";assert(RunCard.build(r).stats[1][2]=="Silent Archive")
    r.mode="campaign";r.difficulty="veteran";assert(RunCard.build(r).title=="Vanguard · Veteran")
    r.dailyDay="2026-12-24";assert(RunCard.build(r).title=="Vanguard · Daily")
    assert(RunCard.build(r,true).title=="Vanguard · Simulator" and RunCard.time(3725)=="1:02:05")
    for width=230,840,10 do
        for count=0,4 do
            local m=RunCard.layout(width,count);local rects={m.ship,m.title}
            for _,b in ipairs(m.stats) do table.insert(rects,b) end
            for _,b in ipairs(m.weapons) do table.insert(rects,b) end
            for i,a in ipairs(rects) do
                assert(a.x>=0 and a.y>=0 and a.w>0 and a.x+a.w<=width and a.y+a.h<=m.h,"run card leaves its edges at "..width)
                for j=i+1,#rects do
                    local b=rects[j]
                    assert(a.x+a.w<=b.x or b.x+b.w<=a.x or a.y+a.h<=b.y or b.y+b.h<=a.y,"run card overlaps at "..width)
                end
            end
        end
    end
end
-- On a phone held sideways the whole card is in view without scrolling.
do
    local L=require("../src/shared/FlightLayout")
    for _,size in ipairs({{685,338},{740,345},{844,390},{932,430}}) do
        local m=L.modal(size[1],size[2],"results",2)
        assert(RunCard.layout(m.list.w-12,4).h<=m.list.h,"run card is cut off at "..size[1].."x"..size[2].." ("..m.list.h..")")
        assert(#m.tabs==4)
    end
end
print("Arrival: new pilots launch once, every exclusion lands in the Starport, links are cleaned, one Convoy invite and run card layout passed")
return true
