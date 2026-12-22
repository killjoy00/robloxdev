-- Every ship, enemy and boss needs a valid hull blueprint with a bounded part cost.
local Hulls=require("../src/shared/Hulls")
local Campaign=require("../src/shared/Campaign")
local Metrics=require("../src/shared/FlightMetrics")
local Run=require("../src/shared/Run")
local tints={A=true,B=true,L=true,K=true,N=true,W=true,G=true}
local function inside(x,z,label) assert(x>=0 and x<=3.3 and z>=-3.3 and z<=3.3,label.." leaves the hull bounds") end
-- Upper bound: a triangle becomes at most two wedges, and most pieces are mirrored.
local function cost(ops,label)
    local n=1
    for _,op in ipairs(ops) do
        local k=op[1]
        if k=="h" then
            assert(#op>=3,label.." fuselage needs two rows")
            for i=2,#op do
                local row=op[i];assert(#row==4,label.." fuselage row");inside(row[2],row[1],label)
                if i>2 then assert(row[1]>op[i-1][1],label.." fuselage rows run nose to tail");n+=8 end
            end
        elseif k=="w" then
            assert(tints[op[2]] and #op>=5 and #op<=7,label.." plate");n+=(#op-4)*4
            local turn=0;local a=op[3];inside(a[1],a[2],label)
            -- Plates are filled as a fan from their first point, so every fan triangle must face the same way.
            for i=4,#op do
                local b,c=op[i],op[i+1];inside(b[1],b[2],label)
                local cross=c and (b[1]-a[1])*(c[2]-a[2])-(b[2]-a[2])*(c[1]-a[1]) or turn
                assert(turn*cross>=0,label.." plate folds over itself near point "..(i-2));if turn==0 then turn=cross end
            end
        elseif k=="p" then assert(tints[op[2]] and #op>=8 and #op%2==0,label.." panel");n+=((#op-2)/2-2)*4
            for i=3,#op,2 do inside(op[i],op[i+1],label) end
        elseif k=="l" then assert(#op==6,label.." strip");inside(op[2],op[3],label);inside(op[4],op[5],label);n+=2
        elseif k=="g" then assert(op[4]>op[3],label.." barrel");n+=4
        elseif k=="e" then assert(#op==5,label.." engine");n+=8
        elseif k=="d" then assert(tints[op[2]] and #op==6,label.." disc");n+=2
        elseif k=="o" then assert(tints[op[2]] and #op==7,label.." tank");n+=2
        elseif k=="r" then assert(tints[op[2]] and op[5]<=16,label.." ring");n+=op[5]
        elseif k=="c" then assert(op[3]>op[2],label.." canopy");n+=3
        else error(label.." unknown piece "..tostring(k)) end
    end
    return n
end
local worst,name=0,""
for _,id in ipairs(Campaign.ShipOrder) do assert(cost(assert(Hulls.Player[id],"no hull for "..id),id)<=190,id.." is too heavy") end
for kind in pairs(Campaign.Enemies) do
    if Campaign.isBoss(kind) then
        local boss=assert(Hulls.Boss[kind],"no boss hull for "..kind)
        assert(boss.core and boss.reactor and boss.barrel and boss.barrel[3]<boss.barrel[2])
        assert(cost(boss.plate,kind)<=190,kind.." is too heavy")
    elseif kind~="boulder" then
        local n=cost(assert(Hulls.Enemy[kind],"no hull for "..kind),kind)
        if n>worst then worst,name=n,kind end
        assert(n<=120,kind.." is too heavy")
    end
end
cost(Hulls.Escort,"escort");cost(Hulls.Pod,"pod")
print("HULLS complete; heaviest enemy "..name.." at most "..worst.." parts")
-- Run bands line up with DIFFICULTY.md.
for number,band in pairs({[1]="01",[3]="03",[4]="04-05",[8]="06-08",[9]="09-12",[20]="17-20",[21]="21-30",[40]="31-40",[41]="41+",[900]="41+"}) do
    assert(Metrics.runBand(number)==band,"run band "..number)
end
-- Arcwing's spare jumps strike a lone target again; other ships' do not.
local function strikes(ship,count)
    local s=Run.new(77,{},ship,"rookie",nil,"standard",true)
    s.weaponRanks={arc=1};s.weaponTimers={seeker=99,arc=0,lance=99};s.fire=999;s.spawnIn=999;s.enemies={}
    for i=1,count do table.insert(s.enemies,{id=9000+i,kind="fighter",x=i*3-3,z=-2,hp=9000,maxHp=9000,damage=10,interval=5,speed=.001,fire=999}) end
    Run.step(s,.1)
    local bolts,repeats=0,0
    for _,e in ipairs(s.weaponEvents) do
        if e.kind=="arc" then
            bolts+=1;assert((e.tx-e.x)^2+(e.tz-e.z)^2>1,"Arc bolt has no length")
            if bolts>1 and e.z==11 then repeats+=1 end
        end
    end
    return bolts,repeats
end
local bolts,repeats=strikes("arcwing",1);assert(bolts==2 and repeats==1,"Arcwing should strike a lone target twice")
bolts,repeats=strikes("arcwing",3);assert(bolts==2 and repeats==0,"Arcwing should still chain when it can")
bolts=strikes("vanguard",1);assert(bolts==1,"only Arcwing repeats")
-- Wraith fires one extra missile and splits its volley between targets.
local function volley(ship,count)
    local s=Run.new(78,{},ship,"rookie",nil,"standard",true)
    s.weaponRanks={seeker=1};s.weaponTimers={seeker=0,arc=99,lance=99};s.fire=999;s.spawnIn=999;s.enemies={}
    for i=1,count do table.insert(s.enemies,{id=9100+i,kind="fighter",x=i*6-6,z=-8,hp=9000,maxHp=9000,damage=10,interval=5,speed=.001,fire=999}) end
    Run.step(s,.1)
    local missiles,left,right=0,false,false
    for _,b in ipairs(s.friendly) do if b.kind=="seeker" then missiles+=1;if b.target==9101 then left=true elseif b.target==9102 then right=true end end end
    return missiles,left and right
end
local missiles,split=volley("wraith",2);assert(missiles==2 and split,"Wraith volley should split between two targets")
missiles=volley("wraith",1);assert(missiles==2,"Wraith should send both missiles at a lone target")
missiles=volley("vanguard",2);assert(missiles==1,"only Wraith carries the extra missile")
return true
