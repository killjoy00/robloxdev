-- Dynamic arena mechanisms. Static detours always remain available.
local RS=game:GetService("ReplicatedStorage")
local Rules=require(RS.Shared.MechanicRules)
local S={}
local gold=Color3.fromRGB(255,205,70)
local cyan=Color3.fromRGB(53,232,255)
local muted=Color3.fromRGB(47,63,81)
function S.build(parent,id,theme,part,sign,legacyShortcuts)
    local cfg=Rules.Config[id]
    local folder=Instance.new("Folder"); folder.Name="Dynamic route"; folder.Parent=parent
    local origin=Vector3.new(cfg.x,0,cfg.z)
    local route={config=cfg,folder=folder,origin=origin,active=false,lastElapsed=0,delta=Vector3.zero}
    -- The previous shuttle loses time even before boarding/wait. It is
    -- physically absent in production; only the explicit regression fixture
    -- can exercise the original hardware implementation.
    if cfg.kind=="shuttle" and not legacyShortcuts then
        route.retired=true
        return route
    end
    local function make(name,size,offset,color,material,solid)
        return part(folder,name,size,CFrame.new(origin+offset),color,material,solid)
    end
    route.label=sign(folder,"Dynamic route status",origin+Vector3.new(0,6.6,0),cfg.label,"Ready",theme.accent,165)
    route.label.Parent.MaxDistance=22; route.label.Parent.Size=UDim2.fromOffset(165,46)
    local title=route.label.Parent:FindFirstChildOfClass("TextLabel"); title.TextSize=16; title.Font=Enum.Font.GothamMedium
    route.label.TextSize=11
    if cfg.kind=="shuttle" then
        -- Low carrier travels over a safe floor. Boarding never needs a leap
        -- across a void; fixed ramps and other arena routes remain available.
        local y=id=="sky" and 2.6 or 1.2
        route.sweepHalf=Rules.ShuttleHalfTravel
        route.deck=make("Moving deck",Vector3.new(8,1,7),Vector3.new(-route.sweepHalf,y,0),theme.ground:Lerp(theme.accent,.38),Enum.Material.Metal,true)
        route.deck:SetAttribute("OrbRushMovingDeck",true)
        route.deckTop=y+.5
        route.strip=make("Moving deck energy",Vector3.new(7.5,.08,6.5),Vector3.new(-route.sweepHalf,y+.55,0),theme.accent,Enum.Material.Neon,false)
        route.strip.Transparency=.68
        -- Native deck and strip replication only. Never render a detached
        -- smoothing proxy for a physical boarding surface.
        for _,x in ipairs({-15,15}) do
            make("Shuttle terminal",Vector3.new(3.2,.22,8),Vector3.new(x,.12,0),gold,Enum.Material.Neon,false).Transparency=.48
        end
        make("Track",Vector3.new(32,.06,.45),Vector3.new(0,.04,0),theme.accent,Enum.Material.Neon,false).Transparency=.45
    elseif cfg.kind=="gate" then
        route.gate=make("Timed stone gate",Vector3.new(7,4.8,1.5),Vector3.new(0,2.4,0),theme.ground:Lerp(gold,.25),Enum.Material.Sandstone,true)
        route.gate:SetAttribute("OrbRushDynamicGate",true)
        for _,x in ipairs({-4.2,4.2}) do
            make("Gate frame",Vector3.new(1.4,5.4,2),Vector3.new(x,2.7,0),theme.ground,Enum.Material.Sandstone,true)
        end
        route.status=make("Gate signal",Vector3.new(6.4,.24,.65),Vector3.new(0,5.2,0),gold,Enum.Material.Neon,false)
    else
        route.lane=make("Dynamic lane",Vector3.new(7,.10,21),Vector3.new(0,.05,0),theme.accent,Enum.Material.Neon,false)
        route.lane.Transparency=.68
        for i=1,3 do
            local strip=make("Flow chevron",Vector3.new(5.7,.06,.55),Vector3.new(0,.14,-9+i*4.5),theme.accent,Enum.Material.Neon,false)
            strip.Transparency=.36
        end
        route.status=make("Flow signal",Vector3.new(1.2,.18,.5),Vector3.new(4,.12,0),cyan,Enum.Material.Neon,false)
    end
    route.segments={}
    for i=1,5 do
        local segment=make("Route timer segment",Vector3.new(.75,.24,.36),Vector3.new((i-3)*.92,.20,-.5),theme.accent,Enum.Material.Neon,false)
        table.insert(route.segments,segment)
    end
    if route.gate then
        route.gateTrim=make("Gate luminous lintel",Vector3.new(6.6,.38,.45),Vector3.new(0,4.4,-.82),theme.accent,Enum.Material.Neon,false)
    end
    return route
end
function S.step(route,elapsed,roots,finalRush)
    if not route or route.retired or not route.folder.Parent then return end
    local cfg=route.config
    local open,seconds=Rules.cycle(cfg,elapsed)
    route.active=open
    route.delta=Vector3.zero
    if route.deck then
        local previous=route.deck.Position
        local nextPos=route.origin+Vector3.new(Rules.shuttle(cfg,elapsed),route.deckTop-.5,0)
        route.previous=previous; route.delta=nextPos-previous
        route.deck.Position=nextPos; route.strip.Position=nextPos+Vector3.new(0,.55,0)
        local status,eta=Rules.shuttleStatus(cfg,elapsed)
        route.displayStatus=status; seconds=eta
        route.label.Text=status=="BOARD" and ("BOARD NOW • departs "..eta.."s") or ("SHUTTLE ARRIVES "..eta.."s")
    elseif route.gate then
        local occupied=false
        for _,root in ipairs(roots) do
            local delta=root.Position-route.origin
            if math.abs(delta.X)<5.6 and math.abs(delta.Z)<3.8 and delta.Y<7 then occupied=true; break end
        end
        if finalRush then open=true end
        local hold=not open and occupied
        open=Rules.gateOpen(open,occupied); route.active=open
        route.gate.CanCollide=not open; route.gate.CanQuery=not open
        route.gate.Transparency=open and .78 or .05
        route.status.Color=open and cyan or gold
        route.displayStatus=hold and "SAFE HOLD" or (open and "OPEN" or "CLOSED")
        route.gateTrim.Position=route.origin+Vector3.new(0,open and 5.05 or 4.4,-.82)
        route.gateTrim.Color=open and cyan or gold
        route.label.Text=finalRush and "FINAL RUSH • OPEN" or (hold and "SAFE HOLD • closes when clear" or (open and ("OPEN • "..seconds.."s") or ("CLOSED • "..seconds.."s • use side path")))
    else
        route.displayStatus=open and "ACTIVE" or "CHARGING"
        route.status.Color=open and cyan or muted
        route.lane.Transparency=open and .63 or .90
        route.label.Text=open and ("BOOST ACTIVE • "..seconds.."s") or ("CHARGING • "..seconds.."s")
    end
    route.seconds=seconds
    local lit=math.clamp(math.ceil(seconds/math.max(1,cfg.period)*5),1,5)
    for i,p in ipairs(route.segments) do p.Color=i<=lit and (route.active and cyan or gold) or muted; p.Transparency=i<=lit and .12 or .72 end
    route.lastElapsed=elapsed
end
function S.carry(route,root,st)
    if not route or not route.deck or not route.previous then return end
    local d=root.Position-route.previous
    if not Rules.onDeck(d.X,d.Y-.5,d.Z,4,3.5) then return end
    local delta=route.delta
    if delta.Magnitude<.001 or delta.Magnitude>3 then return true end
    -- Only the actual platform's frame delta is credited. A network-owned
    -- player's unrelated movement still passes the normal movement validator.
    root.CFrame+=delta
    if st.accepted then st.accepted+=delta end
    if st.windowPos then st.windowPos+=delta end
    return true
end
function S.carryBot(route,bot)
    if not route or not route.deck or not route.previous then return end
    local d=bot.pos-route.previous; local delta=route.delta
    if Rules.onDeck(d.X,d.Y-.5,d.Z,4,3.5) and delta.Magnitude>.001 and delta.Magnitude<=3 then
        bot.pos+=delta; bot.model:PivotTo(bot.model:GetPivot()+delta)
    end
end
function S.boostBot(route,bot,now)
    if not route or not route.lane or not route.active or now<(bot.mechanicAt or 0) then return end
    local d=bot.pos-route.origin
    if Rules.inLane(d.X,d.Y,d.Z) then bot.mechanicAt=now+2; bot.laneUntil=now+1.25 end
end
function S.boost(route,root,hum,st,now)
    if not route or not route.lane or not route.active or now<(st.mechanicAt or 0) or now<st.dashUntil then return false end
    local d=root.Position-route.origin
    if not Rules.inLane(d.X,d.Y,d.Z) then return false end
    st.mechanicAt=now+2
    if now>=st.boostUntil then st.boostStart=now end
    st.boostUntil=now+1.25; hum.WalkSpeed=34
    local velocity=root.AssemblyLinearVelocity
    local direction=Vector3.new(velocity.X,0,velocity.Z)
    if direction.Magnitude<.5 then direction=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z) end
    if direction.Magnitude>.1 then
        if route.config.kind=="conveyor" then
            -- Directional flow, aligned north/south with the runner.
            direction=Vector3.new(0,0,direction.Z<0 and -1 or 1)
        end
        root.AssemblyLinearVelocity=direction.Unit*34+Vector3.new(0,velocity.Y,0)
    end
    return true
end
return S
