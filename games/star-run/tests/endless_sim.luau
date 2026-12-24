-- How far builds get in Endless, by Hangar progress and skill. Balance evidence, not a feel test.
-- Usage: luau endless_sim.luau -a <hangar share> <pilot skill> <runs>
local S=require("./career_sim")
local Run=require("../src/shared/Run")
local Meta=Run.Meta
local share,q,runs,bossHp,bossStep,damage,damageStep,health,healthStep=...
share=tonumber(share) or .5;q=tonumber(q) or .7;runs=tonumber(runs) or 10
-- Optional trial numbers, to compare tunings without editing the game.
local K=Run.Continuation.Endless.Scale
K.bossHp=tonumber(bossHp) or K.bossHp;K.bossStep=tonumber(bossStep) or K.bossStep;K.moduleHp=bossHp and K.bossHp*.075 or K.moduleHp
K.damage=tonumber(damage) or K.damage;K.damageStep=tonumber(damageStep) or K.damageStep
K.health=tonumber(health) or K.health;K.healthStep=tonumber(healthStep) or K.healthStep
local ranks={};for _,u in ipairs(Meta.Hangar) do ranks[u.id]=math.floor(u.max*share+.5) end
local cleared,why,time,hull,boss,final={},{},{},{},{},{}
for i=1,runs do
    local s=Run.new(i*15485863%2147483645+1,ranks,"vanguard","rookie",nil,"standard",true)
    assert(Run.enableExpeditions(s));assert(Run.configureCurve(s) and Run.enableCourse(s))
    local row=S.play(s,q,i,25)
    if row.clears==4 then
        table.insert(cleared,#row.sectors)
        for d,m in ipairs(row.sectors) do time[d]=time[d] or {};hull[d]=hull[d] or {};table.insert(time[d],m.seconds);table.insert(hull[d],m.hull);boss[d]=boss[d] or {};table.insert(boss[d],m.boss) end;table.insert(final,row.campaignBoss)
        local killer=row.why.."@"..Run.stage(s).id:sub(9)
        table.insert(why,killer)
    end
end
table.sort(cleared)
local function avg(t) local n=0;for _,v in ipairs(t) do n+=v end;return n/#t end
print(string.format("share %.2f skill %.2f: reached Endless %d/%d, sectors cleared: %s",share,q,#cleared,runs,table.concat(cleared," ")))
local line={};for d=1,#time do table.insert(line,string.format("%d:%.0fs b%.0f %d%%",d,avg(time[d]),avg(boss[d]),avg(hull[d])*100)) end
if #final>0 then print(string.format("   Void Regent fight %.0fs",avg(final))) end
print("   sector time, boss fight, lowest hull:  "..table.concat(line," "));print("   lost to  "..table.concat(why," "))
