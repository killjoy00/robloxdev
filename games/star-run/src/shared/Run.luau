-- Pure deterministic combat simulation. No Roblox APIs; usable in Luau CLI tests.
local Run = {}
local Catalog=if script then require(script.Parent.Abilities) else require("./Abilities")
Run.Abilities=Catalog
local Build=if script then require(script.Parent.Build) else require("./Build")
Run.Build=Build
local Campaign=if script then require(script.Parent.Campaign) else require("./Campaign")
Run.Campaign=Campaign
local Meta=if script then require(script.Parent.Meta) else require("./Meta")
Run.Meta=Meta
local Arsenal=if script then require(script.Parent.Arsenal) else require("./Arsenal")
Run.Arsenal=Arsenal
local Rival=if script then require(script.Parent.Rival) else require("./Rival")
Run.Rival=Rival
local Engines=if script then require(script.Parent.Engines) else require("./Engines")
Run.Engines=Engines
local Choices=if script then require(script.Parent.Choices) else require("./Choices")
local Pacing=if script then require(script.Parent.Pacing) else require("./Pacing")
local Spacing=if script then require(script.Parent.Spacing) else require("./Spacing")
Run.Choices=Choices; Run.Pacing=Pacing
local Bosses=if script then require(script.Parent.Bosses) else require("./Bosses")
Run.Bosses=Bosses
local Passives=if script then require(script.Parent.Passives) else require("./Passives")
Run.Passives=Passives
local Drafts=if script then require(script.Parent.Drafts) else require("./Drafts")
Run.Drafts=Drafts
local Flow=if script then require(script.Parent.DraftFlow) else require("./DraftFlow")
Run.DraftFlow=Flow
local Results=if script then require(script.Parent.Results) else require("./Results")
Run.Results=Results
local Expeditions=if script then require(script.Parent.Expeditions) else require("./Expeditions")
Run.Expeditions=Expeditions
local Continuation=if script then require(script.Parent.Continuation) else require("./Continuation")
Run.Continuation=Continuation
local Curve=if script then require(script.Parent.Curve) else require("./Curve")
Run.Curve=Curve
local Course=if script then require(script.Parent.Course) else require("./Course")
Run.Course=Course
local Opening=if script then require(script.Parent.Opening) else require("./Opening")
Run.Opening=Opening
-- Where the autopilot is at any moment. Flights saved before the course stay at the old fixed spot.
local courses=setmetatable({},{__mode="k"})
local function shipAt(s,t)
    if not s.course then return 0,12 end
    local c=courses[s]
    if not c then c=Course.new(s.seed,s.courseShip,s.courseWing);courses[s]=c end
    return Course.at(c,t)
end
Run.shipAt=shipAt
Run.stage=Continuation.stage
local Endless=Continuation.Endless
local Modes=if script then require(script.Parent.FlightModes) else require("./FlightModes")
Run.Modes=Modes
local Convoy=if script then require(script.Parent.Convoy) else require("./Convoy")
Run.Convoy=Convoy
Run.Upgrades = {
    {id="damage", name="Pulse amplifier", description="+6 gun damage"},
    {id="rate", name="Rapid fire", description="Your guns fire 14% faster."},
    {id="hull", name="Hull plating", description="+20 max hull and repair 20"},
    {id="shield", name="Shield reserve", description="+18 max shield and recharge 18"},
    {id="repair", name="Field repair", description="Repair 45 hull and recharge 20 shield"},
}
Run.Hangar=Meta.Hangar
local function rand(s)
    s.rng = (s.rng * 48271) % 2147483647
    return s.rng / 2147483647
end
local function spawn(s,kind,x,z,noPack)
    local stage=Continuation.stage(s)
    local a=Campaign.Enemies[kind]
    local isBoss=Campaign.isBoss(kind)
    if isBoss then a={stage.bossHp,16,2.0,1.2,"ordnance",nil,5} end
    local cap=s.director.enabled and (isBoss and Pacing.PhysicalCap-2 or Pacing.PhysicalCap-3) or 19
    if not a or #s.enemies>=cap then return nil end
    s.serial+=1
    local e={id=s.serial,kind=kind,x=x,z=z or -29,hp=a[1],maxHp=a[1],damage=a[2]*stage.damage,interval=a[3],speed=a[4],
        shotKind=a[5],status=a[6],xp=a[7],fire=1.6+rand(s)*1.8,blink=2.7,spawnClock=5.5}
    if Endless.on(s) and not isBoss then local hp,hit=Endless.ships(kind,s.endlessDepth);e.maxHp*=hp;e.damage*=hit end
    if stage.enemyHealth and not isBoss then e.maxHp*=stage.enemyHealth;e.hp=e.maxHp;e.damage*=stage.enemyDamage;e.interval/=stage.enemyFire end
    if s.mode=="archive" and not isBoss then e.noReward=true end
    if s.director.enabled and not isBoss and (z==nil or z<=-24) then
        e.z=-23; e.entryUntil=s.t+.85
    end
    table.insert(s.enemies,e)
    s.seenEnemies=s.seenEnemies or {};s.seenEnemies[kind]=true
    if isBoss and stage.modules then
        for i,name in ipairs(stage.modules) do
            s.serial+=1
            local offset=i==1 and -5.8 or 5.8
            table.insert(s.enemies,{id=s.serial,kind="module",name=name,parent=e.id,offset=offset,x=x+offset,z=e.z+2,
                hp=stage.moduleHp,maxHp=stage.moduleHp,damage=8*stage.damage,interval=3.5,speed=0,shotKind=s.world==3 and "slag" or "ordnance",status=s.world==2 and "ion" or (s.world==3 and "heat" or "gravity"),xp=2,fire=2.5,moduleBonus=1+.06*(s.meta.module_breaker or 0)})
        end
        e.moduleShield=s.world==4
        e.ventArmor=s.world==3
    end
    local size=not noPack and Pacing.packSize(s,kind) or 1
    if size>1 and #s.enemies+size-1<=cap then
        local pack={id=e.id,size=size,fire=e.fire,tick=-1}
        e.pack=pack; e.maxHp=e.maxHp*1.08/size; e.hp=e.maxHp
        for i=2,size do
            local member=table.clone(e); s.serial+=1; member.id=s.serial
            member.x=math.clamp(x+(i%2==0 and -1 or 1)*math.ceil((i-1)/2)*1.65,-14,14)
            member.z=e.z-1.1*math.floor(i/2); member.xp=0; member.packFollower=true
            table.insert(s.enemies,member)
        end
    end
    return e
end
local function newBossPart(s,core,offset,index)
    local stage=Continuation.stage(s)
    if #s.enemies>=Pacing.PhysicalCap then error("boss objective capacity invariant") end
    s.serial+=1
    local name=s.world==3 and (index==3 and "Final cooling vent" or (index==1 and "New left vent" or "New right vent")) or (index==1 and "New left pylon" or "New right pylon")
    local hp=stage.moduleHp
    local part={id=s.serial,kind="module",name=name,parent=core.id,offset=offset,x=core.x+offset,z=core.z+2,hp=hp,maxHp=hp,damage=8*stage.damage,interval=3.5,speed=0,shotKind=s.world==3 and "slag" or "ordnance",status=s.world==3 and "heat" or "gravity",xp=0,fire=2.5,moduleBonus=1+.06*(s.meta.module_breaker or 0),noReward=true,phaseObjective=true}
    table.insert(s.enemies,part)
end
for _,id in ipairs(Build.SystemOrder) do table.insert(Run.Upgrades,Build.Systems[id]) end
for _,card in ipairs(Engines.Cards) do table.insert(Run.Upgrades,card) end
for _,id in ipairs(Passives.Missing) do table.insert(Run.Upgrades,Passives.Specs[id]) end
local passive={}
for _,u in ipairs(Run.Upgrades) do passive[u.id]=u end
for _,id in ipairs(Build.WeaponOrder) do table.insert(Run.Upgrades,Build.Weapons[id]) end
for _,id in ipairs(Catalog.Order) do
    local a=Catalog.ById[id]
    table.insert(Run.Upgrades,{id=id,name=a.name,description=a.description,ability=true})
end
for _,id in ipairs(Catalog.FusionOrder) do
    local f=Catalog.Fusions[id]
    table.insert(Run.Upgrades,{id=id,name=f.name,description=f.description,ability=true,fusion=true})
end
function Run.cost(id,rank)
    return Meta.price(id,rank)
end
function Run.new(seed,hangar,shipId,pilotId,rival,artifactId,enhancedPacing)
    hangar=Meta.cleanRanks(hangar)
    local spec=Campaign.Ships[shipId or "vanguard"] or Campaign.Ships.vanguard
    local pilot=Meta.Pilots[pilotId or "rookie"] or Meta.Pilots.rookie
    local h=spec.hull+12*hangar.hull
    local sh=spec.shield+10*hangar.shield+(pilot.id=="engineer" and 20 or 0)
    local weapons=table.clone(spec.weapons)
    if hangar.pulse_start>0 then weapons.pulse=math.max(2,weapons.pulse or 0) end
    if hangar.seeker_start>0 then weapons.seeker=math.max(2,weapons.seeker or 0) end
    if hangar.arc_start>0 then weapons.arc=(weapons.arc or 0)+1 end
    if hangar.lance_start>0 then weapons.lance=math.max(1,weapons.lance or 0) end
    artifactId=Choices.Artifacts[artifactId] and artifactId or "standard"
    if artifactId=="glass_fleet" then h*=.50; sh*=1.25 elseif artifactId=="drone_armada" then weapons={} end
    return {results=Results.new(),seenEnemies={},difficulty="normal",mode="campaign",endlessDepth=0,endlessCleared=0,signalCount=0,signalStatus="",signalUntil=0,speed=1,expeditions=false,routeOffers={},routeHistory={},routePicks=0,artifactId=artifactId,parityProgression=enhancedPacing==true,fusionDeclined={},pendingSwap=nil,pendingFusion=nil,curatedOffer=nil,critRng=(math.floor(seed)%2147483646+137)%2147483646+1,critCount=0,director=Pacing.new(enhancedPacing),prototypes={},prototypeOffers={},pendingEvolutions={},safeguardUsed=false,merchantPact=false,merchantSeen={},merchantOffers={},merchantStep="",merchantSelected=nil,merchantTrades={},merchantReceipt="",merchantAt=math.huge,seed=math.floor(seed)%2147483646+1,rival=Rival.clean(rival),rivalSpawned=false,rivalOutcome=nil,rivalBeam=false,rivalBeamDamage=0,rivalBeamLanes={},rivalBeamSource=nil,rivalMinesDestroyed=0,rivalCue="",rivalEncounterWorld=nil,lastKillingSource=nil,deathWorld=nil,rng=math.floor(seed)%2147483646+1,phase="combat",t=0,worldT=0,world=1,stageClears=0,worldBonus=0,shipId=spec.id,pilotId=pilot.id,meta=hangar,serial=0,kills=0,level=1,xp=0,need=3,hull=h,maxHull=h,shield=sh,maxShield=sh,
        damage=12,hangarDamage=0,interval=.48,fire=.15,aegis=0,nova=0,guard=0,regen=0,spawnIn=.1,openerIndex=1,boss=false,
        enemies={},bullets={},friendly={},mines={},offers={},ranks={},slots={spec.signature},abilityRanks={[spec.signature]=1+hangar.signature_rank},cooldowns={[spec.signature]=0},
        consumed={},consumedRanks={},engine=Engines.new(),weaponRanks=weapons,evolutions={},evolutionWeapon=nil,mutation=nil,mutationOffers={},labSeen=false,arsenalProc=0,lastArsenalProc="",weaponTimers={seeker=0,arc=0,lance=0},weaponEvents={},weaponSerial=0,xpRemainder=0,synergyFlags={},linkFlags={},
        statuses={},prevented=0,swarmSeen=false,bossPattern=5,bossPhase=1,bossCue="",bossAttack=0,bossAttackIn=2.2,bossBeamDamage=0,bossEmitters={},bossSurge=false,bossCoolingUntil=0,bossBayIn=3,permanentFire=.1,beamsCancelled=0,rerolls=hangar.rerolls+(pilot.id=="tactician" and 1 or 0),banishes=hangar.banishes,skips=hangar.skips,banished={},firstCasts={},emergencyUsed=false,secondWindUsed=false,pilotProc=0,lastPilotProc="",aceChain=0,aceLastKill=-100,aceVolley=0,engineerTurret=0,engineerFire=0,engineerService=false,hunterMark=0,hunterMarkTime=0,hunterNext=0,counterUntil=-1,counterUsed=false,counterPending=false,
        effects={},repairRate=0,escortDamage=0,escortCount=0,guardCount=0,escortFire=0,guardFire=0,salvageCores=0,salvageWindow=0,
        destroyId=0,lastDestroy="",destroyEvents={},shieldBreakId=0,friendlyFireId=0,lastFriendlyFire="",shotId=0,shotX=0,shotZ=0,castId=0,lastCast="",castX=0,castZ=12,px=0,pz=12,decoyX=8,decoyZ=12,hitId=0,lastHit="",beam=0,beamIn=7,beamEvent=0,lastBeam="",cores=0,reason=""}
end
function Run.enableDraftFlow(s,policy) return Flow.enable(s,policy or "balanced") end
function Run.configureReleaseFlow(s)
    local policy=Flow.releasePolicy()
    if policy then return Flow.enable(s,policy) end
    -- Do not rewrite a checkpoint or a run that has already begun.
    return s.t==0 and s.draftFlow==nil
end
-- New flights only, after any Convoy is set up. A flight in progress keeps the path it started with.
function Run.enableCourse(s)
    if s.t~=0 or s.course then return false end
    s.course=Course.Version;s.courseShip=s.shipId;s.courseWing=s.coopSize~=nil;return true
end
-- Where the ship will be when the charging beam fires. Beams wait there for it.
function Run.beamAim(s)
    if s.beam<=0 then return s.px,s.pz end
    local slowed=s.mode=="archive" and 0 or s.effects.chrono or 0
    local left=s.beam<=slowed*.42 and s.beam/.42 or slowed+s.beam-slowed*.42
    return shipAt(s,s.t+left)
end
-- New solo campaign flights only. Never rewrites a checkpoint or a standardized mode.
function Run.configureCurve(s)
    if s.t~=0 or s.dailyDay or s.firstFlight or s.coopSize or s.curve or s.mode~="campaign" or not Flow.enable(s,Curve.Draft) then return false end
    s.curve=Curve.Version;s.opening=Opening.Version;return true
end
function Run.enableExpeditions(s)
    if s.dailyDay or s.firstFlight or s.world~=1 or s.t~=0 then return false end
    s.expeditions=true;return true
end
function Run.pause(s,paused)
    if type(paused)~="boolean" or s.firstFlight or s.coopSize then return false end
    if paused and s.phase=="combat" then s.phase="paused";return true end
    if not paused and s.phase=="paused" then s.phase="combat";return true end
    return false
end
function Run.newDaily(day,setup)
    setup=setup or Modes.daily(day,Meta)
    local s=Run.new(setup.seed,setup.hangar,setup.ship,setup.pilot,nil,"standard",true)
    s.dailyDay=day;s.dailyVersion=Modes.Version;s.merchantAt=math.huge;s.difficulty="normal"
    return s
end
function Run.setDifficulty(s,id)
    if s.t~=0 or s.firstFlight or s.dailyDay or not Modes.Difficulties[id] then return false end
    s.difficulty=id;return true
end
function Run.setSpeed(s,value)
    if s.coopSize or s.firstFlight or (s.phase~="paused" and s.phase~="combat") or not table.find({.5,1,2,3},value) then return false end
    s.speed=value;return true
end
function Run.configureConvoy(s,roster)
    if s.t~=0 or s.firstFlight or s.dailyDay or s.coopSize then return false end
    local members=Convoy.new(roster);if not members then return false end
    for _,m in ipairs(members) do if not Campaign.Ships[m.shipId] or not Meta.Pilots[m.pilotId] then return false end end
    s.convoy=members;s.coopSize=#members;s.rival=nil;s.difficulty="normal";s.speed=1
    s.coopEvent=0;s.coopMessage=""
    Convoy.init(s,Campaign,Meta)
    Run.enableExpeditions(s);return true
end
function Run.newFirstFlight(seed,recovery)
    local s=Run.new(seed,{},"vanguard","rookie",nil,"standard",true)
    s.firstFlight=true; s.firstFlightRecovery=recovery==true; s.guideBeat="autopilot"; s.guideStage=0; s.need=1000000
    return s
end
local function refreshBuild(s)
    s.synergyFlags=Build.synergies(s,Catalog)
    s.linkFlags=Build.links(s)
    Engines.refresh(s)
    if s.synergyFlags.swarm then s.swarmSeen=true end
end
local function rankOf(s,id)
    return s.ranks[id] or 0
end
local function meta(s,id) return s.meta[id] or 0 end
local function proc(s,name) s.pilotProc+=1; s.lastPilotProc=name end
local function gunPower(s,id)
    local flags,links=s.synergyFlags,s.linkFlags
    local p=(1+.10*meta(s,"damage"))
    if s.parityProgression then p*=1+Passives.bonus(s,"munitions",.08,.14,.22)
    else p*=1+.05*rankOf(s,"targeting") end
    if s.hull<s.maxHull*.60 then p*=1+Passives.bonus(s,"last_stand",.03,.10,.20) end
    if flags.fortress then p*=.82 end
    if flags.assault then p*=1.28 end
    if flags.control then p*=.88 end
    if flags.salvager then p*=.82 end
    if flags.swarm then p*=.90 end
    if links.smart_pulse and id=="pulse" then p*=1.20 end
    if links.guided_payload then p*=id=="seeker" and 1.25 or 1.05 end
    if links.lance_sight and id=="lance" then p*=1.35 end
    if id=="seeker" and not s.parityProgression then p*=1+.10*rankOf(s,"munitions") end
    if (s.effects.focus or 0)>0 then p*=1.8 end
    if s.shipId=="vanguard" then p*=1+.10*s.stageClears end
    if s.shipId=="bulwark" then p*=1.15 end

    if s.shipId=="arcwing" and id=="arc" then p*=1.30 end
    if s.shipId=="lancer" and id=="lance" then p*=2 end
    if id~="pulse" then p*=1+.10*s.hangarDamage end
    if id=="pulse" or id=="arc" or id=="lance" then p*=1+.05*meta(s,id.."_tuning") end
    if id=="seeker" then p*=1+.05*meta(s,"ordnance_damage") end
    if s.pilotId=="ace" and id=="pulse" then p*=1.25 end
    if s.pilotId=="hunter" and id=="seeker" then p*=1.30 end
    if s.pilotId=="daredevil" and s.hull<s.maxHull*.5 then p*=1.25 end
    if s.artifactId=="glass_fleet" then p*=1.50 end
    if s.merchantPact then p*=1.35 end
    if s.prototypes.bastion_lattice then p*=.88 end
    if s.prototypes.volatile_core then p*=1.55 end
    if s.prototypes.null_harmonics then p*=.88 end
    if s.prototypes.salvage_charter then p*=.85 end
    if s.prototypes.emergency_safeguard then p*=.90 end
    p*=Expeditions.factor(s,"power")
    if s.shield>s.maxShield*.5 then p*=Expeditions.factor(s,"shieldPower") end
    return p
end
local function timer(s,key,value)
    s.effects[key]=math.max(s.effects[key] or 0,value)
end
local function active(s,key)
    return (s.effects[key] or 0)>0
end
local function cancelBeam(s)
    if s.beam>0 then
        s.prevented+=s.rivalBeam and s.rivalBeamDamage or (s.bossBeamDamage>0 and Bosses.beamDamage(s) or 37*Continuation.stage(s).damage)
        s.bossBeamDamage=0; s.bossEmitters={}; s.rivalBeamLanes={}; s.rivalBeamSource=nil
        s.beam=0; s.rivalBeam=false; s.beamIn=7; s.beamEvent+=1; s.lastBeam="cancelled"; s.beamsCancelled+=1
        s.beamOutcome="cancelled";s.beamOutcomeEvent=s.beamEvent
        return true
    end
    return false
end
local function payout(s,win)
    local pay=s.curve and Curve.Pay or Curve.LegacyPay
    local base=math.floor(s.kills/pay.killsPerCore)+math.floor(s.t/15)+(win and pay.win or pay.base)+s.salvageCores+s.worldBonus
    base=base+2*meta(s,"stipend")
    return Modes.reward(math.floor(base*(1+.08*meta(s,"cores"))*(s.synergyFlags.salvager and 1.25 or 1)*(s.pilotId=="scavenger" and 1.15 or 1)*(s.prototypes.salvage_charter and 1.75 or 1)+.5),s.difficulty)
end
local function finish(s,win,reason)
    if s.rivalSpawned and not s.rivalOutcome then s.rivalOutcome="escaped" end
    s.phase="ended";s.win=win;s.reason=reason
    s.cores=payout(s,win)
    if s.mode=="endless" then s.win=true;s.cores=math.max(s.campaignPayout or 0,s.endlessBank or 0) end
    if s.mode=="archive" then s.archiveWon=win;s.win=true;s.cores=s.campaignPayout end
    if s.firstFlight then s.win=false; s.stageClears=0; s.cores=s.firstFlightRecovery and 15 or 0 end
    s.bullets={}; s.friendly={}; s.mines={}; s.engine.allies={}
    s.beam=0; s.rivalBeam=false; s.rivalBeamLanes={}; s.rivalBeamSource=nil; s.guard=0; s.effects={}; s.statuses={}
end
local function heal(s,value)
    s.hull=math.min(s.maxHull,s.hull+value)
end
local function shield(s,value)
    s.shield=math.min(s.maxShield,s.shield+value)
end
local function lifeCheck(s,reason)
    if s.hull<=0 and meta(s,"second_wind")>0 and not s.secondWindUsed then
        s.secondWindUsed=true; s.hull=s.maxHull*(.25+.15*(meta(s,"second_wind")-1)); s.guard=math.max(s.guard,1.5); proc(s,"SECOND WIND")
    end
    if s.hull<=0 then
        if s.coopSize and Convoy.downCommand(s) then return end
        finish(s,false,s.coopSize and "Everyone in the Convoy went down" or reason); return
    end
    if s.hull<=s.maxHull*.25 and meta(s,"emergency")>0 and not s.emergencyUsed then
        s.emergencyUsed=true; s.guard=math.max(s.guard,1.5+.5*(meta(s,"emergency")-1)); proc(s,"EMERGENCY FIELD")
    end
end
local function deployTurret(s)
    s.engineerTurret=8; s.engineerFire=.1; proc(s,"ENGINEER TURRET")
end
local function hurtFlagship(s,d,kind,status,bossShot,source)
    d*=Expeditions.factor(s,"defense")
    s.hitId+=1
    if s.pilotId=="tactician" and not s.counterUsed and s.t<=s.counterUntil then s.counterUsed=true; s.counterPending=true; proc(s,"TACTICIAN BONUS") end
    -- Scale before damage prevention so training statistics reflect the actual threat.
    if s.firstFlight then d*=kind=="beam" and .35 or .055 end
    local trackedBeam=kind=="beam" and source~="raid" and s.lastBeam=="fired" and s.beamEvent>0
    if s.guard>0 or (kind=="chaff" and active(s,"barrier")) then
        s.lastHit="blocked"; s.prevented+=d; s.results.blocked+=d
        if trackedBeam then s.blockedBeamDamage=d;s.beamOutcome="blocked";s.beamOutcomeEvent=s.beamEvent end
        return
    end
    if status or kind=="void" then d*=Passives.statusDamage(s) end
    if kind=="beam" or Campaign.isHeavy(kind) then d*=(1-.03*meta(s,"beam_plating"))*(1-Passives.bonus(s,"ablative",.03,.05,.05)) end
    if bossShot and kind~="beam" then d*=1-.05*meta(s,"point_defense") end
    if s.shipId=="bulwark" and (kind=="beam" or Campaign.isHeavy(kind)) then s.prevented+=d*.5; d*=.5 end
    if kind=="chaff" then
        local reduction=.07*rankOf(s,"armor")+(s.linkFlags.reinforced_plating and .08 or 0)+(s.shipId=="bulwark" and .15 or 0)
        local after=math.max(d*.25,d*math.max(.5,1-reduction)-.12*meta(s,"armor")-Passives.extra(s,"armor",.65,1.10)); s.prevented+=d-after; d=after
    end
    s.regen=s.firstFlight and .65 or (s.linkFlags.shield_cycle and 2.8 or 4)
    local oldShield=s.shield
    local bypass=kind=="void" and d*.35 or 0
    local absorbed=math.min(s.shield,d-bypass)
    s.shield-=absorbed
    if oldShield>0 and s.shield<=0 then
        s.shieldBreakId+=1
        s.regen=math.max(.1,s.regen-.2*meta(s,"shield_restart"))
        if s.pilotId=="engineer" then deployTurret(s) end
    end
    s.lastHit=absorbed<d and "hull" or "shield"
    if trackedBeam then s.beamOutcome=s.lastHit;s.beamOutcomeEvent=s.beamEvent end
    local hullDamage=(d-absorbed)*Expeditions.factor(s,"hullRisk")
    if s.synergyFlags.fortress then hullDamage*=.85 end
    if s.synergyFlags.assault then hullDamage*=1.28 end
    if s.linkFlags.reinforced_plating then hullDamage*=.90 end
    if s.prototypes.volatile_core then hullDamage*=1.30 end
    local oldHull=s.hull
    s.hull=math.max(0,s.hull-hullDamage)
    Results.take(s,kind=="beam" and "beam" or status or kind,source,oldHull-s.hull,absorbed)
    if oldShield>0 and s.shield<=0 and s.prototypes.emergency_safeguard and not s.safeguardUsed then
        s.safeguardUsed=true; s.regen=0; s.shield=s.maxShield*.80; heal(s,15); proc(s,"EMERGENCY SAFEGUARD")
    end
    if status and s.world>1 then
        local duration=(status=="corrosion" and 5 or 4)*(s.shipId=="vanguard" and (1-.06*s.stageClears) or 1)*(1-.05*meta(s,"hazard_seals"))*Passives.statusDuration(s)
        s.statuses[status]=math.max(s.statuses[status] or 0,duration)
    end
    lifeCheck(s,"Ship destroyed")
    if s.phase=="ended" then
        if s.mode=="campaign" then s.lastKillingSource=source; s.deathWorld=s.world end
        if s.mode=="campaign" and source=="rival" and s.rivalSpawned and s.rivalOutcome~="retired" then s.rivalOutcome="defeated" end
    end
end
local function hurt(s,d,kind,status,bossShot,source,targetId)
    if not s.coopSize then return hurtFlagship(s,d,kind,status,bossShot,source) end
    local captain=Convoy.command(s)
    if kind=="beam" then
        -- Shared boss attacks threaten every living vessel, not only the commander.
        for _,m in ipairs(s.convoy) do
            if m.active and not m.downed and not m.captain then
                local h,sh=Convoy.hit(s,m,d*.78*Expeditions.factor(s,"defense"),kind)
                Results.take(s,kind,source,h,sh)
            end
        end
        if captain then hurtFlagship(s,d,kind,status,bossShot,source) end
    else
        local m=targetId and Convoy.member(s.convoy,targetId) or captain
        if m and not m.downed then
            if m.captain then hurtFlagship(s,d,kind,status,bossShot,source)
            else
                local h,sh=Convoy.hit(s,m,d*Expeditions.factor(s,"defense"),kind,status)
                Results.take(s,status or kind,source,h,sh)
            end
        end
    end
    if s.phase~="ended" then Convoy.sync(s) end
end
function Run.convoyLeave(s,id)
    local ok,alive=Convoy.leaveFlight(s,id)
    if ok and not alive and s.phase~="ended" then finish(s,false,"Everyone left the Convoy") end
    return ok
end
function Run.convoyRescue(s,id,target)
    return s.coopSize~=nil and Convoy.rescue(s,id,target)
end
function Run.convoyUpgrade(s,id,perk)
    return s.coopSize~=nil and type(perk)=="string" and Convoy.upgrade(s,id,perk)
end
local function targetable(s,e)
    return e.hp>0 and (e.entryUntil or 0)<=s.t
end
local function courier(s)
    if s.signalStatus~="courier" or s.t>=s.signalUntil then return nil end
    for _,e in ipairs(s.enemies) do if e.id==s.signalCourier and targetable(s,e) then return e end end
    return nil
end
local function nearest(s,x,z)
    local marked=courier(s);if marked then return marked end
    local module=Bosses.target(s)
    if module then return module end
    local target,dist=nil,math.huge
    for _,e in ipairs(s.enemies) do
        if targetable(s,e) then
            local d=(e.x-x)^2+(e.z-z)^2
            if d<dist then target,dist=e,d end
        end
    end
    return target
end
local function toughest(s)
    local marked=courier(s);if marked then return marked end
    if s.beam<=0 then local module=Bosses.target(s); if module then return module end end
    local target=nil
    for _,e in ipairs(s.enemies) do
        if targetable(s,e) and (not target or e.hp>target.hp) then target=e end
        if s.beam>0 and Campaign.isBoss(e.kind) and e.hp>0 then return e end
    end
    return target
end
local function damage(s,e,n,source)
    if not e or not targetable(s,e) then return 0 end
    if e.rivalTrait=="reactive_shield" then
        if (e.rivalShield or 0)>0 then n*=.5
        elseif n>=14 and (e.rivalShieldCD or 0)<=0 then e.rivalShield=1.3; e.rivalShieldCD=8; n*=.5; s.rivalCue="Its shield is up for a moment" end
    end
    if e.kind=="boss_warden" then n*=s.t<(s.archiveExposedUntil or 0) and 1 or .18
    elseif s.director.enabled and Campaign.isBoss(e.kind) then n*=Bosses.protection(s,e)
    elseif e.moduleShield then n*=.40 elseif e.ventArmor then n*=.70 end
    if s.coopSize and Campaign.isBoss(e.kind) then n*=Convoy.raidDamage(s) end
    if s.boss and Endless.on(s) then n*=Endless.strain(s) end
    n*=e.moduleBonus or 1
    if s.prototypes.breach_optics then n*=e.kind=="module" and 2.40 or .90 end
    local floor=e.kind=="boss_warden" and e.maxHp*Continuation.Floors[s.bossPhase] or (Campaign.isBoss(e.kind) and Bosses.floor(s,e) or 0)
    if s.firstFlight and (Campaign.isBoss(e.kind) or e.id==s.guideSniper) then floor=math.max(floor,1) end
    local actual=math.min(math.max(0,e.hp-floor),n)
    e.hp-=actual
    Results.deal(s,source,actual)
    return actual
end
local function arsenalProc(s,id)
    s.arsenalProc+=1; s.lastArsenalProc=id
end
local function priority(e)
    return e.rival==true or Campaign.isBoss(e.kind) or e.kind=="module" or e.kind=="carrier" or e.kind=="station" or e.kind=="echo_carrier"
end
-- `own` marks shots that leave the player's ship or its wing, so they are drawn from its live position.
local function recordWeapon(s,kind,x,z,tx,tz,own)
    s.weaponSerial+=1
    table.insert(s.weaponEvents,{id=s.weaponSerial,kind=kind,x=x,z=z,tx=tx,tz=tz,own=own})
    while #s.weaponEvents>24 do table.remove(s.weaponEvents,1) end
end
local function nearby(s,origin,radius,limit)
    local list={}
    for _,e in ipairs(s.enemies) do
        if e~=origin and targetable(s,e) then
            local d=(e.x-origin.x)^2+(e.z-origin.z)^2
            if d<=radius^2 then table.insert(list,{enemy=e,d=d}) end
        end
    end
    table.sort(list,function(a,b) return a.d==b.d and a.enemy.id<b.enemy.id or a.d<b.d end)
    local out={}
    for i=1,math.min(limit,#list) do table.insert(out,list[i].enemy) end
    return out
end
local function secondary(s,origin,e,n,kind)
    if not e or e.hp<=0 then return end
    recordWeapon(s,kind,origin.x,origin.z,e.x,e.z)
    damage(s,e,n,kind)
end
local engineOps={isBoss=Campaign.isBoss,priority=priority,nearby=nearby,nearest=nearest,power=gunPower,heal=heal,
    strike=function(s,x,z,target,n,kind)
        if target and target.hp>0 then recordWeapon(s,kind,x,z,target.x,target.z,x==s.px and z==s.pz-1); damage(s,target,n,kind) end
    end}
local function gunDamage(s,e,n,id)
    if not e or not targetable(s,e) then return 0 end
    local evo=s.evolutions[id]
    local normal=id=="pulse" or id=="seeker" or id=="arc" or id=="lance"
    if Campaign.isBoss(e.kind) then n*=1+.03*meta(s,"boss_damage"); if s.shipId=="bulwark" then n*=1.20 end end
    if s.pilotId=="hunter" and s.hunterMarkTime>0 and e.id==s.hunterMark then n*=1.20 end
    if evo=="duelist" then
        local hits=(e.duelistUntil or -1)>=s.t and (e.duelistHits or 0) or 0
        n*=1+.05*math.min(5,hits)
        e.duelistHits=math.min(5,hits+1); e.duelistUntil=s.t+3
        if hits>=2 then arsenalProc(s,evo) end
    elseif evo=="breacher" and priority(e) then n*=e.kind=="module" and 1.22 or 1.15
    elseif evo=="tempest" and not priority(e) then n*=1.14
    elseif evo=="executioner" and priority(e) then
        local hits=(e.executionUntil or -1)>=s.t and (e.executionHits or 0) or 0
        n*=1+.11*math.min(4,hits)
        e.executionHits=math.min(4,hits+1); e.executionUntil=s.t+7
        if hits>=2 then arsenalProc(s,evo) end
    elseif evo=="lifeline" then n*=.88 end
    if normal and id~="pulse" and (e.spotterUntil or -1)>=s.t then
        n*=1.20; e.spotterUntil=nil; arsenalProc(s,"spotter")
    end
    if normal and id~="arc" and (e.conductorUntil or -1)>=s.t then
        n*=1.23; e.conductorUntil=nil; arsenalProc(s,"conductor")
    end
    if s.mutation=="breach_seeker" and id=="seeker" and (Campaign.isBoss(e.kind) or e.kind=="module") then n*=1.25 end
    n*=Engines.damageFactor(s,e,id,priority,Campaign.isBoss)
    local crit=Passives.critical(s,id)
    local dealt=damage(s,e,n*crit,id)
    if dealt>0 and crit>1 then s.critCount+=1 end
    if dealt<=0 then return dealt end
    if e.hp<=0 then e.gunKill=true end
    if evo=="spotter" then e.spotterUntil=s.t+3
    elseif evo=="conductor" then e.conductorUntil=s.t+3
    elseif evo=="lifeline" and not s.lifelineTriggered then
        s.lifelineTriggered=true
        local before=s.shield
        shield(s,math.min(8,dealt*.08))
        if s.shield>before then arsenalProc(s,evo) end
    elseif evo=="interceptor" and (Campaign.isBoss(e.kind) or (e.rival and s.rivalBeam)) and s.beam>0 and (e.interceptReady or 0)<=s.t then
        cancelBeam(s); e.interceptReady=s.t+7; e.fire=math.max(e.fire,.7); arsenalProc(s,evo)
    end
    if id=="pulse" and s.mutation=="piercing_pulse" then
        local dx,dz=e.x-s.px,e.z-s.pz+1
        local len=math.sqrt(dx*dx+dz*dz)
        if len>.01 then
            dx/=len; dz/=len
            local target,best=nil,math.huge
            for _,other in ipairs(s.enemies) do
                if other~=e and other.hp>0 then
                    local ox,oz=other.x-e.x,other.z-e.z
                    local along=ox*dx+oz*dz
                    local cross=math.abs(ox*dz-oz*dx)
                    if along>0 and cross<=2.2 and along<best then target,best=other,along end
                end
            end
            if target then secondary(s,e,target,n*.6,"pulse"); arsenalProc(s,s.mutation) end
        end
    elseif id=="pulse" and s.mutation=="ricochet_pulse" then
        local other=nearby(s,e,15,1)[1]
        if other then secondary(s,e,other,n*.35,"pulse"); arsenalProc(s,s.mutation) end
    elseif id=="seeker" and s.mutation=="breach_seeker" then
        local targets=nearby(s,e,12,2)
        for _,other in ipairs(targets) do secondary(s,e,other,n*.25,"seeker") end
        if #targets>0 then arsenalProc(s,s.mutation) end
    elseif id=="arc" and s.mutation=="arc_reactor" and e.hp<=0 then
        local targets=nearby(s,e,15,2)
        for _,other in ipairs(targets) do secondary(s,e,other,n*.35,"arc") end
        if #targets>0 then arsenalProc(s,s.mutation) end
    elseif id=="arc" and s.mutation=="grounding_arc" then
        e.jammedUntil=s.t+1.8
        if (Campaign.isBoss(e.kind) or (e.rival and s.rivalBeam)) and s.beam>0 then cancelBeam(s) end
        arsenalProc(s,s.mutation)
    end
    Engines.onHit(s,e,dealt,id,engineOps)
    return dealt
end
local function pulseTarget(s)
    local marked=courier(s);if marked then return marked end
    local module=Bosses.target(s)
    if module then return module end
    local target,best=nil,math.huge
    local range=41+3*meta(s,"guidance")+(s.pilotId=="ace" and 4 or 0)
    for _,e in ipairs(s.enemies) do
        local d=(e.x-s.px)^2+(e.z-s.pz)^2
        if targetable(s,e) and d<=range^2 and d<best then target,best=e,d end
    end
    return target
end
local function damageAll(s,n,source)
    for _,e in ipairs(s.enemies) do damage(s,e,n,source) end
end
local function nearShip(s,b,dist)
    return not b.passed and (b.x-s.px)^2+(b.z-s.pz)^2<=dist^2
end
local function clearBullets(s,predicate,limit)
    local count=0
    for i=#s.bullets,1,-1 do
        if count<(limit or math.huge) and predicate(s.bullets[i]) then
            local b=s.bullets[i]
            if b.passed then table.remove(s.bullets,i);continue end
            s.prevented+=b.damage or 0
            if b.rivalMine then s.rivalMinesDestroyed+=1 end
            table.remove(s.bullets,i); count+=1
        end
    end
    return count
end
local function hitRivalMine(s,index,n)
    local b=s.bullets[index]
    if not b or not b.rivalMine then return false end
    s.results.projectileDamage+=math.min(b.hp,n)
    b.hp-=n
    if b.hp<=0 then
        s.prevented+=b.damage; s.rivalMinesDestroyed+=1
        s.destroyId+=1; s.lastDestroy="light"
        table.insert(s.destroyEvents,{id=s.destroyId,x=b.x,z=b.z,heavy=false,kind="mine",target=b.id})
        if #s.destroyEvents>24 then table.remove(s.destroyEvents,1) end
        table.remove(s.bullets,index)
    end
    return true
end
local function friendly(s,kind,x,z,target,dmg,source)
    if #s.friendly>=96 or not target then return end
    s.serial+=1
    table.insert(s.friendly,{id=s.serial,kind=kind,x=x,z=z,target=target.id,damage=dmg,life=3,damageSource=source or kind})
    s.friendlyFireId+=1; s.lastFriendlyFire=kind
end
engineOps.friendly=friendly
local function draft(s,exclude,focus)
    local systems,owned,newActives,weapons,fusions={},{},{},{},{}
    local count=3+meta(s,"extra_card")
    for _,u in ipairs(Run.Upgrades) do
        if s.banished[u.id] or (exclude and exclude[u.id]) or not Passives.available(s,u) then continue end
        if u.fusion then
            if Build.eligible(s,Catalog,u.id) and not s.fusionDeclined[u.id] then table.insert(fusions,u.id)
            elseif s.abilityRanks[u.id] and s.abilityRanks[u.id]<10 then table.insert(owned,u.id) end
        elseif u.ability then
            local rank=s.abilityRanks[u.id]
            if rank and rank<10 then table.insert(owned,u.id)
            elseif not rank and not s.consumed[u.id] and (#s.slots<4 or #Drafts.swapTargets(s,u.id,Catalog)>0) then table.insert(newActives,u.id) end
        elseif u.weapon then
            if s.artifactId~="drone_armada" and (s.weaponRanks[u.id] or 0)<10 then table.insert(weapons,u.id) end
        elseif u.id=="repair" or (s.ranks[u.id] or 0)<Passives.cap(s,u) then
            table.insert(systems,u.id)
        end
    end
    s.offers={}; s.curatedOffer=nil
    local function pick(pool)
        if #pool>0 and #s.offers<count then
            table.insert(s.offers,table.remove(pool,math.floor(rand(s)*#pool)+1))
        end
    end
    -- Fusion takes priority, then a learnable empty slot and a rank upgrade.
    if focus then
        local upgrades={}
        for _,group in ipairs({owned,weapons,systems}) do
            for _,id in ipairs(group) do if s.abilityRanks[id] or s.weaponRanks[id] or (s.ranks[id] or 0)>0 then table.insert(upgrades,id) end end
        end
        pick(upgrades)
        if s.offers[1] then
            for _,group in ipairs({owned,weapons,systems}) do local i=table.find(group,s.offers[1]); if i then table.remove(group,i) end end
        end
    end
    pick(fusions)
    pick(newActives)
    pick(owned)
    -- Alternate guaranteed weapon/system cards once active slots are filled.
    if s.level%2==0 then pick(weapons) else pick(systems) end
    local pool={}
    for _,group in ipairs({fusions,newActives,owned,weapons,systems}) do
        for _,id in ipairs(group) do table.insert(pool,id) end
    end
    while #s.offers<count and #pool>0 do pick(pool) end
    if #s.offers==0 and exclude then return draft(s,nil,focus) end
    if s.parityProgression and (s.world>=2 or s.mode=="endless") then
        if s.hull<s.maxHull*.4 and #s.offers>0 and not s.banished.repair and not (exclude and exclude.repair) and not table.find(s.offers,"repair") then
            local defensive=false
            for _,id in ipairs(s.offers) do if id=="armor" or id=="regen" or id=="hull" or id=="aegis" then defensive=true end end
            if not defensive then s.offers[1]="repair" end
        end
        s.curatedOffer=Drafts.curate(s,s.offers,pool,Build,Catalog,Passives,Engines,function() return rand(s) end)
    end
    s.draftSerial=(s.draftSerial or 0)+1
    s.phase="draft"
end
function Run.reroll(s)
    if s.firstFlight or s.phase~="draft" or s.rerolls<=0 then return false end
    local excluded={}; for _,id in ipairs(s.offers) do excluded[id]=true end
    s.rerolls-=1; draft(s,excluded,meta(s,"reroll_focus")>0); return true
end
function Run.banish(s,id)
    if s.firstFlight or s.phase~="draft" or s.banishes<=0 or type(id)~="string" or not table.find(s.offers,id) or (s.parityProgression and id=="repair") then return false end
    s.banishes-=1; s.banished[id]=true
    draft(s,nil,false); return true
end
local function awardXP(s,e)
    local xp=(e.xp or (e.kind=="gunship" and 2 or 1))*(1+.08*rankOf(s,"harvester")+Passives.extra(s,"harvester",.15,.25)+.05*meta(s,"xp")+(s.pilotId=="scavenger" and .25 or 0))*(s.linkFlags.field_recovery and 1.2 or 1)
    s.xpRemainder+=xp*Expeditions.factor(s,"xp")
    local whole=math.floor(s.xpRemainder+1e-8)
    s.xp+=whole; s.xpRemainder-=whole;Flow.earn(s,whole)
end
local function openMutationLab(s)
    if s.artifactId=="drone_armada" or s.labSeen or s.mutation then return end
    local pool=Arsenal.eligibleMutations(s)
    s.mutationOffers={}
    local rng=(s.seed+s.world*104729)%2147483646+1
    while #pool>0 and #s.mutationOffers<3 do
        rng=(rng*48271)%2147483647
        table.insert(s.mutationOffers,table.remove(pool,rng%#pool+1))
    end
    if #s.mutationOffers>0 then s.labSeen=true end
end
local function collect(s)
    local deadBoss=false
    local children={}
    local shockwaves=0
    local rivalKilled=false
    for i=#s.enemies,1,-1 do
        local e=s.enemies[i]
        if e.hp<=0 then
            table.remove(s.enemies,i)
            if not e.captured then
                -- What players see as kills. s.kills only counts the ones that pay.
                s.destroyed=(s.destroyed or s.kills)+1
                s.destroyId+=1
                s.lastDestroy=(Campaign.isBoss(e.kind) or e.kind=="module" or e.rival) and "heavy" or "light"
                table.insert(s.destroyEvents,{id=s.destroyId,x=e.x,z=e.z,heavy=s.lastDestroy=="heavy",kind=e.kind,target=e.id})
                if #s.destroyEvents>24 then table.remove(s.destroyEvents,1) end
            end
            Bosses.moduleDestroyed(s,e)
            if e.id==s.signalCourier and s.signalStatus=="courier" and s.t<s.signalUntil then Continuation.receive(s) end
            if e.kind=="boss_warden" then finish(s,true,"You beat the Last Custodian");return end
            if e.pressure or e.noReward or e.packFollower then continue end
            if e.captured then awardXP(s,e); continue end
            if e.rival or e.rivalEscort then
                if e.rival then rivalKilled=true; s.rivalOutcome="retired"; if s.rivalBeam then cancelBeam(s) end end
                continue
            end
            s.kills+=1
            heal(s,Passives.bonus(s,"field_medic",.10,.25,.50))
            Engines.charge(s,1+(s.pilotId=="scavenger" and .20 or 0)+(s.prototypes.salvage_charter and .15 or 0))
            if s.pilotId=="ace" and e.gunKill and not Campaign.isBoss(e.kind) then
                s.aceChain=s.t-s.aceLastKill<=4 and s.aceChain+1 or 1; s.aceLastKill=s.t
                if s.aceChain>=3 then s.aceChain=0; s.aceVolley+=1; proc(s,"ACE BONUS VOLLEY") end
            end
            if s.pilotId=="scavenger" and s.kills%12==0 then shockwaves+=1; proc(s,"SALVAGER SHOCKWAVE") end
            awardXP(s,e)
            if active(s,"salvage") and s.salvageWindow<20 then
                local reward=math.min(20-s.salvageWindow,s.synergyFlags.salvager and 3 or 2)
                s.salvageWindow+=reward; s.salvageCores+=reward
            end
            if Campaign.isBoss(e.kind) then deadBoss=true end
            if e.kind=="splitter" then
                table.insert(children,{x=e.x-1.8,z=e.z-1}); table.insert(children,{x=e.x+1.8,z=e.z-1})
            end
            if e.kind=="module" then s.worldBonus+=3+meta(s,"module_salvage") end
        end
    end
    if deadBoss then
        if s.rivalSpawned and not s.rivalOutcome then s.rivalOutcome="escaped" end
        if s.mode=="endless" then
            s.endlessCleared+=1;s.phase="endlessChoice";s.reason="Endless sector cleared";s.cores=math.min(10000,math.max(s.campaignPayout,payout(s,true)+Continuation.endlessBonus(s.endlessCleared)));s.endlessBank=s.cores
            s.enemies={};s.bullets={};s.friendly={};s.mines={};s.offers={};s.effects={};s.statuses={};s.guard=0;s.beam=0
            return
        end
        s.stageClears=s.world
        local pay=s.curve and Curve.Pay or Curve.LegacyPay
        s.worldBonus+=pay.sector+pay.sectorStep*s.world+5*meta(s,"bounty")+(s.hull>s.maxHull*.6 and 3*meta(s,"clean_clear") or 0)+s.world*Expeditions.factor(s,"bounty",0)
        s.enemies={}; s.bullets={}; s.friendly={}; s.mines={}; s.offers={}
        s.effects={}; s.statuses={}; s.guard=0; s.beam=0
        if s.world==#Campaign.Worlds then
            if s.expeditions and not s.coopSize then
                s.phase="campaignChoice";s.reason="You beat the Void Regent";s.win=true;s.campaignPayout=payout(s,true);s.cores=s.campaignPayout
            else finish(s,true,"You beat the Void Regent") end
        else
            s.phase="intermission"; s.reason=Campaign.Worlds[s.world].bossName.." defeated"
            s.prototypeOffers=Choices.prototypeOffers(s)
            if s.expeditions then
                s.routeOffers=Expeditions.offers(s.seed,s.world+1);s.pendingDestination=nil
                if s.world>=2 then openMutationLab(s) end
            elseif s.artifactId~="drone_armada" and not s.labSeen and not s.mutation then
                local pool=Arsenal.eligibleMutations(s)
                s.mutationOffers={}
                while #pool>0 and #s.mutationOffers<3 do table.insert(s.mutationOffers,table.remove(pool,math.floor(rand(s)*#pool)+1)) end
                if #s.mutationOffers>0 then s.labSeen=true end
            end
        end
        return
    end
    for _,c in ipairs(children) do spawn(s,"splitling",c.x,c.z) end
    if shockwaves>0 then damageAll(s,20*shockwaves,"scavenger") end
    if s.mode=="archive" then
        for _,e in ipairs(s.enemies) do
            if e.kind=="boss_warden" and s.bossPhase<3 and e.hp<=e.maxHp*Continuation.Floors[s.bossPhase]+.001 then
                s.bossPhase+=1;s.beam=0;s.archiveExposedUntil=0;s.archiveNext=s.t+.85;s.archiveSurge=true;s.bossCue="New phase"
            end
        end
    else Bosses.advance(s,function(core,offset,index) newBossPart(s,core,offset,index) end) end
    local modules=0
    for _,e in ipairs(s.enemies) do if e.kind=="module" and e.hp>0 then modules+=1 end end
    for _,e in ipairs(s.enemies) do
        if Campaign.isBoss(e.kind) then e.moduleShield=s.world==4 and modules>0; e.ventArmor=s.world==3 and modules>0 end
    end
    if rivalKilled and s.phase=="combat" then
        for i=#s.enemies,1,-1 do if s.enemies[i].rivalEscort then table.remove(s.enemies,i) end end
        for i=#s.bullets,1,-1 do if s.bullets[i].source=="rival" then table.remove(s.bullets,i) end end
        s.phase="rivalVictory"; return
    end
    if s.mode=="archive" then return end
    if s.phase=="combat" and s.routePicks>0 then
        s.routePicks-=1;s.level+=1
        if s.draftFlow then s.lastDraftAt=s.t;s.need=Flow.need(s.level,s.draftFlow);Flow.routePick(s) end
        draft(s)
    elseif not s.firstFlight and s.phase=="combat" and Flow.ready(s) then
        Flow.consume(s);draft(s)
    end
end
function Run.continueRival(s)
    if s.phase~="rivalIntro" and s.phase~="rivalVictory" then return false end
    s.phase="combat"; collect(s); return true
end
function Run.skip(s)
    if s.firstFlight or s.phase~="draft" or s.skips<=0 then return false end
    s.skips-=1; heal(s,12+6*meta(s,"skip_patch")); s.offers={}; s.phase="combat"; collect(s); return true
end
local function installMutation(s,id)
    if s.mutation or s.artifactId=="drone_armada" then return false end
    local spec=Arsenal.Mutations[id]
    if not spec or (s.weaponRanks[spec.requires] or 0)<=0 then return false end
    s.mutation=id; s.mutationOffers={}
    s.maxHull*=spec.hull_factor; s.maxShield*=spec.shield_factor
    s.hull=math.min(s.hull,s.maxHull); s.shield=math.min(s.shield,s.maxShield)
    arsenalProc(s,id); return true
end
function Run.mutate(s,id)
    if s.phase~="intermission" or type(id)~="string" or not table.find(s.mutationOffers,id) then return false end
    return installMutation(s,id)
end
function Run.prototype(s,id)
    if s.phase~="intermission" or type(id)~="string" or not table.find(s.prototypeOffers,id) or s.prototypes[id] or not Choices.Prototypes[id] then return false end
    s.prototypes[id]=true; s.prototypeOffers={}
    if id=="mirror_cell" then local added=s.maxShield*.60; s.maxShield+=added; shield(s,added) end
    proc(s,string.upper(Choices.Prototypes[id].name)); return true
end
function Run.skipPrototype(s)
    if s.phase~="intermission" or #s.prototypeOffers==0 then return false end
    s.prototypeOffers={}; s.worldBonus+=10; return true
end
local function merchantOffer(s,id)
    for _,offer in ipairs(s.merchantOffers) do if offer.id==id then return offer end end
    return nil
end
function Run.merchant(s,action,id)
    if s.phase~="merchant" then return false end
    local step=s.merchantStep
    if action=="hail" and step=="signal" then s.merchantStep="shop"; return true end
    if action=="preview" and step=="shop" and type(id)=="string" then
        if not merchantOffer(s,id) then return false end
        s.merchantSelected=id; s.merchantStep="confirm"; return true
    end
    if action=="back" and step=="confirm" then s.merchantSelected=nil; s.merchantStep="shop"; return true end
    if action=="leave" and (step=="signal" or step=="shop" or step=="confirm" or step=="receipt") then
        s.merchantStep=""; s.merchantSelected=nil; s.merchantOffers={}; s.phase="combat"; collect(s); return true
    end
    if action~="accept" or step~="confirm" then return false end
    local offer=merchantOffer(s,s.merchantSelected)
    if not Choices.canAfford(s,offer,Arsenal,Catalog,Campaign) then return false end
    if offer.id=="pact" then s.merchantPact=true; s.maxShield*=.78; s.shield=math.min(s.shield,s.maxShield)
    elseif offer.id=="repair" then
        local cost=math.min(8,s.worldBonus); s.worldBonus-=cost; s.salvageCores-=8-cost
        heal(s,s.maxHull*.40); shield(s,s.maxShield*.30)
    elseif offer.id=="sell_hull" then s.maxHull*=.82; s.hull=math.min(s.hull,s.maxHull); s.worldBonus+=16
    elseif offer.old and offer.new then
        local i=table.find(s.slots,offer.old); s.slots[i]=offer.new
        s.abilityRanks[offer.old]=nil; s.cooldowns[offer.old]=nil; s.firstCasts[offer.old]=nil; s.abilityRanks[offer.new]=1; s.cooldowns[offer.new]=0
        refreshBuild(s)
    else
        local mutation=offer.id:match("^mutation:(.+)$")
        if not mutation or not installMutation(s,mutation) then return false end
    end
    table.insert(s.merchantTrades,offer.name); s.merchantReceipt="You got "..offer.name.."."; s.merchantOffers={}; s.merchantSelected=nil; s.merchantStep="receipt"; return true
end
function Run.chooseDestination(s,id)
    if not s.expeditions or s.phase~="intermission" or s.stageClears~=s.world or s.world>=#Campaign.Worlds or s.pendingDestination or #s.prototypeOffers>0 or #s.mutationOffers>0 or type(id)~="string" or not table.find(s.routeOffers,id) then return false end
    local spec=Expeditions.Specs[id]
    if not spec then return false end
    s.pendingDestination=id
    if spec.mutation then openMutationLab(s) end
    return true
end
function Run.skipMutation(s)
    if not s.expeditions or s.phase~="intermission" or #s.mutationOffers==0 then return false end
    s.mutationOffers={};return true
end
function Run.advance(s)
    if s.phase~="intermission" or s.stageClears~=s.world or s.world>=#Campaign.Worlds then return false end
    if s.expeditions and (not s.pendingDestination or #s.prototypeOffers>0 or #s.mutationOffers>0) then return false end
    if s.expeditions then
        s.destination=s.pendingDestination;s.pendingDestination=nil;s.routeOffers={}
        table.insert(s.routeHistory,s.destination)
        s.routePicks=Expeditions.factor(s,"picks",0)
        s.rerolls+=Expeditions.factor(s,"rerolls",0)
    end
    s.mutationOffers={}; s.prototypeOffers={}
    s.world+=1;s.signalStatus="";s.signalUntil=0;s.signalCourier=nil; s.worldT=0; s.boss=false; s.spawnIn=.4; s.openerIndex=1; s.bossPattern=5; s.beamIn=7; s.reason=""
    s.hull=math.min(s.maxHull,s.hull+s.maxHull*(Expeditions.factor(s,"repair",.30)+.04*meta(s,"warp_repairs"))); s.shield=s.maxShield*Expeditions.factor(s,"shield"); s.regen=0
    if s.coopSize then Convoy.warp(s) end
    s.banishes+=meta(s,"banish_relay"); s.firstCasts={}; s.counterUsed=false; s.counterPending=false; s.counterUntil=-1; s.engineerService=false; s.engineerTurret=0; s.hunterMark=0; s.hunterMarkTime=0; s.hunterNext=0
    s.safeguardUsed=false; s.merchantAt=Choices.merchantAt(s); Pacing.reset(s); Bosses.reset(s)
    if s.artifactId=="arsenal_roulette" then Choices.rotate(s,Arsenal) end
    s.phase="combat"
    refreshBuild(s)
    if #s.pendingEvolutions>0 then s.evolutionWeapon=table.remove(s.pendingEvolutions,1); s.phase="evolution"; return true end
    collect(s)
    return true
end
function Run.signal(s,choice)
    if s.mode~="campaign" or s.phase~="signal" or s.signalStatus~="offer" or s.signalCount>=2 then return false end
    if choice=="cast" then s.signalStatus="cast";s.signalUntil=s.t+52
    elseif choice=="courier" then
        local old=s.rng
        local e=spawn(s,"archive_courier",((s.seed+s.world*73)%19)-9,-21,true)
        s.rng=old
        if not e then return false end
        e.noReward=true;e.maxHp*=1+s.world*.55;e.hp=e.maxHp;s.signalCourier=e.id;s.signalStatus="courier";s.signalUntil=s.t+24
    elseif choice=="ignore" then s.signalStatus="missed"
    else return false end
    s.phase="combat";return true
end
local function bonusWarp(s)
    s.destination=nil;s.pendingDestination=nil;s.routeOffers={};s.prototypeOffers={};s.mutationOffers={};s.routePicks=0
    s.signalStatus="";s.signalCourier=nil;s.signalUntil=0
    s.worldT=0;s.boss=false;s.spawnIn=.4;s.openerIndex=1;s.bossPattern=5;s.beamIn=7;s.beam=0;s.reason=""
    s.enemies={};s.bullets={};s.friendly={};s.mines={};s.offers={};s.statuses={};s.effects={};s.guard=0
    s.hull=math.min(s.maxHull,s.hull+s.maxHull*.30);s.shield=s.maxShield;s.regen=0
    s.firstCasts={};s.safeguardUsed=false;s.counterUsed=false;s.counterPending=false;s.counterUntil=-1;s.engineerService=false;s.engineerTurret=0
    s.merchantAt=math.huge;Pacing.reset(s);Bosses.reset(s);s.phase="combat";refreshBuild(s)
end
function Run.continueCampaign(s,choice)
    if s.phase=="campaignChoice" then
        if (s.dailyDay or s.coopSize) and choice~="finish" then return false end
        if choice=="finish" then finish(s,true,"You beat the Void Regent");return true end
        if choice=="archive" and s.signalCount>=2 then
            s.mode="archive";s.archiveWon=false;bonusWarp(s);s.archiveNext=0;s.archiveExposedUntil=0;s.archiveSurge=false;s.phase="archiveIntro"
            return true
        elseif choice=="endless" then s.mode="endless";s.endlessDepth=1;s.ascent=s.curve and Endless.Version or nil;s.endlessBank=s.campaignPayout;s.world=1;bonusWarp(s);return true end
    elseif s.phase=="endlessChoice" then
        if choice=="finish" then finish(s,true,"You headed home");return true end
        if choice=="endless" then s.endlessDepth+=1;s.world=(s.endlessDepth-1)%4+1;bonusWarp(s);return true end
    elseif s.phase=="archiveIntro" and choice=="enter" then s.phase="combat";return true end
    return false
end
function Run.retreat(s)
    if s.phase~="intermission" then return false end
    finish(s,false,"You headed home")
    return true
end
function Run.reward(s)
    if s.phase~="ended" then return nil end
    if s.firstFlight then return {firstFlight=true,cores=s.cores} end
    return {cores=s.cores,maxWorld=math.min(4,s.stageClears),endlessCleared=math.min(100000,s.endlessCleared or 0),archiveWon=s.archiveWon==true,maxPrevented=math.min(10000000,math.floor(s.prevented)),maxSeeker=s.weaponRanks.seeker or 0,maxArc=s.weaponRanks.arc or 0,swarm=s.swarmSeen and 1 or 0,kills=math.min(100000,s.kills),destroyed=math.min(100000,s.destroyed or s.kills),beamsCancelled=math.min(100000,s.beamsCancelled),rivalResult={seed=s.seed,world=s.rivalEncounterWorld or s.deathWorld or s.world,source=s.lastKillingSource,id=s.rival and s.rival.id or nil,outcome=s.rivalOutcome}}
end
local function commitFusion(s,id)
    if s.fusionDeclined[id] or s.banished[id] or not Build.eligible(s,Catalog,id) then return false end
    local parts=Catalog.Fusions[id].parts
    local remaining=math.max(s.cooldowns[parts[1]] or 0,s.cooldowns[parts[2]] or 0)
    local slots={}
    local replaced=false
    for _,slot in ipairs(s.slots) do
        if table.find(parts,slot) then
            if not replaced then table.insert(slots,id); replaced=true end
        else table.insert(slots,slot) end
    end
    for _,part in ipairs(parts) do
        s.consumedRanks[part]=s.abilityRanks[part]; s.consumed[part]=true; s.abilityRanks[part]=nil; s.cooldowns[part]=nil; s.firstCasts[part]=nil
    end
    s.slots=slots; s.abilityRanks[id]=1; s.cooldowns[id]=math.min(remaining,Catalog.cooldown(id,1))
    refreshBuild(s)
    return true
end
local function queueFusion(s)
    if not s.parityProgression or (s.world<2 and s.mode~="endless") or s.artifactId=="drone_armada" then return false end
    for _,id in ipairs(Catalog.FusionOrder) do
        if not s.fusionDeclined[id] and not s.banished[id] and Build.eligible(s,Catalog,id) then
            s.pendingFusion=id; s.phase="fusionChoice"; return true
        end
    end
    return false
end
function Run.resolveFusion(s,value)
    if s.phase~="fusionChoice" or not s.pendingFusion then return false end
    local id=s.pendingFusion
    if value=="keep" then s.fusionDeclined[id]=true
    elseif value=="fuse" then
        if not commitFusion(s,id) then return false end
    else return false end
    s.pendingFusion=nil; s.phase="combat"
    if not queueFusion(s) then collect(s) end
    return true
end
function Run.resolveSwap(s,value)
    if s.phase~="fusionSwap" or not s.pendingSwap then return false end
    local id=s.pendingSwap
    if value=="back" then s.pendingSwap=nil; s.phase="draft"; return true end
    if type(value)~="string" or not table.find(s.offers,id) or s.banished[id] or not table.find(Drafts.swapTargets(s,id,Catalog),value) then return false end
    local index=table.find(s.slots,value)
    if not index then return false end
    -- A server-side validated swap, with no rank/cooldown transfer or fifth slot.
    table.remove(s.slots,index)
    s.abilityRanks[value]=nil; s.cooldowns[value]=nil; s.firstCasts[value]=nil
    s.pendingSwap=nil; s.phase="draft"
    return Run.choose(s,id)
end
function Run.choose(s,id)
    if s.phase~="draft" or type(id)~="string" or s.banished[id] or not table.find(s.offers,id) then return false end
    if Catalog.Fusions[id] and not s.abilityRanks[id] then
        if not commitFusion(s,id) then return false end
    elseif Catalog.ById[id] then
        local rank=s.abilityRanks[id]
        if rank then
            if rank>=10 then return false end
            s.abilityRanks[id]=math.min(10,rank+3)
        else
            if s.consumed[id] or Catalog.Fusions[id] then return false end
            if #s.slots>=4 then
                if #Drafts.swapTargets(s,id,Catalog)==0 then return false end
                s.pendingSwap=id; s.phase="fusionSwap"; return true
            end
            table.insert(s.slots,id); s.abilityRanks[id]=1; s.cooldowns[id]=0
        end
    elseif Build.Weapons[id] then
        if s.artifactId=="drone_armada" then return false end
        local rank=s.weaponRanks[id] or 0
        if rank>=10 then return false end
        s.weaponRanks[id]=rank==0 and 1 or math.min(10,rank+3)
    elseif passive[id] then
        local spec=passive[id]
        if not Passives.available(s,spec) or (id~="repair" and (s.ranks[id] or 0)>=Passives.cap(s,spec)) then return false end
        local before=s.ranks[id] or 0
        local after=Passives.nextRank(s,spec)
        s.ranks[id]=after
        if id=="damage" then s.damage+=6
        elseif id=="rate" then s.interval=math.max(.19,s.interval*.86)
        elseif id=="hull" then local n=Passives.capacity(s,id,before,after); s.maxHull+=n; heal(s,n)
        elseif id=="shield" then local n=Passives.capacity(s,id,before,after); s.maxShield+=n; shield(s,n)
        elseif id=="repair" then heal(s,45); shield(s,20) end
    else return false end
    if s.firstFlight and s.guideStage==3 then s.guideWeapon=id end
    s.offers={}; s.curatedOffer=nil; s.phase="combat"
    refreshBuild(s)
    if Catalog.ById[id] and queueFusion(s) then return true end
    if Build.Weapons[id] and (s.weaponRanks[id] or 0)>=5 and not s.evolutions[id] then
        s.evolutionWeapon=id; s.phase="evolution"; return true
    end
    collect(s)
    return true
end
function Run.evolve(s,id)
    local weapon=s.evolutionWeapon
    if s.phase~="evolution" or not weapon or s.evolutions[weapon] or type(id)~="string" or (s.weaponRanks[weapon] or 0)<5 or not Arsenal.evolution(weapon,id) then return false end
    s.evolutions[weapon]=id; s.evolutionWeapon=nil; s.phase="combat"
    arsenalProc(s,id)
    if #s.pendingEvolutions>0 then s.evolutionWeapon=table.remove(s.pendingEvolutions,1); s.phase="evolution"; return true end
    collect(s); return true
end
local function syncStarter(s)
    s.aegis=s.cooldowns.aegis or 0
    s.nova=s.cooldowns.nova or 0
end
local function reflectShots(s,p,limit,source)
    local count=0
    for i=#s.bullets,1,-1 do
        local b=s.bullets[i]
        if count<limit and not Campaign.isHeavy(b.kind) and nearShip(s,b,26) then
            friendly(s,"prism",b.x,b.z,nearest(s,b.x,b.z),12*p,source)
            table.remove(s.bullets,i); count+=1
        end
    end
    return count
end
local function rockets(s,p,count,source)
    local targets={}
    for _,e in ipairs(s.enemies) do if targetable(s,e) then table.insert(targets,e) end end
    for i=1,count do
        if #targets>0 then friendly(s,"rocket",s.px+(i%7-3)*.5,s.pz-1,targets[(i-1)%#targets+1],9*p,source) end
    end
end
local function mines(s,p,count,radius,source)
    local target=nearest(s,s.px,s.pz)
    for i=1,count do
        local x,z=target and target.x or 0,target and target.z or -10
        s.serial+=1
        table.insert(s.mines,{id=s.serial,x=x+(i-(count+1)/2)*3,z=z,fuse=.85+(i-1)*.15,damage=55*p,radius=radius,damageSource=source})
    end
end
local function rechargeOthers(s,id,rank,p)
    for _,other in ipairs(s.slots) do
        if other~=id then s.cooldowns[other]=math.max(0,s.cooldowns[other]*.4-2*rank*p) end
    end
end
local function placeDecoy(s)
    -- The decoy flies low on the far side, where the ship never goes.
    s.decoyX=s.course and s.px>0 and -8 or 8;s.decoyZ=s.course and 16.8 or 12
    s.castX=s.decoyX;s.castZ=s.decoyZ
end
local function castFusion(s,id,rank,p)
    local target=nearest(s,s.px,s.pz)
    if id=="nova_aegis" then
        local imminent=s.beam>0 and s.beam<=.8
        for _,b in ipairs(s.bullets) do if nearShip(s,b,6) then imminent=true; break end end
        s.guard=(imminent and 3.8 or 2.4)*p
        shield(s,(imminent and 40 or 28)*p)
        if imminent then heal(s,12*p); s.cooldowns[id]*=.65 end
        clearBullets(s,function() return true end); cancelBeam(s)
        damageAll(s,(imminent and 86 or 42)*p,id)
    elseif id=="shieldstorm" then
        clearBullets(s,function() return true end); cancelBeam(s); shield(s,60*p); s.guard=3*p
    elseif id=="railstorm" then
        timer(s,"overdrive",6*p)
        target=toughest(s)
        if target then
            s.castX=target.x; s.castZ=target.z
            for _=1,3 do damage(s,target,(32+(Campaign.isBoss(target.kind) and 8 or 0))*p,id) end
        end
    elseif id=="stasis_lock" then
        cancelBeam(s); timer(s,"stasis",3.2*p); timer(s,"chrono",5*p); timer(s,"emp",5*p)
    elseif id=="repair_matrix" then
        heal(s,38*p); shield(s,52*p); timer(s,"barrier",5*p); s.statuses.corrosion=0; s.statuses.heat=0; s.statuses.ion=0
    elseif id=="missile_grid" then
        clearBullets(s,function(b) return Campaign.isHeavy(b.kind) end); rockets(s,p,12+rank,id)
    elseif id=="scrap_converter" then
        timer(s,"salvage",12*p); s.salvageWindow=0
        if target then s.castX=target.x; s.castZ=target.z; heal(s,math.min(35*p,damage(s,target,50*p,id)*.55)) end
    elseif id=="prism_focus" then
        timer(s,"focus",7*p); reflectShots(s,p,24,id)
    elseif id=="reflective_wall" then
        timer(s,"barrier",7*p); shield(s,25*p+reflectShots(s,p,24,id)*3*p)
    elseif id=="ghost_signal" then
        cancelBeam(s); timer(s,"jammer",7*p); timer(s,"decoy",8*p); placeDecoy(s)
    elseif id=="reactor_surge" then
        local n=clearBullets(s,function(b) return not Campaign.isHeavy(b.kind) and nearShip(s,b,32) end)
        damageAll(s,math.min(125,32+n*4)*p,id); rechargeOthers(s,id,rank,p)
    elseif id=="storm_carrier" then
        timer(s,"wing_drones",8*p*(s.synergyFlags.swarm and 1.4 or 1))
        s.escortCount=4; s.escortDamage=5*p; s.escortFire=.1; s.escortSource=id; mines(s,p,3,12,id)
    end
end
function Run.cast(s,id)
    if s.phase~="combat" or type(id)~="string" or not Catalog.ById[id] or not table.find(s.slots,id) then return false end
    local rank=s.abilityRanks[id]
    if not rank or (s.cooldowns[id] or 0)>0 then return false end
    refreshBuild(s)
    if Continuation.castWindow(s) then Continuation.receive(s) end
    if s.mode=="archive" and s.boss and s.beam>0 then
        s.beam=0;s.archiveExposedUntil=s.t+4.2;s.archiveNext=s.t+6.5;s.beamEvent+=1;s.lastBeam="cancelled";s.beamsCancelled+=1;s.bossCue="Stopped it! Core exposed"
    end
    local p=Catalog.power(rank)*(1+.06*rankOf(s,"amplifier")+Passives.extra(s,"amplifier",.15,.25)+.08*meta(s,"ability_power"))
    if s.synergyFlags.assault then p*=1.20 end
    if s.prototypes.echo_coil then p*=1.70 end
    if s.linkFlags.quick_charge then p*=1.15 end
    local cooldown=Catalog.cooldown(id,rank)*math.max(.40,1-.06*rankOf(s,"coolant")-.04*meta(s,"ability_cooldown")-(s.pilotId=="tactician" and .15 or 0))
    if s.parityProgression then
        if rankOf(s,"coolant")>=5 then cooldown*=.95 end
        if rankOf(s,"coolant")>=10 then cooldown*=.90 end
    end
    if s.pilotId=="daredevil" and s.hull<s.maxHull*.5 then cooldown*=.80 end
    if not s.firstCasts[id] then cooldown*=1-.10*meta(s,"opening_charge"); s.firstCasts[id]=true end
    if s.synergyFlags.control then cooldown*=.82 end
    if s.prototypes.null_harmonics then cooldown*=.62 end
    if s.prototypes.mirror_cell then cooldown*=1.15 end
    if s.prototypes.echo_coil then cooldown*=1.18 end
    if s.linkFlags.quick_charge then cooldown*=.88 end
    if s.synergyFlags.swarm and (id=="mend" or id=="wing_drones" or id=="guard_drones" or id=="storm_carrier" or id=="repair_matrix") then cooldown*=.85 end
    s.cooldowns[id]=cooldown*Expeditions.factor(s,"cooldown")
    shield(s,5*meta(s,"reserve_shield")+s.maxShield*Passives.bonus(s,"shield_surge",.0075,.025,.05)); heal(s,meta(s,"cast_repair"))
    if s.parityProgression and rankOf(s,"afterburn")>0 then timer(s,"afterburn",4) end
    if s.artifactId=="custodian_core" then shield(s,s.maxShield*.08) end
    if s.pilotId=="tactician" and not s.counterUsed then s.counterUntil=s.t+.85 end
    Results.cast(s,id)
    if s.coopSize then Convoy.raidCast(s,Catalog.ById[id].role) end
    s.castId+=1; s.lastCast=id; s.castX=s.px; s.castZ=s.pz
    local target=nearest(s,s.px,s.pz)
    if Catalog.Fusions[id] then
        castFusion(s,id,rank,p)
    elseif id=="aegis" then
        local imminent=s.beam>0 and s.beam<=.8
        for _,b in ipairs(s.bullets) do if nearShip(s,b,6) then imminent=true; break end end
        if imminent then shield(s,14*p); s.cooldowns[id]*=.75 end
        s.guard=math.min(3+(rank-1)*.15,6)*p
    elseif id=="nova" then
        clearBullets(s,function() return true end); cancelBeam(s)
        damageAll(s,35*p,id)
    elseif id=="barrage" then
        local targets={}
        for _,e in ipairs(s.enemies) do if targetable(s,e) then table.insert(targets,e) end end
        for i=1,math.min(17,7+rank-1) do
            if #targets>0 then friendly(s,"rocket",s.px+(i%7-3)*.5,s.pz-1,targets[(i-1)%#targets+1],8*p,id) end
        end
    elseif id=="overdrive" then timer(s,"overdrive",(4+(rank-1)*.45)*p)
    elseif id=="chrono" then timer(s,"chrono",(4+(rank-1)*.4)*p)
    elseif id=="mend" then
        s.statuses.corrosion=0; s.statuses.heat=0; s.statuses.ion=0
        local duration=s.synergyFlags.swarm and 5.6 or 4
        timer(s,"mend",duration); s.repairRate=(24+3*(rank-1))*p/4
        if rank>=5 then shield(s,15) end
    elseif id=="flak" then
        local imminent=false
        for _,b in ipairs(s.bullets) do if Campaign.isHeavy(b.kind) and nearShip(s,b,9) then imminent=true end end
        local count=clearBullets(s,function(b) return Campaign.isHeavy(b.kind) end)
        if count>0 and imminent then shield(s,10*p); s.cooldowns[id]*=.90 end
        for _,e in ipairs(s.enemies) do if e.kind=="gunship" or Campaign.isBoss(e.kind) then damage(s,e,15*p,id) end end
    elseif id=="emp" then cancelBeam(s); timer(s,"emp",(3+rank*.25)*p)
    elseif id=="deflector" then
        local n=clearBullets(s,function(b) return not Campaign.isHeavy(b.kind) and nearShip(s,b,23) end)
        shield(s,n*(2+rank*.5)*p)
    elseif id=="strike" then
        target=toughest(s)
        if target then
            s.castX=target.x; s.castZ=target.z
            damage(s,target,(65+(Campaign.isBoss(target.kind) and 20 or 0))*p,id)
        end
    elseif id=="prism" then
        local reflected=0
        for i=#s.bullets,1,-1 do
            local b=s.bullets[i]
            if reflected<18 and not Campaign.isHeavy(b.kind) and nearShip(s,b,23) then
                friendly(s,"prism",b.x,b.z,nearest(s,b.x,b.z),9*p,id)
                table.remove(s.bullets,i); reflected+=1
            end
        end
    elseif id=="barrier" then timer(s,"barrier",(5+rank*.45)*p)
    elseif id=="capacitor" then shield(s,(30+rank*5)*p); s.regen=0; s.statuses.ion=0
    elseif id=="focus" then timer(s,"focus",(5+rank*.45)*p)
    elseif id=="decoy" then timer(s,"decoy",(5+rank*.4)*p); placeDecoy(s)
    elseif id=="jammer" then
        timer(s,"jammer",(5+rank*.35)*p)
        if s.beam>0 and s.beam<=1.5 then
            local precise=s.beam<=.9
            cancelBeam(s); s.cooldowns[id]*=precise and .70 or .90
        end
    elseif id=="siphon" then
        if target then
            s.castX=target.x; s.castZ=target.z
            heal(s,math.min(25*p,damage(s,target,38*p,id)*.45))
        end
    elseif id=="overload" then
        local n=clearBullets(s,function(b) return not Campaign.isHeavy(b.kind) and nearShip(s,b,32) end)
        damageAll(s,math.min(100,18+n*3)*p,id)
    elseif id=="reboot" then
        for _,other in ipairs(s.slots) do
            if other~=id then s.cooldowns[other]=math.max(0,s.cooldowns[other]*.4-2*rank*p) end
        end
    elseif id=="salvage" then timer(s,"salvage",(10+rank)*p); s.salvageWindow=0
    elseif id=="wing_drones" then
        timer(s,"wing_drones",(6+(rank-1)*.35)*p*(s.synergyFlags.swarm and 1.4 or 1))
        s.escortCount=2+(rank>=5 and 1 or 0)+(rank>=10 and 1 or 0)
        s.escortDamage=4.5*p; s.escortFire=.1; s.escortSource=id
    elseif id=="guard_drones" then
        timer(s,"guard_drones",(6+(rank-1)*.4)*p*(s.synergyFlags.swarm and 1.4 or 1))
        s.guardCount=2+(rank>=5 and 1 or 0)+(rank>=10 and 1 or 0)
        s.guardFire=.1
    elseif id=="ion_mine" then
        for i=1,(rank>=10 and 2 or 1) do
            local x,z=target and target.x or 0,target and target.z or -10
            s.serial+=1
            table.insert(s.mines,{id=s.serial,x=x+(i-1)*3,z=z,fuse=.85+(i-1)*.15,damage=50*p,radius=rank>=5 and 13 or 10,damageSource=id})
        end
    else return false end
    Engines.manual(s,id,engineOps)
    syncStarter(s)
    collect(s)
    return true
end
local function stepFriendly(s,dt)
    for i=#s.friendly,1,-1 do
        local b=s.friendly[i]
        local target=nil
        for _,e in ipairs(s.enemies) do if e.id==b.target and targetable(s,e) then target=e; break end end
        target=target or nearest(s,b.x,b.z)
        b.life-=dt
        if not target or b.life<=0 then table.remove(s.friendly,i)
        else
            b.target=target.id
            local dx,dz=target.x-b.x,target.z-b.z
            local dist=math.sqrt(dx*dx+dz*dz)
            local move=((b.kind=="rocket" or b.kind=="seeker" or b.kind=="seeker_shard" or b.kind=="captured_missile") and 25 or 34)*dt
            local fraction=dist>.0001 and math.min(1,move/dist) or 1
            local mine=(b.kind=="seeker" or b.kind=="rocket" or b.kind=="seeker_shard") and Rival.mineOnPath(s,b.x,b.z,b.x+dx*fraction,b.z+dz*fraction)
            if mine then
                hitRivalMine(s,mine,b.damage); table.remove(s.friendly,i)
            elseif dist<=move then
                if b.kind=="seeker" or b.kind=="ace" or b.kind=="turret" then
                    gunDamage(s,target,b.damage,b.kind)
                    if b.kind=="seeker" and s.mutation=="split_seeker" then
                        local targets=nearby(s,target,19,3)
                        for _,other in ipairs(targets) do friendly(s,"seeker_shard",target.x,target.z,other,b.damage*.35,"seeker") end
                        if #targets>0 then arsenalProc(s,s.mutation) end
                    end
                else damage(s,target,b.damage,b.damageSource or b.kind) end
                table.remove(s.friendly,i)
            else b.x+=dx/dist*move; b.z+=dz/dist*move end
        end
    end
    for i=#s.mines,1,-1 do
        local m=s.mines[i]
        m.fuse-=dt
        if m.fuse<=0 then
            for _,e in ipairs(s.enemies) do if (e.x-m.x)^2+(e.z-m.z)^2<=m.radius^2 then damage(s,e,m.damage,m.damageSource or "ion_mine") end end
            clearBullets(s,function(b) return (b.x-m.x)^2+(b.z-m.z)^2<=m.radius^2 end)
            table.remove(s.mines,i)
        end
    end
end
local function fireWeapon(s,id,rank)
    local p=(1+.10*(rank-1))*gunPower(s,id)
    if id=="seeker" then
        local target=s.beam>0 and toughest(s) or nearest(s,s.px,s.pz)
        local count=1+(rank>=5 and 1 or 0)+(rank>=10 and 1 or 0)
        -- Wraith carries one more missile, and its volley splits between targets.
        local wraith=s.shipId=="wraith"
        local others=wraith and target and nearby(s,target,60,count) or {}
        if wraith then count+=1 end
        for i=1,count do friendly(s,"seeker",s.px+(i-(count+1)/2)*1.1,s.pz-1,i>1 and others[i-1] or target,12*p) end
        s.weaponTimers.seeker=(s.shipId=="wraith" and 1.05 or 1.45)*(s.pilotId=="hunter" and .88 or 1)
    elseif id=="arc" then
        local target=nearest(s,s.px,s.pz)
        local hit={}
        local x,z=s.px,s.pz-1
        local own=true
        local count=2+(rank>=5 and 1 or 0)+(rank>=10 and 1 or 0)+(s.linkFlags.arc_feed and 1 or 0)+(s.evolutions.arc=="tempest" and 1 or 0)
        for _=1,count do
            if not target then break end
            recordWeapon(s,"arc",x,z,target.x,target.z,own);own=false
            gunDamage(s,target,8*p*(rank>=10 and 1.25 or 1),"arc"); hit[target.id]=true
            x,z=target.x,target.z
            local nextTarget,best=nil,15^2
            for _,e in ipairs(s.enemies) do
                local dist=(e.x-x)^2+(e.z-z)^2
                if targetable(s,e) and not hit[e.id] and dist<=best then nextTarget,best=e,dist end
            end
            if not nextTarget and s.shipId=="arcwing" and target.hp>0 and targetable(s,target) then
                -- Arcwing never wastes a jump: a fresh bolt from the ship strikes the last target again.
                nextTarget=target;x,z=s.px,s.pz-1;own=true
            end
            target=nextTarget
        end
        s.weaponTimers.arc=1.55
    elseif id=="lance" then
        local target=toughest(s)
        local dx,dz=target.x-s.px,target.z-s.pz+1
        local length=math.max(.01,math.sqrt(dx*dx+dz*dz))
        dx/=length; dz/=length
        local echo,refunded=false,false
        s.lifelineTriggered=false
        local power=19*p*(rank>=10 and 1.25 or 1)
        for _,e in ipairs(s.enemies) do
            local ex,ez=e.x-s.px,e.z-s.pz+1
            local along=ex*dx+ez*dz
            local across=math.abs(ex*dz-ez*dx)
            if targetable(s,e) and along>=0 and along<=55 and across<=2.1 then
                gunDamage(s,e,power,"lance")
                if e.hp<=0 and s.mutation=="capacitor_lance" and not refunded then refunded=true; arsenalProc(s,s.mutation) end
                if s.mutation=="refracting_lance" and not echo then
                    local other=nearby(s,e,18,1)[1]
                    if other then secondary(s,e,other,power*.35,"lance"); echo=true; arsenalProc(s,s.mutation) end
                end
            end
        end
        recordWeapon(s,"lance",s.px,s.pz-1,s.px+dx*52,s.pz-1+dz*52,true)
        s.weaponTimers.lance=math.max(0,2.1*(rank>=10 and .60 or (rank>=5 and .78 or 1))*(s.shipId=="lancer" and .5 or 1)-(refunded and .65 or 0))
    end
end
-- The first flight shares real simulation, movement, guns and ability casts.
-- Training has reduced incoming damage and faster shield recovery, not invulnerability.
-- The Harvester overload is a scripted narrative ending; ordinary hits can still defeat the ship.
function Run.guide(s,value)
    if not s.firstFlight or s.phase~="guide" then return false end
    if value~="continue" and not (value=="aegis" and s.guideBeat=="aegis") then return false end
    s.phase="combat"
    if value=="aegis" then return Run.cast(s,"aegis") end
    return true
end
local function guideSniper(s)
    local e=spawn(s,"sniper",0,-23,true)
    if not e then return end
    e.entryUntil=s.t+.9; e.fire=999; e.speed=3; s.guideSniper=e.id
end
local function guideTick(s)
    local t=s.worldT
    if s.guideStage==0 and t>=12.5 then
        s.guideStage=1; guideSniper(s)
    elseif s.guideStage==1 and t>=15.5 then
        s.guideStage=2; s.guideBeat="aegis"; s.cooldowns.aegis=0
        s.beam=2.4; s.guideBeam=true; s.bossEmitters=s.guideSniper and {s.guideSniper} or {}; s.phase="guide"; return true
    elseif s.guideStage==2 and t>=23 then
        s.guideStage=3; s.guideBeat="weapon"; s.level+=1; s.xp=0; s.offers={"arc","seeker","lance"}; s.curatedOffer="arc"; s.draftSerial=(s.draftSerial or 0)+1; s.phase="draft"; return true
    elseif s.guideStage==3 and t>=25 and not s.guideWingSent then
        s.guideWingSent=true
        local pick=s.guideWeapon
        local wing=pick=="arc" and {{"drone",-4},{"drone",0},{"drone",4}} or (pick=="seeker" and {{"gunship",0},{"scout",-6},{"scout",6}} or {{"interceptor",0},{"interceptor",0},{"interceptor",0}})
        s.guideWing=pick=="arc" and "A group! Watch Arc jump between them" or (pick=="seeker" and "A tough one. Watch your Seekers chase it" or "They're lined up. Watch Lance hit them all")
        for i,spec in ipairs(wing) do
            local e=spawn(s,spec[1],spec[2],-22-(i-1)*1.8,true)
            if e then e.formation=true;e.formationName=s.guideWing;e.entryUntil=s.t+1.0;e.fire=3+i*.3 end
        end
    elseif s.guideStage==3 and t>=28 then
        s.guideStage=4; guideSniper(s)
    elseif s.guideStage==4 and t>=30 then
        s.guideStage=5; s.guideBeat="beam"; s.beam=2.4; s.guideBeam=true; s.bossEmitters=s.guideSniper and {s.guideSniper} or {}
    elseif s.guideStage==5 and t>=48 then
        s.guideStage=6; s.guideBeat="upgrade"; s.level+=1; s.xp=0
        local pick=s.guideWeapon or "arc"; s.offers={pick}
        for _,id in ipairs({"arc","lance","seeker","pulse"}) do if #s.offers<3 and not table.find(s.offers,id) then table.insert(s.offers,id) end end
        s.curatedOffer=pick; s.draftSerial=(s.draftSerial or 0)+1; s.phase="draft"; return true
    elseif s.guideStage==6 and ((t>=62 and #s.enemies<=3) or t>=68) then
        while #s.enemies>Pacing.PhysicalCap-6 do table.remove(s.enemies,1) end
        local e=spawn(s,"boss",0,nil,true)
        if e then
            s.guideStage=7; s.guideBeat="harvester"; s.boss=true; s.guideBoss=e.id; s.guideEndAt=s.t+5.2
            s.bossCue="The Harvester is here"; e.speed=4; e.fire=999; s.bossEmitters={e.id}
        end
    elseif s.guideStage==7 then
        local remain=s.guideEndAt-s.t
        if remain<=3.2 then s.beam=math.max(0,remain) end
        if remain<=0 then
            Results.take(s,"training_overload","boss",s.hull,s.shield); s.hull=0; s.shield=0; s.hitId+=1; s.lastHit="hull"; s.beamEvent+=1; s.lastBeam="fired"
            s.guideBeat="ejection";s.guideEjectTime=2.4;s.phase="ejection";s.beam=0;s.guard=0;s.bullets={};s.friendly={};s.mines={};s.effects={};return true
        end
    end
    return false
end
-- Wing ships fire real projectiles into the common combat field. Their
-- support ability timers are independent of the flagship's draft/active slots.
function Run.convoyCast(s,userId,id)
    if not s.coopSize or s.phase~="combat" or type(id)~="string" then return false end
    local m=Convoy.member(s.convoy,userId)
    if not m or m.downed or m.captain or not m.abilityRanks[id] or Convoy.cooldown(m,id)>0 then return false end
    local rank=m.abilityRanks[id]
    local power=1+.16*(rank-1)
    if id=="aegis" then
        s.guard=math.max(s.guard,(2.2+m.perks.support*.35)*power);shield(s,(18+(s.earnedLevel or s.level)*1.2)*power)
        for _,ally in ipairs(s.convoy) do if ally.active and not ally.downed and not ally.captain then ally.guard=math.max(ally.guard,(1.8+m.perks.support*.35)*power);ally.shield=math.min(ally.maxShield,ally.shield+(12+(s.earnedLevel or s.level))*power) end end
    elseif id=="barrage" then
        local targets={}
        for _,e in ipairs(s.enemies) do if targetable(s,e) then table.insert(targets,e) end end
        if #targets==0 then return false end
        for i=1,7 do friendly(s,"rocket",m.x+s.px+(i%3-1)*.5,m.z+s.pz-12,targets[(i-1)%#targets+1],(10+(s.earnedLevel or s.level)*1.6)*(1+.18*m.perks.support)*power,"convoy_barrage") end
    elseif id=="mend" then
        heal(s,s.maxHull*(.12+.025*m.perks.support)*power);shield(s,s.maxShield*.15)
        for _,ally in ipairs(s.convoy) do if ally.active and not ally.downed and not ally.captain then ally.hull=math.min(ally.maxHull,ally.hull+ally.maxHull*(.12+.025*m.perks.support)*power);ally.shield=math.min(ally.maxShield,ally.shield+ally.maxShield*.15);ally.statuses.corrosion=0;ally.statuses.ion=0;ally.statuses.heat=0 end end
        s.statuses.corrosion=0;s.statuses.ion=0;s.statuses.heat=0
    else return false end
    Convoy.setCooldown(m,id,Convoy.ActiveCooldown[id]/(1+.10*m.perks.support+.07*(rank-1)));Results.cast(s,id)
    Convoy.raidCast(s,id=="aegis" and "defense" or id=="barrage" and "attack" or "support")
    s.castId+=1;s.lastCast=id;s.castX=m.x+s.px;s.castZ=m.z+s.pz-12
    return true
end
local function convoyTick(s,dt)
    local corrosion=Convoy.tick(s,dt)
    if corrosion>0 then Results.take(s,"corrosion","corrosion",corrosion,0) end
    for _,m in ipairs(s.convoy or {}) do
        if m.active and not m.downed and not m.captain then
            local rate=((m.statuses.heat or 0)>0 and .65 or 1)*((m.statuses.gravity or 0)>0 and .75 or 1)*Campaign.Ships[m.shipId].fireRate*(1+.10*m.perks.weapons)
            -- A wing keeps its place in the formation, wherever the captain's autopilot is.
            local x,z=m.x+s.px,m.z+s.pz-12
            local target=nearest(s,x,z)
            if target then
                for _,id in ipairs(Convoy.WeaponOrder) do
                    local rank=m.weaponRanks[id] or 0
                    if rank>0 then
                        m.weaponTimers[id]=(m.weaponTimers[id] or 0)-dt*rate
                        if m.weaponTimers[id]<=0 then
                            local power=(4+.85*(s.earnedLevel or s.level))*(1+.28*(rank-1))*(1+.16*m.perks.weapons)
                            if id=="pulse" then
                                recordWeapon(s,"pulse",x,z,target.x,target.z,true);damage(s,target,power,"wing_pulse");m.weaponTimers[id]=.85
                            elseif id=="seeker" then
                                friendly(s,"rocket",x,z,target,power*1.8,"wing_seeker");m.weaponTimers[id]=1.65
                            elseif id=="arc" then
                                recordWeapon(s,"arc",x,z,target.x,target.z,true);damage(s,target,power,"wing_arc")
                                for _,other in ipairs(nearby(s,target,6,1+math.floor(rank/3))) do
                                    recordWeapon(s,"arc",target.x,target.z,other.x,other.z);damage(s,other,power*.65,"wing_arc")
                                end
                                m.weaponTimers[id]=1.45
                            else
                                recordWeapon(s,"lance",x,z,target.x,target.z,true);damage(s,target,power*2.1,"wing_lance")
                                for _,other in ipairs(s.enemies) do
                                    if other~=target and math.abs(other.x-target.x)<1.25 then damage(s,other,power*.55,"wing_lance") end
                                end
                                m.weaponTimers[id]=2.15
                            end
                        end
                    end
                end
                if m.shipId=="haven" then
                    m.fire-=dt*rate
                    if m.fire<=0 then friendly(s,"rocket",x,z,target,(5+.7*(s.earnedLevel or s.level))*(1+.16*m.perks.weapons),"convoy_escort");m.fire=1.4 end
                end
            end
        end
    end
end
-- Where a target will be at time t: the flagship, or a wing holding its place beside it.
local function aimAt(s,member,t)
    local x,z=shipAt(s,t)
    if member then return member.x+x,member.z+z-12 end
    return x,z
end
-- Slowed shots keep tracking the path they were aimed at, so slowing time is never a free miss.
local function steer(s,b,member,slow)
    local speed=math.sqrt(b.vx*b.vx+b.vz*b.vz)
    local dx,dz,mag=0,0,math.max(.01,b.convoyZ-b.z)
    for _=1,3 do
        local x,z=aimAt(s,member,s.t+math.min(6,mag/(speed*slow)))
        dx,dz=x-b.x,math.max(.2,z-b.z)
        mag=math.sqrt(dx*dx+dz*dz)
    end
    b.vx=dx/mag*speed;b.vz=dz/mag*speed
end
function Run.step(s,dt)
    if s.phase=="ejection" and s.firstFlight then
        s.guideEjectTime=math.max(0,s.guideEjectTime-dt)
        if s.guideEjectTime<=.0001 then finish(s,false,"The Harvester got your ship, but you made it out") end
        return
    end
    if s.phase~="combat" then return end
    refreshBuild(s)
    s.t+=dt; s.worldT+=dt
    s.px,s.pz=shipAt(s,s.t)
    if s.firstFlight and guideTick(s) then return end
    local stage=Continuation.stage(s)
    s.guard=math.max(0,s.guard-dt)
    for _,id in ipairs(s.slots) do s.cooldowns[id]=math.max(0,s.cooldowns[id]-dt*((s.statuses.disrupt or 0)>0 and .45 or 1)) end
    syncStarter(s)
    for k,v in pairs(s.effects) do s.effects[k]=math.max(0,v-dt) end
    for k,v in pairs(s.statuses) do s.statuses[k]=math.max(0,v-dt) end
    if (s.statuses.corrosion or 0)>0 and s.guard<=0 then
        local oldHull=s.hull
        s.hull=math.max(0,s.hull-dt*2.8*Passives.statusDamage(s)*(s.shipId=="vanguard" and (1-.06*s.stageClears) or 1))
        Results.take(s,"corrosion","corrosion",oldHull-s.hull,0)
        lifeCheck(s,"Corrosion ate through your hull"); if s.phase=="ended" then return end
    end
    if active(s,"mend") then heal(s,s.repairRate*dt) end
    s.regen=math.max(0,s.regen-dt)
    if rankOf(s,"repair_bots")>0 then heal(s,dt*(.28*rankOf(s,"repair_bots")+Passives.extra(s,"repair_bots",.35,.70))*(s.linkFlags.field_recovery and 1.4 or 1)*(Engines.tier(s,"salvage_carrier")>=1 and 1.06 or 1)) end
    if s.shipId=="haven" then heal(s,dt*.25) end
    if meta(s,"repair")>0 then heal(s,dt*(meta(s,"repair")==1 and .15 or .20*meta(s,"repair"))) end
    if s.regen<=0 and (s.statuses.ion or 0)<=0 then
        shield(s,(s.firstFlight and 2 or 1)*dt*((3+(meta(s,"regen")==1 and .25 or .30*meta(s,"regen"))+(s.pilotId=="engineer" and .8 or 0))*(1+.15*rankOf(s,"regen"))+Passives.extra(s,"regen",.55,1.0))*(s.linkFlags.shield_cycle and 1.4 or 1)*(s.synergyFlags.fortress and 1.6 or 1)*(Engines.tier(s,"fortress_reactor")>=1 and 1.05 or 1)*(s.prototypes.bastion_lattice and 1.85 or 1))
    end
    local slow=active(s,"chrono") and .42 or 1
    local bulletSlow=active(s,"stasis") and 0 or slow*(s.synergyFlags.control and .88 or 1)
    local jammed=active(s,"emp") or active(s,"jammer")
    if s.expeditions and not s.coopSize and s.mode=="campaign" and s.world>=2 and s.signalCount<2 then
        if s.signalStatus=="" and not s.boss and s.worldT>=Continuation.signalTime(s) then s.signalStatus="offer";s.phase="signal";return
        elseif (s.signalStatus=="cast" or s.signalStatus=="courier") and s.t>=s.signalUntil then s.signalStatus="missed" end
    end
    local waveDt=s.mode=="archive" and dt or Pacing.step(s,dt,spawn)
    if not s.firstFlight and s.worldT>=stage.bossAt and not s.boss then
        if s.rivalSpawned and not s.rivalOutcome then
            s.rivalOutcome="escaped"
            for i=#s.enemies,1,-1 do if s.enemies[i].rival or s.enemies[i].rivalEscort then table.remove(s.enemies,i) end end
            for i=#s.bullets,1,-1 do if s.bullets[i].source=="rival" then table.remove(s.bullets,i) end end
            if s.rivalBeam then cancelBeam(s) end
        end
        s.boss=true; Bosses.reset(s); spawn(s,stage.boss,0,nil,true)
        if s.mode=="archive" then s.archiveNext=s.t+4;s.archiveExposedUntil=0 end
    elseif s.mode=="archive" and not s.boss then
        s.spawnIn-=dt
        if s.spawnIn<=0 and #s.enemies<14 then
            local x=(rand(s)*2-1)*8
            local relay=spawn(s,"archive_relay",x,-23,true)
            if relay then for _,side in ipairs({-1,1}) do local e=spawn(s,"archive_shard",x+side*4,-23,true);if e then e.relay=relay.id;e.fire=relay.fire end end end
            s.spawnIn=3.8
        end
    elseif s.mode=="campaign" and s.world==1 and not s.boss and s.worldT<24 then
        local waves=Opening.waves(s)
        local wave=waves[s.openerIndex]
        while wave and s.worldT>=wave.t and (s.director.enabled and Pacing.count(s) or #s.enemies)+#wave.ships<=14 and #s.enemies<=Pacing.PhysicalCap-12 do
            for _,spec in ipairs(wave.ships) do
                local e=spawn(s,spec[1],spec[2])
                if e and wave.extra then
                    e.noReward=true;e.damage*=Opening.ExtraDamage;e.fire=Opening.ExtraFire;if e.pack then e.pack.fire=e.fire end
                    for _,member in ipairs(s.enemies) do if e.pack and member.pack==e.pack then member.noReward=true;member.damage=e.damage end end
                end
                if e and wave.lesson and not s.firstFlight and not s.dailyDay then
                    e.formation=true;e.formationName=wave.lesson
                    if e.pack then
                        for _,member in ipairs(s.enemies) do
                            if member.pack==e.pack then member.formation=true;member.formationName=wave.lesson end
                        end
                    end
                end
            end
            s.openerIndex+=1; wave=waves[s.openerIndex]
        end
    elseif not s.boss then
        s.spawnIn-=waveDt
        if s.spawnIn<=0 and (s.director.enabled and Pacing.count(s) or #s.enemies)<14 then
            local kind=stage.enemies[math.floor(rand(s)*#stage.enemies)+1]
            local x=(rand(s)*2-1)*11
            local pace=math.max(.85,2.15-s.worldT*.018)/(stage.spawn*Expeditions.factor(s,"risk"))
            if s.director.enabled then pace*=.85; if s.world>1 then pace*=(s.director.slot%16<8 and .85 or 1.12) end end
            if not Pacing.wave(s,spawn,kind,x,pace) then
                spawn(s,kind,x,s.director.enabled and -24 or nil)
                if s.worldT>10 and rand(s)<.42 and (s.director.enabled and Pacing.count(s) or #s.enemies)<14 then spawn(s,stage.enemies[math.floor(rand(s)*#stage.enemies)+1],-x,s.director.enabled and -25 or nil) end
                s.spawnIn=pace
            end
        end
    end
    if not s.boss and s.worldT>=s.merchantAt and not s.merchantSeen[s.world] and #s.enemies<=8 and s.beam<=0 then
        local rivalPresent=false
        for _,e in ipairs(s.enemies) do if e.rival then rivalPresent=true; break end end
        if not rivalPresent then
            s.merchantSeen[s.world]=true; s.merchantAt=math.huge; s.merchantOffers=Choices.merchantOffers(s,Arsenal,Catalog,Campaign); s.merchantStep="signal"; s.phase="merchant"; return
        end
    end
    if s.mode=="campaign" and s.rival and not s.rivalSpawned and not s.boss and s.world==math.min(3,s.rival.world) and s.worldT>=(s.world==1 and 30 or 25) and #s.enemies<=11 then
        local kind=s.parityProgression and Rival.combatKind(s.rival) or "gunship"
        local e=spawn(s,kind,0,-19,true)
        if e then
            e.rival=true; e.rivalTrait=s.rival.trait; e.rivalTimer=2.8; e.rivalRank=math.min(3,s.rival.defeats+s.rival.escapes)
            local base=s.parityProgression and math.max(160,e.maxHp*4.5) or 160*s.world
            e.maxHp=math.min(740,base*(1+.15*(e.rivalRank-1))); e.hp=e.maxHp; e.fire=3.2; e.speed*=.4; e.xp=0
            s.rivalSpawned=true; s.rivalEncounterWorld=s.world; s.rivalCue="RIVAL SIGHTED"; s.phase="rivalIntro"; return
        end
    end
    local function emit(e,kind,status,x,overrideDamage,angle)
        if #s.bullets>=100 then return end
        s.serial+=1
        local decoy=active(s,"decoy")
        local target=s.coopSize and Convoy.target(s,s.serial) or nil
        local sx=x or e.x
        local speed=Campaign.isHeavy(kind) and 11 or 15
        local tx,tz,dx,dz,mag
        if decoy then tx,tz=s.decoyX,not s.course and target and target.z or s.decoyZ else tx,tz=aimAt(s,target,s.t) end
        -- Lead the shot: aim where the ship will be when it gets there.
        for i=1,s.course and not decoy and 4 or 1 do
            if i>1 then tx,tz=aimAt(s,target,s.t+mag/speed) end
            dx,dz=tx-sx,tz-e.z
            mag=math.max(.01,math.sqrt(dx*dx+dz*dz))
        end
        local vx,vz=dx/mag*speed,dz/mag*speed
        if angle then vx,vz=vx*math.cos(angle)+vz*math.sin(angle),vz*math.cos(angle)-vx*math.sin(angle) end
        table.insert(s.bullets,{id=s.serial,kind=kind,x=sx,z=e.z,vx=vx,vz=vz,laneShot=angle~=nil,convoyTarget=target and target.id,convoyX=tx,convoyZ=tz-.5,damage=overrideDamage or e.damage,decoy=decoy,status=status,bossShot=Campaign.isBoss(e.kind) or e.kind=="module",source=e.pressure and "pressure" or ((e.rival or e.rivalEscort) and "rival" or e.kind)})
    end
    local parentMap={}
    for _,e in ipairs(s.enemies) do if Campaign.isBoss(e.kind) then parentMap[e.id]=e end end
    local reinforcements={}
    Spacing.step(s,dt*slow)
    for _,e in ipairs(s.enemies) do
        if e.kind=="module" then
            local parent=parentMap[e.parent]
            if parent then e.x=parent.x+e.offset; e.z=parent.z+2 end
        end
        if e.kind=="phase_stalker" then
            e.blink=(e.blink or 2.7)-dt*slow
            if e.blink<=0 then e.x=-e.x+(e.x==0 and 5 or 0); e.blink=2.7 end
        end
        if e.kind=="carrier" or e.kind=="echo_carrier" then
            e.spawnClock=(e.spawnClock or 5.5)-dt*slow
            if e.spawnClock<=0 and #s.enemies+#reinforcements<14 then
                e.spawnClock=5.5
                table.insert(reinforcements,{kind=e.kind=="echo_carrier" and "phase_stalker" or "drone",x=math.clamp(e.x+2,-12,12),z=e.z-2})
            end
        end
        if e.rival then
            e.rivalShield=math.max(0,(e.rivalShield or 0)-dt); e.rivalShieldCD=math.max(0,(e.rivalShieldCD or 0)-dt)
            e.rivalTimer-=dt*slow
            if e.rivalTimer<=0 and not jammed and (e.jammedUntil or 0)<=s.t and e.hp>0 then
                local trait=e.rivalTrait
                local power=stage.damage*(1+.12*(e.rivalRank-1))
                if trait=="charged_barrage" or trait=="hunter_lock" then
                    if s.beam<=0 then
                        s.rivalBeam=true; s.rivalBeamDamage=(trait=="charged_barrage" and 38 or 24)*power; s.beam=trait=="charged_barrage" and 1.9 or 1.6
                        s.rivalBeamSource=e.id; s.rivalBeamLanes=trait=="charged_barrage" and {-1.45,1.45} or {0}
                        s.rivalCue=trait=="charged_barrage" and "Two beams charging" or "Quick beam charging"
                    end
                    e.rivalTimer=trait=="charged_barrage" and 9.5 or 7
                elseif trait=="interceptor_screen" then
                    if not e.escortsUsed and #s.enemies<=11 then
                        for _,side in ipairs({-1,1}) do table.insert(reinforcements,{kind="interceptor",x=e.x+side*5,z=e.z+2,rivalEscort=true}) end
                        e.escortsUsed=true; s.rivalCue="Two escorts launched"
                    end
                    e.rivalTimer=11
                elseif trait=="mine_scatter" then
                    -- Mines drift down onto the ship's path.
                    local drift,fall=0,1
                    if s.course then
                        for _=1,3 do
                            local x,z=shipAt(s,s.t+fall)
                            fall=math.max(1,(z-e.z-2)/8);drift=(x-e.x)/fall
                        end
                    end
                    for _,side in ipairs({-5,0,5}) do
                        if s.parityProgression then
                            if #s.bullets<100 then
                                s.serial+=1
                                table.insert(s.bullets,{id=s.serial,kind="mine",x=e.x+side,z=e.z+2,vx=side*.15+drift,vz=8,damage=12*power,rivalMine=true,hp=15,maxHp=15,fuse=3.8,source="rival"})
                            end
                        else emit(e,"mine",nil,e.x+side,12*power) end
                    end
                    s.rivalCue="Mines incoming"; e.rivalTimer=10
                else e.rivalTimer=8 end
            end
        end
        if e.relay and not parentMap[e.relay] then
            local alive=false;for _,other in ipairs(s.enemies) do if other.id==e.relay and other.hp>0 then alive=true;break end end
            if not alive then e.relay=nil;e.interval*=1.6;e.fire=math.max(e.fire,1.5) end
        end
        if e.z>=-21 and targetable(s,e) and not jammed and (e.jammedUntil or 0)<=s.t and e.interval>0 and not (s.director.enabled and (Campaign.isBoss(e.kind) or e.kind=="module")) then
            if Pacing.packFire(s,e,dt*slow) then
                local kind=e.shotKind or ((e.kind=="gunship" or Campaign.isBoss(e.kind)) and "ordnance" or "chaff")
                emit(e,kind,e.status)
            end
        end
    end
    for _,r in ipairs(reinforcements) do local e=spawn(s,r.kind,r.x,r.z,r.rivalEscort); if e and r.rivalEscort then e.rivalEscort=true end end
    if active(s,"guard_drones") then
        s.guardFire-=dt
        if s.guardFire<=0 then
            s.guardFire=.45
            clearBullets(s,function(b) return not Campaign.isHeavy(b.kind) and nearShip(s,b,8) end,s.guardCount)
        end
    end
    for i=#s.bullets,1,-1 do
        local b=s.bullets[i]
        local oldX,oldZ=b.x,b.z
        local member=b.convoyTarget and Convoy.member(s.convoy,b.convoyTarget) or nil
        if s.course and b.convoyZ and not b.laneShot and not b.decoy and not b.passed and not b.rivalMine then
            b.bent=b.bent or bulletSlow<1
            if b.bent and bulletSlow>0 then steer(s,b,member,bulletSlow) end
        end
        b.x+=b.vx*dt*bulletSlow; b.z+=b.vz*dt*bulletSlow
        if b.rivalMine then b.fuse-=dt*bulletSlow end
        if Engines.intercept(s,b,oldX,oldZ) then
            if b.rivalMine then s.rivalMinesDestroyed+=1 end
            table.remove(s.bullets,i)
        elseif b.rivalMine then
            local distance=(b.x-s.px)^2+(b.z-s.pz)^2
            if b.fuse<=0 or distance<=1.8^2 or b.z>18 then
                table.remove(s.bullets,i)
                if distance<=5.2^2 then hurt(s,b.damage,"mine",nil,false,"rival") end
                if s.phase=="ended" then return end
            end
        elseif b.passed then
            if b.z>21 or math.abs(b.x)>24 then table.remove(s.bullets,i) end
        elseif s.course and not b.decoy then
            local x,z=aimAt(s,member,s.t)
            if b.z>=z-.5 then
                local cross=math.clamp((z-.5-oldZ)/math.max(.0001,b.z-oldZ),0,1)
                if (not b.convoyTarget or member) and math.abs(oldX+(b.x-oldX)*cross-x)<=3.0 then
                    table.remove(s.bullets,i)
                    hurt(s,b.damage,b.kind or "chaff",b.status,b.bossShot,b.source,b.convoyTarget)
                    if s.phase=="ended" then return end
                else b.passed=true end -- It missed. Let it fly off the screen.
            end
        elseif b.z>=(b.convoyZ or 11.5) then
            table.remove(s.bullets,i)
            local cross=math.clamp(((b.convoyZ or 11.5)-oldZ)/math.max(.0001,b.z-oldZ),0,1)
            local hitX=oldX+(b.x-oldX)*cross
            local target=member
            if not b.decoy and (not b.convoyTarget or (target and math.abs(hitX-target.x)<=3.0)) and (not b.laneShot or math.abs(hitX-(b.convoyX or 0))<=3.0) then hurt(s,b.damage,b.kind or "chaff",b.status,b.bossShot,b.source,b.convoyTarget) end
            if s.phase=="ended" then return end
        end
    end
    if s.firstFlight and s.guideBeam and s.beam>0 then
        s.beam=math.max(0,s.beam-dt*slow)
        if s.beam<=0 then
            s.guideBeam=false; s.guideSniper=nil; s.bossEmitters={}; s.beamEvent+=1; s.lastBeam="fired"; local blocked=s.guard>0;hurt(s,38,"beam",nil,false,"sniper")
            s.guideDefense=blocked and "blocked" or "hit";s.guideDefenseAt=s.t
            if s.phase=="ended" then return end
        end
    end
    if s.rivalBeam and s.beam>0 then
        s.beam-=dt*slow
        if s.beam<=0 then
            local lanes=s.rivalBeamLanes
            s.beam=0; s.rivalBeam=false; s.rivalBeamLanes={}; s.rivalBeamSource=nil; s.beamEvent+=1; s.lastBeam="fired"
            local hits=s.parityProgression and math.max(1,#lanes) or 1
            for _=1,hits do
                hurt(s,s.rivalBeamDamage/hits,"beam",nil,false,"rival")
                if s.phase=="ended" then return end
            end
        end
    end
    if s.boss and s.mode=="archive" then
        local core=nil;for _,e in ipairs(s.enemies) do if e.kind=="boss_warden" and e.hp>0 then core=e;break end end
        if core then
            if s.archiveSurge then
                s.archiveSurge=false;for i=1,(s.bossPhase==2 and 9 or 13) do emit(core,"void",nil,core.x,5,(i-5)*.11) end
            end
            if s.beam>0 then
                s.beam=math.max(0,s.beam-dt)
                if s.beam<=0 then
                    s.beamEvent+=1;s.lastBeam="fired";s.archiveExposedUntil=s.t+1.8;s.archiveNext=s.t+5.8;s.bossCue="Core exposed for a moment"
                    if s.bossPhase~=2 then hurt(s,s.bossPhase==3 and 82 or 66,"beam",nil,true,"boss_warden") end
                    if s.phase=="ended" then return end
                    if s.bossPhase>=2 then for i=1,(s.bossPhase==2 and 15 or 9) do emit(core,"void",nil,core.x,6,(i-5)*.12) end end
                end
            elseif s.t>=s.archiveNext then
                s.beam=2.4;s.bossCue="Use any ability to stop it"
            end
            core.fire-=dt
            if core.fire<=0 then core.fire=({2.6,2.2,1.85})[s.bossPhase];for i=1,4+s.bossPhase do emit(core,"chaff",nil,core.x,4.5,(i-3)*.13) end end
        end
    elseif s.boss and s.director.enabled and not s.firstFlight then
        Bosses.step(s,dt,slow,jammed,stage,emit,spawn,hurt,cancelBeam,function(core)
            if s.guard>0 and ((s.abilityRanks.aegis or 0)>=5 or s.consumed.aegis) then damage(s,core,37,"reflection") end
        end)
        if s.phase=="ended" then return end
    elseif s.boss and not s.firstFlight then
        s.bossPattern-=dt*slow
        if s.world>1 and s.bossPattern<=0 and not jammed then
            s.bossPattern=math.max(3.2,7-s.world*.7)
            for _,e in ipairs(s.enemies) do
                if Campaign.isBoss(e.kind) and e.hp>0 then
                    local kind=s.world==3 and "slag" or "ordnance"
                    local status=s.world==2 and "ion" or (s.world==3 and "heat" or "gravity")
                    for _,offset in ipairs({-5,0,5}) do emit(e,kind,status,e.x+offset) end
                    break
                end
            end
        end
        if s.beam>0 then
            s.beam-=dt*slow
            if s.beam<=0 then
                s.beam=0; s.beamIn=8-(s.world-1)*.5; s.beamEvent+=1; s.lastBeam="fired"
                if s.guard>0 and ((s.abilityRanks.aegis or 0)>=5 or s.consumed.aegis) then damage(s,toughest(s),37,"reflection") end
                hurt(s,37*stage.damage,"beam",s.world==2 and "ion" or (s.world==3 and "heat" or (s.world==4 and "gravity" or nil)),true,stage.boss)
                if s.phase=="ended" then return end
            end
        elseif not jammed and (function() for _,e in ipairs(s.enemies) do if Campaign.isBoss(e.kind) and (e.jammedUntil or 0)>s.t then return false end end return true end)() then
            s.beamIn-=dt*slow
            if s.beamIn<=0 then s.beam=2.6-(s.world-1)*.2 end
        end
    end
    if active(s,"wing_drones") then
        s.escortFire-=dt
        if s.escortFire<=0 then
            s.escortFire=.65
            for i=1,s.escortCount do
                friendly(s,"drone",s.px+(i-(s.escortCount+1)/2)*2.4,s.pz,nearest(s,s.px,s.pz),s.escortDamage,s.escortSource or "wing_drones")
            end
        end
    end
    local permanent=s.artifactId=="drone_armada" and 3 or Campaign.escortCount(s,Build.sources(s,Catalog))
    if permanent>0 then
        s.permanentFire-=dt*Campaign.Ships[s.shipId].fireRate*(1+.09*rankOf(s,"autoloader")+Passives.extra(s,"autoloader",.15,.25)+.06*meta(s,"fire_rate"))*Passives.rate(s)*(s.artifactId=="custodian_core" and .9 or 1)
        if s.permanentFire<=0 then
            s.permanentFire=s.artifactId=="drone_armada" and .48 or .72
            local power=s.artifactId=="drone_armada" and (5+(s.earnedLevel or s.level)*.8)*gunPower(s,"pulse")*(1+.4*((s.mode=="endless" and 4 or s.world)-1)) or (4.5+(s.earnedLevel or s.level)*.35)*(1+.10*meta(s,"damage"))*1.25
            for i=1,permanent do friendly(s,"drone",s.px+(i-(permanent+1)/2)*2.4,s.pz,nearest(s,s.px,s.pz),power) end
        end
    end
    if s.pilotId=="engineer" then
        if s.worldT>=24 and not s.engineerService then s.engineerService=true; deployTurret(s) end
        s.engineerTurret=math.max(0,s.engineerTurret-dt)
        if s.engineerTurret>0 then
            s.engineerFire-=dt
            if s.engineerFire<=0 then s.engineerFire=.65; friendly(s,"turret",s.px-3,s.pz,nearest(s,s.px,s.pz),7*gunPower(s,"pulse")) end
        end
    end
    if s.pilotId=="hunter" then
        s.hunterMarkTime=math.max(0,s.hunterMarkTime-dt); s.hunterNext=math.max(0,s.hunterNext-dt)
        if s.hunterNext<=0 then local target=toughest(s); if target then s.hunterMark=target.id; s.hunterMarkTime=6; s.hunterNext=9; proc(s,"HUNTER MARK") end end
    end
    if s.counterPending then s.counterPending=false; damageAll(s,24,"tactician") end
    if s.aceVolley>0 then
        s.aceVolley=0
        for i=1,5 do friendly(s,"ace",s.px+(i-3)*.6,s.pz-1,nearest(s,s.px,s.pz),7*gunPower(s,"pulse")) end
    end
    Engines.update(s,dt,engineOps)
    stepFriendly(s,dt)
    local gunRate=(s.artifactId=="custodian_core" and .9 or 1)*(active(s,"overdrive") and 2.15 or 1)*(1+.09*rankOf(s,"autoloader")+Passives.extra(s,"autoloader",.15,.25)+.06*meta(s,"fire_rate"))*Passives.rate(s)*Campaign.Ships[s.shipId].fireRate*((s.statuses.heat or 0)>0 and .65 or 1)*((s.statuses.gravity or 0)>0 and .75 or 1)
    gunRate*=Expeditions.factor(s,"fire")
    if Opening.boost(s)>0 then gunRate*=Opening.Boost.rate end
    s.fire-=dt*gunRate
    if s.fire<=0 and #s.enemies>0 and (s.weaponRanks.pulse or 0)>0 then
        local target=pulseTarget(s)
        if target then
            local rank=s.weaponRanks.pulse
            local barrels=1+(rank>=5 and 1 or 0)+(rank>=10 and 1 or 0)
            local power=s.damage*(1+.09*(rank-1))*(rank>=10 and 1.2 or 1)*gunPower(s,"pulse")
            for i=1,barrels do
                target=pulseTarget(s)
                if target then
                    local x,z=s.px+(i-(barrels+1)/2)*.8,s.pz-1
                    local n=power*(barrels==1 and 1 or .72)
                    local mine=Rival.mineOnPath(s,x,z,target.x,target.z)
                    if mine then
                        local b=s.bullets[mine]; recordWeapon(s,"pulse",x,z,b.x,b.z,true); hitRivalMine(s,mine,n)
                    else gunDamage(s,target,n,"pulse"); recordWeapon(s,"pulse",x,z,target.x,target.z,true) end
                end
            end
            s.shotId+=1; s.shotX=target and target.x or s.shotX; s.shotZ=target and target.z or s.shotZ
        end
        s.fire=s.interval
    end
    for _,id in ipairs({"seeker","arc","lance"}) do
        local rank=s.weaponRanks[id]
        if rank then
            s.weaponTimers[id]-=dt*gunRate*(id=="arc" and s.linkFlags.arc_feed and 1.15 or 1)
            if s.weaponTimers[id]<=0 and nearest(s,s.px,s.pz) then
                fireWeapon(s,id,rank)
            end
        end
    end
    if s.coopSize and s.phase=="combat" then
        convoyTick(s,dt)
        local penalty=Convoy.raidTick(s,dt)
        if penalty>0 then hurt(s,penalty,"beam",nil,true,"raid") end
    end
    collect(s)
    if s.phase=="combat" and s.worldT>=stage.timeout then finish(s,false,"You hit the time limit") end
end
function Run.snapshot(s)
    local enemies,bullets,shots,mines,allies={},{},{},{},{}
    local beamX,beamZ=Run.beamAim(s)
    for _,a in ipairs(s.engine.allies) do table.insert(allies,{id=a.id,kind=a.kind,role=a.role,x=a.x,z=a.z,hp=a.hp,maxHp=a.maxHp}) end
    for _,e in ipairs(s.enemies) do table.insert(enemies,{id=e.id,kind=e.kind,x=e.x,z=e.z,hp=e.hp,maxHp=e.maxHp,name=e.name,rival=e.rival,rivalEscort=e.rivalEscort,captured=e.captured,pressure=e.pressure,formation=e.formation,formationName=e.formationName,pack=e.pack and e.pack.id or nil,packSize=e.pack and e.pack.size or nil,phaseObjective=e.phaseObjective,incoming=not targetable(s,e) and e.hp>0,protected=e.moduleShield or e.ventArmor or (e.rivalShield or 0)>0 or (e.kind=="boss_warden" and s.t>=(s.archiveExposedUntil or 0)),courier=e.id==s.signalCourier}) end
    for _,b in ipairs(s.bullets) do table.insert(bullets,{id=b.id,kind=b.kind or "chaff",x=b.x,z=b.z,status=b.status,rivalMine=b.rivalMine,hp=b.hp,maxHp=b.maxHp,fuse=b.fuse}) end
    for _,b in ipairs(s.friendly) do table.insert(shots,{id=b.id,kind=b.kind,x=b.x,z=b.z}) end
    for _,m in ipairs(s.mines) do table.insert(mines,{id=m.id,x=m.x,z=m.z,fuse=m.fuse}) end
    return {raid=Convoy.raidSnapshot(s),convoy=s.convoy and Convoy.snapshot(s) or nil,coopEvent=s.coopEvent,coopMessage=s.coopMessage,coopSize=s.coopSize,dailyDay=s.dailyDay,dailyScore=s.dailyDay and Modes.score(s) or nil,score=s.phase=="ended" and Modes.score(s) or nil,difficulty=s.difficulty or "normal",curve=s.curve,ascent=s.ascent,launchBoost=Opening.boost(s),mode=s.mode,endlessDepth=s.endlessDepth,endlessCleared=s.endlessCleared,signalCount=s.signalCount,signalStatus=s.signalStatus,signalRemaining=math.max(0,s.signalUntil-s.t),signalWindow=Continuation.castWindow(s),signalName=Continuation.SignalNames[(s.seed+s.world)%3+1],archiveExposed=s.t<(s.archiveExposedUntil or 0),archiveNext=math.max(0,(s.archiveNext or 0)-s.t),archiveWon=s.archiveWon,campaignPayout=s.campaignPayout,speed=s.speed,expeditions=s.expeditions,destination=s.destination,pendingDestination=s.pendingDestination,routeOffers=table.clone(s.routeOffers),routeHistory=table.clone(s.routeHistory),firstFlight=s.firstFlight==true,guideBeat=s.guideBeat,guideStage=s.guideStage,guideWing=s.guideWing,guideDefense=s.guideDefense,guideDefenseAt=s.guideDefenseAt,ejectionRemaining=s.guideEjectTime,results=(s.phase=="ended" or s.phase=="paused") and Results.snapshot(s) or nil,prevented=s.prevented,beamsCancelled=s.beamsCancelled,phase=s.phase,parityProgression=s.parityProgression,banished=table.clone(s.banished),fusionDeclined=table.clone(s.fusionDeclined),pendingSwap=s.pendingSwap,pendingFusion=s.pendingFusion,curatedOffer=s.curatedOffer,critCount=s.critCount,artifactId=s.artifactId,prototypes=table.clone(s.prototypes),prototypeOffers=table.clone(s.prototypeOffers),merchantStep=s.merchantStep,merchantOffers=table.clone(s.merchantOffers),merchantSelected=s.merchantSelected,merchantReceipt=s.merchantReceipt,merchantTrades=table.clone(s.merchantTrades),merchantFunds=s.worldBonus+s.salvageCores,merchantPact=s.merchantPact,directorSerial=s.director.serial,directorLast=s.director.last,directorFlow=s.director.flow,pressureCount=s.director.pressureCount,formationCount=s.director.formation,emptyTime=s.director.emptyTime,maxEmpty=s.director.maxEmpty,rival=s.rival,rivalOutcome=s.rivalOutcome,rivalBeam=s.rivalBeam,rivalBeamLanes=table.clone(s.rivalBeamLanes),rivalBeamSource=s.rivalBeamSource,rivalCue=s.rivalCue,rivalMinesDestroyed=s.rivalMinesDestroyed,t=s.t,worldT=s.worldT,world=s.world,stageClears=s.stageClears,shipId=s.shipId,pilotId=s.pilotId,rerolls=s.rerolls,banishes=s.banishes,skips=s.skips,warpRepair=.30+.04*meta(s,"warp_repairs"),pilotProc=s.pilotProc,lastPilotProc=s.lastPilotProc,engineerTurret=s.engineerTurret,hunterMark=s.hunterMark,hunterMarkTime=s.hunterMarkTime,statuses=table.clone(s.statuses),worldBonus=s.worldBonus,kills=s.kills,destroyed=s.destroyed or s.kills,level=s.level,xp=s.xp,need=s.need,draftFlow=s.draftFlow,draftWait=Flow.wait(s),draftSerial=s.draftSerial or 0,queuedDrafts=Flow.queued(s),earnedLevel=s.earnedLevel,hull=s.hull,maxHull=s.maxHull,shield=s.shield,maxShield=s.maxShield,
        aegis=s.aegis,nova=s.nova,guard=s.guard,beam=s.beam,boss=s.boss,bossPhase=s.bossPhase,bossCue=s.bossCue,bossEmitters=table.clone(s.bossEmitters),enemies=enemies,bullets=bullets,friendly=shots,mines=mines,offers=table.clone(s.offers),
        slots=table.clone(s.slots),abilityRanks=table.clone(s.abilityRanks),cooldowns=table.clone(s.cooldowns),effects=table.clone(s.effects),
        weaponRanks=table.clone(s.weaponRanks),consumedRanks=table.clone(s.consumedRanks),engineTiers=table.clone(s.engine.tiers),engineProcs=table.clone(s.engine.procs),engineSerial=s.engine.serial,lastEngine=s.engine.last,engineOnline=s.engine.online,allies=allies,alliesLost=s.engine.lost,alliesBlocked=s.engine.blocked,evolutions=table.clone(s.evolutions),evolutionWeapon=s.evolutionWeapon,mutation=s.mutation,mutationOffers=table.clone(s.mutationOffers),arsenalProc=s.arsenalProc,lastArsenalProc=s.lastArsenalProc,systemRanks=table.clone(s.ranks),weaponEvents=table.clone(s.weaponEvents),synergies=table.clone(s.synergyFlags),links=table.clone(s.linkFlags),
        escortCount=math.max(active(s,"wing_drones") and s.escortCount or 0,(s.artifactId=="drone_armada" and 3 or Campaign.escortCount(s,Build.sources(s,Catalog)))),guardCount=active(s,"guard_drones") and s.guardCount or 0,salvageCores=s.salvageCores,
        shotId=s.shotId,shotX=s.shotX,shotZ=s.shotZ,castId=s.castId,lastCast=s.lastCast,castX=s.castX,castZ=s.castZ,shipX=s.px,shipZ=s.pz,course=s.course and {seed=s.seed,ship=s.courseShip,wing=s.courseWing} or nil,beamX=beamX,beamZ=beamZ,decoyX=s.decoyX,decoyZ=s.decoyZ,
        destroyId=s.destroyId,lastDestroy=s.lastDestroy,destroyEvents=table.clone(s.destroyEvents),shieldBreakId=s.shieldBreakId,friendlyFireId=s.friendlyFireId,lastFriendlyFire=s.lastFriendlyFire,
        hitId=s.hitId,lastHit=s.lastHit,beamEvent=s.beamEvent,lastBeam=s.lastBeam,blockedBeamDamage=s.blockedBeamDamage,beamOutcome=s.beamOutcomeEvent==s.beamEvent and s.beamOutcome or nil,cores=s.cores,win=s.win,reason=s.reason}
end
return Run
