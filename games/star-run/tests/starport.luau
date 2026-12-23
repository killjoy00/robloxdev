local L=require("../src/shared/StarportLayout")
local C=require("../src/shared/Campaign")
local M=require("../src/shared/Meta")
local A=require("../src/shared/Choices")
local used={}
for i,id in ipairs(C.ShipOrder) do
    local b=L.ship(i,id);assert(b.value==id and b.x==L.Bay.x and b.z==L.Bay.z and b.promptZ==L.Bay.promptZ and b.promptZ>b.z and not used[b.id]);used[b.id]=true
    local t,key=L.resolve(b.id,C.Ships,M.Pilots,A.Artifacts);assert(t=="fleet" and key==id)
end
for _,s in ipairs(L.Stations) do
    assert(not used[s.id] and math.abs(s.x)<L.Floor[1]/2 and math.abs(s.z)<L.Floor[2]/2)
    used[s.id]=true;assert(L.resolve(s.id,C.Ships,M.Pilots,A.Artifacts)==s.tab)
end
for _,id in ipairs(M.PilotOrder) do local t,k=L.resolve("pilot:"..id,C.Ships,M.Pilots,A.Artifacts);assert(t=="pilots" and k==id) end
for _,id in ipairs(A.ArtifactOrder) do local t,k=L.resolve("artifact:"..id,C.Ships,M.Pilots,A.Artifacts);assert(t=="artifacts" and k==id) end
for _,id in ipairs({"ship:invalid","pilot:invalid","artifact:invalid","buyShip","ship:vanguard:bogus"}) do assert(L.resolve(id,C.Ships,M.Pilots,A.Artifacts)==nil) end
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
-- All seven chassis now use the same unobstructed boarding bay. Every
-- old destination resolves through a consolidated, reachable physical zone.
local visible=0
for _,zone in ipairs(L.Zones) do
    local d=L.destination(zone.id,C)
    assert(d and d.id==zone.id and d.x==zone.x and d.z==zone.z+4)
    local u,v=L.mapPoint(d.x,d.z);assert(u>0 and u<1 and v>0 and v<1)
    assert(L.resolve(zone.id,C.Ships,M.Pilots,A.Artifacts)==zone.tab)
    if zone.id~="secret" then visible+=1 end
    if zone.id~="launch" then assert(math.abs(zone.x)>25) end
end
assert(visible==5 and #L.Zones==6)
assert(L.Spawn[1]==L.Bay.x and L.Spawn[3]>L.Bay.promptZ and L.Spawn[3]-L.Bay.promptZ<=20)
local launch=L.destination("launch",C)
assert(launch.id=="launch" and launch.x==0 and launch.z==L.Bay.promptZ+4)
assert(L.route(L.Spawn[1],L.Spawn[3],launch).x==0 and L.route(L.Spawn[1],L.Spawn[3],launch).z==launch.z)
for _,id in ipairs(C.ShipOrder) do
    local d=L.destination("ship:"..id,C)
    assert(d.id=="launch" and d.x==launch.x and d.z==launch.z)
end
for _,s in ipairs(L.Stations) do
    local d=L.destination(s.id,C);assert(d.id==s.zone and d.x==s.x and d.z==s.z+4)
end
assert(L.destination("engineering",C).id=="hangar" and L.destination("pilots",C).id=="hangar")
assert(L.destination("daily",C).id=="mission" and L.destination("coop",C).id=="mission")
assert(L.destination("boards",C).id=="records" and L.destination("arcade",C).id=="lounge")
assert(L.destination("recovery",C).id=="launch")
assert(not L.destination("bad",C))
-- Direct launch affordances share exactly the same first-flight/normal/resume
-- intent, while the original server ownership checks above remain intact.
local status={profile={firstFlightSeen=false}}
local action,label=L.launchIntent(status);assert(action=="firstFlight" and label=="START FIRST FLIGHT")
status.profile.firstFlightSeen=true;action,label=L.launchIntent(status);assert(action=="launch" and label=="START RUN")
status.suspended={shipId="vanguard"};action,label=L.launchIntent(status);assert(action=="resumeFlight" and label=="RESUME RUN")
for _,key in ipairs({"loading","busy","blocked","run","pendingPurchase"}) do
    status[key]=true;assert(not L.launchIntent(status));status[key]=nil
end
assert(not L.launchIntent(nil) and not L.launchIntent({}))
local u,v=L.mapPoint(0,0);assert(u==.5 and v==.5)
local course=L.destination("course",C);assert(course.x==L.Course[1].x and course.z==L.Course[1].z)
local state,event,elapsed=L.courseStep(nil,1,100)
assert(event=="start" and state.index==1 and state.started==100)
for i,p in ipairs(L.Course) do
    assert(p.top>0 and math.abs(p.x)+L.CourseWidth/2<L.Floor[1]/2 and math.abs(p.z)+L.CourseDepth/2<L.Floor[2]/2)
    assert(L.courseNearby(p.x,p.z) and not L.courseUnderMezzanine(p),"clear overhead course")
    -- Clearance from the rear structural column at (-58,59).
    assert(math.abs(p.x+58)>L.CourseWidth/2+.9 or math.abs(p.z-59)>L.CourseDepth/2+1)
    assert(L.courseContact(p.x,p.top+3,p.z,true)==i)
    assert(not L.courseContact(p.x,p.top+3,p.z,false))
    assert(not L.courseContact(p.x,p.top+10,p.z,true))
    if i>1 then
        local prev=L.Course[i-1]
        local dx,dz=math.abs(p.x-prev.x),math.abs(p.z-prev.z)
        local gap=math.sqrt(math.max(0,dx-L.CourseWidth)^2+math.max(0,dz-L.CourseDepth)^2)
        assert(gap>0 and gap<=6.3,"jump gap")
        local gap2,reach,possible=L.courseJump(prev,p)
        assert(math.abs(gap-gap2)<.001 and possible and reach>=gap+2.2,"jump envelope")
        assert(p.top-prev.top<=.65+.000001)
        state,event,elapsed=L.courseStep(state,i,100+i)
        if i<#L.Course then assert(state.index==i and event=="checkpoint") else assert(not state and event=="finish" and elapsed==i) end
    end
end
assert(not L.courseStep(nil,2,0))
state=L.courseStep(nil,1,0);state,event=L.courseStep(state,3,1);assert(not state and event=="miss")
state=L.courseStep(nil,1,0);state,event=L.courseStep(state,nil,1,true);assert(not state and event=="fall")
state=L.courseStep(nil,1,0);state,event=L.courseStep(state,nil,61);assert(not state and event=="timeout")
state=L.courseStep(nil,1,0);state=L.courseStep(state,2,1);state,event=L.courseStep(state,1,2);assert(state.index==1 and state.started==2 and event=="start")
assert(#L.Stations==15)
assert(L.liftTarget("liftUp",39,3.5,54)==L.Lift.upper)
assert(L.liftTarget("liftDown",39,15,54)==L.Lift.lower)
assert(not L.liftTarget("liftDown",39,3.5,54) and not L.liftTarget("liftUp",0,4,0) and not L.liftTarget("invalid",39,3.5,54))
for _,w in ipairs({280,320,360,390,480,568,720,900,1280,1594,1920}) do
    local h=L.hudHeader(w)
    for _,r in pairs(h) do
        assert(r.x>=14-.001 and r.x+r.w<=w-14+.001 and r.w>0 and r.y+r.h<94)
    end
    assert(h.cores.x+h.cores.w<h.directory.x)
    assert(h.directory.x+h.directory.w<h.upgrades.x and h.upgrades.x+h.upgrades.w<h.shop.x)
    assert(h.status.y+h.status.h<h.directory.y)
    assert(math.abs(h.cores.x+h.shop.x+h.shop.w-w)<.001,"the row is centered")
    assert(h.shop.w>=42 and h.directory.w>=60,"touch targets")
    if w>=720 then
        assert(h.shop.x+h.shop.w<w-170,"Header enters desktop player-list region")
    end
end
for _,s in ipairs({{568,262},{667,317},{750,323},{844,332},{932,372},{1000,400}}) do
    local w,height=s[1],s[2];local h=L.hudHeader(w,height)
    for name,r in pairs(h) do
        assert(r.x>=14 and r.x+r.w<=w-14 and r.y+r.h<94,name.." leaves the screen or meets the compass")
        -- The sign spans about 37% of the screen height either side of center.
        assert(r.x+r.w<w/2-height*.38 or r.x>w/2+height*.38,name.." covers the START RUN sign")
    end
    assert(h.directory.y+h.directory.h<h.cores.y and h.upgrades.y+h.upgrades.h<h.status.y)
    assert(h.directory.x+h.directory.w<h.shop.x)
    assert(h.directory.h>=42 and h.upgrades.h>=42 and h.shop.w>=42 and h.shop.h>=42,"touch targets")
end
assert(L.hudHeader(1024,710).directory.x==L.hudHeader(1024).directory.x,"tall screens keep the centered row")
-- Grid screens keep a usable row of tiles and never overlap, from small phones up.
for _,size in ipairs({{264,430},{301,640},{338,555},{261,236},{307,285},{340,288},{435,335},{500,560},{660,630}}) do
    local w,height=size[1],size[2]
    for _,case in ipairs({{0,false,false,6},{7,true,true,26},{10,true,true,4},{4,true,false,15}}) do
        local m=L.gallery(w,height,case[1],case[2],case[3],case[4])
        local top=m.tabs and m.tabs.y+m.tabs.h or 56
        assert(m.grid.y>=top and m.grid.h>=74 and m.columns>=2,w.."x"..height)
        local below=m.note or m.action
        if below then assert(m.grid.y+m.grid.h<=below.y) end
        local a=m.action
        if m.note and a then assert(m.note.y+m.note.h<=a.y or m.note.x+m.note.w<=a.x) end
        if a then assert(a.x>=0 and a.x+a.w<=w and a.y+a.h<=height and a.h>=42 and a.w>=100) end
        for i=1,case[4] do
            local r=m.tile(i);assert(r.w>=96 and r.x>=0 and r.x+r.w<=m.grid.w and r.y+r.h<=m.canvas)
        end
    end
end
print("Starport: phone header leaves the START RUN sign clear at 6 sizes")
print("Starport: centered utility row clears the route compass and remains in bounds at 11 widths")
print("Starport: one launch bay, five public zones, seven chassis, fifteen routed features, first-flight/normal/resume intent, ownership guards, course and lift passed")
return true
