-- Synthetic client-only fixtures. No profile claims, requests or rewards.
local Run=if script then require(script.Parent.Run) else require("./Run")
local Profile=if script then require(script.Parent.Profile) else require("./Profile")
local F={}
F.Screens={"First Flight","Training beam","Training draft","Training debrief","Combat","Upgrade draft","Prototype lab","Mutation lab","Route choice","Hangar upgrades","Paused build","Damage dealt","Damage taken","Run results","Departure","Recovery","Ship docking","Gravity Hop","Station map"}
local catalog=Run.Abilities
function F.build(screen)
    local p=Profile.clean({cores=25,firstFlightSeen=true,firstFlightRewarded=true,hangar={hull=2,shield=1,rerolls=1,banishes=1,skips=1}})
    local s={profile=p,selectedShip="vanguard",selectedPilot="rookie",selectedArtifact="standard",passes={},practice=true,premium=false,settled=true,loading=false,blocked=false,busy=false,squad={count=0,joined=false,captain=false},daily={day="2026-12-06",ship="vanguard",pilot="rookie",grade="Standard",share=10,best=0,paid=false,streak=0},message=""}
    if string.sub(screen,1,8)=="Training" or screen=="First Flight" then
        local training=Run.newFirstFlight(5401,true)
        s.profile=Profile.clean(nil);s.settled=false
        if screen~="First Flight" then
            assert(Run.guide(training,"continue"))
            for _=1,1000 do
                if screen=="Training beam" and training.phase=="guide" then break end
                if screen=="Training draft" and training.phase=="draft" then break end
                if training.phase=="ended" then break end
                if training.phase=="guide" then assert(Run.guide(training,"aegis"))
                elseif training.phase=="draft" then assert(Run.choose(training,training.offers[1]))
                elseif training.phase=="evolution" then assert(Run.evolve(training,Run.Arsenal.Evolutions[training.evolutionWeapon][1].id))
                else Run.step(training,.1) end
            end
        end
        if screen=="Training debrief" then
            assert(training.phase=="ended");s.profile=assert(Profile.apply(s.profile,"firstFlight","preview",true));s.settled=true
        end
        s.run=Run.snapshot(training);return s,nil
    end
    local run=Run.new(5401,p.hangar,"vanguard","rookie",nil,"standard",true)
    run.level=12;run.xp=24;run.need=45;run.world=2;run.stageClears=1
    run.slots={"aegis","mend","prism","jammer"}
    for i,id in ipairs(run.slots) do
        assert(catalog.ById[id]);run.abilityRanks[id]=i+1;run.cooldowns[id]=i%2==0 and 8 or 0
    end
    run.weaponRanks.pulse=4;run.weaponRanks.arc=3;run.weaponRanks.seeker=2
    run.hull=math.floor(run.maxHull*.65);run.shield=math.floor(run.maxShield*.45)
    run.kills=42;run.t=123;run.worldT=32
    Run.Results.deal(run,"pulse",2850);Run.Results.deal(run,"arc",1720);Run.Results.deal(run,"seeker",840)
    Run.Results.take(run,"beam","boss",130,90);Run.Results.take(run,"ordnance","frigate",40,60)
    Run.Results.cast(run,"aegis");Run.Results.cast(run,"mend")
    run.rerolls=2;run.banishes=1;run.skips=1
    if screen=="Combat" then
        -- Populate the same enemy model path used in the real renderer.
        for _=1,12 do if run.phase=="combat" then Run.step(run,.1) end end
        run.phase="combat"
    elseif screen=="Upgrade draft" then
        run.phase="draft";run.offers={"arc","nova","repair","wing_drones"};run.curatedOffer="arc"
    elseif screen=="Prototype lab" then
        run.phase="intermission";run.prototypeOffers={"emergency_safeguard","breach_optics","mirror_cell"}
    elseif screen=="Mutation lab" then
        run.phase="intermission";run.mutationOffers={"piercing_pulse","breach_seeker","grounding_arc"}
    elseif screen=="Route choice" then
        run.expeditions=true;run.phase="intermission";run.routeOffers={"shipyard","blockade","smugglers"}
    elseif screen=="Paused build" or screen=="Damage dealt" or screen=="Damage taken" then
        run.phase="paused"
    elseif screen=="Run results" or screen=="Recovery" then
        run.phase="ended";run.hull=0;run.reason="Ship destroyed";run.cores=18
    elseif screen=="Ship docking" then
        run.phase="ended";run.win=true;run.reason="Campaign complete";run.cores=80
    else
        return s,nil
    end
    local snapshot=Run.snapshot(run)
    if screen=="Recovery" or screen=="Ship docking" then return s,snapshot end
    s.run=snapshot
    return s,nil
end
return F
