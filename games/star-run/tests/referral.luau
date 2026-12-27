-- Wingmate paint for both friends: once each, decided and saved by the server.
local R=require("../src/shared/Referral")
local A=require("../src/shared/Arrival")
local J=require("../src/shared/JoinSource")
local Run=require("../src/shared/Run")
local Profile=require("../src/shared/Profile")
local FlightStore=require("../src/shared/FlightStore")
local Checkpoint=require("../src/shared/Checkpoint")
local Modes=require("../src/shared/FlightModes")
local C=Profile.Career
local function owns(p) return C.styleOwned(p,"wingmate",{supporter=true,cosmic=true,collection=true},"vanguard") end
-- Only a real, different Roblox user can be the inviter.
assert(R.inviter({ReferredByPlayerId=42},7)==42)
for _,bad in ipairs({{},{ReferredByPlayerId=0},{ReferredByPlayerId=-3},{ReferredByPlayerId=7},{ReferredByPlayerId="42"},{ReferredByPlayerId=1.5},{ReferredByPlayerId=0/0},{ReferredByPlayerId=math.huge}}) do assert(R.inviter(bad,7)==nil) end
assert(R.inviter(nil,7)==nil and R.inviter("42",7)==nil)
-- Results the server would settle, for each way to finish a run.
local function value(id,invited,mode)
    local s=Run.new(3,{},"vanguard","rookie",nil,"standard",true);s.phase="ended";s.t=90
    local v={cores=5,destroyed=1,invited=invited,record=C.summary(s,id,"2026-12-26")}
    for _,k in ipairs({"maxWorld","maxPrevented","maxSeeker","maxArc","swarm"}) do v[k]=0 end
    if mode=="coop" then v.record.mode="coop" elseif mode=="daily" then v.record.day="2026-12-26" end
    return v
end
local operations={campaign="reward",daily="dailyReward",coop="coopReward"}
local fresh=Profile.clean({firstFlightSeen=true})
assert(Profile.newcomer(Profile.clean(nil)) and Profile.newcomer(fresh) and not owns(fresh))
for mode,operation in pairs(operations) do
    -- A loss counts. The paint and the run are one save, and settling twice changes nothing.
    local p=assert(Profile.apply(fresh,operation,"run",value("run",true,mode)),mode)
    assert(p.wingmate=="new" and owns(p) and not Profile.newcomer(p),mode)
    local again=Profile.apply(p,operation,"run",value("run",true,mode));assert(again.wingmate=="new" and again.cores==p.cores)
    -- The same run without an invite pays exactly the same and gives no paint.
    local plain=assert(Profile.apply(fresh,operation,"run",value("run",false,mode)))
    assert(plain.wingmate==nil and not owns(plain) and plain.cores==p.cores,mode)
    -- Anyone who has finished a run before isn't new, whatever kind it was.
    assert(not Profile.newcomer(plain),mode)
    for other,op in pairs(operations) do
        local later=assert(Profile.apply(plain,op,"later",value("later",true,other)))
        assert(later.wingmate==nil,mode.." then "..other)
    end
end
for _,v in ipairs({{stats={finishedRuns=1}},{bestCoop=5},{wingmate="seen"}}) do assert(not Profile.newcomer(Profile.clean(v))) end
-- First Flight and skipping it give nothing and leave the pilot new.
for operation,v in pairs({firstFlight=true,firstFlightSkip=true}) do
    local p=assert(Profile.apply(Profile.clean(nil),operation,"t",v));assert(p.wingmate==nil and Profile.newcomer(p))
end
assert(Profile.apply(fresh,"reward","n",5).wingmate==nil)
-- Through the real save: the run has to be this pilot's own saved run.
do
    local p=FlightStore.claim(fresh,"here",1);local run=Run.new(3,{},"vanguard","rookie",nil,"standard",true)
    assert(FlightStore.settle(p,"here","reward","run",value("run",true))==nil,"no saved run to finish")
    p=assert(FlightStore.save(p,"here",Checkpoint.pack("run",1,run,0),true))
    assert(FlightStore.settle(p,"elsewhere","reward","run",value("run",true))==nil)
    p=assert(FlightStore.settle(p,"here","reward","run",value("run",true)));assert(p.wingmate=="new" and p.flight==nil)
end
-- The inviter's save gains the paint and nothing else changes, even mid-run on another server.
do
    local run=Run.new(4,{},"vanguard","rookie",nil,"standard",true)
    local stored=FlightStore.claim(Profile.clean({cores=77,firstFlightSeen=true,stats={finishedRuns=9}}),"elsewhere",5)
    stored=assert(FlightStore.save(stored,"elsewhere",Checkpoint.pack("theirs",1,run,0),true));stored.future={kept=true}
    local before=table.clone(stored);local after=R.grant(stored)
    for k,v in pairs(before) do assert(after[k]==v,k) end
    assert(after.wingmate=="new" and R.grant(after)==nil)
    after.wingmate="seen";assert(R.grant(after)==nil,"a second friend gives no second paint")
    after.wingmate="new"
    local saved=assert(FlightStore.save(after,"elsewhere",Checkpoint.pack("theirs",2,run,0)))
    assert(saved.wingmate=="new" and saved.flight.sequence==2,"their next save dropped the paint")
    assert(R.grant(nil).wingmate=="new")
end
-- Writing it: retries, then gives up, and reports only a paint that was really added.
do
    local data,fails,calls,waits={},0,0,0
    local store={UpdateAsync=function(_,key,change)
        calls+=1;if calls<=fails then error("busy") end
        local next=change(data[key]);if next then data[key]=next end;return next
    end}
    local function pause() waits+=1 end
    data["p:42"]=Profile.clean({cores=9,stats={finishedRuns=1}})
    fails=2;assert(R.give(store,42,pause) and calls==3 and waits==2 and data["p:42"].wingmate=="new" and data["p:42"].cores==9)
    assert(not R.give(store,42,pause))
    calls=0;fails=99;assert(not R.give(store,43,pause) and calls==R.Attempts and data["p:43"]==nil)
end
-- Told once, in the Starport, and never while something else is going on.
do
    local s={arrived=true,profile=Profile.clean({firstFlightSeen=true,wingmate="new"})}
    assert(A.tellWingmate(s))
    s.invited=true;assert(A.tellWingmate(s),"a friend who came by Convoy invite must be told too");s.invited=nil
    for _,busy in ipairs({"run","suspended","loading","busy","saving","blocked","closing","pendingPurchase","told","loadFailed"}) do
        s[busy]=true;assert(not A.tellWingmate(s),"told during "..busy);s[busy]=nil
    end
    local p=assert(Profile.apply(s.profile,"wingmateSeen","ok",true));assert(p.wingmate=="seen" and owns(p))
    assert(Profile.apply(p,"wingmateSeen","ok2",true)==nil and Profile.apply(fresh,"wingmateSeen","x",true)==nil)
    s.profile=Profile.clean(p);assert(s.profile.wingmate=="seen" and not A.tellWingmate(s))
end
for _,junk in ipairs({true,"yes",1}) do assert(Profile.clean({wingmate=junk}).wingmate==nil) end
-- The paint: never sold or packed, can't be worn unearned, and survives a clean once worn.
local spec=C.Styles.wingmate
assert(spec.referral and not spec.pack and not spec.cores)
local wear={ship="vanguard",style="wingmate"}
assert(Profile.apply(fresh,"style","w",wear)==nil and Profile.apply(fresh,"lookPurchase","b",{key="style:wingmate",ship="vanguard"})==nil)
local worn=assert(Profile.apply(Profile.clean({firstFlightSeen=true,wingmate="seen"}),"style","w",wear))
assert(worn.styles.vanguard=="wingmate" and Profile.clean(worn).styles.vanguard=="wingmate")
assert(J.parse("friend_invite")=="friend_invite")
print("Referral: new friends only, both paid once, inviter's save untouched, retries and one notice passed")
return true
