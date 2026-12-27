-- Cosmetic identity: curated labels only (no unfiltered player text), no power.
local I={}
local Packs=if script then require(script.Parent.CosmeticProduct) else require("./CosmeticProduct")
I.Packs=Packs
-- Clearing this many Worlds with one ship masters it.
I.MasterWorlds=25
I.Ships={"vanguard","kestrel","bulwark","wraith","arcwing","haven","lancer"}
I.Order={"callsign","title","uniform","helmet","badge","emote","decal","departure","pod","celebration"}
I.Names={callsign="Callsign",title="Title",uniform="Flight suit",helmet="Helmet",badge="Insignia",emote="Emote",decal="Hull decal",departure="Departure effect",pod="Recovery capsule",celebration="Victory effect"}
I.Catalog={
    callsign={{id="none",name="Roblox name"},{id="comet",name="Comet"},{id="echo",name="Echo"},{id="sparrow",name="Sparrow"},{id="nova",name="Nova",stat="maxWorld",target=2},{id="ghost",name="Ghost",stat="maxWorld",target=4}},
    title={{id="cadet",name="Starport Cadet"},{id="pilot",name="Flight Pilot",stat="finishedRuns",target=1},{id="pathfinder",name="Pathfinder",stat="maxWorld",target=2},{id="citadel",name="Citadel Veteran",stat="maxWorld",target=4},{id="stargazer",name="Stargazer",daily=3},{id="convoy",name="Convoy Specialist",coop=true},{id="regular",name="Daily Regular",stat="bestStreak",target=30},{id="master",name="Ship Master",masters=1},{id="fleet",name="Fleet Commander",masters=7},{id="deepflyer",name="Deep Flyer",stat="maxEndless",target=3},{id="endlessace",name="Endless Ace",stat="maxEndless",target=7},{id="ascendant",name="Ascendant",stat="maxEndless",target=12},{id="bigspender",name="Big Spender",cores=5000},{id="supporter",name="Supporter",pack="supporter"}},
    uniform={{id="none",name="Original avatar"},{id="teal",name="Flight crew",color={83,208,222}},{id="orange",name="Rescue crew",color={244,159,72}},{id="sage",name="Expedition crew",color={107,216,167},stat="maxWorld",target=2},{id="indigo",name="Command crew",color={146,121,233},stat="maxWorld",target=4},{id="arctic",name="Arctic flight suit",color={208,232,248},pack="collection"},{id="crimson",name="Crimson flight suit",color={205,48,72},cores=500},{id="ember",name="Ember flight suit",color={193,74,51},pack="collection"},{id="nebula",name="Nebula flight suit",color={176,88,232},pack="cosmic"}},
    helmet={{id="none",name="Original headgear"},{id="visor",name="Clear flight visor",color={122,223,246}},{id="gold",name="Solar visor",color={247,197,87},stat="maxWorld",target=2},{id="violet",name="Twilight visor",color={186,156,247},stat="maxWorld",target=4},{id="mirror",name="Mirror visor",color={226,232,238},cores=500},{id="eclipse",name="Eclipse visor",color={111,133,201},pack="collection"},{id="nebula",name="Nebula visor",color={255,112,214},pack="cosmic"}},
    badge={{id="none",name="No insignia"},{id="wings",name="Flight wings",color={211,231,248}},{id="star",name="Star insignia",color={249,205,111},stat="maxWorld",target=2},{id="compass",name="Compass insignia",color={94,234,188},daily=3},{id="convoy",name="Convoy insignia",color={180,148,248},coop=true},{id="supernova",name="Supernova insignia",color={255,196,64},pack="supporter"}},
    emote={{id="salute",name="Salute",animation="wave",symbol="SALUTE"},{id="cheer",name="Celebrate",animation="cheer",symbol="GREAT FLIGHT!"},{id="ready",name="Ready up",animation="point",symbol="READY!"},{id="orbit",name="Orbit dance",animation="dance",symbol="STARPORT DANCE"}},
    decal={{id="none",name="Factory markings"},{id="chevron",name="Flight chevrons",color={238,243,251}},{id="rescue",name="Rescue stripes",color={255,172,68}},{id="constellation",name="Constellation markings",color={160,232,255},daily=3},{id="gilded",name="Gilded crest",color={255,214,108},pack="collection"},{id="bolt",name="Lightning bolts",color={255,226,77},shape="bolt",cores=750},{id="eclipse",name="Eclipse markings",color={189,171,249},pack="collection"},{id="comet",name="Comet streaks",color={255,96,190},shape="comet",pack="cosmic"}},
    departure={{id="standard",name="Standard thrusters",color={92,229,255}},{id="solar",name="Solar flare",color={255,173,81}},{id="aurora",name="Aurora wake",color={99,240,175},stat="maxWorld",target=2},{id="ion",name="Ion comet",color={168,157,255},pack="collection"},{id="glacier",name="Glacier wake",color={135,206,255},pack="collection"},{id="rose",name="Rose wake",color={255,120,170},cores=750},{id="flare",name="Ember wake",color={255,117,75},pack="collection"},{id="nebula",name="Nebula wake",color={214,96,255},pack="cosmic"},{id="supernova",name="Supernova trail",color={255,196,64},pack="supporter"}},
    pod={{id="standard",name="Standard capsule",color={230,238,247}},{id="medical",name="Medical capsule",color={102,229,184}},{id="sunrise",name="Sunrise capsule",color={250,177,86},stat="finishedRuns",target=3},{id="gold",name="Gold capsule",color={240,190,70},cores=1000},{id="royal",name="Royal capsule",color={141,110,233},pack="collection"},{id="cosmic",name="Cosmic capsule",color={226,92,196},pack="cosmic"}},
    celebration={{id="standard",name="Flight complete",color={93,227,250}},{id="flare",name="Victory flares",color={255,191,85}},{id="constellation",name="Constellation salute",color={142,232,203},stat="maxWorld",target=4},{id="golden",name="Golden victory",color={255,214,82},cores=1000},{id="neon",name="Neon victory",color={167,255,92},pack="collection"},{id="cosmic",name="Cosmic victory",color={255,108,226},pack="cosmic"}},
}
I.BySlot={}
for slot,list in pairs(I.Catalog) do
    I.BySlot[slot]={}
    for _,spec in ipairs(list) do I.BySlot[slot][spec.id]=spec end
end
-- One rule for every look, whether it is ship paint or part of an outfit.
-- `key` is "slot:id". `ship` only matters for looks earned one ship at a time.
function I.unlocked(p,spec,packs,key,ship)
    if spec.pack then return Packs.owns(packs,spec.pack) end
    if spec.cores then return (p.looks or {})[key]==true end
    if spec.mastery then return I.mastery(p,ship)[spec.mastery]>=spec.target end
    if spec.masters then return I.mastered(p)>=spec.masters end
    if spec.stat then return ((p.stats or {})[spec.stat] or 0)>=spec.target end
    if spec.daily then return (p.dailyDays or 0)>=spec.daily end
    if spec.coop then return (p.bestCoop or 0)>0 end
    if spec.referral then return p.wingmate~=nil end
    return true
end
function I.mastery(p,ship)
    local row=(p.mastery or {})[ship] or {}
    return {worlds=row.worlds or 0,wins=row.wins or 0}
end
function I.mastered(p)
    local n=0
    for _,ship in ipairs(I.Ships) do if I.mastery(p,ship).worlds>=I.MasterWorlds then n+=1 end end
    return n
end
function I.owned(p,slot,id,packs)
    if type(slot)~="string" or type(id)~="string" or not I.BySlot[slot] then return false end
    local spec=I.BySlot[slot][id];if not spec then return false end
    return I.unlocked(p,spec,packs,slot..":"..id)
end
function I.clean(p,v)
    p.identity={}
    for _,slot in ipairs(I.Order) do
        local id=type(v)=="table" and v[slot]
        -- Entitlement is evaluated on the server at display/equip time, not
        -- stored as trusted truth in the profile.
        local spec=type(id)=="string" and I.BySlot[slot][id]
        p.identity[slot]=spec and id or I.Catalog[slot][1].id
    end
end
function I.equip(p,value)
    if type(value)~="table" or not I.owned(p,value.slot,value.id,value.verifiedPremium) then return false end
    p.identity[value.slot]=value.id;return true
end
function I.effective(p,premium)
    local result={}
    for _,slot in ipairs(I.Order) do
        local id=(p.identity or {})[slot]
        result[slot]=I.owned(p,slot,id,premium) and id or I.Catalog[slot][1].id
    end
    return result
end
-- What a locked look takes, with progress where there is any.
function I.requirement(spec,p,ship)
    local function progress(n,target) return p and target>1 and " ("..math.min(n,target).."/"..target..")" or "" end
    local stats=p and p.stats or {}
    if spec.pack then return "Comes with the "..Packs.Packs[spec.pack].name.."." end
    if spec.cores then return "Costs "..spec.cores.." Cores." end
    if spec.mastery=="worlds" then return "Clear "..spec.target.." Worlds with this ship."..progress(p and I.mastery(p,ship).worlds or 0,spec.target) end
    if spec.mastery=="wins" then return "Clear all four Worlds in one run with this ship." end
    if spec.masters then return (spec.masters==1 and "Unlock Master paint on any ship." or "Unlock Master paint on all "..spec.masters.." ships.")..progress(p and I.mastered(p) or 0,spec.masters) end
    if spec.daily then return "Finish the Daily on "..spec.daily.." different days."..progress(p and p.dailyDays or 0,spec.daily) end
    if spec.coop then return "Finish a Convoy run." end
    if spec.referral then return "Invite a friend who's new to Star/Run. When they finish a run, you both get it." end
    if spec.stat=="bestStreak" then return "Finish the Daily "..spec.target.." days in a row."..progress(stats.bestStreak or 0,spec.target) end
    if spec.stat=="maxEndless" then return "Clear "..spec.target.." Endless sectors in one run."..progress(stats.maxEndless or 0,spec.target) end
    if spec.stat=="maxWorld" then return "Clear World "..spec.target.."." end
    if spec.stat=="finishedRuns" then return "Finish "..spec.target.." runs."..progress(stats.finishedRuns or 0,spec.target) end
    return ""
end
return I
