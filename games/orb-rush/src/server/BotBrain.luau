-- Robot decision-making. Each robot holds one objective at a time
-- (collect a planned route, bank, stage for an event or hot window, take a
-- pickup, or ferry a co-op load), commits to it, and re-plans on its own
-- cadence or when the world materially changes. Robots see a bounded part of
-- the field, read other robots' declared targets and every runner's position,
-- and plan short multi-orb routes. They never reserve orbs or change pickup
-- arbitration: competition is resolved by the same server claim rules.
local RS=game:GetService("ReplicatedStorage")
local Rules=require(RS.Shared.Rules)
local HotBank=require(RS.Shared.HotBank)
local Personas=require(RS.Shared.BotPersonas)
local Brain={}
local function planar(v) return Vector3.new(v.X,0,v.Z) end
local HumanSpeed=Rules.BaseSpeed
local PickupValue={magnet=4,dash=2.5,jump=2.2,capacity=3}
function Brain.board(map)
    if not map then return {intents={},reach={},firstSeen={}} end
    if not map.botBoard then
        local ray
        if map.folder then
            ray=RaycastParams.new(); ray.FilterType=Enum.RaycastFilterType.Include
            ray.FilterDescendantsInstances={map.folder}; ray.RespectCanCollide=true
        end
        map.botBoard={intents={},reach={},ray=ray,firstSeen={}}
    end
    return map.botBoard
end
local function spotKey(pos) return math.floor(pos.X/3+.5)..":"..math.floor(pos.Y/3+.5)..":"..math.floor(pos.Z/3+.5) end
local function travel(from,to,speed)
    return (planar(to-from).Magnitude+math.abs(to.Y-from.Y)*2)/speed
end
local function alive(orb,orbs,generation)
    return orb~=nil and orb.Parent==orbs and orb:GetAttribute("Generation")==generation
end
-- Elevated destinations already proven unreachable are skipped by every
-- robot for a while; repeated failures extend the memory.
function Brain.unreachable(board,pos,now)
    local entry=board.reach[spotKey(pos)]
    return entry~=nil and now<entry.untilTime
end
function Brain.markUnreachable(board,pos,now)
    local key=spotKey(pos)
    local entry=board.reach[key] or {fails=0,untilTime=0}
    entry.fails+=1; entry.untilTime=now+math.min(30,7*entry.fails)
    board.reach[key]=entry
end
-- Abandon the current objective after failed navigation or stalled progress.
function Brain.fail(bot,ctx,reason)
    local plan=bot.plan
    local board=Brain.board(ctx.map)
    bot.failures=(bot.failures or 0)+1
    if plan and plan.kind=="bank" then
        -- Drop only an unreachable detour; the bank objective stands.
        local d=plan.detour
        if d then bot.avoid[d.orb]={untilTime=ctx.now+6,generation=d.generation}; plan.detour=nil end
        bot.progress=nil
        return
    end
    if plan and plan.orb then
        local orb=plan.orb
        local count=((bot.failCounts or {})[orb] or 0)+1
        bot.failCounts=bot.failCounts or {}; bot.failCounts[orb]=count
        bot.avoid[orb]={untilTime=ctx.now+5*count,generation=plan.generation}
        if plan.elevated or reason=="path" then Brain.markUnreachable(board,plan.pos,ctx.now) end
    elseif plan and plan.kind=="pickup" and plan.part then
        bot.avoidPickup=bot.avoidPickup or {}; bot.avoidPickup[plan.part]=ctx.now+6
    end
    bot.plan=nil; bot.target=nil; bot.replanAt=0; bot.stage=nil
    board.intents[bot.id]=nil
end
-- Predicted bank position at arrival (Vault Hunt moves the vault on a
-- published schedule) and the seconds needed to enter its capture circle.
local function bankAt(bot,ctx)
    local bank=ctx.bank
    local speed=bot.profile.speed
    local radius=ctx.captureRadius or Rules.BankRadius
    local w=ctx.world
    if ctx.policy.movingVault and w and w.predictBank and ctx.bankContext and ctx.bankContext.primary then
        local eta=math.max(0,planar(bank-bot.pos).Magnitude-radius)/speed
        for _=1,2 do
            local p=w.predictBank(w.elapsed+eta)
            if p then bank=p; eta=math.max(0,planar(bank-bot.pos).Magnitude-radius)/speed end
        end
    end
    return bank,math.max(0,planar(bank-bot.pos).Magnitude-radius)/speed
end
-- Contest and crowding for one orb from this robot's point of view.
local function pressure(bot,ctx,persona,orb,pos,myEta,eventOrb)
    local w=ctx.world
    if not w or not w.runners then return 1 end
    local board=Brain.board(ctx.map)
    local factor,crowd=1,0
    local myTeam=w.teams and w.teams[bot.id]
    for _,r in ipairs(w.runners) do
        if r.id~=bot.id then
            local delta=r.pos-pos
            local d=planar(delta).Magnitude
            if d<=9 and not eventOrb then crowd+=1 end
            if d<30 then
                local intent=board.intents[r.id]
                local committed=intent~=nil and intent.orb==orb
                local teammate=(ctx.policy.sharedGoal) or (myTeam~=nil and w.teams[r.id]==myTeam)
                local rivalEta=(d+math.abs(delta.Y)*2)/(r.speed or HumanSpeed)
                factor=math.min(factor,Personas.contestFactor(persona,myEta,rivalEta,committed,teammate))
                if r.human then factor=math.min(factor,Personas.playerRoom(myEta,rivalEta,d)) end
            end
        end
    end
    return factor*Personas.crowdFactor(persona,crowd)
end
-- Orbs this robot is aware of right now (bounded sight; purple and
-- announced events stand out). Widens only when nothing at all is in view.
local function perceive(bot,ctx,persona)
    local board=Brain.board(ctx.map)
    local w=ctx.world
    local fresh=w and w.eventUntil and ctx.now<w.eventUntil+6
    -- Player-like vision: a cone ahead plus what is right beside the robot,
    -- within sight range and line of sight; recent sightings are remembered.
    local heading=bot.heading
    local eye=bot.pos+Vector3.new(0,1.5,0)
    local ray=board.ray
    local memory=bot.memory or {}
    bot.memory=memory
    local list,all={}, {}
    for _,orb in ipairs(ctx.orbs:GetChildren()) do
        local kind=orb:GetAttribute("Kind")
        local generation=orb:GetAttribute("Generation")
        local blocked=bot.avoid[orb]
        if Rules.Orbs[kind] and not (blocked and blocked.generation==generation and blocked.untilTime>ctx.now) then
            local pos=orb.Position
            local elevated=orb:GetAttribute("Elevated")==true
            if not (elevated and Brain.unreachable(board,pos,ctx.now)) then
                local eventOrb=orb:GetAttribute("EventOrb")==true
                local item={orb=orb,kind=kind,generation=generation,pos=pos,elevated=elevated,event=eventOrb,value=Rules.Orbs[kind]}
                table.insert(all,item)
                -- Announced, active showers are on the HUD and minimap for everyone.
                -- A newly spawned orb takes a moment to register.
                local first=board.firstSeen[orb]
                if not first or first.generation~=generation then first={generation=generation,at=ctx.now}; board.firstSeen[orb]=first end
                local settled=ctx.now-first.at>=(persona.notice or 0)
                local seen=settled and eventOrb and fresh
                local offset=planar(pos-bot.pos)
                local distance=offset.Magnitude
                if not seen and settled and Personas.notices(persona,distance,kind,false,false) then
                    local dot=(heading and distance>.1) and heading:Dot(offset.Unit) or 1
                    if Personas.visible(distance,dot) and not (ray and workspace:Raycast(eye,pos-eye,ray)) then seen=true end
                end
                if seen then
                    memory[orb]={generation=generation,at=ctx.now}
                    table.insert(list,item)
                else
                    local recalled=memory[orb]
                    if recalled and recalled.generation==generation and ctx.now-recalled.at<=Personas.MemorySeconds then table.insert(list,item) end
                end
            end
        end
    end
    for orb,recalled in pairs(memory) do
        if orb.Parent~=ctx.orbs or orb:GetAttribute("Generation")~=recalled.generation or ctx.now-recalled.at>Personas.MemorySeconds then memory[orb]=nil end
    end
    -- Nothing in view or remembered: look around (the whole arena) rather than idle.
    if #list==0 then return all,true,all end
    return list,false,all
end
-- Stable per-robot, per-window error in judging hot-bank arrival time.
local function hotNoise(bot,remaining)
    local _,_,start=HotBank.status(remaining)
    local h=(math.abs(bot.id)*3571+(start or 0)*7919)%1000
    return h/500-1
end
-- Stable, per-robot misjudgment of an orb's worth (players misread
-- distances and values too). Deterministic: no re-roll, so no dithering.
-- Stable per-robot aim error for an orb: a point up to `size` studs away.
local function aimOffset(bot,generation,size)
    if not size or size<=0 then return nil end
    local h=(math.abs(bot.id)*92821+(generation or 0)*68917)%3600
    local angle=math.rad(h/10)
    local r=size*(.35+.65*((h*7)%100)/100)
    return Vector3.new(math.cos(angle)*r,0,math.sin(angle)*r)
end
local function misjudge(bot,generation,amount)
    local h=(math.abs(bot.id)*7919+(generation or 0)*104729)%1000
    return 1+amount*(h/500-1)
end
-- Evaluate a route that starts with `first`: extend greedily by nearby
-- orbs that fit, then charge the share of the return trip. Returns rate.
local function routeRate(bot,ctx,persona,first,cands,carry,capacity,bankPos,fullMode,budget,remaining)
    local speed=bot.profile.speed
    local t=travel(bot.pos,first.pos,speed)
    if first.elevated and math.abs(first.pos.Y-bot.pos.Y)>2 then t+=1.2 end
    local myEta=t
    local factor=pressure(bot,ctx,persona,first.orb,first.pos,myEta,first.event)
    if first.elevated then factor*=.85 end
    -- Prefer what is ahead to a U-turn (close orbs cost little to turn for).
    local ahead=planar(first.pos-bot.pos)
    if bot.heading and ahead.Magnitude>6 then factor*=Personas.headingFactor(bot.heading:Dot(ahead.Unit)) end
    local eventBoost=first.event and (1+.35*persona.events) or 1
    local value=first.value*eventBoost
    local total=carry+first.value
    local last=first.pos
    local used={[first.orb]=true}
    -- Plan only up to the load this robot intends to bank (full-load
    -- playstyles and modes plan to capacity).
    local limit=(fullMode or persona.fill>=.9) and capacity or math.min(capacity,math.max(persona.bankAt,total))
    for _=2,persona.depth do
        local best,bestScore,bestLeg=nil,0,0
        for _,o in ipairs(cands) do
            if not used[o.orb] and total+o.value<=limit and not o.elevated then
                local leg=travel(last,o.pos,speed)
                if leg<1.4 then
                    local score=o.value^persona.value/(.4+leg)
                    if score>bestScore then best,bestScore,bestLeg=o,score,leg end
                end
            end
        end
        if not best then break end
        used[best.orb]=true; t+=bestLeg; total+=best.value; last=best.pos
        value+=best.value*(best.event and (1+.35*persona.events) or 1)*.8
    end
    local homeward=math.max(0,planar(bankPos-last).Magnitude-(ctx.captureRadius or Rules.BankRadius))/speed
    if myEta+homeward+persona.margin*.5>=remaining then return nil end
    if budget and t+homeward>budget then return nil end
    return Personas.routeRate(persona,value,t,homeward,total,capacity,fullMode)*factor*misjudge(bot,first.generation,persona.misjudge or 0),myEta
end
local function bestRoute(bot,ctx,persona,cands,carry,capacity,bankPos,fullMode,budget,remaining)
    -- Shortlist by single-orb attraction, then plan routes for the best few.
    local short={}
    for _,o in ipairs(cands) do
        if carry+o.value<=capacity then
            local t=travel(bot.pos,o.pos,bot.profile.speed)
            table.insert(short,{item=o,score=o.value^persona.value/(.6+t)})
        end
    end
    table.sort(short,function(a,b) return a.score>b.score end)
    local best,bestRate,bestEta=nil,nil,nil
    for i=1,math.min(9,#short) do
        local o=short[i].item
        local rate,eta=routeRate(bot,ctx,persona,o,cands,carry,capacity,bankPos,fullMode,budget,remaining)
        if rate and (not bestRate or rate>bestRate) then best,bestRate,bestEta=o,rate,eta end
    end
    return best,bestRate,bestEta
end
local function currentRate(bot,ctx,persona,plan,cands,carry,capacity,bankPos,fullMode,budget,remaining)
    for _,o in ipairs(cands) do
        if o.orb==plan.orb then return routeRate(bot,ctx,persona,o,cands,carry,capacity,bankPos,fullMode,budget,remaining) end
    end
    -- Out of sight now but still valid: re-evaluate it directly.
    local item={orb=plan.orb,kind=plan.orbKind,generation=plan.generation,pos=plan.orb.Position,elevated=plan.elevated,event=plan.event,value=Rules.Orbs[plan.orbKind]}
    return routeRate(bot,ctx,persona,item,cands,carry,capacity,bankPos,fullMode,budget,remaining)
end
-- A fitting orb almost on the way to the bank is worth a short detour.
local function enRoute(bot,ctx,cands,carry,capacity,bankPos)
    local direct=planar(bankPos-bot.pos).Magnitude
    local best,bestExtra=nil,.7*bot.profile.speed
    for _,o in ipairs(cands) do
        if not o.elevated and carry+o.value<=capacity then
            local extra=planar(o.pos-bot.pos).Magnitude+planar(bankPos-o.pos).Magnitude-direct
            if extra<bestExtra and planar(o.pos-bot.pos).Magnitude<16 then best,bestExtra=o,extra end
        end
    end
    return best
end
local function pickupChoice(bot,ctx,persona,bestRate)
    if not ctx.pickups or ctx.power or ctx.remaining<=15 then return nil end
    local s=ctx.score
    local best,rate=nil,bestRate or 0
    for _,pickup in ipairs(ctx.pickups) do
        local part=pickup.part
        local ok=part.Parent and not (bot.avoidPickup and (bot.avoidPickup[part] or 0)>ctx.now)
        if ok and pickup.kind=="capacity" and (Rules.capacity(s)>=Rules.MaxCapacity or s.carry>10) then ok=false end
        if ok then
            local t=travel(bot.pos,part.Position,bot.profile.speed)
            if t<3.5 then
                local r=((PickupValue[pickup.kind] or 2)*(.5+persona.powers))/(.55+t)
                if r>rate then best,rate=pickup,r end
            end
        end
    end
    return best
end
-- Hotshot staging point: just outside the capture circle, on this side.
local function stagePoint(bot,bankPos,radius)
    local away=planar(bot.pos-bankPos)
    local dir=away.Magnitude>.1 and away.Unit or Vector3.xAxis
    return Vector3.new(bankPos.X,bot.pos.Y,bankPos.Z)+dir*(radius+4.5)
end
local function nearestHuman(bot,ctx)
    local w=ctx.world
    local best,dist=nil,math.huge
    for _,r in ipairs(w and w.runners or {}) do
        if r.human and r.id~=bot.id then
            local d=planar(r.pos-bot.pos).Magnitude
            if d<dist then best,dist=r,d end
        end
    end
    return best
end
-- Main entry: returns the objective for this tick.
-- plan = {kind, goal, banking, elevated, orb, wait, key}
function Brain.update(bot,ctx)
    local persona=bot.profile.persona or Personas.List[1]
    local s=ctx.score
    local carry,capacity=s.carry,Rules.capacity(s)
    local board=Brain.board(ctx.map)
    local remaining=ctx.bankContext and ctx.bankContext.remaining or ctx.remaining
    local w=ctx.world
    local policy=ctx.policy
    local fullMode=(policy.fullHaulOnly and remaining>10) or (ctx.teamGoal~=nil and not ctx.teamGoal.complete and remaining>15) or false
    local bankPos,toBank=bankAt(bot,ctx)
    local plan=bot.plan
    -- Material changes force an immediate re-plan.
    if plan and plan.orb and not alive(plan.orb,ctx.orbs,plan.generation) then plan=nil end
    if plan and plan.orb and carry+Rules.Orbs[plan.orbKind]>capacity then plan=nil end
    if plan and plan.kind=="bank" and carry<=0 then plan=nil end
    if plan and plan.kind=="pickup" and (not plan.part.Parent or ctx.power) then plan=nil end
    if plan and plan.kind=="stage" and (ctx.now>=plan.untilTime or (plan.reason=="hot" and carry<=0)) then plan=nil end
    if plan and plan.kind=="ferry" and carry<=0 then plan=nil end
    if plan~=bot.plan then
        -- An objective just ended (orb taken, load banked): keep running
        -- while re-orienting for a moment instead of snapping to the next.
        if bot.plan and (bot.plan.kind=="collect" or bot.plan.kind=="bank") then bot.glanceUntil=ctx.now+(persona.glance or 0) end
        bot.plan=plan; bot.replanAt=0
    end
    if not plan and ctx.now<(bot.glanceUntil or 0) then
        local heading=bot.heading or planar(bot.pos-bankPos)
        heading=heading.Magnitude>.1 and heading.Unit or Vector3.xAxis
        bot.target=nil; bot.banking=false
        return {kind="glance",goal=bot.pos+heading*6,key="glance",glance=true,banking=false,keepOut=bot.holdBank and carry>0 and bankPos or nil}
    end
    local thinking=ctx.now>=(bot.replanAt or 0) or not plan
    if thinking then
        bot.replanAt=ctx.now+persona.think
        local cands,widened,all=perceive(bot,ctx,persona)
        local budget=Personas.stagingBudget(persona,remaining,carry)
        local best,bestRate,bestEta=bestRoute(bot,ctx,persona,cands,carry,capacity,bankPos,fullMode,budget,remaining)
        -- Nothing in view fits a full-load objective (or a full-load
        -- playstyle's nearly complete load): look across the arena.
        if not best and not widened and (fullMode or (persona.fill>=.9 and carry>=persona.bankAt-3)) then
            cands,widened=all,true
            best,bestRate,bestEta=bestRoute(bot,ctx,persona,cands,carry,capacity,bankPos,fullMode,budget,remaining)
        end
        bot.lastSight=#cands; bot.widened=widened
        local hotOnArrival=ctx.bankContext and ctx.bankContext.primary and Personas.hotArrival(persona,remaining,toBank,hotNoise(bot,remaining))
        local reason=Personas.bankReason(persona,carry,capacity,toBank,remaining,bestRate,hotOnArrival)
        -- Mode rules decide whether this carry can or should be deposited.
        local shouldBank=policy.botBankAdvice(reason~=nil,s,ctx.remaining,ctx.teamGoal)
        if policy.fullHaulOnly and remaining<=10 and carry>0 then shouldBank=true end
        -- Co-op: past a fair share, bank only while humans are contributing.
        local ferry=false
        bot.holdBank=false
        if policy.sharedGoal and w and w.coop then
            local c=w.coop
            if not Personas.coopMayBank(s.bank,carry,c.goal,c.seats,c.humans,c.humanBank,w.elapsed,c.shared) then
                -- Hold the load: the bank captures automatically, so stay out of it.
                bot.holdBank=true
                if shouldBank then shouldBank=false; ferry=carry>=4 end
            end
        end
        local nextPlan=nil
        if shouldBank then
            -- Keep an existing bank plan; consider a near-free pickup on the way.
            nextPlan=(plan and plan.kind=="bank") and plan or {kind="bank",reason=reason,at=ctx.now}
            local detour=carry<capacity and reason~="time" and enRoute(bot,ctx,cands,carry,capacity,bankPos)
            nextPlan.detour=detour and {orb=detour.orb,generation=detour.generation,kind=detour.kind,pos=detour.pos} or nil
        elseif ferry then
            nextPlan={kind="ferry",at=ctx.now}
        else
            -- Hotshot: a load ready for an imminent window with nothing that
            -- finishes in time waits just outside the circle.
            if budget and not best and carry>=persona.hotMin then
                local _,seconds=HotBank.status(remaining)
                if seconds and seconds>toBank+.4 then
                    nextPlan={kind="stage",reason="hot",pos=stagePoint(bot,bankPos,ctx.captureRadius or Rules.BankRadius),untilTime=ctx.now+seconds-toBank,at=ctx.now}
                end
            end
            local pickup=not nextPlan and pickupChoice(bot,ctx,persona,bestRate)
            if pickup then
                nextPlan={kind="pickup",part=pickup.part,at=ctx.now}
            elseif not nextPlan and best then
                -- Commitment: keep a valid route unless the new one is clearly better.
                if plan and plan.kind=="collect" and plan.orb~=best.orb then
                    local held=currentRate(bot,ctx,persona,plan,cands,carry,capacity,bankPos,fullMode,budget,remaining)
                    if held and bestRate<=held*(1+persona.commit) then best=nil; nextPlan=plan; plan.rate=held end
                end
                if best then
                    nextPlan={kind="collect",orb=best.orb,generation=best.generation,orbKind=best.kind,pos=best.pos,elevated=best.elevated,event=best.event,rate=bestRate,at=ctx.now,
                        aim=not best.elevated and aimOffset(bot,best.generation,persona.aim) or nil}
                end
            elseif not nextPlan and plan and plan.kind=="stage" then
                nextPlan=plan
            elseif not nextPlan then
                -- Nothing fits and banking is not allowed (full-load modes): head
                -- for the densest known area instead of idling at the bank.
                local sum,n=Vector3.zero,0
                for _,o in ipairs(cands) do if carry+o.value<=capacity then sum+=o.pos; n+=1 end end
                if n==0 then for _,o in ipairs(cands) do sum+=o.pos; n+=1 end end
                local away=planar(bot.pos-bankPos)
                local goal=n>0 and sum/n or (bankPos+(away.Magnitude>.1 and away.Unit or Vector3.xAxis)*14)
                nextPlan={kind="roam",pos=Vector3.new(goal.X,bot.pos.Y,goal.Z),at=ctx.now}
            end
        end
        if nextPlan~=bot.plan then bot.progress=nil end
        bot.plan=nextPlan; plan=nextPlan
        if plan and plan.kind=="collect" then
            board.intents[bot.id]={orb=plan.orb,eta=ctx.now+(bestEta or 0)}
        else board.intents[bot.id]=nil end
    end
    -- Translate the objective into a goal for this tick.
    local out={kind=plan and plan.kind or "idle",banking=false}
    bot.target=nil
    if plan and plan.kind=="collect" then
        bot.target=plan.orb; bot.targetGeneration=plan.generation
        out.goal=plan.orb.Position; out.elevated=plan.elevated; out.orb=plan.orb
        -- Imperfect aim: steer to roughly where the orb is; if that pass
        -- misses, curve back to it.
        if plan.aim and not plan.aimed then
            local aimPoint=plan.orb.Position+plan.aim
            -- Route choices (rings, pads) still judge the real orb position.
            if planar(aimPoint-bot.pos).Magnitude<1.5 then plan.aimed=true else out.goal=aimPoint; out.route=plan.orb.Position end
        end
        out.key="orb"..tostring(plan.generation)..(plan.aimed and "b" or "a")
    elseif plan and plan.kind=="bank" then
        local d=plan.detour
        if d and alive(d.orb,ctx.orbs,d.generation) and carry+Rules.Orbs[d.kind]<=capacity then
            bot.target=d.orb; bot.targetGeneration=d.generation
            out.goal=d.orb.Position; out.orb=d.orb; out.key="detour"..tostring(d.generation)
        else
            plan.detour=nil
            out.goal=bankPos; out.banking=true; out.key="bank"
        end
    elseif plan and plan.kind=="stage" then
        out.goal=plan.pos; out.key="stage"..plan.reason
        out.wait=planar(plan.pos-bot.pos).Magnitude<2.5
        -- The hot window is about to open: go in.
        if plan.reason=="hot" then
            local active,seconds=HotBank.status(remaining)
            if active or (seconds and seconds<=toBank*(1+persona.hotError*hotNoise(bot,remaining))+.25) then out.goal=bankPos; out.banking=true; out.wait=false; out.key="bank" end
        end
    elseif plan and plan.kind=="pickup" then
        out.goal=plan.part.Position; out.key="pickup"
    elseif plan and plan.kind=="ferry" then
        local human=nearestHuman(bot,ctx)
        if human then
            local behind=planar(human.pos-bankPos)
            out.goal=human.pos+(behind.Magnitude>.1 and behind.Unit*4 or Vector3.zero)
            out.key="ferry"..tostring(human.id)
        else
            -- No human in view (respawning or momentarily rejected): hold the
            -- load just outside the automatically capturing bank, never bank it.
            out.goal=stagePoint(bot,bankPos,ctx.captureRadius or Rules.BankRadius); out.key="hold"
            out.wait=planar(out.goal-bot.pos).Magnitude<2.5
        end
    elseif plan and plan.kind=="roam" then
        out.goal=plan.pos; out.key="roam"
        out.wait=planar(plan.pos-bot.pos).Magnitude<2
    else
        out.goal=bot.pos; out.key="idle"; out.wait=true
    end
    if bot.holdBank and carry>0 and not out.banking then out.keepOut=bankPos end
    bot.banking=out.banking
    return out
end
return Brain
