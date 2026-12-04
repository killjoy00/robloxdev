local Run=require("../src/shared/Run")
local E=Run.Expeditions
local function eq(a,b) assert(math.abs(a-b)<.001,tostring(a).." ~= "..tostring(b)) end
local seen={}
for seed=1,200 do
    local ids=E.offers(seed,2);assert(#ids==3)
    local again=E.offers(seed,2)
    for i,id in ipairs(ids) do assert(id==again[i] and table.find(E.Groups[i],id));seen[id]=true end
end
local total=0
for id,spec in pairs(E.Specs) do
    assert(seen[id]);total+=1
    local s=Run.new(61,{},"vanguard","rookie",nil,"standard",true)
    assert(Run.enableExpeditions(s));s.phase="intermission";s.stageClears=1;s.hull=1;s.shield=0
    s.routeOffers={id};s.prototypeOffers={"mirror_cell"}
    assert(not Run.advance(s) and not Run.chooseDestination(s,id))
    assert(Run.skipPrototype(s));assert(not Run.chooseDestination(s,"not-offered"))
    local rng=s.rng;assert(Run.chooseDestination(s,id));assert(s.rng==rng)
    assert(not Run.chooseDestination(s,id))
    if spec.mutation then assert(#s.mutationOffers>0 and not Run.advance(s));assert(Run.skipMutation(s));assert(not Run.skipMutation(s)) end
    local rerolls=s.rerolls;local bonus=s.worldBonus;local level=s.level
    assert(Run.advance(s));assert(not Run.advance(s));eq(s.hull,math.min(s.maxHull,1+s.maxHull*spec.repair));eq(s.shield,s.maxShield*(spec.shield or 1))
    assert(s.destination==id and s.routeHistory[1]==id and #s.routeOffers==0 and s.rerolls==rerolls+(spec.rerolls or 0) and s.worldBonus==bonus)
    local picks=0
    while s.phase=="draft" do
        picks+=1;assert(picks<=2)
        -- Choose recovery/ordinary system cards, keeping the signature cooldown unmodified.
        local pick=s.offers[1]
        for _,offer in ipairs(s.offers) do if offer~=s.slots[1] and not Run.Abilities.Fusions[offer] then pick=offer;break end end
        assert(Run.choose(s,pick))
        if s.phase=="evolution" then assert(Run.evolve(s,Run.Arsenal.Evolutions[s.evolutionWeapon][1].id)) end
    end
    assert(picks==(spec.picks or 0) and s.level==level+picks)
    local snap=Run.snapshot(s);assert(snap.destination==id and snap.routeHistory[1]==id)
    assert(Run.pause(s,true));local t=s.t;local hp=s.hull;Run.step(s,1)
    assert(s.t==t and s.hull==hp and not Run.cast(s,s.slots[1]) and not Run.pause(s,true))
    assert(Run.snapshot(s).results~=nil)
    assert(not Run.setSpeed(s,99) and not Run.setSpeed(s,0/0));assert(Run.setSpeed(s,.5) and Run.setSpeed(s,2) and Run.setSpeed(s,3) and Run.setSpeed(s,1))
    assert(Run.pause(s,false) and not Run.pause(s,false))
end
assert(total==8)
local tutorial=Run.newFirstFlight(4,true);assert(not Run.enableExpeditions(tutorial) and not Run.pause(tutorial,true) and not Run.setSpeed(tutorial,2))
local s=Run.new(61,{},"vanguard","rookie",nil,"standard",true);s.destination="rift"
assert(Run.cast(s,"aegis"));eq(s.cooldowns.aegis,Run.Abilities.cooldown("aegis",1)*.72)
print("Expedition experience: eight destinations, deterministic offers, one-time selection, workshop, arrival, extra drafts and pause/speed passed")
local Profile=require("../src/shared/Profile")
local Progression=require("../src/shared/Progression")
local p=Profile.clean({cores=100,stats={finishedRuns=1},hangar={hull=2}})
local goal=Progression.recommendUpgrade(p,Run.Meta);assert(goal and goal.id and goal.group)
local after=Profile.apply(p,"purchase","upgrade",goal.id)
local changes=Progression.unlocks(p,after,Run.Campaign,Run.Meta)
assert(#changes==1 and changes[1].kind=="HANGAR" and changes[1].id==goal.id)
print("Progression: affordable upgrade recommendation and save-confirmed notification passed")
return true
