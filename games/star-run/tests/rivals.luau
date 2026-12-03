local Run=require("../src/shared/Run")
local Profile=require("../src/shared/Profile")
local R=Run.Rival
local function reward(s,r)
    return Profile.apply(s,"reward",r.id,r.value)
end
local function value(result)
    return {cores=5,maxWorld=0,maxPrevented=0,maxSeeker=1,maxArc=0,swarm=0,kills=2,beamsCancelled=0,rivalResult=result}
end
local p=Profile.clean(nil)
assert(not p.rivalActive and #p.rivalArchive==0)
local env=reward(p,{id="environment",value=value({seed=23,world=2,source="corrosion"})})
assert(not env.rivalActive)
p=reward(p,{id="loss",value=value({seed=42,world=1,source="gunship"})})
assert(p.rivalActive and p.rivalActive.source=="gunship" and p.rivalActive.created==1 and p.rivalActive.defeats==1)
for seed=1,100 do assert(not R.launch(p,seed),"rival returns in immediately following flight") end
p=reward(p,{id="another-flight",value=value(nil)})
local eligible=0
for seed=1,100 do if R.launch(p,seed) then eligible+=1 end end
assert(eligible==38)
local id=p.rivalActive.id
local escaped=reward(p,{id="escape",value=value({seed=43,world=1,id=id,outcome="escaped"})})
assert(escaped.rivalActive.encounters==1 and escaped.rivalActive.escapes==1)
local duplicate=reward(escaped,{id="escape",value=value({seed=43,world=1,id=id,outcome="escaped"})})
assert(duplicate.rivalActive.encounters==1)
local rematch=reward(escaped,{id="loss-again",value=value({seed=44,world=1,id=id,outcome="defeated",source="rival"})})
assert(rematch.rivalActive.defeats==2 and rematch.rivalActive.encounters==2)
local retired=reward(rematch,{id="victory",value=value({seed=45,world=1,id=id,outcome="retired"})})
assert(not retired.rivalActive and #retired.rivalArchive==1 and retired.stats.rivalsDefeated==1)
assert(Run.Meta.pilotOwned(retired,"hunter"))
assert(reward(retired,{id="victory",value=value({seed=45,world=1,id=id,outcome="retired"})}).stats.rivalsDefeated==1)
assert(Run.Meta.pilotOwned(Profile.clean({stats={maxWorld=2}}),"hunter"),"retain previous unlocks")
local function fixture(trait)
    local r=R.create("captain-"..trait,42,"gunship",1,1); r.trait=trait
    local s=Run.new(12,{},"vanguard","rookie",r)
    s.weaponRanks={}; s.t=30; s.worldT=30; s.openerIndex=9; s.spawnIn=999; s.fire=999; s.need=999
    Run.step(s,.1)
    assert(s.phase=="rivalIntro" and s.rivalSpawned and #s.enemies==1)
    local now=s.t; Run.step(s,1)
    assert(now==s.t and not Run.cast(s,"aegis"))
    assert(Run.continueRival(s))
    local e=s.enemies[1]; assert(e.rival and e.rivalTrait==trait)
    e.rivalTimer=.01; e.fire=999
    return s,e
end
for _,trait in ipairs(R.TraitOrder) do
    local s,e=fixture(trait)
    if trait=="reactive_shield" then
        s.slots={"nova"}; s.abilityRanks={nova=1}; s.cooldowns={nova=0}
        local hp=e.hp
        assert(Run.cast(s,"nova") and e.rivalShield>0 and math.abs(hp-e.hp-17.5)<.001)
    else
        Run.step(s,.1)
        if trait=="charged_barrage" or trait=="hunter_lock" then
            assert(s.rivalBeam and s.beam>0)
            s.slots={"emp"}; s.abilityRanks={emp=1}; s.cooldowns={emp=0}
            assert(Run.cast(s,"emp") and s.beam==0 and not s.rivalBeam)
        elseif trait=="interceptor_screen" then
            assert(#s.enemies==3 and s.enemies[2].rivalEscort and s.enemies[3].rivalEscort)
        elseif trait=="mine_scatter" then
            assert(#s.bullets==3 and s.bullets[1].kind=="mine")
            s.slots={"flak"}; s.abilityRanks={flak=1}; s.cooldowns={flak=0}
            assert(Run.cast(s,"flak") and #s.bullets==0)
        end
    end
    e.hp=0
    Run.step(s,.1)
    assert(s.phase=="rivalVictory" and s.rivalOutcome=="retired" and s.kills==0)
    assert(Run.continueRival(s) and s.phase=="combat")
end
local escape=fixture("hunter_lock")
escape.worldT=Run.Campaign.Worlds[1].bossAt
Run.step(escape,.1)
assert(escape.boss and escape.rivalOutcome=="escaped")
for _,e in ipairs(escape.enemies) do assert(not e.rival) end
local killed=fixture("hunter_lock")
killed.hull=1; killed.shield=0; killed.bullets={{id=900,kind="ordnance",x=0,z=11.4,vx=0,vz=15,damage=50,source="rival"}}
Run.step(killed,.1)
assert(killed.phase=="ended" and killed.rivalOutcome=="defeated" and Run.reward(killed).rivalResult.source=="rival")
local genuine=Run.new(19,{}); genuine.hull=1; genuine.shield=0; genuine.bullets={{id=1,kind="chaff",x=0,z=11.4,vx=0,vz=15,damage=50,source="scout"}}
Run.step(genuine,.1)
assert(genuine.phase=="ended" and Run.reward(genuine).rivalResult.source=="scout")
print("Rivals: genuine deaths, delayed 38% return, five tactics, escape, revenge, retirement, journal persistence and Hunter unlock passed")
