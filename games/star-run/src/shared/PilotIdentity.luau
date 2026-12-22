-- Cosmetic identity: curated labels only (no unfiltered player text), no power.
local I={}
I.Order={"callsign","title","uniform","helmet","badge","emote","decal","departure","pod","celebration"}
I.Names={callsign="Callsign",title="Title",uniform="Flight suit",helmet="Helmet",badge="Insignia",emote="Emote",decal="Hull decal",departure="Departure effect",pod="Recovery capsule",celebration="Victory effect"}
I.Catalog={
    callsign={{id="none",name="Roblox name"},{id="comet",name="Comet"},{id="echo",name="Echo"},{id="sparrow",name="Sparrow"},{id="nova",name="Nova",stat="maxWorld",target=2},{id="ghost",name="Ghost",stat="maxWorld",target=4}},
    title={{id="cadet",name="Starport Cadet"},{id="pilot",name="Flight Pilot",stat="finishedRuns",target=1},{id="pathfinder",name="Pathfinder",stat="maxWorld",target=2},{id="citadel",name="Citadel Veteran",stat="maxWorld",target=4},{id="stargazer",name="Stargazer",daily=3},{id="convoy",name="Convoy Specialist",coop=true}},
    uniform={{id="none",name="Original avatar"},{id="teal",name="Flight crew",color={83,208,222}},{id="orange",name="Rescue crew",color={244,159,72}},{id="sage",name="Expedition crew",color={107,216,167},stat="maxWorld",target=2},{id="indigo",name="Command crew",color={146,121,233},stat="maxWorld",target=4},{id="arctic",name="Arctic flight suit",color={208,232,248},premium=true},{id="ember",name="Ember flight suit",color={193,74,51},premium=true}},
    helmet={{id="none",name="Original headgear"},{id="visor",name="Clear flight visor",color={122,223,246}},{id="gold",name="Solar visor",color={247,197,87},stat="maxWorld",target=2},{id="violet",name="Twilight visor",color={186,156,247},stat="maxWorld",target=4},{id="eclipse",name="Eclipse visor",color={111,133,201},premium=true}},
    badge={{id="none",name="No insignia"},{id="wings",name="Flight wings",color={211,231,248}},{id="star",name="Star insignia",color={249,205,111},stat="maxWorld",target=2},{id="compass",name="Compass insignia",color={94,234,188},daily=3},{id="convoy",name="Convoy insignia",color={180,148,248},coop=true}},
    emote={{id="salute",name="Salute",animation="wave",symbol="SALUTE"},{id="cheer",name="Celebrate",animation="cheer",symbol="GREAT FLIGHT!"},{id="ready",name="Ready up",animation="point",symbol="READY!"},{id="orbit",name="Orbit dance",animation="dance",symbol="STARPORT DANCE"}},
    decal={{id="none",name="Factory markings"},{id="chevron",name="Flight chevrons",color={238,243,251}},{id="rescue",name="Rescue stripes",color={255,172,68}},{id="constellation",name="Constellation markings",color={160,232,255},daily=3},{id="gilded",name="Gilded crest",color={255,214,108},premium=true},{id="eclipse",name="Eclipse markings",color={189,171,249},premium=true}},
    departure={{id="standard",name="Standard thrusters",color={92,229,255}},{id="solar",name="Solar flare",color={255,173,81}},{id="aurora",name="Aurora wake",color={99,240,175},stat="maxWorld",target=2},{id="ion",name="Ion comet",color={168,157,255},premium=true},{id="glacier",name="Glacier wake",color={135,206,255},premium=true},{id="flare",name="Ember wake",color={255,117,75},premium=true}},
    pod={{id="standard",name="Standard capsule",color={230,238,247}},{id="medical",name="Medical capsule",color={102,229,184}},{id="sunrise",name="Sunrise capsule",color={250,177,86},stat="finishedRuns",target=3},{id="royal",name="Royal capsule",color={141,110,233},premium=true}},
    celebration={{id="standard",name="Flight complete",color={93,227,250}},{id="flare",name="Victory flares",color={255,191,85}},{id="constellation",name="Constellation salute",color={142,232,203},stat="maxWorld",target=4},{id="neon",name="Neon victory",color={167,255,92},premium=true}},
}
I.BySlot={}
for slot,list in pairs(I.Catalog) do
    I.BySlot[slot]={}
    for _,spec in ipairs(list) do I.BySlot[slot][spec.id]=spec end
end
function I.owned(p,slot,id,premium)
    if type(slot)~="string" or type(id)~="string" or not I.BySlot[slot] then return false end
    local spec=I.BySlot[slot][id];if not spec then return false end
    if spec.premium then return premium==true end
    if spec.stat then return ((p.stats or {})[spec.stat] or 0)>=spec.target end
    if spec.daily then return (p.dailyDays or 0)>=spec.daily end
    if spec.coop then return (p.bestCoop or 0)>0 end
    return true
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
    if type(value)~="table" or not I.owned(p,value.slot,value.id,value.verifiedPremium==true) then return false end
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
function I.requirement(spec)
    if spec.premium then return "Comes with the Starport Paint Collection game pass. It only changes how things look." end
    if spec.daily then return "Finish the Daily on "..spec.daily.." different days" end
    if spec.coop then return "Finish a Convoy run" end
    if spec.stat=="maxWorld" then return "Clear World "..spec.target end
    if spec.stat=="finishedRuns" then return "Finish "..spec.target.." runs" end
    return "Available"
end
return I
