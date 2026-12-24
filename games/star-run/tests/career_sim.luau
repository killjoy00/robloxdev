-- Whole-career simulator: training, then repeated solo runs with real saves,
-- prices, rivals and routes. Pilots make human mistakes and learn with practice.
-- It never injects kills, hull or boss damage. Balance evidence, not proof of feel.
local Run=require("../src/shared/Run")
local Profile=require("../src/shared/Profile")
local Career=require("../src/shared/Career")
local Progression=require("../src/shared/Progression")
local Rival=require("../src/shared/Rival")
local Meta=Run.Meta
local S={}
-- first = skill on the first real run, peak = skill after plenty of practice.
S.Pilots={
    beginner={first=.15,peak=.50},
    typical={first=.35,peak=.70},
    skilled={first=.65,peak=.92},
}
S.HangarTotal=0
for _,u in ipairs(Meta.Hangar) do for r=0,u.max-1 do S.HangarTotal+=Meta.price(u.id,r) end end
function S.hangarShare(hangar)
    local spent=0
    for _,u in ipairs(Meta.Hangar) do for r=0,(hangar[u.id] or 0)-1 do spent+=Meta.price(u.id,r) end end
    return spent/S.HangarTotal
end
function S.skill(pilot,run)
    local p=S.Pilots[pilot]
    return p.first+(p.peak-p.first)*(1-math.exp(-(run-1)/8))
end
local function generator(seed)
    local v=math.floor(seed)%2147483646+1
    return function() v=(v*48271)%2147483647;return v/2147483647 end
end
local weight={arc=110,pulse=80,seeker=75,lance=70,mend=100,capacitor=90,nova=95,aegis=85,emp=65,hull=60,shield=58,regen=48,damage=55,munitions=50,targeting=52,autoloader=50,rate=55}
local function pick(s,q,rand)
    local choices=table.clone(s.offers)
    if rand()<.2+.75*q then
        local function score(id)
            if id=="repair" then return s.hull<s.maxHull*.6 and 150 or 0 end
            local rank=s.weaponRanks[id] or s.abilityRanks[id] or 0
            return (weight[id] or 20)+((rank>0 and rank<10) and 30 or 0)
        end
        table.sort(choices,function(a,b) local x,y=score(a),score(b);return x==y and a<b or x>y end)
    else
        local i=math.floor(rand()*#choices)+1
        choices[1],choices[i]=choices[i],choices[1]
    end
    for _,id in ipairs(choices) do if Run.choose(s,id) then return end end
    error("no legal draft")
end
-- Anything that blocks or cancels a charging beam.
local counters={aegis=true,nova_aegis=true,shieldstorm=true,nova=true,emp=true,jammer=true,stasis_lock=true}
local function ready(s,id) return (s.cooldowns[id] or 0)<=0 end
local function cast(s,q,rand,mind)
    if s.beam>0 and not mind.beam then
        mind.beam=true
        mind.answer=rand()<.12+.84*q and s.t+.35+rand()*(1.35-.75*q) or nil
    elseif s.beam<=0 then mind.beam=false;mind.answer=nil end
    if mind.answer and s.t>=mind.answer then
        for _,id in ipairs(table.clone(s.slots)) do
            if counters[id] and ready(s,id) and Run.cast(s,id) then mind.answer=nil;return end
        end
    end
    if s.t<(mind.next or 0) then return end
    mind.next=s.t+.4+rand()*(7-6*q)
    local close=0
    for _,b in ipairs(s.bullets) do if not b.passed and math.abs(b.x-s.px)<6 and b.z>s.pz-10 and b.z<s.pz+2 then close+=1 end end
    for _,id in ipairs(table.clone(s.slots)) do
        if ready(s,id) then
            local role=Run.Abilities.ById[id].role
            local use
            if counters[id] and s.boss then use=rand()<.35*(1-q) -- A learner burns the counter early.
            elseif role=="defense" or role=="control" then use=close>=2 or rand()<.25*(1-q)
            elseif role=="support" then use=s.hull<s.maxHull*.72 or s.shield<s.maxShield*.5
            else use=#s.enemies>0 end
            if use and Run.cast(s,id) then return end
        end
    end
end
local function progress(s)
    if s.win then return 4 end
    local stage=Run.stage(s)
    local part=math.min(1,s.worldT/stage.bossAt)*.6
    if s.boss then
        for _,e in ipairs(s.enemies) do if e.hp>0 and string.sub(e.kind,1,4)=="boss" then part=.6+.4*(1-e.hp/e.maxHp) end end
    end
    return math.min(3.999,s.stageClears+(s.phase=="intermission" and 0 or part))
end
-- endless=N keeps going past the Void Regent until the ship is lost or N sectors are cleared.
function S.play(s,q,seed,endless)
    local rand=generator(seed*31+17);local mind={};local wall=0;local first,low=nil,1;local marks={}
    local depth=0;local sectors={};local danger,fight,campaignBoss=1,0,0
    while s.phase~="ended" do
        local phase=s.phase
        if phase=="combat" or phase=="ejection" then
            if phase=="combat" then cast(s,q,rand,mind) end
            depth=math.max(depth,progress(s))
            Run.step(s,.1);wall+=.1;danger=math.min(danger,s.hull/s.maxHull);if s.boss then fight+=.1 end
            if s.stageClears>#marks then marks[s.stageClears]=s.hull/s.maxHull end
            if s.world==1 then low=math.min(low,s.hull/s.maxHull) end
        else
            wall+=4
            if phase=="guide" then
                assert(Run.guide(s,s.guideBeat=="aegis" and "aegis" or "continue"))
            elseif phase=="draft" then first=first or s.t;pick(s,q,rand)
            elseif phase=="fusionSwap" then assert(Run.resolveSwap(s,Run.Drafts.swapTargets(s,s.pendingSwap,Run.Abilities)[1]))
            elseif phase=="fusionChoice" then assert(Run.resolveFusion(s,"fuse"))
            elseif phase=="evolution" then
                local list=Run.Arsenal.Evolutions[s.evolutionWeapon];assert(Run.evolve(s,list[math.floor(rand()*#list)+1].id))
            elseif phase=="rivalIntro" or phase=="rivalVictory" then assert(Run.continueRival(s))
            elseif phase=="merchant" then assert(Run.merchant(s,"leave"))
            elseif phase=="signal" then assert(Run.signal(s,"ignore"))
            elseif phase=="intermission" then fight=0
                if #s.prototypeOffers>0 then assert(Run.prototype(s,s.prototypeOffers[math.floor(rand()*#s.prototypeOffers)+1]))
                elseif #s.mutationOffers>0 then assert(Run.mutate(s,s.mutationOffers[math.floor(rand()*#s.mutationOffers)+1]) or Run.skipMutation(s))
                elseif s.expeditions and not s.pendingDestination then assert(Run.chooseDestination(s,s.routeOffers[math.floor(rand()*#s.routeOffers)+1]))
                else assert(Run.advance(s)) end
            elseif phase=="campaignChoice" then campaignBoss=fight;danger=1;fight=0;assert(Run.continueCampaign(s,endless and "endless" or "finish"))
            elseif phase=="endlessChoice" then
                table.insert(sectors,{seconds=s.worldT,hull=danger,boss=fight});danger=1;fight=0
                if endless and #sectors>=endless then assert(Run.continueCampaign(s,"finish")) else assert(Run.continueCampaign(s,"endless")) end
            else error("Unhandled phase "..phase) end
        end
        assert(wall<(endless and 12000 or 4000),"run did not end")
    end
    if s.win then depth=4 end
    local why="won"
    if not s.win or s.mode=="endless" then
        why=string.find(s.reason,"time limit") and "timeout" or (s.lastKillingSource or "attrition")
        if s.boss and why~="timeout" then why="boss:"..why end
    end
    return {depth=depth,win=s.win==true,wall=wall,seconds=s.t,level=s.level,cores=s.cores,kills=s.kills,first=first or -1,low=low,why=why,clears=s.stageClears,marks=marks,sectors=sectors,campaignBoss=campaignBoss}
end
local function shop(p,q,rand,tag)
    local bought=0
    while true do
        local id
        local goal=Progression.starter(p,Meta) or Progression.recommendUpgrade(p,Meta)
        if goal and rand()<.7 then id=goal.id
        else
            local options={}
            for _,u in ipairs(Meta.Hangar) do local price=Meta.price(u.id,p.hangar[u.id]);if price and price<=p.cores then table.insert(options,u.id) end end
            id=options[math.floor(rand()*#options)+1]
        end
        if not id then return p,bought end
        bought+=1
        p=assert(Profile.apply(p,"purchase",tag.."-"..bought,id))
        assert(bought<400)
    end
end
function S.launch(p,seed)
    local s=Run.new(seed,p.hangar,"vanguard","rookie",Rival.launch(p,seed),"standard",true)
    Run.setDifficulty(s,p.settings.difficulty)
    assert(Run.enableExpeditions(s))
    assert(Run.configureCurve(s) and Run.enableCourse(s))
    return s
end
function S.career(pilot,index,runs,visit)
    local rand=generator(index*7717+91)
    local p=Profile.clean(nil)
    local training=Run.newFirstFlight(index*104729%2147483645+1,true)
    S.play(training,S.skill(pilot,1),index)
    p=assert(Profile.apply(p,"firstFlight","t",true))
    local best=0
    for run=1,runs do
        local bought;p,bought=shop(p,S.skill(pilot,run),rand,"b"..run)
        local share=S.hangarShare(p.hangar)
        local s=S.launch(p,math.floor(rand()*2147483640)+1)
        local row=S.play(s,S.skill(pilot,run),index*1009+run)
        row.run=run;row.bought=bought;row.share=share;row.record=row.depth>best+.02;best=math.max(best,row.depth)
        local id="r"..run
        local reward=assert(Run.reward(s));reward.record=Career.summary(s,id,"2026-12-22");reward.seen=s.seenEnemies
        p=assert(Profile.apply(p,"reward",id,reward),"reward rejected")
        visit(row,p)
    end
    return p
end
return S
