-- Cosmetic-only progression, derived from authoritative career totals.
-- No level, title, trail or milestone changes competitive rules.
local Career={}
Career.Trails={
    {id="classic",name="Classic",level=1,rgb={53,232,255},style="orbit"},
    {id="ember",name="Ember",level=2,rgb={255,126,64},style="comet"},
    {id="aurora",name="Aurora",level=3,rgb={130,255,180},style="orbit"},
    {id="nova",name="Nova",level=5,rgb={192,106,255},style="comet"},
    {id="royal",name="Royal",level=8,rgb={255,205,70},style="orbit"},
    {id="prism",name="Prism",level=12,rgb={167,209,255},style="prism"},
}
Career.Titles={
    {id="rookie",name="Rookie",level=1},
    {id="runner",name="Orb Runner",level=2},
    {id="collector",name="Collector",level=3},
    {id="ace",name="Arena Ace",level=5},
    {id="champion",name="Rush Champion",level=8},
    {id="legend",name="Orb Legend",level=12},
}
Career.Milestones={
    {id="debut",name="First Rush",field="rounds",goal=1,desc="Complete a match"},
    {id="firstwin",name="First Victory",field="wins",goal=1,desc="Win a match"},
    {id="fullhaul",name="Full Haul",field="largest",goal=12,desc="Bank a full load"},
    {id="orbs100",name="Orb Hunter",field="orbs",goal=100,desc="Collect 100 orbs"},
    {id="points1000",name="Bank Master",field="points",goal=1000,desc="Bank 1,000 points"},
    {id="rounds25",name="Arena Regular",field="rounds",goal=25,desc="Complete 25 matches"},
    {id="wins10",name="Tenfold Champion",field="wins",goal=10,desc="Win 10 matches"},
    {id="deposits100",name="Vault Runner",field="deposits",goal=100,desc="Make 100 deposits"},
}
local function count(v)
    return type(v)=="number" and v==v and v>=0 and v<math.huge and math.min(1e9,math.floor(v)) or 0
end
function Career.xp(p)
    return count(p.rounds)*50+count(p.points)+count(p.wins)*100
end
function Career.progress(p)
    local xp=Career.xp(p)
    -- Cumulative threshold for level L: 150*(L-1)*L.
    local level=math.max(1,math.floor((1+math.sqrt(1+4*xp/150))/2))
    local start=150*(level-1)*level
    local nextXP=150*level*(level+1)
    return {xp=xp,level=level,start=start,nextXP=nextXP,into=xp-start,needed=nextXP-start}
end
function Career.catalog(slot)
    if slot=="trail" then return Career.Trails end
    if slot=="title" then return Career.Titles end
    return nil
end
function Career.item(slot,id)
    local catalog=Career.catalog(slot)
    if catalog then for _,item in ipairs(catalog) do if item.id==id then return item end end end
    return nil
end
function Career.canEquip(p,slot,id)
    local item=Career.item(slot,id)
    return item~=nil and Career.progress(p).level>=item.level
end
function Career.equipped(p,slot)
    local catalog=Career.catalog(slot)
    if not catalog then return nil end
    local id=p[slot]
    return Career.canEquip(p,slot,id) and id or catalog[1].id
end
function Career.milestones(p)
    local rows={}
    for _,m in ipairs(Career.Milestones) do
        local value=math.min(m.goal,count(p[m.field]))
        table.insert(rows,{id=m.id,name=m.name,desc=m.desc,value=value,goal=m.goal,done=value>=m.goal})
    end
    return rows
end
function Career.unlockedBetween(before,after)
    local a,b=Career.progress(before).level,Career.progress(after).level
    local result={}
    for _,slot in ipairs({"trail","title"}) do
        for _,item in ipairs(Career.catalog(slot)) do
            if item.level>a and item.level<=b then table.insert(result,item.name.." "..slot) end
        end
    end
    return result
end
return Career
