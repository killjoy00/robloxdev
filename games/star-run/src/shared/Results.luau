-- Run-local authoritative accounting. Effective damage only, not overkill.
local R={}
R.TakenNames={training_overload="Scripted extraction",chaff="Small shots",ordnance="Missiles",beam="Heavy beams",mine="Mines",slag="Molten slag",ion="Ion",corrosion="Corrosion",heat="Heat",gravity="Gravity",disrupt="Disruption",void="Void",unknown="Other damage"}
R.Tips={beam="Use Aegis when the beam warning appears, or interrupt with EMP.",ordnance="Flak clears missiles, mines and slag.",chaff="Barrier blocks small shots; Deflector turns them into shields.",mine="Flak or Nova clears mines; Pulse and Seekers can shoot rival mines.",slag="Clear slag with Flak before it reaches your ship.",ion="Capacitor restores shield and clears ion suppression.",corrosion="Prioritize corroding enemies and invest in repair or insulation.",heat="Use Jammer to interrupt the volley and Insulation to shorten heat.",gravity="Chrono and Jammer help control crowded waves.",disrupt="Use EMP or Jammer to prevent disruption shots.",void="Save an immunity ability for the Regent's shield-bypassing volley.",unknown="Build up hull, shields and defense abilities."}
R.SpecialNames={wing_pulse="Wing pulse cannons",wing_seeker="Wing seeker pods",wing_arc="Wing arc coils",wing_lance="Wing prism lances",convoy_escort="Convoy wing guns",convoy_barrage="Convoy strike wing",ace="Ace bonus volley",turret="Engineer turret",drone="Fleet escorts",tactician="Tactician counter",scavenger="Salvager shockwave",execution="Execution Network",storm="Storm Circuit",prism_engine="Prism Hunter",fortress="Fortress Reactor",captured="Hijacked ships",captured_missile="Hijacked ships",salvage_sortie="Salvage Carrier",seeker_shard="Seeker pods",rocket="Barrage",reflection="Aegis reflection",unknown="Other attacks"}
function R.new()
    return {dealt={},taken={},takenSources={},casts={},totalDealt=0,totalTaken=0,hullLost=0,shieldLost=0,abilityUses=0,blocked=0,projectileDamage=0}
end
local function add(t,k,n)
    if n>0 then t[k]=(t[k] or 0)+n end
end
function R.deal(s,key,n)
    if n<=0 then return end
    local r=s.results
    add(r.dealt,key or "unknown",n); r.totalDealt+=n
end
function R.take(s,key,source,hull,shield)
    local n=hull+shield
    if n<=0 then return end
    local r=s.results
    add(r.taken,key or "unknown",n); add(r.takenSources,source or "unknown",n)
    r.totalTaken+=n; r.hullLost+=hull; r.shieldLost+=shield
end
function R.cast(s,key)
    s.results.abilityUses+=1; add(s.results.casts,key,1)
end
function R.snapshot(s)
    local r=table.clone(s.results)
    for _,k in ipairs({"dealt","taken","takenSources","casts"}) do r[k]=table.clone(r[k]) end
    return r
end
function R.rows(map)
    local rows={}
    for id,n in pairs(map or {}) do if n>0 then table.insert(rows,{id=id,value=n}) end end
    table.sort(rows,function(a,b) return a.value==b.value and a.id<b.id or a.value>b.value end)
    return rows
end
function R.name(id,Catalog,Build)
    return R.SpecialNames[id] or (Catalog.ById[id] and Catalog.ById[id].name) or (Build.Weapons[id] and Build.Weapons[id].name) or R.TakenNames[id] or string.gsub(id,"_"," ")
end
return R
