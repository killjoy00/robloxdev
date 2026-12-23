local Run=require("../src/shared/Run")
local Profile=require("../src/shared/Profile")
local C=Run.Campaign
assert(#C.ShipOrder==7 and #C.Worlds==4)
local function has(s,id) return (s.weaponRanks[id] or 0)>0 end
for _,id in ipairs(C.ShipOrder) do
    local spec=C.Ships[id]
    local s=Run.new(20,{hull=2,shield=3,damage=4},id)
    assert(s.shipId==id and s.hull==spec.hull+24 and s.shield==spec.shield+30)
    assert(s.world==1 and s.stageClears==0 and #s.slots==1 and s.slots[1]==spec.signature)
    for _,weapon in ipairs(Run.Build.WeaponOrder) do assert(s.weaponRanks[weapon]==spec.weapons[weapon],id.." starting weapon mismatch") end
    assert(Run.cast(s,spec.signature),id.." signature not usable")
    local snapshot=Run.snapshot(s)
    assert(snapshot.shipId==id and snapshot.world==1)
end
local function dummy(id,kind,hp,x,z)
    return {id=id,kind=kind,hp=hp,maxHp=hp,x=x or 0,z=z or -10,damage=8,interval=5,speed=.001,fire=999}
end
local function actionFixture(id)
    local s=Run.new(20,{},id)
    s.t=30; s.worldT=30; s.spawnIn=999; s.openerIndex=9; s.fire=0; s.need=999
    s.enemies={dummy(101,"gunship",500)}
    s.serial=101
    return s
end
local w=actionFixture("wraith")
Run.step(w,.1)
assert(not has(w,"pulse") and #w.weaponEvents==0 and #w.friendly==2 and w.friendly[1].kind=="seeker" and w.friendly[2].kind=="seeker")
local haven=actionFixture("haven")
Run.step(haven,.1); Run.step(haven,.1)
assert(not has(haven,"pulse") and not has(haven,"seeker") and #haven.friendly>=2 and Run.snapshot(haven).escortCount==2)
local lance=actionFixture("lancer")
Run.step(lance,.1)
assert(#lance.weaponEvents==1 and lance.weaponEvents[1].kind=="lance" and math.abs(lance.enemies[1].hp-462)<.01 and lance.weaponTimers.lance<1.2)
local normal=actionFixture("vanguard")
normal.weaponRanks={pulse=1}; normal.bullets={{id=900,kind="ordnance",x=0,z=11.4,vx=0,vz=11,damage=30}}
local tank=actionFixture("bulwark")
tank.bullets={{id=900,kind="ordnance",x=0,z=11.4,vx=0,vz=11,damage=30}}
Run.step(normal,.1); Run.step(tank,.1)
assert(math.abs((normal.maxShield-normal.shield)-30)<.01 and math.abs((tank.maxShield-tank.shield)-15)<.01 and tank.prevented>=15)
local function worldFixture(index)
    local s=Run.new(7,{},"vanguard")
    s.world=index; s.stageClears=index-1; s.worldT=25; s.t=25; s.spawnIn=999; s.openerIndex=9; s.weaponRanks={}; s.fire=999; s.need=999
    return s
end
local ion=worldFixture(2)
ion.bullets={{id=1,kind="chaff",status="ion",x=0,z=11.4,vx=0,vz=15,damage=10}}
Run.step(ion,.1)
assert(ion.statuses.ion>0)
ion.regen=0; local before=ion.shield
Run.step(ion,.1)
assert(ion.shield==before,"ion did not suppress shield recharge")
ion.slots={"capacitor"}; ion.abilityRanks={capacitor=1}; ion.cooldowns={capacitor=0}
assert(Run.cast(ion,"capacitor") and ion.statuses.ion==0 and ion.shield==ion.maxShield)
local corrosion=worldFixture(2)
corrosion.bullets={{id=1,kind="chaff",status="corrosion",x=0,z=11.4,vx=0,vz=15,damage=5}}
Run.step(corrosion,.1)
local h=corrosion.hull
Run.step(corrosion,.1)
assert(corrosion.statuses.corrosion>0 and corrosion.hull<h)
corrosion.slots={"mend"}; corrosion.abilityRanks={mend=1}; corrosion.cooldowns={mend=0}
assert(Run.cast(corrosion,"mend") and corrosion.statuses.corrosion==0)
local split=worldFixture(3)
split.enemies={dummy(100,"splitter",1)}
split.enemies[1].hp=0; split.serial=100
Run.step(split,.1)
assert(#split.enemies==2 and split.enemies[1].kind=="splitling" and split.enemies[2].kind=="splitling")
local blink=worldFixture(4)
blink.enemies={dummy(100,"phase_stalker",200,5)}
blink.enemies[1].blink=.01
Run.step(blink,.1)
assert(blink.enemies[1].x==-5)
local campaign=Run.new(42,{hull=10,shield=10,damage=10},"vanguard")
campaign.weaponRanks={pulse=10,arc=7}; campaign.need=999
campaign.slots={"aegis","nova"}; campaign.abilityRanks={aegis=7,nova=4}; campaign.cooldowns={aegis=0,nova=0}
assert(not Run.advance(campaign) and not Run.retreat(campaign))
for index,world in ipairs(C.Worlds) do
    assert(campaign.world==index)
    campaign.enemies={}; campaign.bullets={}; campaign.friendly={}; campaign.worldT=world.bossAt
    campaign.fire=999; campaign.weaponTimers.arc=999
    Run.step(campaign,.1)
    local boss=nil; local modules=0
    for _,e in ipairs(campaign.enemies) do
        if C.isBoss(e.kind) then boss=e end
        if e.kind=="module" then modules+=1 end
    end
    assert(boss and boss.kind==world.boss and boss.maxHp==world.bossHp,"incorrect boss for world "..index)
    assert(modules==(index>1 and 2 or 0))
    if index==3 then assert(boss.ventArmor) elseif index==4 then assert(boss.moduleShield) end
    if index>1 then
        for _,e in ipairs(campaign.enemies) do if e.kind=="module" then e.hp=0 end end
        Run.step(campaign,.1)
        assert(not boss.moduleShield and not boss.ventArmor,"boss defenses did not drop")
    end
    boss.hp=0
    Run.step(campaign,.1)
    assert(campaign.stageClears==index and #campaign.bullets==0 and #campaign.enemies==0)
    if index<4 then
        assert(campaign.phase=="intermission" and not campaign.win and not Run.reward(campaign))
        local elapsed=campaign.t
        campaign.hull=campaign.maxHull*.3; campaign.shield=1
        local damage=campaign.damage; local pulse=campaign.weaponRanks.pulse
        Run.step(campaign,1)
        assert(campaign.t==elapsed and not Run.cast(campaign,"aegis"))
        assert(Run.advance(campaign) and campaign.world==index+1 and campaign.worldT==0)
        assert(campaign.damage==damage and campaign.weaponRanks.pulse==pulse and campaign.abilityRanks.aegis==7)
        assert(math.abs(campaign.hull-campaign.maxHull*.6)<.001 and campaign.shield==campaign.maxShield)
        assert(not Run.advance(campaign))
    else
        assert(campaign.phase=="ended" and campaign.win and campaign.stageClears==4)
    end
end
local reward=Run.reward(campaign)
assert(reward and reward.maxWorld==4 and reward.maxArc==7 and reward.cores>0)
local retreat=worldFixture(1); retreat.phase="intermission"; retreat.stageClears=1; retreat.worldBonus=20
assert(Run.retreat(retreat) and retreat.phase=="ended" and not retreat.win and Run.reward(retreat).maxWorld==1)
local old=Profile.clean({cores=150,hangar={damage=4,hull=2,shield=1},receipts={"old"}})
assert(old.cores==150 and old.hangar.damage==4 and old.stats.maxWorld==0 and C.owned(old,"vanguard"))
for _,id in ipairs(C.ShipOrder) do if id~="vanguard" then assert(not C.owned(old,id)) end end
assert(Profile.apply(old,"shipPurchase","forged","kestrel")==nil and Profile.apply(old,"shipPurchase","fake","invalid")==nil)
local earned=Profile.apply(old,"reward","campaign-test",{cores=25,maxWorld=1,maxPrevented=500,maxSeeker=10,maxArc=10,swarm=1})
assert(earned.cores==175)
for _,id in ipairs(C.ShipOrder) do if id~="lancer" then assert(C.owned(earned,id),id.." unlock missing") end end
assert(not C.owned(earned,"lancer"))
local bought=Profile.apply(earned,"shipPurchase","lancer-buy","lancer")
assert(bought.cores==55 and C.owned(bought,"lancer"))
local again=Profile.apply(bought,"shipPurchase","lancer-buy","lancer")
assert(again.cores==55 and C.owned(again,"lancer"))
assert(Profile.apply(again,"shipPurchase","duplicate","lancer")==nil)
local dup=Profile.apply(again,"reward","campaign-test",{cores=25,maxWorld=1,maxPrevented=500,maxSeeker=10,maxArc=10,swarm=1})
assert(dup.cores==55 and dup.stats.maxWorld==1)
assert(Profile.apply(again,"reward","invalid",{cores=10,maxWorld=5,maxPrevented=1,maxSeeker=1,maxArc=1,swarm=0})==nil)
local lower=Profile.apply(again,"reward","lower",{cores=5,maxWorld=0,maxPrevented=1,maxSeeker=1,maxArc=1,swarm=0})
assert(lower.stats.maxWorld==1 and lower.stats.maxArc==10 and C.owned(lower,"lancer"))
-- Ships keep their distance, still reach the front, and get past a boss.
do
    local Spacing=require("../src/shared/Spacing");local Campaign=Run.Campaign
    for kind in pairs(Campaign.Enemies) do if not Campaign.isBoss(kind) then assert(Spacing.Size[kind],"no hull size for "..kind) end end
    local function crowded(ships)
        local worst=0
        for i,a in ipairs(ships) do for j=i+1,#ships do
            local b=ships[j];local p,q=Spacing.size(a.kind),Spacing.size(b.kind)
            worst=math.max(worst,1-math.sqrt(((a.x-b.x)/(p[1]+q[1]))^2+((a.z-b.z)/(p[2]+q[2]))^2))
        end end
        return worst
    end
    for world,stage in ipairs(Campaign.Worlds) do
        for _,boss in ipairs({false,true}) do
            local s={t=99,enemies={}};local ships={}
            if boss then table.insert(s.enemies,{id=100,kind=stage.boss,x=0,z=-14,speed=1.2}) end
            for i=1,14 do
                local kind=stage.enemies[(i-1)%#stage.enemies+1]
                local e={id=i,kind=kind,x=(i*7)%5-2,z=-23,speed=Campaign.Enemies[kind][4]}
                table.insert(ships,e);table.insert(s.enemies,e)
            end
            for _=1,400 do Spacing.step(s,.1) end
            assert(crowded(ships)<.12,"ships overlap in world "..world..(boss and " beside a boss" or ""))
            local front=-99
            for _,e in ipairs(ships) do front=math.max(front,e.z);assert(math.abs(e.x)+Spacing.size(e.kind)[1]<=Spacing.Edge+.01 and e.z<=Spacing.Front and e.z>-21,"a ship is stuck out of range in world "..world)
                assert(not boss or math.abs(e.x)>6.8 or math.abs(e.z+14)>6,"a ship sits on the boss in world "..world) end
            assert(front==Spacing.Front,"nobody reached the front")
            local before={};for i,e in ipairs(ships) do before[i]={e.x,e.z} end
            for _=1,20 do Spacing.step(s,.1) end
            for i,e in ipairs(ships) do assert(math.abs(e.x-before[i][1])+math.abs(e.z-before[i][2])<.5,"a settled ship keeps drifting") end
        end
    end
end
print("Seven ship loadouts and unlocks, four world transitions/bosses, modules, statuses, persistent reward and purchase integrity passed")
