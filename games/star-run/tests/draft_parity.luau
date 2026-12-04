local Run=require("../src/shared/Run")
local D,C,B,P,E=Run.Drafts,Run.Abilities,Run.Build,Run.Passives,Run.Engines
local function fixture()
    local s=Run.new(41,{},"vanguard","rookie",nil,"standard",true)
    s.world=2; s.worldT=30; s.t=90; s.need=999; s.spawnIn=999; s.director.nextPressure=999
    s.slots={"aegis","strike","mend","barrage"}; s.abilityRanks={aegis=4,strike=7,mend=1,barrage=4}; s.cooldowns={aegis=5,strike=8,mend=3,barrage=2}
    s.weaponRanks={pulse=4}; s.phase="draft"; s.level=5; s.offers={"nova","targeting","hull"}; s.rerolls=2; s.banishes=2
    return s
end
local function has(t,x) return table.find(t,x)~=nil end
local s=fixture()
local targets=D.swapTargets(s,"nova",C)
assert(#targets==3 and not has(targets,"aegis") and has(targets,"strike"))
assert(#D.swapTargets(s,"reboot",C)==0)
s.world=1;assert(#D.swapTargets(s,"nova",C)==0);s.world=2
s.artifactId="drone_armada";assert(#D.swapTargets(s,"nova",C)==0);s.artifactId="standard"
s.fusionDeclined.nova_aegis=true;assert(#D.swapTargets(s,"nova",C)==0);s.fusionDeclined={}
s.banished.nova_aegis=true;assert(#D.swapTargets(s,"nova",C)==0);s.banished={}
s.slots[4]="missile_grid";s.abilityRanks.barrage=nil;s.abilityRanks.missile_grid=1
assert(#D.swapTargets(s,"nova",C)==2 and not has(D.swapTargets(s,"nova",C),"missile_grid"))
s=fixture()
assert(Run.choose(s,"nova") and s.phase=="fusionSwap" and s.pendingSwap=="nova")
assert(#s.slots==4 and s.abilityRanks.nova==nil and s.abilityRanks.aegis==4)
assert(not Run.resolveSwap(s,"aegis") and not Run.resolveSwap(s,"unknown") and not Run.choose(s,"hull"))
assert(not Run.reroll(s) and not Run.banish(s,"nova") and not Run.skip(s) and not Run.cast(s,"aegis"))
local t=s.t;Run.step(s,1);assert(s.t==t)
local snap=Run.snapshot(s);assert(snap.pendingSwap=="nova" and #D.swapTargets(snap,"nova",C)==3)
assert(Run.resolveSwap(s,"back") and s.phase=="draft" and #s.offers==3 and s.abilityRanks.strike==7)
assert(Run.choose(s,"nova") and Run.resolveSwap(s,"strike"))
assert(s.phase=="combat" and #s.slots==4 and s.abilityRanks.nova==1 and s.cooldowns.nova==0 and not s.abilityRanks.strike and not s.cooldowns.strike)
assert(not Run.resolveSwap(s,"mend"))
s.phase="draft";s.offers={"nova"}
assert(Run.choose(s,"nova") and s.abilityRanks.nova==4)
s.phase="draft";s.offers={"aegis"};assert(Run.choose(s,"aegis") and s.abilityRanks.aegis==7)
s.phase="draft";s.offers={"nova"};assert(Run.choose(s,"nova") and s.phase=="fusionChoice" and s.pendingFusion=="nova_aegis")
assert(#s.slots==4 and not Run.resolveFusion(s,"bogus"))
s.cooldowns.aegis=5;s.cooldowns.nova=7
assert(Run.resolveFusion(s,"fuse") and s.phase=="combat" and #s.slots==3)
assert(s.abilityRanks.nova_aegis==1 and s.cooldowns.nova_aegis==7 and s.consumedRanks.aegis==7 and s.consumedRanks.nova==7)
assert(not Run.resolveFusion(s,"fuse") and not s.abilityRanks.aegis and not s.abilityRanks.nova)
local overlapping=fixture()
overlapping.slots={"aegis","nova","flak","barrage"};overlapping.abilityRanks={aegis=7,nova=4,flak=7,barrage=7}
overlapping.cooldowns={aegis=3,nova=0,flak=1,barrage=0};overlapping.offers={"nova"}
assert(Run.choose(overlapping,"nova") and overlapping.pendingFusion=="nova_aegis")
assert(Run.resolveFusion(overlapping,"keep") and overlapping.fusionDeclined.nova_aegis and overlapping.pendingFusion=="shieldstorm")
assert(Run.resolveFusion(overlapping,"fuse") and overlapping.phase=="combat" and #overlapping.slots==3 and overlapping.abilityRanks.shieldstorm==1 and overlapping.abilityRanks.nova==7)
-- The independent offer and recovery survive curation; every third level stays random.
local c=fixture()
c.ranks.targeting=3
local score,hint=D.relevance(c,"pulse",B,C,P,E);assert(score>0 and hint)
local h={"repair","rate","damage","hull"}
local picked=D.curate(c,h,{"nova","pulse","rate"},B,C,P,E,function() return 0 end)
assert(picked and h[1]=="repair" and h[4]=="hull" and h[2]==picked)
c.level=6;local h2={"repair","rate","damage"}
assert(not D.curate(c,h2,{"nova","pulse"},B,C,P,E,function() error("must not draw") end))
assert(h2[2]=="rate")
local guarded=fixture();guarded.banishes=1;guarded.offers={"repair"};assert(not Run.banish(guarded,"repair") and guarded.banishes==1)
-- Exercise real offers across seeds, banishes, world gates and four-slot swaps.
local surfaced=0
for seed=1,100 do
    local s=fixture()
    s.seed=seed;s.rng=seed;s.phase="combat";s.level=4;s.xp=s.need;s.banished.flak=true
    Run.step(s,.1)
    assert(s.phase=="draft" and #s.offers==3)
    local seen={}
    for _,id in ipairs(s.offers) do
        assert(not seen[id] and not s.banished[id]);seen[id]=true
        if C.ById[id] and not s.abilityRanks[id] and not C.Fusions[id] then assert(#D.swapTargets(s,id,C)>0) end
    end
    if s.curatedOffer then assert(seen[s.curatedOffer]) end
    if seen.nova then surfaced+=1 end
end
assert(surfaced>0)
print("Draft parity: build-aware selection, preserved recovery/bonus slot, legal swap and cancel, rank-5 fusion confirmation, decline/overlap resolution and 100 production hands passed")
return true
