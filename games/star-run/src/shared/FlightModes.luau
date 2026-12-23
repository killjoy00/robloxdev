-- Stable UTC rotation, independent of any player's saved purchases. Pure Luau.
local F={}
F.Order={"normal","hard","insane"}
F.Difficulties={
    normal={name="Normal",health=1,damage=1,fire=1,boss=1,modules=1,reward=1},
    hard={name="Hard",health=1.25,damage=1.25,fire=1.25,boss=1.5,modules=1.3,reward=1.25},
    insane={name="Insane",health=2,damage=1.6,fire=2,boss=2.25,modules=1.8,reward=1.6},
}
F.Grades={{name="Light",lo=3,hi=7},{name="Standard",lo=9,hi=16},{name="Heavy",lo=22,hi=40},{name="Elite",lo=50,hi=80}}
F.Version=1
local ships={"vanguard","kestrel","bulwark","wraith","arcwing","haven"}
local pilots={"rookie","ace","engineer","hunter","scavenger","tactician"}
local excluded={cores=true,stipend=true,bounty=true,module_salvage=true,clean_clear=true}
function F.validDay(day)
    if type(day)~="string" then return false end
    local y,m,d=string.match(day,"^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
    y,m,d=tonumber(y),tonumber(m),tonumber(d)
    if not y or y<2020 or y>2099 or m<1 or m>12 or d<1 then return false end
    local leap=y%4==0 and (y%100~=0 or y%400==0)
    local days={31,leap and 29 or 28,31,30,31,30,31,31,30,31,30,31}
    return d<=days[m]
end
function F.day(timestamp)
    return os.date("!%Y-%m-%d",timestamp or os.time())
end
-- Whole days since a fixed date, so two days in a row always differ by one.
function F.dayNumber(day)
    assert(F.validDay(day),"invalid UTC day")
    local y,m,d=string.match(day,"^(%d+)%-(%d+)%-(%d+)$")
    y,m,d=tonumber(y),tonumber(m),tonumber(d)
    if m<=2 then y-=1;m+=12 end
    return 365*y+y//4-y//100+y//400+(153*(m-3)+2)//5+d
end
local months={"Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"}
-- "2026-12-22" reads as "Dec 22" on every player-facing screen.
function F.dayLabel(day)
    if not F.validDay(day) then return "" end
    local m,d=string.match(day,"^%d+%-(%d+)%-(%d+)$")
    return months[tonumber(m)].." "..tonumber(d)
end
function F.seed(day)
    assert(F.validDay(day),"invalid UTC day")
    return tonumber((string.gsub(day,"-","")))*31+1741
end
local function generator(seed)
    return function()
        seed=(seed*48271)%2147483647
        return seed/2147483647
    end
end
function F.daily(day,Meta)
    local seed=F.seed(day)
    local ordinal=tonumber((string.gsub(day,"-","")))
    local rand=generator((seed*7+4111)%2147483647)
    local grade=F.Grades[math.floor(rand()*#F.Grades)+1]
    local share=grade.lo+math.floor(rand()*(grade.hi-grade.lo+1))
    local ranks=Meta.defaults();local total=0
    for _,item in ipairs(Meta.Hangar) do
        for rank=0,item.max-1 do total+=Meta.price(item.id,rank) end
    end
    local budget=math.floor(total*share/100)
    while budget>0 do
        local options,weights,sum={},{},0
        for _,item in ipairs(Meta.Hangar) do
            local cost=Meta.price(item.id,ranks[item.id])
            if not excluded[item.id] and cost and cost<=budget then
                local weight=1/math.sqrt(cost)
                table.insert(options,item.id);table.insert(weights,weight);sum+=weight
            end
        end
        if #options==0 then break end
        local roll=rand()*sum;local pick=options[#options]
        for i,id in ipairs(options) do roll-=weights[i];if roll<=0 then pick=id;break end end
        budget-=Meta.price(pick,ranks[pick]);ranks[pick]+=1
    end
    return {day=day,seed=seed,ship=ships[ordinal%#ships+1],pilot=pilots[math.floor(ordinal/7)%#pilots+1],grade=grade.name,share=share,hangar=ranks}
end
function F.score(s)
    return math.floor(math.clamp((s.stageClears or 0)*10000+(s.kills or 0)*3+(s.earnedLevel or s.level or 1)*50+(s.win and 5000 or 0)+math.max(0,math.floor((s.hull or 0)+.5)),0,1000000000))
end
function F.stage(base,difficulty,coopSize)
    local d=F.Difficulties[difficulty] or F.Difficulties.normal
    local wing=math.max(0,(coopSize or 1)-1)
    if d==F.Difficulties.normal and wing==0 then return base end
    local v=table.clone(base)
    v.bossHp=base.bossHp*d.boss*(1+.34*wing);v.damage=base.damage*d.damage*(1+.08*wing)
    if base.moduleHp then v.moduleHp=base.moduleHp*d.modules*(1+.24*wing) end
    v.enemyHealth=(base.enemyHealth or 1)*d.health*(1+.22*wing)
    v.enemyDamage=base.enemyDamage or 1;v.enemyFire=(base.enemyFire or 1)*d.fire
    -- Same ordinary spawn and XP budgets. No extra enemies from difficulty.
    return v
end
function F.reward(cores,difficulty)
    return math.min(10000,math.floor(cores*(F.Difficulties[difficulty] or F.Difficulties.normal).reward+.5))
end
return F
