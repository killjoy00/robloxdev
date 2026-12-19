-- Authoritative match tick and mechanism transport. The coordinator owns phase,
-- roster, profiles and release lifecycle; this service sees a per-tick snapshot.
local RS=game:GetService("ReplicatedStorage")
local ModeRegistry=require(RS.Shared.ModeRegistry)
local Run=game:GetService("RunService")
local Rules=require(RS.Shared.Rules)
local Match=require(RS.Shared.Match)
local Personas=require(RS.Shared.BotPersonas)
local Arcade=require(RS.Shared.Arcade)
local Experience=require(RS.Shared.Experience)
local StageMechanics=require(script.Parent.StageMechanics)
local Rush=require(RS.Shared.RushRules)
local RushFeatures=require(script.Parent.RushFeatures)
local ArenaIdentity=require(script.Parent.ArenaIdentity)
local Arena=require(script.Parent.Arena)
local Bots=require(script.Parent.Bots)
local BotRoutes=require(script.Parent.BotRoutes)
local Devices=require(script.Parent.RunnerDevices)
local LobbyPractice=require(script.Parent.LobbyPractice)
local Simulation={}
local function planar(v) return Vector3.new(v.X,0,v.Z) end
function Simulation.new(ctx)
    local self={}
    local schedule=ctx.schedule or task.delay
    local clock,rootFor,scoreFor,eligible,place,lobbyPos,fx,pose=ctx.clock,ctx.rootFor,ctx.scoreFor,ctx.eligible,ctx.place,ctx.lobbyPos,ctx.fx,ctx.pose
    local lobby,orbFolder,field,updateVault,carryVisual,supplyLimit,spawnOrb,deposit=ctx.lobby,ctx.orbFolder,ctx.field,ctx.updateVault,ctx.carryVisual,ctx.supplyLimit,ctx.spawnOrb,ctx.deposit
-- Smooth mechanism motion independently of the 10 Hz score arbitration.
local lastMechanic=-math.huge
function self.mechanics(t)
    local snapshot=ctx.snapshot()
    local phase,endsAt,map,participants,bots,players=snapshot.phase,snapshot.endsAt,snapshot.map,snapshot.participants,snapshot.bots,snapshot.players
    if not Match.isActive(phase,t,endsAt) or t-lastMechanic<1/30-.00001 then return end
    lastMechanic=t
    local roots={}
    for _,p in pairs(participants) do local root=rootFor(p); if root then table.insert(roots,root) end end
    for _,bot in pairs(bots) do if bot.root and bot.root.Parent then table.insert(roots,bot.root) end end
    StageMechanics.step(map.mechanism,math.max(0,Rules.RoundSeconds-(endsAt-t)),roots,endsAt-t<=15)
    updateVault(math.max(0,endsAt-t),true)
    field.stepTransport()
    for _,p in pairs(participants) do
        local root=rootFor(p); local st=players[p]
        if st then
            local boarded=root and StageMechanics.carry(map.mechanism,root,st)==true
            if ctx.onShuttle then ctx.onShuttle(p,boarded==true,t,root~=nil) end
        end
    end
    for _,bot in pairs(bots) do if not bot.flight and not bot.launchFall then StageMechanics.carryBot(map.mechanism,bot) end end
end
function self.score(t,dt)
        local snapshot=ctx.snapshot()
        local active=Match.isActive(snapshot.phase,t,snapshot.endsAt)
        if active then RushFeatures.updateRoutes(snapshot.map.rush,Rules.RoundSeconds-(snapshot.endsAt-t),Match.remaining(t,snapshot.endsAt)<=15) end
        local phase,endsAt,map,participants,bots,players=snapshot.phase,snapshot.endsAt,snapshot.map,snapshot.participants,snapshot.bots,snapshot.players
        local scores,seats,claimSerial,slots,mode=snapshot.scores,snapshot.seats,snapshot.claimSerial,snapshot.slots,snapshot.mode
        local vaultPos,relayPos,relayUntil,chargePos,chargeUntil,chargeUsed,round=snapshot.vaultPos,snapshot.relayPos,snapshot.relayUntil,snapshot.chargePos,snapshot.chargeUntil,snapshot.chargeUsed,snapshot.round
        local contenders={}
        for p,st in pairs(players) do
            local root,hum=rootFor(p)
            if root and hum then
                if active and participants[p.UserId]==p then
                    local s=scoreFor(p)
                    local valid=s and eligible(p,root,t)
                    if ctx.onRouteTick then ctx.onRouteTick(p,hum,t,valid) end
                    if valid then
                        local speed=Experience.speed(t,st.dashUntil,st.boostUntil)
                        if hum.WalkSpeed~=speed then hum.WalkSpeed=speed end
                        Devices.step(map,root,hum,st,t,function(kind,...)
                            if kind=="jump" or kind=="launchRing" then pose(p,"jump") end
                            if ctx.onDevice then ctx.onDevice(p,kind,select(1,...),t) end
                            fx:FireClient(p,kind,...)
                        end)
                        if chargePos and Arcade.canCharge(chargeUsed[p.UserId],t,chargeUntil,planar(root.Position-chargePos).Magnitude,root.Position.Y-chargePos.Y,st.nextDash) then
                            chargeUsed[p.UserId]=true; st.nextDash=t; fx:FireClient(p,"recharged",chargePos)
                        end
                        table.insert(contenders,{id=p.UserId,p=p,pos=root.Position,s=s,slot=seats[p.UserId],magnet=RushFeatures.power(map.rush,p.UserId,t)=="magnet"})
                    end
                elseif phase=="COUNTDOWN" and participants[p.UserId]==p then
                    if (root.Position-st.roundSpawn).Magnitude>4 then place(p,st.roundSpawn) end
                elseif participants[p.UserId]~=p then
                    hum.WalkSpeed=Experience.speed(t,st.dashUntil,st.boostUntil)
                    local step=LobbyPractice.step(p,st,root,hum,lobby,clock,place,lobbyPos,fx,ctx.onArcadeBest)
                    if step and ctx.onPractice then ctx.onPractice(p,step) end
                end
            elseif active and participants[p.UserId]==p and ctx.onRouteTick then
                ctx.onRouteTick(p,nil,t,false)
            end
        end
        if active then
            RushFeatures.spawnCapacity(map.rush,map,field,t,Match.remaining(t,endsAt))
            RushFeatures.spawnPowers(map.rush,map,field,t,Match.remaining(t,endsAt))
            if Match.remaining(t,endsAt)<=10 then RushFeatures.clearPickups(map.rush); RushFeatures.clearCapacity(map.rush) end
            ctx.setStormCenter(field.stepStorm(t))
            -- What every robot may know this tick: where runners are, robots'
            -- declared targets (on the board), announcements, co-op progress
            -- and the published vault schedule. No hidden information.
            local runners,seated={},{}
            for _,c in ipairs(contenders) do table.insert(runners,{id=c.id,pos=c.pos,human=true,speed=Rules.BaseSpeed}) end
            for id,bot in pairs(bots) do table.insert(runners,{id=id,pos=bot.pos,human=bot.proxy==true,speed=bot.profile.speed}) end
            -- Co-op pacing counts every seated human, not only those that pass
            -- this tick's movement check (respawning, reset or lag-rejected).
            for id in pairs(participants) do seated[id]=true end
            for id,bot in pairs(bots) do if bot.proxy then seated[id]=true end end
            local humans,humanBank=Personas.coopTally(seated,scores)
            local world={runners=runners,teams=snapshot.teams,elapsed=Rules.RoundSeconds-(endsAt-t),
                preview=snapshot.eventPreview,eventPos=snapshot.eventPos,eventUntil=snapshot.eventUntil,
                predictBank=ModeRegistry.get(mode).movingVault and function(elapsed) return ArenaIdentity.predict(map.identity,elapsed) end or nil,
                coop=(snapshot.coopGoal or 0)>0 and {goal=snapshot.coopGoal,shared=snapshot.coopBank or 0,seats=slots,humans=humans,humanBank=humanBank} or nil}
            for id,bot in pairs(bots) do
                local s=scores[id]
                local primary=ModeRegistry.get(mode).primaryBank(vaultPos,Arena.Bank)
                local relay=ModeRegistry.get(mode).relayVault and relayPos and t<relayUntil and relayPos or nil
                local bankTarget,bankRadius=BotRoutes.bankTarget(bot,s,primary,relay,endsAt-t,relayUntil-t)
                if not bot.flight and not bot.launchFall and not bot.featurePlan then StageMechanics.boostBot(map.mechanism,bot,t); RushFeatures.rideBot(map.rush,bot,t) end
                local power=RushFeatures.power(map.rush,id,t)
                local goal=map.rush and snapshot.teams[id] and map.rush.teams[snapshot.teams[id]]
                Bots.step(bot,s,orbFolder,bankTarget,Match.remaining(t,endsAt),t,dt,map.folder,mode,power,goal,RushFeatures.botTargets(map.rush),map.identity,map,bankRadius,{primary=bankTarget==primary,remaining=endsAt-t},world)
                -- Rare failed flights must recover like a human fall, with
                -- no retained carry or ability advantage.
                if math.abs(bot.pos.X)>59 or math.abs(bot.pos.Z)>59 or bot.pos.Y< -8 or bot.pos.Y>35 then
                    Rules.lose(s); RushFeatures.dropPower(map.rush,id)
                    bot.flight=nil; bot.launchFall=nil; bot.launchPlan=nil; bot.featurePlan=nil; bot.target=nil; bot.nav=nil; bot.retarget=0; bot.boostUntil=0; bot.laneUntil=0; bot.banking=false; bot.stuck=0; bot.plan=nil; bot.progress=nil; bot.replanAt=0
                    bot.pos=map.spawns[(seats[id]-1)%#map.spawns+1]; bot.model:PivotTo(CFrame.new(bot.pos)); bot.model:SetAttribute("OrbRushCarry",0)
                    bot.recoveries=(bot.recoveries or 0)+1
                end
                if chargePos and Arcade.canCharge(chargeUsed[id],t,chargeUntil,planar(bot.pos-chargePos).Magnitude,bot.pos.Y-chargePos.Y,bot.nextDash) then chargeUsed[id]=true; bot.nextDash=t end
                table.insert(contenders,{id=id,bot=bot,pos=bot.pos,s=s,slot=seats[id],magnet=RushFeatures.power(map.rush,id,t)=="magnet"})
            end
            RushFeatures.collectCapacity(map.rush,contenders,t,function(c,pos)
                if c.p then fx:FireClient(c.p,"carryUpgrade",pos,Rules.capacity(c.s)) end
            end)
            RushFeatures.collectPowers(map.rush,contenders,t,function(c,kind,pos)
                if kind=="magnet" then c.magnet=true end
                if kind=="dash" then if c.p then players[c.p].nextDash=t else c.bot.nextDash=t end end
                if c.p then fx:FireClient(c.p,"power",Rush.PowerNames[kind],pos) end
            end)
            claimSerial=field.collect(contenders,claimSerial,slots,function(c,value)
                local st=players[c.p]
                if st and t>=(st.capacityHintAt or 0) then st.capacityHintAt=t+1.1; fx:FireClient(c.p,"capacity",value,Rules.capacity(c.s)-c.s.carry) end
            end,function(closest,kind,pos,value,source)
                if ctx.onCollect then ctx.onCollect(closest,kind,pos,value,source) end
                if closest.p then carryVisual(closest.p,closest.s); fx:FireClient(closest.p,"pickup",kind,pos,value)
                else closest.bot.model:SetAttribute("OrbRushCarry",closest.s.carry) end
                local thisRound=round
                schedule(.8,function()
                    local latest=ctx.snapshot()
                    if Match.isActive(latest.phase,clock(),latest.endsAt) and latest.round==thisRound and #orbFolder:GetChildren()<supplyLimit() then spawnOrb() end
                end)
            end)
            ctx.setClaimSerial(claimSerial)
            -- Bots only initiate a relay when the receiver is meaningfully closer to the bank.
            if ModeRegistry.get(mode).runnerRelay then
                table.sort(contenders,function(a,b) return a.slot<b.slot end)
                for _,c in ipairs(contenders) do if c.bot and c.s.carry>0 then ctx.relayBot(c.id,t) end end
            end
            for _,c in ipairs(contenders) do
                if c.s.carry>0 then
                    local primary=ModeRegistry.get(mode).primaryBank(vaultPos,Arena.Bank)
                    local relayOpen=ModeRegistry.get(mode).relayVault and relayPos~=nil and t<relayUntil
                    local distance=planar(c.pos-primary).Magnitude
                    local relayDistance=relayOpen and planar(c.pos-relayPos).Magnitude or nil
                    local target=Arcade.bankTarget(mode,c.s.carry,Match.remaining(t,endsAt),distance,c.pos.Y-primary.Y,relayDistance,relayOpen,Rules.capacity(c.s))
                    if target then deposit(c.id,c.s,c.pos,c.p,c.bot,target=="primary" and primary or relayPos,target) end
                end
            end
        end
end
    return self
end
function Simulation.start(ctx)
    local loop=Simulation.new(ctx)
    Run.Heartbeat:Connect(function() loop.mechanics(ctx.clock()) end)
    task.spawn(function()
        local last=ctx.clock()
        while true do
            task.wait(.1)
            local t=ctx.clock(); local dt=math.clamp(t-last,.05,.2); last=t
            loop.score(t,dt)
        end
    end)
    return loop
end
return Simulation
