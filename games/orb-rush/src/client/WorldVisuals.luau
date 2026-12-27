-- All world visual effects and remote cues live here. No scoring authority.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Tween=game:GetService("TweenService")
local Tags=game:GetService("CollectionService")
local Rules=require(RS.Shared.Rules)
local HotBank=require(RS.Shared.HotBank)
local Rush=require(RS.Shared.RushRules)
local Clarity=require(RS.Shared.ClarityPlan)
local podiumCenter=Vector3.new(table.unpack(Clarity.podium))
local Career=require(RS.Shared.Career)
local Pool=require(script.Parent.EffectPool)
local Visual={}
function Visual.create(ctx)
    local player,world,orbs,bots=ctx.player,ctx.world,ctx.orbs,ctx.bots
    local fxEvent,getState,flash,play,cue=ctx.fxEvent,ctx.getState,ctx.flash,ctx.play,ctx.cue
    local cameraFX,bank=ctx.cameraFX,ctx.bank
    local white,cyan,gold,purple,colors=ctx.white,ctx.cyan,ctx.gold,ctx.purple,ctx.colors
local localFX=Instance.new("Folder"); localFX.Name="Local Orb Rush Effects"; localFX.Parent=workspace
local transient=Pool.new(localFX,96)
local persistent=Pool.new(localFX,160)
local signatureFX=require(script.Parent.SignatureFX).create(localFX)
local effectRound,effectPhase=nil,nil
local finaleGrade=nil
local finaleMix=0
localFX.Destroying:Connect(function() if finaleGrade then finaleGrade:Destroy(); finaleGrade=nil end end)
local orbArt=require(script.Parent.OrbArt).create(localFX)
local groundShadows=require(script.Parent.GroundShadows).create(localFX)
local holograms=require(script.Parent.WorldHolograms).create(localFX)
local flying={}
local deposits={}
local visuals={}
local decorations={}
local eventMarker=nil
local relayMarker=nil
local hotGlow=nil
local wasHot=false
local hotRound=nil
local trialMarker=nil
local activityMarker=nil
local chargeMarker=nil
local pickupChain=0
local lastPickupAt=0
local lastRailCue=-math.huge
local railAssist=nil
local railInterrupted=-math.huge
local ambient={}
local ambientRefresh=0
local budget={avatarDistance=105,orbDistance=75,particles=1,auraCount=4}
local activeModels={}
local nextModelsAt=0
local function effectPart(name,kind,size,pos)
    local p=Instance.new("Part"); p.Name=name; p.Shape=Enum.PartType.Ball; p.Size=Vector3.new(size,size,size); p.Material=Enum.Material.Neon
    p.Color=colors[kind] or gold; p.Position=pos; p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false; p.Parent=localFX
    return p
end
local function burst(pos,color,count,distance)
    local snapshot=getState()
    local scale=budget.particles
    if snapshot and snapshot.profile and snapshot.profile.settings and not snapshot.profile.settings.motion then scale=math.min(scale,.30) end
    count=math.max(1,math.floor(count*scale+.5))
    for i=1,count do
        local angle=i*math.pi*2/count
        local spark=transient:acquire("Energy spark",color,.32,pos); if not spark then break end
        local delta=Vector3.new(math.cos(angle)*distance,1.5+(i%3),math.sin(angle)*distance)
        local t=Tween:Create(spark,TweenInfo.new(.48,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Position=pos+delta,Transparency=1,Size=Vector3.new(.08,.08,.08)})
        t.Completed:Once(function() transient:release(spark) end); t:Play()
    end
end
local function ring(pos,color,size)
    local p=transient:acquire("Pulse",color,1,pos); if not p then return end; p.Shape=Enum.PartType.Cylinder
    p.CFrame=CFrame.new(pos.X,math.max(.55,pos.Y-2.45),pos.Z)*CFrame.Angles(0,0,math.pi/2)
    p.Color=color; p.Size=Vector3.new(.15,2,2); p.Transparency=.42
    local tween=Tween:Create(p,TweenInfo.new(.55,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=Vector3.new(.12,size,size),Transparency=1})
    tween.Completed:Once(function() transient:release(p) end); tween:Play()
end
local function depositSignature(pos,amount,style,motion,worldOnly)
    local item=Career.item("deposit",style) or Career.item("deposit","pulse")
    local tint=Color3.fromRGB(table.unpack(item.rgb))
    local full=amount>=Rules.Capacity
    local size=full and 24 or 15
    ring(pos,tint,worldOnly and size*.72 or size)
    if not motion then return end
    if style=="shockwave" then
        ring(pos+Vector3.new(0,.3,0),cyan,size*.65)
    elseif style=="prism" then
        for i=1,3 do burst(pos,Color3.fromHSV(i/3,.65,1),worldOnly and 3 or 6,full and 6 or 4) end
    elseif style=="firework" then
        burst(pos+Vector3.new(0,2,0),tint,worldOnly and 5 or 12,full and 7 or 4)
        burst(pos+Vector3.new(0,.8,0),gold,5,4)
    elseif style=="plasma" then
        ring(pos+Vector3.new(0,.3,0),cyan,size*.78); ring(pos+Vector3.new(0,.7,0),purple,size*.48)
        burst(pos+Vector3.new(0,1.2,0),tint,worldOnly and 5 or 12,full and 8 or 5)
    elseif style=="crown" then
        ring(pos+Vector3.new(0,.8,0),gold,size*.7)
        burst(pos+Vector3.new(0,.8,0),tint,worldOnly and 5 or 10,4)
    end
end
fxEvent.OnClientEvent:Connect(function(kind,a,b,c,d,e,f,g)
    local state=getState()
    local motion=not state or not state.profile or not state.profile.settings or state.profile.settings.motion
    local stamp=workspace:GetServerTimeNow()
    if kind=="pickup" then
        local part=transient:acquire("Magnetic pickup",colors[a] or gold,1.25,b)
        if part then table.insert(flying,{part=part,start=b,t=workspace:GetServerTimeNow()}) end
        local t=workspace:GetServerTimeNow()
        pickupChain=t-lastPickupAt<=2.5 and pickupChain+1 or 1; lastPickupAt=t
        flash("+"..c.." ORB"..(pickupChain>=3 and ("  •  "..pickupChain.." chain") or ""),colors[a],a=="purple" and 2 or 1); play(a=="purple" and "rare" or "pickup",a=="purple" and 1 or (a=="gold" and 1.14 or math.min(1.3,1+pickupChain*.04)))
        if a=="purple" then signatureFX.rare(b,stamp,budget.particles,motion) end
    elseif kind=="bank" then
        pickupChain=0
        local raw=type(g)=="number" and g or a
        local full=raw==(type(e)=="number" and e or (state and state.capacity or Rules.Capacity))
        flash(f==true and ("HOT BANK x1.5  •  +"..a) or ("+"..a.." BANKED!"..(full and " • FULL HAUL" or "")),f==true and Color3.fromRGB(255,151,64) or gold,3)
        local pitches={pulse=1,shockwave=.83,prism=1.19,firework=1.35,crown=.95}
        if d and d~="pulse" then play("bank",(pitches[d] or 1)*(full and 1.12 or 1)) else cue("bank",{0,7,12}) end
        local target=(typeof(c)=="Vector3" and c or Vector3.zero)+Vector3.new(0,3.5,0)
        local amount=math.min(10,math.max(2,math.floor(a*budget.particles)))
        for i=1,amount do
            local angle=i*math.pi/4
            local spark=transient:acquire("Bank transfer",gold,.65,b+Vector3.new(math.cos(angle)*2,1,math.sin(angle)*2)); if not spark then break end
            table.insert(deposits,{part=spark,start=spark.Position,target=target,t=workspace:GetServerTimeNow(),duration=.36+i*.025,angle=angle})
        end
        signatureFX.bank(target,a,stamp,budget.particles,motion)
        depositSignature(target,a,d or "pulse",motion,false); bank.TextColor3=white
        local pillar=transient:acquire("Deposit energy column",gold,.6,target)
        if pillar then
            pillar.Shape=Enum.PartType.Cylinder; pillar.CFrame=CFrame.new(target)*CFrame.Angles(0,0,math.pi/2); pillar.Size=Vector3.new(1,.8,.8); pillar.Transparency=.28
            local tween=Tween:Create(pillar,TweenInfo.new(.48,Enum.EasingStyle.Quad),{Size=Vector3.new(12,.25,.25),Transparency=1})
            tween.Completed:Once(function() transient:release(pillar) end); tween:Play()
        end
        task.delay(.18,function() if bank.Parent then bank.TextColor3=gold end end)
    elseif kind=="bankWorld" then
        local char=player.Character; local root=char and char:FindFirstChild("HumanoidRootPart")
        if state and state.inMatch and d~=player.UserId and root and (root.Position-a).Magnitude<55 then
            signatureFX.bank(a+Vector3.new(0,3.5,0),b,stamp,budget.particles*.35,motion)
            depositSignature(a+Vector3.new(0,3.5,0),b,c or "pulse",motion,true)
        end
    elseif kind=="practiceBoost" then
        local char=player.Character; local root=char and char:FindFirstChild("HumanoidRootPart")
        if state and not state.inMatch and not state.queued and (state.tutorial==1 or state.tutorial==2) and root and typeof(b)=="Vector3" and type(c)=="number" and stamp>=c-.05 and stamp-c<.5 and (root.Position-a).Magnitude<14 then
            root.AssemblyLinearVelocity=b
        end
        play("dash",1); ring(a,cyan,8)
    elseif kind=="dash" or kind=="speed" or kind=="jump" then
        if kind=="dash" or kind=="jump" then railAssist=nil; railInterrupted=stamp end
        if (kind=="jump" or kind=="speed") and state and state.playing and typeof(b)=="Vector3" and type(c)=="number" and stamp>=c-.05 and stamp-c<.50 then
            local char=player.Character; local root=char and char:FindFirstChild("HumanoidRootPart")
            if root and (root.Position-a).Magnitude<14 then root.AssemblyLinearVelocity=b end
        end
        if kind=="dash" and typeof(b)=="Vector3" and b.Magnitude>.1 then
            local now=workspace:GetServerTimeNow()
            local started=type(c)=="number" and c or now
            cameraFX.anticipateUntil=0
            cameraFX.dashUntil=math.max(now,started+Rules.DashDuration)
            signatureFX.dash(a,b,stamp,budget.particles,motion)
            local char=player.Character; local root=char and char:FindFirstChild("HumanoidRootPart")
            -- Mirror only a fresh, server-authorized impulse on the network owner.
            if root and now>=started-.05 and now-started<Rules.DashDuration*.7 and state and (state.playing or (not state.inMatch and state.tutorial==2)) then
                root.AssemblyLinearVelocity=Vector3.new(b.X*Rules.DashSpeed,root.AssemblyLinearVelocity.Y,b.Z*Rules.DashSpeed)
            end
        end
        play("dash",kind=="jump" and 1.3 or 1)
        ring(a,kind=="jump" and purple or cyan,10)
        burst(a,kind=="jump" and purple or cyan,6,4)
    elseif kind=="capacity" then flash("ORB +"..a.." • only "..b.." capacity left",gold,0)
    elseif kind=="carryUpgrade" then flash("CARRY CAPACITY "..tostring(b).." • THIS ROUND",Color3.fromRGB(107,255,164),3); cue("bank",{0,7,12})
    elseif kind=="power" then flash(a.." ACQUIRED",cyan,3); ring(b,cyan,9); cue("bank",{0,7,12})
    elseif kind=="launchRing" then
        local char=player.Character; local root=char and char:FindFirstChild("HumanoidRootPart")
        if state and state.playing and root and typeof(b)=="Vector3" and type(c)=="number" and stamp>=c-.05 and stamp-c<.22 and (root.Position-a).Magnitude<10 then
            root.AssemblyLinearVelocity=b
        end
        flash("LAUNCH RING",cyan,2); ring(a,cyan,9); play("dash",1.35)
        if motion then burst(a,cyan,8,5) end
    elseif kind=="teamPass" then
        flash((b and "PASSED +" or "RECEIVED +")..a.." • TEAM RELAY",cyan,3)
        if typeof(c)=="Vector3" and typeof(d)=="Vector3" then
            local spark=transient:acquire("Team relay",cyan,.8,c)
            if spark then
                local tween=Tween:Create(spark,TweenInfo.new(.22,Enum.EasingStyle.Quad),{Position=d,Transparency=1})
                tween.Completed:Once(function() transient:release(spark) end); tween:Play()
            end
            ring(d,cyan,7)
        end
        play("bank",1.24)
    elseif kind=="finalRush" then
        if state and state.playing then flash(a.." • FINAL RUSH",typeof(b)=="Color3" and b or gold,4); cue("event",{0,7,12}) end
    elseif kind=="powerJump" then
        local char=player.Character; local root=char and char:FindFirstChild("HumanoidRootPart")
        if state and state.playing and root and type(b)=="number" and stamp>=b-.05 and stamp-b<.22 and (root.Position-a).Magnitude<10 then
            local velocity=root.AssemblyLinearVelocity; root.AssemblyLinearVelocity=Vector3.new(velocity.X,48,velocity.Z)
        end
        flash("DOUBLE JUMP",purple,2); ring(a,purple,8); play("dash",1.2)
    elseif kind=="teamGoal" then flash("TEAM GOAL COMPLETE • MAGNET!",gold,3); ring(a,gold,15); cue("bank",{0,4,7,12})
    elseif kind=="coopGoal" then flash("SHARED VAULT FILLED!",gold,3); ring(a,gold,18); cue("bank",{0,4,7,12})
    elseif kind=="layoutUnavailable" then flash("Arena placement retry • still queued",gold,4)
    elseif kind=="duo" then
        -- Results hide notices, so wait for them to close.
        task.spawn(function()
            local waited=os.clock()
            repeat task.wait(1.2); local latest=getState() until not latest or latest.phase~="RESULTS" or os.clock()-waited>20
            flash("DUO COMET UNLOCKED • Equip it in Locker",cyan,4,4)
        end)
    elseif kind=="satOut" then
        -- Sent as results open, where notices are hidden: show it once they close.
        task.spawn(function()
            local waited=os.clock()
            while os.clock()-waited<20 do
                local latest=getState()
                if not latest or latest.phase~="RESULTS" then break end
                task.wait(.25)
            end
            flash("Idle last round • tap PLAY to rejoin",gold,4)
        end)
    elseif kind=="railEnd" then railAssist=nil; railInterrupted=math.max(railInterrupted,type(b)=="number" and b or stamp)
    elseif kind=="rail" then
        local char=player.Character; local root=char and char:FindFirstChild("HumanoidRootPart")
        if state and state.playing and root and typeof(c)=="Vector3" and type(d)=="number" and stamp>=d-.05 and stamp-d<.30 and d>railInterrupted and (root.Position-b).Magnitude<18 then
            local hum=char:FindFirstChildOfClass("Humanoid")
            if root.AssemblyLinearVelocity.Y>12 then railAssist=nil; return end
            if hum then hum.WalkSpeed=Rush.RailSpeed end
            root.AssemblyLinearVelocity=Vector3.new(c.X*Rush.RailSpeed,root.AssemblyLinearVelocity.Y,c.Z*Rush.RailSpeed)
            if typeof(e)=="Vector3" and typeof(f)=="Vector3" and type(g)=="number" then
                railAssist={root=root,direction=c,center=e,axis=f,half=g,untilAt=d+.30,round=state.round}
            end
        end
        if stamp-lastRailCue>=1.8 then lastRailCue=stamp; flash(a and "SHORTCUT BOOST" or "GRIND RAIL",cyan,1) end
    elseif kind=="lost" then pickupChain=0; flash("-"..a.." unbanked • "..b,Color3.fromRGB(255,115,125),3)
    elseif kind=="eventPreview" then
        if state and state.playing then flash(a.." INCOMING",purple,2); play("event",.85) end
    elseif kind=="event" then
        if state and state.playing then flash(a,purple,2); cue("event",{0,3,7,12}); ring(b,purple,24) end
    elseif kind=="practice" then
        if a==1 then flash("+1 carried • speed pad next",cyan); cue("bank",{0,4,7})
        elseif a==2 then flash("BOOST! • now bank your orb",cyan)
        elseif a==3 then flash("+1 BANKED • join when ready",gold); play("bank",1.2); if typeof(b)=="Vector3" then ring(b,gold,9) end end
    elseif kind=="relay" then
        if state and state.playing then flash(c or "RELAY OPEN",gold); cue("event",{0,7,12}); ring(a,gold,16) end
    elseif kind=="vaultMove" then
        if state and state.playing then flash("VAULT MOVING • follow gold",gold,3); cue("event",{0,7,12}); ring(a,gold,20) end
    elseif kind=="chargeOpen" then
        if state and state.playing then flash("DASH RECHARGE OPEN",cyan); cue("event",{0,5,12}); ring(a,cyan,12) end
    elseif kind=="recharged" then flash("DASH RECHARGED",cyan,2); burst(a,cyan,8,4); cue("bank",{0,12})
    elseif kind=="activityStart" then flash(a.." • GO!",cyan); cue("event",{0,7,12})
    elseif kind=="activityStep" then flash(a.."/"..b.." targets",cyan); play("pickup",1+a*.05)
    elseif kind=="activityTimeout" then flash(a.." • time up",gold); play("finish",.75)
    elseif kind=="activityFinish" then flash(string.format("FINISH %.2fs • best %.2fs",a,b),gold); cue("finish",{0,4,7,12})
    elseif kind=="trialStep" then flash(a==1 and "TIME TRIAL START!" or ("Checkpoint "..a.."/"..b),cyan); play("pickup",1.2)
    elseif kind=="trialFinish" then flash(string.format("FINISH %.2fs • best %.2fs",a,b),gold); cue("finish",{0,4,7,12})
    elseif kind=="finish" then
        if not state or not state.wasParticipant then return end
        pickupChain=0
        local localWon=d==true
        flash("ROUND COMPLETE",gold); cue("finish",localWon and {0,4,7,12} or {0,-3,-7})
        if not b then return end
        local center=(podiumCenter+Vector3.new(0,5,0))
        -- Shared cosmetic celebration; personal victory sound stays separate.
        signatureFX.victory(center,stamp,budget.particles,motion)
        ring(podiumCenter,gold,28)
        if not motion then return end
        local thisRound=state.round
        local function later(seconds,fn)
            task.delay(seconds,function() local latest=getState(); if latest and latest.round==thisRound and latest.phase=="RESULTS" then fn() end end)
        end
        if c=="rings" then
            for i=1,3 do later(i*.18,function() ring(podiumCenter,i%2==0 and cyan or gold,18+i*8) end) end
        elseif c=="comet" then
            for i=1,5 do later(i*.12,function() burst(center+Vector3.new((i-3)*4,4+i,0),purple,8,5) end) end
        elseif c=="prism" then
            for i=1,6 do later(i*.10,function() burst(center,Color3.fromHSV(i/6,.7,1),7,8+i) end) end
        elseif c=="fireworks" then
            for i=1,5 do later(i*.15,function() local a=i*math.pi*2/5; burst(center+Vector3.new(math.cos(a)*8,5+i%3,math.sin(a)*8),Color3.fromHSV(i/5,.65,1),10,6) end) end
        elseif c=="crown" then
            for i=1,5 do later(i*.12,function() ring(center+Vector3.new(0,i*.7,0),i%2==0 and gold or cyan,18-i*2); burst(center+Vector3.new(0,i*.7,0),gold,6,4) end) end
        elseif c=="galaxy" then
            for i=1,5 do later(i*.13,function() local angle=i*math.pi*2/5; ring(center,i%2==0 and cyan or purple,10+i*4); burst(center+Vector3.new(math.cos(angle)*6,2+i*.8,math.sin(angle)*6),i%2==0 and cyan or purple,8,5+i) end) end
        elseif c=="supernova" then
            for i=1,4 do later(i*.15,function() ring(center,gold,10+i*8); burst(center+Vector3.new(0,i*2,0),i%2==0 and purple or gold,12,5+i*2) end) end
        end
        for i=1,12 do
            local pos=(podiumCenter+Vector3.new(0,5,0)); local spark=transient:acquire("Celebration",i%2==0 and gold or cyan,.5,pos); if not spark then break end
            local angle=i*math.pi/6
            local animation=Tween:Create(spark,TweenInfo.new(1.1,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Position=pos+Vector3.new(math.cos(angle)*12,5+i%4,math.sin(angle)*12),Transparency=1})
            animation.Completed:Once(function() transient:release(spark) end); animation:Play()
        end
    end
end)
local function clearDecoration(model)
    local d=decorations[model]
    if d then
        for _,obj in ipairs(d.parts) do obj:Destroy() end
        for _,obj in ipairs(d.auraParts or {}) do persistent:release(obj) end
        for _,obj in ipairs(d.armor or {}) do obj:Destroy() end
        decorations[model]=nil
    end
end
local function decorate(model,root,amount,t,state)
    local trailId=model:GetAttribute("OrbRushTrail") or "classic"
    local titleId=model:GetAttribute("OrbRushTitle") or "rookie"
    local level=model:GetAttribute("OrbRushLevel") or 1
    local item=Career.item("trail",trailId) or Career.Trails[1]
    local color=Color3.fromRGB(table.unpack(item.rgb))
    local motion=not state or not state.profile or not state.profile.settings or state.profile.settings.motion
    if item.style=="prism" then color=Color3.fromHSV(motion and (t*.12)%1 or .72,.65,1) end
    local d=decorations[model]
    if d and d.root~=root then clearDecoration(model); d=nil end
    if not d then
        local a=Instance.new("Attachment"); a.Name="Local Orb Trail A"; a.Position=Vector3.new(-.6,-.65,.6); a.Parent=root
        local b=Instance.new("Attachment"); b.Name="Local Orb Trail B"; b.Position=Vector3.new(.6,-.65,.6); b.Parent=root
        local trail=Instance.new("Trail"); trail.Name="OrbRush local trail"; trail.Attachment0=a; trail.Attachment1=b; trail.Lifetime=.28; trail.MinLength=.1
        trail.LightEmission=.9; trail.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.22),NumberSequenceKeypoint.new(1,1)}); trail.WidthScale=NumberSequence.new(1,0); trail.Enabled=false; trail.Parent=root
        local tag=Instance.new("BillboardGui"); tag.Name="Local Career Title"; tag.Size=UDim2.fromOffset(158,22); tag.StudsOffset=Vector3.new(0,4.2,0); tag.MaxDistance=42; tag.AlwaysOnTop=false; tag.Parent=root
        local label=Instance.new("TextLabel"); label.Size=UDim2.fromScale(1,1); label.BackgroundTransparency=1; label.Font=Enum.Font.GothamBold; label.TextSize=12; label.TextStrokeTransparency=.35; label.TextTruncate=Enum.TextTruncate.AtEnd; label.Parent=tag
        local outline=Instance.new("Highlight"); outline.Name="Team outline"; outline.Adornee=model; outline.DepthMode=Enum.HighlightDepthMode.Occluded; outline.FillTransparency=.96; outline.OutlineTransparency=.30; outline.Enabled=false; outline.Parent=model
        d={root=root,parts={a,b,trail,tag,outline},trail=trail,tag=tag,label=label,outline=outline,auraParts={},armor={}}; decorations[model]=d
    end
    if d.lastColor~=color then d.trail.Color=item.rgb2 and ColorSequence.new(color,Color3.fromRGB(table.unpack(item.rgb2))) or ColorSequence.new(color); d.lastColor=color end
    d.trail.Enabled=budget.auraCount>0 and amount>0 and root.AssemblyLinearVelocity.Magnitude>5
    local title=Career.item("title",titleId)
    local team=model:GetAttribute("OrbRushTeam")
    local teamVisible=state and state.inMatch and (team=="cyan" or team=="gold")
    d.label.Text=teamVisible and (team=="cyan" and "CYAN TEAM" or "GOLD TEAM") or ("Lv "..level.."  •  "..(title and title.name or "Rookie"))
    d.label.TextColor3=teamVisible and (team=="cyan" and cyan or gold) or color
    d.tag.Enabled=not model:GetAttribute("OrbRushPersonality") and (teamVisible==true or (state~=nil and not state.playing and model:GetAttribute("OrbRushLevel")~=nil))
    d.outline.Enabled=teamVisible==true and model:GetAttribute("OrbRushLocalProxy")~=true
    if teamVisible then d.outline.OutlineColor=team=="cyan" and cyan or gold; d.outline.FillColor=d.outline.OutlineColor end
    -- Local-only fitted cosmetic armor plates. No welds, hitbox changes,
    -- collidable geometry, team outline replacement or server physics.
    local outfit=Career.item("outfit",model:GetAttribute("OrbRushOutfit") or "original")
    local torso=model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
    local head=model:FindFirstChild("Head")
    local showKit=outfit and outfit.style=="armor" and torso and torso:IsA("BasePart") and head and head:IsA("BasePart") and not model:GetAttribute("OrbRushPersonality")
    if showKit then
        local tint=Color3.fromRGB(table.unpack(outfit.rgb))
        if #d.armor==0 then
            for i=1,5 do
                local plate=Instance.new("Part"); plate.Name="Orb Rush cosmetic armor"; plate.Anchored=true; plate.CanCollide=false; plate.CanTouch=false; plate.CanQuery=false; plate.Massless=true; plate.CastShadow=false
                plate.Material=(i==2 or i==5) and Enum.Material.Neon or Enum.Material.Metal
                plate.Parent=workspace.CurrentCamera or workspace; table.insert(d.armor,plate)
            end
        end
        local size=torso.Size
        local body=Color3.fromRGB(28,38,53):Lerp(tint,.24)
        local function fit(i,cf,sz,col,material)
            local plate=d.armor[i]; plate.Size=sz; plate.CFrame=cf; plate.Color=col; plate.Material=material or Enum.Material.Metal
        end
        fit(1,torso.CFrame*CFrame.new(0,size.Y*.10,-size.Z*.52),Vector3.new(size.X*.68,size.Y*.57,.09),body)
        fit(2,torso.CFrame*CFrame.new(0,size.Y*.10,-size.Z*.58),Vector3.new(size.X*.30,size.Y*.11,.055),tint,Enum.Material.Neon)
        for j,side in ipairs({-1,1}) do fit(j+2,torso.CFrame*CFrame.new(side*size.X*.42,size.Y*.34,0),Vector3.new(size.X*.16,size.Y*.22,size.Z*.77),tint) end
        fit(5,head.CFrame*CFrame.new(0,head.Size.Y*.12,-head.Size.Z*.53),Vector3.new(head.Size.X*.68,head.Size.Y*.17,.055),tint,Enum.Material.Neon)
    else
        for _,plate in ipairs(d.armor) do plate:Destroy() end; table.clear(d.armor)
    end
    local auraId=model:GetAttribute("OrbRushAura") or "none"
    local aura=Career.item("aura",auraId)
    local camera=workspace.CurrentCamera
    local showAura=aura and aura.rgb and camera and (root.Position-camera.CFrame.Position).Magnitude<65
    local count=showAura and budget.auraCount or 0
    while #d.auraParts>count do persistent:release(table.remove(d.auraParts)) end
    while #d.auraParts<count do
        local p=persistent:acquire("Wearable aura",cyan,.30,root.Position); if not p then break end
        table.insert(d.auraParts,p)
    end
    if showAura then
        for i,spark in ipairs(d.auraParts) do
            local angle=t*(aura.style=="pulse" and 1.5 or 2.2)+i*math.pi/2
            local radius=aura.style=="pulse" and (1.5+math.sin(t*3)*.3) or 1.3
            spark.Position=root.Position+Vector3.new(math.cos(angle)*radius,aura.style=="halo" and 3 or 2.2+math.sin(angle*2)*.4,math.sin(angle)*radius)
            spark.Color=aura.style=="spectrum" and Color3.fromHSV((t*.14+i*.22)%1,.65,1) or Color3.fromRGB(table.unpack(aura.rgb))
            spark.Transparency=.20
        end
    end
    return color,item.style,item.rgb2
end
local function visualFor(model)
    local v=visuals[model]
    if not v then v={}; visuals[model]=v end
    local amount=model:GetAttribute("OrbRushCarry") or 0
    local count=math.clamp(math.ceil(amount/3),0,4)
    while #v>count do persistent:release(table.remove(v)) end
    while #v<count do
        local p=persistent:acquire("Carried orb",amount>=10 and gold or cyan,.68,Vector3.zero); if not p then break end
        table.insert(v,p)
    end
    return v,amount
end
    local self={}
    function self.update(state,t,root,motion,quality)
    if quality then budget=quality end
    -- Brief, bounded local assist while the authoritative route is active.
    -- Never continue after leaving its footprint or changing rounds.
    if railAssist then
        local a=railAssist; local delta=root and root.Position-a.center
        local cross=Vector3.new(a.axis.Z,0,-a.axis.X)
        if not state or not state.playing or state.round~=a.round or root~=a.root or t>=a.untilAt or not delta or math.abs(delta:Dot(a.axis))>a.half+1 or math.abs(delta:Dot(cross))>2.5 or Rush.railExit(delta:Dot(a.axis),a.direction:Dot(a.axis),a.half,delta:Dot(cross),delta.Y,root.AssemblyLinearVelocity.Y,t,a.untilAt,false) then railAssist=nil
        else
            local hum=root.Parent:FindFirstChildOfClass("Humanoid")
            if hum then hum.WalkSpeed=Rush.RailSpeed end
            local along,across=Rush.railVelocity(a.direction:Dot(a.axis),delta:Dot(cross))
            root.AssemblyLinearVelocity=a.axis*along+cross*across+Vector3.new(0,root.AssemblyLinearVelocity.Y,0)
        end
    end
    -- A modest client-only color lift, never fog, strobe, or reduced visibility.
    -- Perimeter signals remain readable even on low-graphics clients.
    local finale=state and state.playing and state.finalRush and state.identity and state.identity.color
    local low=state and state.profile and state.profile.settings and state.profile.settings.lowGraphics
    if finale and not low then
        if not finaleGrade then
            finaleGrade=Instance.new("ColorCorrectionEffect"); finaleGrade.Name="Orb Rush Final Rush Grade"; finaleGrade.Parent=game:GetService("Lighting")
        end
        finaleMix=motion and math.min(1,finaleMix+.10) or 1
        finaleGrade.TintColor=Color3.new(1,1,1):Lerp(Color3.fromRGB(table.unpack(state.identity.color)),.08*finaleMix)
        finaleGrade.Brightness=.035*finaleMix; finaleGrade.Contrast=.018*finaleMix; finaleGrade.Saturation=.06*finaleMix
    elseif finaleGrade then
        finaleGrade:Destroy(); finaleGrade=nil; finaleMix=0
    end
    if state then
        if effectRound~=nil and (state.round~=effectRound or (state.phase~=effectPhase and (state.phase=="WAITING" or state.phase=="INTERMISSION"))) then signatureFX.clear() end
        effectRound=state.round; effectPhase=state.phase
    end
    signatureFX.update(t,motion)
    local camera=workspace.CurrentCamera
    local focus=camera and camera.CFrame.Position or (root and root.Position)
    if t>=ambientRefresh then
        ambientRefresh=t+1
        local found={}
        for _,part in ipairs(Tags:GetTagged("OrbRushAmbientLight")) do
            if part:IsA("BasePart") and part:IsDescendantOf(world) then found[part]=ambient[part] or part.Transparency end
        end
        ambient=found
    end
    for part,base in pairs(ambient) do
        if part.Parent then
            part.LocalTransparencyModifier=motion and focus and (part.Position-focus).Magnitude<budget.orbDistance and (.10+.08*math.sin(t*1.8+part.Position.X*.07+part.Position.Z*.05)) or 0
        end
    end
    for i=#flying,1,-1 do
        local e=flying[i]; local a=math.clamp((t-e.t)/.22,0,1)
        if not root or a>=1 then transient:release(e.part); table.remove(flying,i)
        else e.part.Position=e.start:Lerp(root.Position,a*a) end
    end
    for i=#deposits,1,-1 do
        local e=deposits[i]; local u=math.clamp((t-e.t)/e.duration,0,1)
        if u>=1 then transient:release(e.part); table.remove(deposits,i) else
            local arc=motion and math.sin(u*math.pi) or 0
            e.part.Position=e.start:Lerp(e.target,u*u)+Vector3.new(math.cos(e.angle+u*4)*arc*1.8,arc*4,math.sin(e.angle+u*4)*arc*1.8)
            local size=.65*(1-u)+.12; e.part.Size=Vector3.new(size,size,size)
            e.part.Transparency=u*.7
        end
    end
    local remaining=state and state.playing and state.endsAt and state.endsAt-t or 0
    local hot=HotBank.status(remaining)
    if not state or not state.playing or hotRound~=state.round then
        wasHot=false; hotRound=state and state.round
    end
    if hot~=wasHot and state and state.playing then
        cue("event",hot and {0,7,12} or {7,0})
        wasHot=hot
    end
    if hot then
        if not hotGlow then
            hotGlow=effectPart("Hot bank glow","gold",1,Vector3.zero)
            hotGlow.Shape=Enum.PartType.Cylinder; hotGlow.Color=Color3.fromRGB(255,147,54)
            local light=Instance.new("PointLight"); light.Name="Hot bank light"; light.Color=hotGlow.Color; light.Range=13; light.Parent=hotGlow
        end
        local pos=state.vaultPos or Vector3.zero
        local pulse=(motion and not low) and (.5+.5*math.sin(t*5)) or .5
        hotGlow.Size=Vector3.new(.10,18+.6*pulse,18+.6*pulse)
        hotGlow.CFrame=CFrame.new(pos+Vector3.new(0,.52,0))*CFrame.Angles(0,0,math.pi/2)
        hotGlow.Transparency=.72-.12*pulse
        local light=hotGlow:FindFirstChildOfClass("PointLight")
        light.Enabled=not low; light.Brightness=.5+.6*pulse
    elseif hotGlow then hotGlow:Destroy(); hotGlow=nil end
    orbArt.update(orbs,focus,t,budget,motion,state and state.playing and math.max(0,Rules.capacity(state)-state.carry) or nil)
    groundShadows.update(focus,t)
    holograms.update(state,root,t,motion)
    if t>=nextModelsAt then
        nextModelsAt=t+.35; table.clear(activeModels)
        for _,p in ipairs(Players:GetPlayers()) do if p.Character then activeModels[p.Character]=true end end
        for _,b in ipairs(bots:GetChildren()) do activeModels[b]=true end
    end
    local active={}
    for model in pairs(activeModels) do
        local r=model.Parent and model:FindFirstChild("HumanoidRootPart")
        if r and (model==player.Character or (focus and (r.Position-focus).Magnitude<budget.avatarDistance)) then
            active[model]=true
            local v,amount=visualFor(model)
            local color,style,second=decorate(model,r,amount,t,state)
            second=second and Color3.fromRGB(table.unpack(second))
            for i,orb in ipairs(v) do
                local a=(motion and t*2.4 or 0)+i*math.pi*2/math.max(1,#v)
                local bob=motion and math.sin(t*3+i)*.35 or 0
                if style=="comet" then
                    orb.Position=r.CFrame:PointToWorldSpace(Vector3.new(math.sin(a)*1.1,.65+bob,2.2+(i-1)*.85))
                else
                    -- A halo above the head, so carried load never reads as floor orbs.
                    orb.Position=r.Position+Vector3.new(math.cos(a)*1.25,3.7+bob*.4,math.sin(a)*1.25)
                end
                -- A full load turns the halo gold: that runner has to bank.
                orb.Color=amount>=Rules.Capacity and gold or (style=="prism" and Color3.fromHSV(((motion and t*.12 or 0)+i*.15)%1,.65,1) or second and i%2==0 and second or color)
            end
        end
    end
    for model,v in pairs(visuals) do
        if not active[model] then for _,p in ipairs(v) do persistent:release(p) end; visuals[model]=nil; clearDecoration(model) end
    end
    for model in pairs(decorations) do if not active[model] then clearDecoration(model) end end
    local practiceFolder=world:FindFirstChild("Orb Rush Lobby")
    local training=practiceFolder and practiceFolder:FindFirstChild("Training")
    local practiceOrb=training and training:FindFirstChild("Practice collectible")
    if practiceOrb and state then
        local hidden=state.tutorial>=1 or state.inMatch
        practiceOrb.LocalTransparencyModifier=hidden and 1 or 0
        for _,obj in ipairs(practiceOrb:GetDescendants()) do
            if obj:IsA("BasePart") then obj.LocalTransparencyModifier=hidden and 1 or 0
            elseif obj:IsA("BillboardGui") then obj.Enabled=not hidden end
        end
    end
    local activityTarget=state and not state.inMatch and state.activityTarget and state.activity and t<state.activity.deadline
    if activityTarget then
        if not activityMarker then activityMarker=effectPart("Arcade target","cyan",2,state.activityTarget) end
        activityMarker.Position=state.activityTarget+Vector3.new(0,motion and math.sin(t*5)*.25 or 0,0)
    elseif activityMarker then activityMarker:Destroy(); activityMarker=nil end
    local charge=state and state.playing and state.chargePos and t<state.chargeUntil and not state.chargeUsed
    if charge then
        if not chargeMarker then
            chargeMarker=effectPart("Dash recharge","cyan",1,state.chargePos)
            chargeMarker.Shape=Enum.PartType.Block; chargeMarker.Size=Vector3.new(5,.15,5); chargeMarker.Transparency=.36
            local tag=Instance.new("BillboardGui"); tag.Size=UDim2.fromOffset(130,30); tag.StudsOffset=Vector3.new(0,3.2,0); tag.MaxDistance=26; tag.Parent=chargeMarker
            local l=Instance.new("TextLabel"); l.Name="Charge time"; l.BackgroundTransparency=1; l.Size=UDim2.fromScale(1,1); l.TextColor3=cyan; l.TextStrokeTransparency=.25; l.Font=Enum.Font.GothamBold; l.TextSize=15; l.Parent=tag
        end
        chargeMarker.CFrame=CFrame.new(state.chargePos+Vector3.new(0,.14,0))
        chargeMarker:FindFirstChildOfClass("BillboardGui")["Charge time"].Text="DASH RECHARGE "..math.ceil(state.chargeUntil-t).."s"
    elseif chargeMarker then chargeMarker:Destroy(); chargeMarker=nil end
    local trialTarget=state and state.tutorial>=3 and not state.activityTarget and not state.inMatch and state.trial and typeof(state.trialTarget)=="Vector3" and state.trialTarget
    if trialTarget then
        if not trialMarker then
            trialMarker=effectPart("Next checkpoint","cyan",1,trialTarget)
            trialMarker.Shape=Enum.PartType.Cylinder; trialMarker.Size=Vector3.new(.12,4.5,4.5); trialMarker.Transparency=.45
        end
        trialMarker.CFrame=CFrame.new(trialTarget-Vector3.new(0,2.62,0))*CFrame.Angles(0,0,math.pi/2)
    elseif trialMarker then trialMarker:Destroy(); trialMarker=nil end
    local relay=state and state.playing and state.relayPos and t<state.relayUntil
    if relay then
        if not relayMarker then
            relayMarker=effectPart("Relay vault","gold",1,state.relayPos)
            relayMarker.Shape=Enum.PartType.Cylinder; relayMarker.Size=Vector3.new(.15,12,12); relayMarker.Transparency=.72
            local tag=Instance.new("BillboardGui"); tag.Size=UDim2.fromOffset(130,36); tag.StudsOffset=Vector3.new(0,4,0); tag.MaxDistance=32; tag.Parent=relayMarker
            local title=Instance.new("TextLabel"); title.Name="Relay time"; title.Size=UDim2.fromScale(1,1); title.BackgroundTransparency=1; title.TextColor3=gold; title.TextStrokeTransparency=.3; title.Font=Enum.Font.GothamBlack; title.TextSize=16; title.Parent=tag
        end
        relayMarker.CFrame=CFrame.new(state.relayPos+Vector3.new(0,.12,0))*CFrame.Angles(0,0,math.pi/2)
        local tag=relayMarker:FindFirstChildOfClass("BillboardGui"); if tag then tag["Relay time"].Text="RELAY "..math.ceil(state.relayUntil-t).."s" end
    elseif relayMarker then relayMarker:Destroy(); relayMarker=nil end
    local show=state and state.playing and state.eventPos and t<state.eventUntil
    if show then
        if not eventMarker then
            eventMarker=effectPart("Event beacon","purple",1,state.eventPos+Vector3.new(0,2.5,0))
            eventMarker.Shape=Enum.PartType.Block; eventMarker.Size=Vector3.new(.22,5,.22); eventMarker.Transparency=.67
        end
        eventMarker.Position=state.eventPos+Vector3.new(0,2.5,0)
    elseif eventMarker then eventMarker:Destroy(); eventMarker=nil end
    end
    return self
end
return Visual
