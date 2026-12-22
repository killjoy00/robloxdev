-- Pure lobby manifest: physical station IDs never authorize profile mutations.
local L={}
L.Spawn={0,4,16}
L.Recovery={-9,4,16}
L.RecoveryBay={x=-20,y=1.7,z=24}
L.LaunchAperture={halfWidth=15.5,height=13,z=-59}
-- One shared physical launch pad; the selected hull is rendered per player.
L.Bay={x=0,y=4.6,z=-25,promptZ=-2,gateZ=-57.5,scale=3.65}
L.Zones={
    {id="launch",tab="launch",name="START RUN",hint="Board your ship",x=0,z=-2,color={85,228,239}},
    {id="hangar",tab="hangar",name="HANGAR",hint="Ships and upgrades",x=-43,z=1,color={255,196,111}},
    {id="mission",tab="mission",name="MISSIONS",hint="Daily and co-op",x=43,z=1,color={132,213,248}},
    {id="records",tab="records",name="RECORDS",hint="Career and rankings",x=-43,z=38,color={165,190,220}},
    {id="lounge",tab="lounge",name="LOUNGE",hint="Practice and extras",x=43,z=38,color={129,218,183}},
    {id="secret",tab="secret",name="MAINTENANCE",hint="Unidentified signal",x=-74,z=-42,color={120,190,190}},
}
local zoneById={}
for _,zone in ipairs(L.Zones) do zoneById[zone.id]=zone end
L.ZoneById=zoneById
local zoneAliases={engineering="hangar",pilots="hangar",artifacts="hangar",styles="hangar",identity="hangar",daily="mission",coop="mission",rivals="records",boards="records",simulator="lounge",arcade="lounge",recovery="launch"}
L.Floor={164,144}
L.Lift={lower={39,3.5,54},upper={39,15,54}}
function L.liftTarget(direction,x,y,z)
    local from=direction=="liftUp" and L.Lift.lower or direction=="liftDown" and L.Lift.upper
    if not from or (x-from[1])^2+(z-from[3])^2>8^2 or math.abs(y-from[2])>5 then return nil end
    return direction=="liftUp" and L.Lift.upper or L.Lift.lower
end
-- Public navigation coordinates are presentation only; never authorize an action.
-- A compact U-shaped obby wholly west of the observation mezzanine.
-- The turning lane has no overhead deck or structural columns.
L.Mezzanine={x=8,z=60,width=76,depth=20,bottom=10.95}
-- Wide introductory jumps, a rising section, a turn, then a descent.
L.Course={
    {x=-73,z=54,top=.35},
    {x=-65,z=54,top=.75},
    {x=-57,z=54,top=1.15},
    {x=-48.5,z=54,top=1.75},
    {x=-39.5,z=54,top=2.35},
    {x=-39.5,z=64,top=2.75},
    {x=-48.5,z=64,top=2.30},
    {x=-57.5,z=64,top=1.65},
    {x=-66,z=64,top=.85},
}
L.CourseWidth=5.6
L.CourseDepth=5.2
L.CourseLimit=60
L.CoursePhysics={walkSpeed=18,jumpPower=50,gravity=196.2}
function L.courseNearby(x,z)
    return x>=-79 and x<=-34 and z>=48 and z<=70
end
-- Center-to-center gap is deliberately not used: the avatar can take off
-- from a platform edge and must land with a small margin inside the next.
function L.courseJump(a,b)
    local dx,dz=math.abs(a.x-b.x),math.abs(a.z-b.z)
    local edgeGap=math.sqrt(math.max(0,dx-L.CourseWidth)^2+math.max(0,dz-L.CourseDepth)^2)
    local p=L.CoursePhysics;local rise=b.top-a.top
    local discriminant=p.jumpPower^2-2*p.gravity*rise
    if discriminant<0 then return edgeGap,0,false end
    local time=(p.jumpPower+math.sqrt(discriminant))/p.gravity
    local reach=p.walkSpeed*time
    return edgeGap,reach,edgeGap+2.2<=reach
end
function L.courseUnderMezzanine(p)
    local m=L.Mezzanine
    return math.abs(p.x-m.x)<(L.CourseWidth+m.width)/2 and math.abs(p.z-m.z)<(L.CourseDepth+m.depth)/2
end
L.Stations={
    {id="engineering",tab="upgrades",name="ENGINEERING",hint="Permanent upgrades",x=-64,z=0,color={255,185,88}},
    {id="mission",tab="mission",name="MISSION CONTROL",hint="Campaign briefing",x=0,z=5,color={85,228,239}},
    {id="pilots",tab="pilots",name="PILOT LOUNGE",hint="Recruit your crew",x=61,z=-2,color={189,151,255}},
    {id="artifacts",tab="artifacts",name="ARTIFACT VAULT",hint="Run modifiers",x=61,z=21,color={95,239,172}},
    {id="rivals",tab="rivals",name="INTELLIGENCE",hint="Rival captains",x=-61,z=23,color={255,117,139}},
    {id="simulator",tab="simulator",name="FLIGHT SIMULATOR",hint="Training and test flights",x=-60,z=43,color={108,193,255}},
    {id="records",tab="records",name="FLIGHT RECORDS",hint="Career statistics",x=28,z=43,color={255,211,120}},
    {id="recovery",tab="recovery",name="RECOVERY BAY",hint="Resume saved flight",x=-25,z=43,color={129,230,192}},
    {id="arcade",tab="arcade",name="SIGNAL ARCADE",hint="Reflex challenge",x=62,z=44,color={255,143,221}},
    {id="secret",tab="secret",name="MAINTENANCE TERMINAL",hint="Unidentified signal",x=-75,z=-19,color={120,190,190}},
    {id="daily",tab="daily",name="DAILY CHALLENGE",hint="Shared UTC mission",x=-29,z=-4,color={255,190,89}},
    {id="coop",tab="coop",name="CONVOY DEPARTURES",hint="2–4 pilots / shared expedition",x=29,z=-4,color={99,235,182}},
    {id="styles",tab="styles",name="LIVERY WORKSHOP",hint="Customize your ship",x=-37,z=23,color={187,147,249}},
    {id="boards",tab="boards",name="GLOBAL RECORDS",hint="Daily / campaign / Endless / Gravity Hop",x=28,z=23,color={255,212,119}},
    {id="identity",tab="identity",name="PILOT OUTFITTER",hint="Callsigns, uniforms and insignia",x=29,z=9,color={153,185,245}},
}
-- Legacy destinations still resolve to their own interfaces, but share the
-- appropriate physical hub. No separate kiosk, prop or marker for each feature.
for _,station in ipairs(L.Stations) do
    local zone=zoneById[zoneAliases[station.id] or station.id]
    station.zone=zone.id;station.x=zone.x;station.z=zone.z
end
function L.ship(index,id)
    return {id="ship:"..id,tab="fleet",value=id,x=L.Bay.x,z=L.Bay.z,promptX=L.Bay.x,promptZ=L.Bay.promptZ}
end
function L.zone(id,Campaign)
    if type(id)~="string" then return nil end
    if zoneById[id] then return zoneById[id] end
    if zoneAliases[id] then return zoneById[zoneAliases[id]] end
    local ship=string.match(id,"^ship:([%w_]+)$")
    if ship and Campaign.Ships[ship] then return zoneById.launch end
end
function L.destination(id,Campaign)
    if type(id)~="string" then return nil end
    if id=="liftUp" then return {id=id,name="OBSERVATION LIFT",x=L.Lift.lower[1],z=L.Lift.lower[3],color={100,220,244}} end
    if id=="course" then local p=L.Course[1];return {id=id,name="GRAVITY HOP",x=p.x,z=p.z,color={180,149,255}} end
    local zone=L.zone(id,Campaign)
    if not zone then return nil end
    return {id=zone.id,name=zone.name,x=zone.x,z=zone.z+4,color=zone.color}
end
-- All launch affordances use this same state-aware intent. Server launch
-- authorization and saved-flight checks remain authoritative.
function L.launchIntent(s)
    if not s or s.loading or s.busy or s.blocked or s.run or s.pendingPurchase then return nil end
    if s.suspended then return "resumeFlight","RESUME RUN" end
    if not s.profile then return nil end
    if not s.profile.firstFlightSeen then return "firstFlight","START FIRST FLIGHT" end
    return "launch","START RUN"
end
-- Center the lobby's compact utility strip away from Roblox's upper-right
-- player list. The compass starts at y=94, below this row.
-- Phones held sideways show the START RUN sign at the top center, so there the
-- controls move to the top corners. Both columns end above the compass too.
function L.hudHeader(width,height)
    if height and height>0 and height<=400 and width/2-height*.4>=138 then
        local right=width-134
        return {
            directory={x=14,y=12,w=120,h=42},
            cores={x=14,y=58,w=120,h=30},
            upgrades={x=right,y=12,w=120,h=42},
            status={x=width-164,y=58,w=150,h=30},
        }
    end
    local w=math.max(0,math.min(388,width-28))
    local x=(width-w)/2
    local status=math.min(210,w)
    return {
        status={x=(width-status)/2,y=12,w=status,h=30},
        cores={x=x,y=44,w=w*.31,h=42},
        directory={x=x+w*.33,y=44,w=w*.34,h=42},
        upgrades={x=x+w*.69,y=44,w=w*.31,h=42},
    }
end
function L.mapPoint(x,z)
    return (x+L.Floor[1]/2)/L.Floor[1],(z+L.Floor[2]/2)/L.Floor[2]
end
function L.distance(x,z,d)
    return math.sqrt((x-d.x)^2+(z-d.z)^2)
end
-- A simple accessible route down the clear cross-aisle, then to a berth.
function L.route(x,z,d)
    if not d then return nil end
    -- Keep routes out of the protected launch apron and return to the
    -- open concourse before walking across to another destination.
    if z < -8 and math.abs(x)<17 and d.id~="launch" then return {x=x,z=8} end
    return {x=d.x,z=d.z}
end
-- Contact is local practice only. Require a grounded avatar over the actual platform.
function L.courseContact(x,y,z,grounded)
    if not grounded then return nil end
    for i,p in ipairs(L.Course) do
        if math.abs(x-p.x)<=L.CourseWidth/2 and math.abs(z-p.z)<=L.CourseDepth/2 and y>=p.top and y<=p.top+8 then return i end
    end
    return nil
end
function L.courseStep(state,pad,now,fell)
    if not state then
        if pad==1 then return {started=now,index=1},"start" end
        return nil
    end
    if now-state.started>L.CourseLimit then return nil,"timeout" end
    if fell then return nil,"fall" end
    if pad==1 and state.index>1 then return {started=now,index=1},"start" end
    if not pad or pad<=state.index then return state end
    if pad~=state.index+1 then return nil,"miss" end
    if pad==#L.Course then return nil,"finish",now-state.started end
    return {started=state.started,index=pad},"checkpoint"
end
function L.resolve(id,ships,pilots,artifacts)
    if type(id)~="string" then return nil end
    for _,s in ipairs(L.Zones) do if s.id==id then return s.tab,nil end end
    for _,s in ipairs(L.Stations) do if s.id==id then return s.tab,nil end end
    local kind,key=string.match(id,"^(%a+):([%w_]+)$")
    if kind=="ship" and ships[key] then return "fleet",key end
    if kind=="pilot" and pilots[key] then return "pilots",key end
    if kind=="artifact" and artifacts[key] then return "artifacts",key end
    return nil
end
-- Selection authorization is called by the server, not inferred from a prompt.
function L.launchSelection(s,action,value,Campaign,Meta)
    if not L.available(s) or not Meta.pilotOwned(s.profile,s.selectedPilot) then return nil end
    local id=action=="launchShip" and value or action=="launch" and s.selectedShip or nil
    if type(id)~="string" or not Campaign.owned(s.profile,id) then return nil end
    return id
end
function L.persistent(s)
    return s.simulator~=true and not s.coop
end
function L.available(s)
    return s and not s.loading and not s.busy and not s.blocked and not s.run and not s.suspended and not s.pendingPurchase
end
return L
