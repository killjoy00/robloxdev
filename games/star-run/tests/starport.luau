local L=require("../src/shared/StarportLayout")
local C=require("../src/shared/Campaign")
local M=require("../src/shared/Meta")
local A=require("../src/shared/Choices")
local used={}
for i,id in ipairs(C.ShipOrder) do
    local b=L.ship(i,id);assert(b.value==id and b.x>=-63 and b.x<=63 and b.promptZ>b.z and not used[b.id]);used[b.id]=true
    local t,key=L.resolve(b.id,C.Ships,M.Pilots,A.Artifacts);assert(t=="fleet" and key==id)
end
for _,s in ipairs(L.Stations) do
    assert(not used[s.id] and math.abs(s.x)<L.Floor[1]/2 and math.abs(s.z)<L.Floor[2]/2)
    used[s.id]=true;assert(L.resolve(s.id,C.Ships,M.Pilots,A.Artifacts)==s.tab)
end
for _,id in ipairs(M.PilotOrder) do local t,k=L.resolve("pilot:"..id,C.Ships,M.Pilots,A.Artifacts);assert(t=="pilots" and k==id) end
for _,id in ipairs(A.ArtifactOrder) do local t,k=L.resolve("artifact:"..id,C.Ships,M.Pilots,A.Artifacts);assert(t=="artifacts" and k==id) end
for _,id in ipairs({"ship:invalid","pilot:invalid","artifact:invalid","launch","buyShip","ship:vanguard:bogus"}) do assert(L.resolve(id,C.Ships,M.Pilots,A.Artifacts)==nil) end
assert(L.available({}) and not L.available(nil))
for _,key in ipairs({"loading","busy","blocked","run","suspended","pendingPurchase"}) do assert(not L.available({[key]=true})) end
assert(not C.owned({stats={}},"lancer") and C.owned({stats={}},"vanguard"))
local session={profile={stats={}},selectedShip="vanguard",selectedPilot="rookie"}
assert(L.launchSelection(session,"launch",nil,C,M)=="vanguard")
assert(L.launchSelection(session,"launchShip","vanguard",C,M)=="vanguard")
assert(not L.launchSelection(session,"launchShip","lancer",C,M))
assert(not L.launchSelection(session,"launchShip",{},C,M))
session.profile.purchasedShips={lancer=true}
assert(L.launchSelection(session,"launchShip","lancer",C,M)=="lancer")
session.suspended={};assert(not L.launchSelection(session,"launch",nil,C,M));session.suspended=nil
session.pendingPurchase={};assert(not L.launchSelection(session,"launch",nil,C,M));session.pendingPurchase=nil
session.selectedPilot="daredevil";assert(not L.launchSelection(session,"launch",nil,C,M))
assert(L.persistent(session));session.simulator=true;assert(not L.persistent(session))
-- Directory coordinates agree with the physical manifest and fit within the station.
for _,id in ipairs(C.ShipOrder) do
    local d=L.destination("ship:"..id,C);assert(d and d.id=="ship:"..id and d.z==-20)
    local u,v=L.mapPoint(d.x,d.z);assert(u>0 and u<1 and v>0 and v<1)
    local step=L.route(0,43,d)
    if math.abs(d.x)>4 then
        assert(step.x==0 and step.z==-11)
        step=L.route(0,-11,d);assert(step.x==d.x and step.z==-11)
    end
    step=L.route(d.x,-11,d);assert(step.x==d.x and step.z==d.z)
    assert(L.distance(d.x,d.z,d)==0)
end
for _,s in ipairs(L.Stations) do
    local d=L.destination(s.id,C);assert(d==s)
    local u,v=L.mapPoint(s.x,s.z);assert(u>0 and u<1 and v>0 and v<1)
end
assert(not L.destination("bad",C))
local u,v=L.mapPoint(0,0);assert(u==.5 and v==.5)
local course=L.destination("course",C);assert(course.x==L.Course[1].x and course.z==L.Course[1].z)
local state,event,elapsed=L.courseStep(nil,1,100)
assert(event=="start" and state.index==1 and state.started==100)
for i,p in ipairs(L.Course) do
    assert(p.top>0 and math.abs(p.x)+L.CourseWidth/2<L.Floor[1]/2 and math.abs(p.z)+L.CourseDepth/2<L.Floor[2]/2)
    assert(L.courseContact(p.x,p.top+3,p.z,true)==i)
    assert(not L.courseContact(p.x,p.top+3,p.z,false))
    assert(not L.courseContact(p.x,p.top+10,p.z,true))
    if i>1 then
        local prev=L.Course[i-1]
        assert(p.x-prev.x>=L.CourseWidth and p.x-prev.x-L.CourseWidth<4)
        assert(p.top-prev.top<=.55+.000001)
        state,event,elapsed=L.courseStep(state,i,100+i)
        if i<#L.Course then assert(state.index==i and event=="checkpoint") else assert(not state and event=="finish" and elapsed==i) end
    end
end
assert(not L.courseStep(nil,2,0))
state=L.courseStep(nil,1,0);state,event=L.courseStep(state,3,1);assert(not state and event=="miss")
state=L.courseStep(nil,1,0);state,event=L.courseStep(state,nil,1,true);assert(not state and event=="fall")
state=L.courseStep(nil,1,0);state,event=L.courseStep(state,nil,61);assert(not state and event=="timeout")
state=L.courseStep(nil,1,0);state=L.courseStep(state,2,1);state,event=L.courseStep(state,1,2);assert(state.index==1 and state.started==2 and event=="start")
assert(#L.Stations==14)
assert(L.liftTarget("liftUp",39,3.5,54)==L.Lift.upper)
assert(L.liftTarget("liftDown",39,15,54)==L.Lift.lower)
assert(not L.liftTarget("liftDown",39,3.5,54) and not L.liftTarget("liftUp",0,4,0) and not L.liftTarget("invalid",39,3.5,54))
print("Starport: seven berths, fourteen stations, ownership guards, map waypoints, ordered nine-pad course and proximity-validated lift passed")
return true
