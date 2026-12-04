-- Pure same-server convoy roster. Captain authority and wing abilities are server-owned.
local C={}
C.Roles={
    {name="Captain",ability=nil,x=0,z=12},
    {name="Guardian",ability="aegis",cooldown=13,x=-5.4,z=15},
    {name="Striker",ability="barrage",cooldown=11,x=5.4,z=15},
    {name="Medic",ability="mend",cooldown=17,x=0,z=18},
}
function C.join(queue,id)
    if type(id)~="number" or table.find(queue,id) or #queue>=4 then return false end
    table.insert(queue,id);return true
end
function C.leave(queue,id)
    local i=table.find(queue,id);if not i then return false end
    table.remove(queue,i);return true
end
function C.canLaunch(queue,id)
    return #queue>=2 and #queue<=4 and queue[1]==id
end
function C.new(roster)
    if type(roster)~="table" or #roster<2 or #roster>4 then return nil end
    local out,seen={},{}
    for i,member in ipairs(roster) do
        if type(member.id)~="number" or seen[member.id] or type(member.shipId)~="string" then return nil end
        seen[member.id]=true
        local role=C.Roles[i]
        out[i]={id=member.id,shipId=member.shipId,pilotId=member.pilotId,name=member.name or "",paint=member.paint or "standard",role=role.name,ability=role.ability,cooldown=0,maxCooldown=role.cooldown or 0,x=role.x,z=role.z,fire=.35*i,active=true,captain=i==1}
    end
    return out
end
function C.member(roster,id)
    for _,m in ipairs(roster or {}) do if m.active and m.id==id then return m end end
    return nil
end
function C.remove(roster,id)
    local m=C.member(roster,id);if not m then return false end
    m.active=false
    if m.captain then
        m.captain=false
        for _,candidate in ipairs(roster) do if candidate.active then
            candidate.captain=true;candidate.role="Captain";candidate.ability=nil;candidate.x=0;candidate.z=12;break
        end end
    end
    return true
end
function C.captain(roster,id)
    local m=C.member(roster,id);return m~=nil and m.captain==true
end
function C.reward(s)
    -- No early-failure farming, no solo or Daily credit. Fixed team payout.
    return math.max(0,15*(s.stageClears or 0)+(s.win and 20 or 0))
end
return C
