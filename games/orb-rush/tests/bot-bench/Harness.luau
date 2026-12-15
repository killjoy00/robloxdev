-- Orb Rush bot benchmark. Runs complete, seeded 90-second rounds at an
-- accelerated clock with the production round loop (MatchSimulation), arena
-- builder, orb field, events, scoring and bot code on real arena geometry.
-- Headless: no network, rendering, humans or Roblox character physics.
--
-- Metrics are observed from outside the bot implementation so that the frozen
-- baseline and the candidate are measured identically. Run inside a Studio
-- Play-mode server (everything is discarded when play stops). Not shipped.
local RS=game:GetService("ReplicatedStorage")
local SSS=game:GetService("ServerScriptService")
local HttpService=game:GetService("HttpService")
local Bench={}
local root=script.Parent
local boxes={}
local Rules=require(RS.Shared.Rules)
local Match=require(RS.Shared.Match)
local Modes=require(RS.Shared.Modes)
local RushRules=require(RS.Shared.RushRules)
local RoundScoring=require(RS.Shared.RoundScoring)
local HotBank=require(RS.Shared.HotBank)
local ModeRegistry=require(RS.Shared.ModeRegistry)
-- Player-strategy proxies. They run the frozen baseline decision code with
-- these profiles in both baseline and candidate matches; they are scripted
-- strategy stand-ins, not measurements of human skill.
Bench.Proxies={
    novice={speed=17,threshold=6,bias=.55,think=.8,dash=7},
    typical={speed=20,threshold=10,bias=1,think=.35,dash=3.8},
    expert={speed=21,threshold=11,bias=1.15,think=.25,dash=3.0},
    -- A seated player who does not play: co-op must not succeed without them.
    idle={speed=.01,threshold=99,bias=1,think=9,dash=99},
}
local function flat(v) return Vector3.new(v.X,0,v.Z) end
local function cloneModules(from,to)
    for _,child in ipairs(from:GetChildren()) do
        if child:IsA("ModuleScript") then child:Clone().Parent=to end
    end
end
function Bench.captureBaseline()
    local existing=root:FindFirstChild("Baseline")
    if existing then return "exists",#existing:GetChildren() end
    local folder=Instance.new("Folder"); folder.Name="Baseline"
    cloneModules(SSS.GameServer,folder)
    folder.Parent=root
    return "captured",#folder:GetChildren()
end
local function box(impl)
    if boxes[impl] then return boxes[impl] end
    local sandbox=root:FindFirstChild("Sandbox") or Instance.new("Folder")
    sandbox.Name="Sandbox"; sandbox.Parent=root
    local folder=Instance.new("Folder"); folder.Name=impl
    if impl=="baseline" then
        cloneModules(assert(root:FindFirstChild("Baseline"),"capture the baseline first"),folder)
    else
        cloneModules(SSS.GameServer,folder)
        local frozen=Instance.new("Folder"); frozen.Name="BaselineBots"; frozen.Parent=folder
        for _,name in ipairs({"Bots","BotNavigation","BotLaunch","BotRoutes","BotPresentation","ImportedModels","BotBrain"}) do
            local module=root.Baseline:FindFirstChild(name)
            if module then module:Clone().Parent=frozen end
        end
        folder.Bots.Name="CandidateBots"
        local dispatch=root.Dispatch:Clone(); dispatch.Name="Bots"; dispatch.Parent=folder
    end
    folder.Parent=sandbox
    local m={}
    for _,name in ipairs({"RoundLayout","Bots","MatchSimulation","OrbField","RoundEvents","RushFeatures","StageMechanics","ArenaIdentity","BotLaunch","Arena"}) do
        m[name]=require(folder[name])
    end
    boxes[impl]=m
    return m
end
-- One complete round. `seats` lists, per seat, nil (bot index) or a proxy name.
function Bench.match(impl,arena,mode,seed,proxy)
    local m=box(impl)
    local folder=Instance.new("Folder"); folder.Name="OrbRushBench"; folder.Parent=workspace
    local maps=Instance.new("Folder"); maps.Parent=folder
    local orbs=Instance.new("Folder"); orbs.Parent=folder
    local botFolder=Instance.new("Folder"); botFolder.Parent=folder
    local now,phase,endsAt,round=0,"PLAYING",90,seed
    local map
    local fieldRandom=Random.new(seed+293)
    local fieldRng={}
    function fieldRng:NextNumber(...) return fieldRandom:NextNumber(...) end
    function fieldRng:NextInteger(...) return fieldRandom:NextInteger(...) end
    local field=m.OrbField.create(orbs,fieldRng,function() return map,phase,Match.remaining(now,endsAt),Match.isActive(phase,now,endsAt) end,function() return now end)
    local valid,why
    map,valid,why=m.RoundLayout.build(maps,arena,mode,Random.new(seed),true)
    assert(valid,arena.." "..mode.." "..tostring(why))
    m.ArenaIdentity.step(map.identity,0)
    local scores,bots,seats,teams,departed={},{},{},{},{cyan=0,gold=0}
    local rows={}
    local function seatPos(seat) return map.spawns[math.floor((seat-1)*#map.spawns/6)+1] end
    -- Live seating: humans take the first seats, then bots 1..n fill the rest.
    local botIndex=0
    -- "absent": a seated human who never passes the movement check (no
    -- position, never a contender) — co-op pacing must still count them.
    local participants={}
    if proxy=="absent" then participants[-1]={UserId=-1}; scores[-1]=Rules.new(); seats[-1]=1 end
    for seat=proxy=="absent" and 2 or 1,6 do
        local bot
        if proxy and proxy~="absent" and seat==1 then
            local make=m.Bots.createProxy or function(f,i,p,h,profile)
                local b=m.Bots.create(f,i,p,h); b.profile=profile; b.proxy=true; return b
            end
            bot=make(botFolder,6,seatPos(seat),true,table.clone(Bench.Proxies[proxy]))
        else
            botIndex+=1
            bot=m.Bots.create(botFolder,botIndex,seatPos(seat),true)
        end
        bots[bot.id]=bot; scores[bot.id]=Rules.new(); seats[bot.id]=seat
        if ModeRegistry.get(mode).teamPlay then teams[bot.id]=Modes.team(seat) end
        rows[bot.id]={seat=seat,index=bot.proxy and 0 or botIndex,proxy=bot.proxy and proxy or nil,
            stall=0,stallBank=0,wait=0,stallBy={},clusterBad=0,clusterOk=0,switches=0,lostRaces=0,contested=0,navFail=0,pathReq=0,
            avoidAdds=0,reversals=0,distance=0,hot=0,hotBonus=0,deposits=0,collectedValue=0,claims=0,purple=0,eventClaims=0,raw=0,
            history={},lastCarry=0,lastTarget=nil,seenNav={},seenAvoid={},lastLeg=nil,legAnchor=bot.pos,pending=nil}
    end
    local slots=6; local claimSerial=0; local bankedShared=0
    local coopGoal=mode=="coop" and RushRules.coopGoal(slots) or 0
    local relayPos,relayUntil,chargePos,chargeUntil,chargeUsed=nil,0,nil,0,{}
    local vaultPos=Vector3.zero
    local eventPreview,eventPos,eventUntil=nil,nil,0
    local delayed={}
    local rng=Random.new(seed+76); local events=m.RoundEvents.new(mode,seed+30)
    local function no() end
    local ray=m.BotLaunch.params(map.folder)
    local function relayRay(from,to) return workspace:Raycast(from,to-from,ray) end
    local transfers=0
    local function relayBot(id,t)
        local from=bots[id]; if not from then return end
        local positions={}
        for other,bot in pairs(bots) do if other~=id then positions[other]=bot.pos end end
        local target=m.ArenaIdentity.relayCandidate(map.identity,mode,teams,scores,id,from.pos,positions,t,relayRay)
        if target and flat(from.pos).Magnitude>flat(positions[target]).Magnitude+5 then
            local n=m.ArenaIdentity.relay(map.identity,mode,teams,scores,id,target,from.pos,positions[target],t,relayRay)
            if n>0 then transfers+=1 end
        end
    end
    local function deposit(id,s,pos,p,bot,bankTarget,targetKind)
        local team=teams[id]
        local teamGoal=team and map.rush.teams[team]
        local amount,shared,_,completed,hot,raw=RoundScoring.depositAt(mode,s,id,teamGoal,bankedShared,coopGoal,phase,now,endsAt,targetKind)
        if amount<=0 then return end
        assert(amount==HotBank.payout(raw,hot))
        local row=rows[id]; row.deposits+=1; row.raw+=raw
        if hot then row.hot+=1; row.hotBonus+=amount-raw end
        bankedShared=shared
        if completed then for member,side in pairs(teams) do if side==team then m.RushFeatures.grant(map.rush,member,"magnet",now) end end end
        bot.model:SetAttribute("OrbRushCarry",0)
    end
    local claimsTotal=0
    local loop=m.MatchSimulation.new({
        clock=function() return now end,snapshot=function()
            return {phase=phase,endsAt=endsAt,map=map,participants=participants,bots=bots,players={},scores=scores,seats=seats,claimSerial=claimSerial,slots=slots,mode=mode,vaultPos=vaultPos,teams=teams,relayPos=relayPos,relayUntil=relayUntil,chargePos=chargePos,chargeUntil=chargeUntil,chargeUsed=chargeUsed,round=round,
                eventPreview=eventPreview,eventPos=eventPos,eventUntil=eventUntil,coopBank=bankedShared,coopGoal=coopGoal}
        end,
        schedule=function(delay,fn) table.insert(delayed,{at=now+delay,fn=fn}) end,
        setClaimSerial=function(n) claimSerial=n end,relayBot=relayBot,setStormCenter=no,
        rootFor=no,scoreFor=no,eligible=no,place=no,lobbyPos=no,fx={FireClient=no,FireAllClients=no},pose=no,lobby={},orbFolder=orbs,field=field,
        updateVault=function(remaining)
            local pos=m.ArenaIdentity.step(map.identity,90-remaining)
            if ModeRegistry.get(mode).movingVault and pos then vaultPos=pos end
        end,carryVisual=no,supplyLimit=function() return field.supply(scores) end,spawnOrb=field.spawn,deposit=deposit,
        onCollect=function(c,kind,pos,value,source)
            claimsTotal+=1
            local row=rows[c.id]; row.collectedValue+=value; row.claims+=1
            if kind=="purple" then row.purple+=1 end
            if source=="event" then row.eventClaims+=1 end
            -- Another seat that was pursuing this exact orb lost the race.
            for id,other in pairs(rows) do
                local last=other.lastTarget
                if id~=c.id and last and (last.pos-pos).Magnitude<.05 then other.lostRaces+=1; other.lastTarget=nil end
            end
        end,
    })
    m.RushFeatures.updateRoutes(map.rush,0)
    m.StageMechanics.step(map.mechanism,0,{})
    m.RushFeatures.spawnCapacity(map.rush,map,field,0,90)
    field.seed(field.supply(scores))
    local tickMs={}
    for tick=0,899 do
        now=tick*.1
        if relayPos and now>=relayUntil then relayPos=nil; map.relaySpot=nil end
        if chargePos and now>=chargeUntil then chargePos=nil; map.chargeSpot=nil end
        local remaining=Match.remaining(now,90)
        m.RoundEvents.step(events,remaining,seed,map,rng,function(kind,spec,pos,n,turn)
            if kind=="wave" or kind=="final" then
                local _,center=field.wave(kind=="final" and {pattern=spec.style} or spec,pos,n,turn)
                eventPos=center or pos; eventUntil=kind=="final" and math.min(endsAt-10,now+5) or now+8
            elseif kind=="preview" then spec.untilAt=endsAt-spec.at
            elseif kind=="charge" then chargePos=spec; chargeUntil=now+pos; chargeUsed={}; map.chargeSpot=chargePos
            elseif kind=="relay" then relayPos=spec; relayUntil=now+pos; map.relaySpot=relayPos end
        end)
        eventPreview=events.preview
        for i=0,2 do loop.mechanics(now+i/30) end
        local t0=os.clock()
        loop.score(now,.1)
        table.insert(tickMs,(os.clock()-t0)*1000)
        for i=#delayed,1,-1 do local d=delayed[i]; if d.at<=now then table.remove(delayed,i); d.fn() end end
        -- Observation.
        local bank=ModeRegistry.get(mode).primaryBank(vaultPos,m.Arena.Bank)
        local eventLive=eventPos and now<eventUntil+2
        local targets={}
        for id,bot in pairs(bots) do
            local target=bot.target
            if target and target.Parent==orbs then
                targets[target]=(targets[target] or 0)+1
            end
        end
        for id,bot in pairs(bots) do
            local row=rows[id]; local s=scores[id]
            local pos=bot.pos
            local h=row.history
            table.insert(h,{pos=pos,carry=s.carry,deposits=row.deposits,flight=bot.flight~=nil or bot.launchFall~=nil})
            if #h>16 then table.remove(h,1) end
            if row.prevPos then row.distance+=flat(pos-row.prevPos).Magnitude end
            row.prevPos=pos
            -- No progress: < 2 studs of net movement in 1.5 s with no pickup,
            -- deposit or flight. Near the active bank is reported separately.
            if #h==16 then
                local old=h[1]
                local quiet=flat(pos-old.pos).Magnitude<2 and old.carry==s.carry and old.deposits==row.deposits
                for _,sample in ipairs(h) do if sample.flight then quiet=false end end
                -- Declared purposeful waiting (staging) is reported separately.
                if quiet and bot.waiting then row.wait+=.1
                elseif quiet then
                    if flat(pos-bank).Magnitude<=18 then row.stallBank+=.1 else row.stall+=.1 end
                    local kind=bot.plan and bot.plan.kind or (bot.banking and "bank" or (bot.target and "collect" or "other"))
                    row.stallBy[kind]=(row.stallBy[kind] or 0)+.1
                end
            end
            -- Reversals: successive half-second legs pointing opposite ways.
            if tick%5==0 then
                local leg=flat(pos-row.legAnchor)
                if leg.Magnitude>1 then
                    if row.lastLeg and row.lastLeg.Unit:Dot(leg.Unit)<-.85 then row.reversals+=1 end
                    row.lastLeg=leg
                end
                row.legAnchor=pos
            end
            -- Clustering: at least two other runners within 7 studs.
            local near=0
            for other,ob in pairs(bots) do if other~=id and flat(ob.pos-pos).Magnitude<=7 then near+=1 end end
            if near>=2 then
                local legit=flat(pos-bank).Magnitude<=16 or (relayPos and flat(pos-relayPos).Magnitude<=12)
                    or (chargePos and flat(pos-chargePos).Magnitude<=12) or (eventLive and flat(pos-eventPos).Magnitude<=18)
                    or (eventPreview and eventPreview.pos and flat(pos-eventPreview.pos).Magnitude<=18)
                if legit then row.clusterOk+=.1 else row.clusterBad+=.1 end
            end
            -- Target choice.
            local target=bot.target
            local current=target and target.Parent==orbs and target or nil
            if current and (targets[current] or 0)>1 then row.contested+=.1 end
            local last=row.lastTarget
            if current and last and last.orb~=current and last.orb.Parent==orbs and last.orb:GetAttribute("Generation")==last.gen then
                row.switches+=1
            end
            if current then row.lastTarget={orb=current,gen=current:GetAttribute("Generation"),pos=current.Position}
            elseif last and not (last.orb.Parent==orbs and last.orb:GetAttribute("Generation")==last.gen) then row.lastTarget=nil end
            local nav=bot.nav
            if nav and nav.pending and row.pending~=nav then row.pending=nav; row.pathReq+=1 end
            if nav and nav.failed and not row.seenNav[nav] then row.seenNav[nav]=true; row.navFail+=1 end
            for orb,entry in pairs(bot.avoid or {}) do
                if not row.seenAvoid[entry] then row.seenAvoid[entry]=true; row.avoidAdds+=1 end
            end
        end
        -- Live path requests resolve within a few frames (well under one
        -- 0.1 s tick); do not let the accelerated clock run ahead of them.
        for _=1,4 do
            local pending=false; for _,b in pairs(bots) do if b.nav and b.nav.pending then pending=true; break end end
            if not pending then break end
            task.wait()
        end
    end
    phase="RESULTS"
    local winners,best,teamTotals=RoundScoring.winners(mode,scores,teams,departed,bankedShared,coopGoal)
    local winning={}; for _,id in ipairs(winners) do winning[id]=true end
    table.sort(tickMs)
    local sum=0; for _,v in ipairs(tickMs) do sum+=v end
    local result={impl=impl,arena=arena,mode=mode,seed=seed,proxy=proxy or "",coopShared=bankedShared,coopGoal=coopGoal,
        teamCyan=teamTotals and teamTotals.cyan or 0,teamGold=teamTotals and teamTotals.gold or 0,transfers=transfers,
        tickMean=sum/#tickMs,tickP95=tickMs[math.floor(#tickMs*.95)],tickMax=tickMs[#tickMs],seats={}}
    for id,bot in pairs(bots) do
        local row=rows[id]; local s=scores[id]
        local route={}
        for kind,stat in pairs(bot.routeStats or {}) do route[kind]=stat.completed or 0 end
        table.insert(result.seats,{seat=row.seat,index=row.index,proxy=row.proxy or "",team=teams[id] or "",
            bank=s.bank,objective=ModeRegistry.get(mode).objective(s),collected=row.collectedValue,claims=row.claims,deposits=row.deposits,
            hot=row.hot,hotBonus=row.hotBonus,hauls=s.fullHauls or 0,lost=s.lost,carryEnd=s.carry,won=winning[id]==true,
            stall=row.stall,stallBank=row.stallBank,wait=row.wait,stallBy=row.stallBy,clusterBad=row.clusterBad,clusterOk=row.clusterOk,switches=row.switches,
            lostRaces=row.lostRaces,contested=row.contested,navFail=row.navFail,pathReq=row.pathReq,avoidAdds=row.avoidAdds,
            reversals=row.reversals,distance=row.distance,purple=row.purple,eventClaims=row.eventClaims,raw=row.raw,recoveries=bot.recoveries or 0,launches=bot.launchCount or 0,routes=route,
            persona=bot.persona and bot.persona.key or ""})
    end
    table.sort(result.seats,function(a,b) return a.seat<b.seat end)
    field.destroy(); folder:Destroy()
    return result
end
-- Runs a list of {impl,arena,mode,seed,proxy}; yields between matches.
-- Results accumulate in Bench.results[impl] for the session's reports.
Bench.results={}
function Bench.batch(list,quiet)
    local out={}
    local started=os.clock()
    for _,spec in ipairs(list) do
        local ok,result=pcall(Bench.match,spec[1],spec[2],spec[3],spec[4],spec[5])
        if ok then
            table.insert(out,result)
            Bench.results[spec[1]]=Bench.results[spec[1]] or {}
            table.insert(Bench.results[spec[1]],result)
        else table.insert(out,{error=tostring(result),spec=spec}) end
        task.wait()
    end
    if quiet then
        local errors={}
        for _,r in ipairs(out) do if r.error then table.insert(errors,r) end end
        return HttpService:JSONEncode({seconds=os.clock()-started,matches=#out,errors=errors})
    end
    return HttpService:JSONEncode({seconds=os.clock()-started,results=out})
end
-- The standard matrix: every arena x mode with all-bot seats, solo and a
-- rotating second mode against three player-strategy proxies, and co-op with
-- a typical proxy. `part` selects one of the six arenas to keep calls short.
function Bench.plan(impl,arena,seeds)
    local list={}
    seeds=seeds or 4
    for _,mode in ipairs(ModeRegistry.order) do
        for s=1,seeds do table.insert(list,{impl,arena,mode,41000+s*17}) end
    end
    local rotating={"teams","vault","haul","power"}
    for p,proxy in ipairs({"novice","typical","expert"}) do
        for s=1,2 do
            table.insert(list,{impl,arena,"solo",52000+p*100+s,proxy})
            table.insert(list,{impl,arena,rotating[(p+s)%4+1],53000+p*100+s,proxy})
        end
    end
    for s=1,2 do table.insert(list,{impl,arena,"coop",54000+s,"typical"}) end
    table.insert(list,{impl,arena,"coop",54100,"idle"})
    table.insert(list,{impl,arena,"coop",54200,"absent"})
    return list
end
return Bench
