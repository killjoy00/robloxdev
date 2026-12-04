-- Pure lobby manifest: physical station IDs never authorize profile mutations.
local L={}
L.Spawn={0,4,43}
L.Recovery={-25,4,42}
L.Floor={164,120}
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
}
function L.ship(index,id)
    return {id="ship:"..id,tab="fleet",value=id,x=(index-4)*21,z=-36,promptX=(index-4)*21,promptZ=-23}
end
function L.resolve(id,ships,pilots,artifacts)
    if type(id)~="string" then return nil end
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
    return s.simulator~=true
end
function L.available(s)
    return s and not s.loading and not s.busy and not s.blocked and not s.run and not s.suspended and not s.pendingPurchase
end
return L
