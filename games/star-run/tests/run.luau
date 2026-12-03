local Run=require("../src/shared/Run")
local testRun=require("./fixture")
local function step(s,n)
    for _=1,n do Run.step(s,.1) end
end
local s=testRun(123,{})
assert(s.hull==100 and s.shield==44 and s.damage==12)
assert(Run.cost("damage",0)==7 and Run.cost("damage",10)>Run.cost("damage",0))
assert(Run.cast(s,"aegis"))
assert(not Run.cast(s,"aegis"))
assert(not Run.cast(s,"bad"))
assert(not Run.choose(s,"damage"))
step(s,10)
assert(s.aegis<14 and s.guard>0)
-- Opening formations are authored and independent of the random seed.
local introA,introB=testRun(7,{}),testRun(1234,{})
step(introA,7); assert(#introA.enemies==0,"no enemy should teleport in at launch")
step(introA,2); step(introB,9)
assert(#introA.enemies==1 and #introB.enemies==1,"first scout spawns on schedule")
assert(introA.enemies[1].kind=="scout" and introA.enemies[1].x==-5 and introA.enemies[1].z<-27)
assert(introB.enemies[1].x==introA.enemies[1].x)
local feedback=testRun(2,{})
feedback.bullets={{id=1,x=0,z=11.4,vx=0,vz=15,damage=10}}
Run.step(feedback,.1)
assert(feedback.hitId==1 and feedback.lastHit=="shield")
assert(Run.cast(feedback,"aegis"))
feedback.bullets={{id=2,x=0,z=11.4,vx=0,vz=15,damage=10}}
Run.step(feedback,.1)
assert(feedback.hitId==2 and feedback.lastHit=="blocked")
assert(Run.snapshot(feedback).lastHit=="blocked")
print("Authored opening and hit feedback passed")
local function simulate(seed,hangar)
    local r=testRun(seed,hangar)
    local seenDraft,seenBoss=false,false
    for _=1,2200 do
        if r.phase=="draft" then
            seenDraft=true
            assert(#r.offers>0 and #r.offers<=3)
            local t=r.t
            step(r,10)
            assert(r.t==t,"draft must freeze run")
            assert(not Run.choose(r,"forged"))
            local pick=r.offers[1]
            for _,id in ipairs(r.offers) do if id=="damage" then pick=id end end
            assert(Run.choose(r,pick))
        elseif r.phase=="evolution" then
            local t=r.t; step(r,10); assert(r.t==t)
            assert(Run.evolve(r,Run.Arsenal.Evolutions[r.evolutionWeapon][1].id))
        elseif r.phase=="intermission" then assert(r.stageClears==1); assert(Run.retreat(r)); break
        elseif r.phase=="ended" then break
        else
            if r.beam>0 and r.beam<1 or r.shield<12 and #r.bullets>0 then Run.cast(r,"aegis") end
            if #r.enemies>=2 or r.boss then Run.cast(r,"nova") end
            Run.step(r,.1)
        end
        seenBoss=seenBoss or r.boss
        assert(r.hull>=0 and r.hull<=r.maxHull)
        assert(r.shield>=0 and r.shield<=r.maxShield)
        assert(#r.enemies<=15 and #r.bullets<=100)
    end
    assert(r.phase=="ended" and r.cores>=5,"run must end with computed reward")
    local t=r.t
    step(r,100)
    assert(r.t==t and not Run.cast(r,"nova") and not Run.choose(r,"damage"))
    return r,seenDraft,seenBoss
end
local drafts,bosses,wins=0,0,0
for seed=1,16 do
    local a,d,b=simulate(seed,{})
    local again=simulate(seed,{})
    assert(a.t==again.t and a.kills==again.kills and a.cores==again.cores and a.win==again.win,"determinism")
    if d then drafts+=1 end
    if b then bosses+=1 end
    if a.stageClears>=1 then wins+=1 end
end
assert(drafts>0,"draft path never reached")
local advanced,_,boss=simulate(123,{damage=10,hull=10,shield=10})
assert(boss and advanced.stageClears>=1,"maxed hangar should clear first world")
local snap=Run.snapshot(advanced)
assert(snap.phase=="ended" and snap.cores==advanced.cores and snap.rng==nil)
print("16 deterministic runs; drafts",drafts,"bosses",bosses,"world 1 clears",wins,"; max Hangar boss clear")
