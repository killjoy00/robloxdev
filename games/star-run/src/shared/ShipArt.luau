-- Shared Roblox-native hulls: viewport combat and world-space hangar displays.
local RS=game:GetService("ReplicatedStorage")
local Campaign=require(RS:WaitForChild("Shared"):WaitForChild("Campaign"))
local Art={}
local Career=require(RS:WaitForChild("Shared"):WaitForChild("Career"))
local Identity=Career.Identity
local Expeditions=require(RS:WaitForChild("Shared"):WaitForChild("Expeditions"))
local Continuation=require(RS:WaitForChild("Shared"):WaitForChild("Continuation"))
local function color(rgb) return Color3.fromRGB(rgb[1],rgb[2],rgb[3]) end
local function make(parent,class,size,tint,cf,material,transparency)
    local p=Instance.new(class or "Part")
    p.Name="Hull detail"; p.Size=size; p.Color=tint; p.CFrame=cf; p.Anchored=true
    p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
    p.Material=material or Enum.Material.Metal; p.Transparency=transparency or 0
    p.Parent=parent
    return p
end
local neon=Enum.Material.Neon
local metal=Enum.Material.Metal
local black=Color3.fromRGB(19,25,41)
local white=Color3.fromRGB(220,234,250)
local shapes={
    vanguard={width=1.15,length=1.20,wing=1.25,pods=2,style="balanced"},
    kestrel={width=.82,length=1.46,wing=1.48,pods=2,style="swept"},
    bulwark={width=1.65,length=1.18,wing=.93,pods=4,style="heavy"},
    wraith={width=1.26,length=1.1,wing=1.42,pods=4,style="missile"},
    arcwing={width=.9,length=1.12,wing=1.8,pods=2,style="arc"},
    haven={width=1.75,length=1.36,wing=1.12,pods=4,style="carrier"},
    lancer={width=.83,length=1.92,wing=.85,pods=2,style="lance"},
}
local enemyWorld={
    ion_frigate=2,corroder=2,disruptor=2,arc_spire=2,storm_weaver=2,boss2=2,
    forge_turret=3,slag_bomber=3,ember_hunter=3,splitter=3,splitling=3,boss3=3,
    phase_stalker=4,void_lancer=4,gravity_sentinel=4,echo_carrier=4,boss4=4,
    archive_relay=5,archive_shard=5,archive_courier=5,boss_warden=5,
}
local heavy={gunship=true,carrier=true,shieldguard=true,station=true,arc_spire=true,forge_turret=true,slag_bomber=true,gravity_sentinel=true,echo_carrier=true}
local fast={scout=true,drone=true,interceptor=true,rusher=true,storm_weaver=true,ember_hunter=true,phase_stalker=true,splitling=true}
-- Each major enemy role has a different silhouette, not just a color swap.
local enemyForms={
    scout={width=.62,length=.86,wing=1.25,style="swept"},
    drone={width=.78,length=.72,wing=1.54,style="claw"},
    fighter={width=1.03,length=1.18,wing=1.28,style="swept"},
    interceptor={width=.65,length=1.45,wing=1.42,style="swept"},
    rusher={width=.56,length=1.60,wing=.72,style="lance"},
    gunship={width=1.54,length=.93,wing=1.30,style="heavy"},
    sniper={width=.70,length=1.88,wing=.68,style="lance"},
    missile_bomber={width=1.42,length=1.36,wing=1.24,style="missile"},
    carrier={width=1.85,length=1.48,wing=1.35,style="carrier"},
    shieldguard={width=1.80,length=.89,wing=1.12,style="shield"},
    minelayer={width=1.24,length=1.06,wing=1.42,style="mine"},
    station={width=1.75,length=1.35,wing=1.70,style="heavy"},
    ion_frigate={width=1.03,length=1.62,wing=1.42,style="arc"},
    corroder={width=1.55,length=1.27,wing=1.05,style="tank"},
    disruptor={width=.95,length=1.42,wing=1.72,style="claw"},
    arc_spire={width=.94,length=1.95,wing=1.64,style="arc"},
    storm_weaver={width=.68,length=1.46,wing=1.82,style="arc"},
    forge_turret={width=1.85,length=1.04,wing=1.5,style="heavy"},
    slag_bomber={width=1.45,length=1.35,wing=1.22,style="tank"},
    ember_hunter={width=.66,length=1.60,wing=1.48,style="swept"},
    splitter={width=1.18,length=1.31,wing=1.58,style="claw"},
    splitling={width=.53,length=.74,wing=1.04,style="claw"},
    phase_stalker={width=.61,length=1.69,wing=1.80,style="claw"},
    void_lancer={width=.88,length=2.04,wing=.83,style="lance"},
    gravity_sentinel={width=1.68,length=1.12,wing=1.50,style="shield"},
    echo_carrier={width=1.79,length=1.71,wing=1.61,style="carrier"},
    archive_relay={width=1.70,length=1.45,wing=1.50,style="shield"},archive_shard={width=.68,length=1.85,wing=1.54,style="lance"},archive_courier={width=1.16,length=1.62,wing=1.18,style="swept"},
}
function Art.ship(parent,kind,shipId,worldIndex)
    local m=Instance.new("Model")
    m.Name=kind; m.Parent=parent
    local player=kind=="player"
    local friendly=player or kind=="escort"
    local boss=Campaign.isBoss(kind)
    local spec=Campaign.Ships[shipId or "vanguard"] or Campaign.Ships.vanguard
    local stage=enemyWorld[kind] or worldIndex or 1
    local accent=friendly and color(player and spec.color or {102,255,209}) or (stage==1 and Color3.fromRGB(255,104,99) or color((stage==5 and Continuation.Archive or Campaign.Worlds[stage]).color))
    local armor=friendly and Color3.fromRGB(113,138,174) or Color3.fromRGB(69,65,85):Lerp(accent,.20)
    local trim=friendly and white or Color3.fromRGB(198,175,181)
    local form=player and shapes[spec.id] or enemyForms[kind] or {width=heavy[kind] and 1.34 or .95,length=fast[kind] and 1.25 or 1,wing=fast[kind] and 1.42 or .95,pods=heavy[kind] and 4 or 2,style=heavy[kind] and "heavy" or "swept"}
    local scale=player and 1.19 or (kind=="escort" and .47 or (boss and 2.25 or (kind=="module" and .95 or (heavy[kind] and 1.2 or .82))))
    local facing=friendly and 1 or -1
    local function piece(size,tint,x,y,z,rotation,mat,class,alpha)
        return make(m,class,size*scale,tint,CFrame.new(x*scale,y*scale,z*scale*facing)*CFrame.Angles(0,(rotation or 0)+(friendly and 0 or math.pi),0),mat,alpha)
    end
    local function light(size,x,y,z,tint)
        return piece(size,tint or accent,x,y,z,0,neon)
    end
    if kind=="boulder" then
        local p=piece(Vector3.new(2.1,1.2,2.3),Color3.fromRGB(91,85,98),0,0,0,0,Enum.Material.Slate)
        local mesh=Instance.new("SpecialMesh"); mesh.MeshType=Enum.MeshType.Sphere; mesh.Scale=Vector3.new(.93,.77,1.18); mesh.Parent=p
        m.PrimaryPart=p
        return m
    end
    if kind=="module" then
        local p=piece(Vector3.new(1.8,.7,2.0),armor,0,0,0,0)
        m.PrimaryPart=p
        piece(Vector3.new(1.2,.45,1.4),black,0,.45,0)
        light(Vector3.new(.85,.15,1.1),0,.75,0)
        for _,side in ipairs({-1,1}) do
            piece(Vector3.new(.55,.34,1.85),trim,side*.98,0,0,side*.15)
        end
        return m
    end
    if kind=="boss_warden" then
        m.PrimaryPart=piece(Vector3.new(2.4,.86,2.8),armor,0,0,0)
        piece(Vector3.new(1.6,.52,2.0),black,0,.58,0)
        local core=light(Vector3.new(.9,.24,1.6),0,.91,0,Color3.fromRGB(144,255,224));core.Name="ReactorCore"
        for i=1,12 do local angle=i*math.pi/6
            piece(Vector3.new(.72,.46,1.85),trim,math.cos(angle)*2.05,.15,math.sin(angle)*2.05,-angle,metal,"WedgePart")
            light(Vector3.new(.15,.15,1.28),math.cos(angle)*2.05,.48,math.sin(angle)*2.05,accent)
        end
        for _,side in ipairs({-1,1}) do
            local barrel=piece(Vector3.new(.52,.32,2.6),trim,side*1.35,.76,-1.6,0,metal);barrel.Name="BossBarrel";barrel:SetAttribute("Mount",m.PrimaryPart.CFrame:ToObjectSpace(barrel.CFrame));barrel:SetAttribute("Side",side)
            local charge=light(Vector3.new(.5,.28,.76),side*1.35,.88,-2.7,accent);charge.Name="BossCharge";charge:SetAttribute("Mount",m.PrimaryPart.CFrame:ToObjectSpace(charge.CFrame));charge:SetAttribute("Side",side)
        end
        return m
    end
    if boss then
        -- Four genuinely different silhouettes, using a shared readable red/scene-color core.
        local width=stage==2 and 3.0 or (stage==3 and 2.0 or (stage==4 and 2.45 or 2.15))
        local length=stage==2 and 2.4 or (stage==3 and 3.05 or (stage==4 and 3.45 or 2.65))
        m.PrimaryPart=piece(Vector3.new(width,.72,length),armor,0,0,0)
        piece(Vector3.new(width*.80,.42,length*.73),black,0,.55,0)
        local core=light(Vector3.new(.62,.24,1.36),0,.83,-.12); core.Name="ReactorCore"
        -- Armored bridge, recessed reactor and articulated weapons make each boss readable.
        piece(Vector3.new(width*.55,.34,length*.44),trim,0,.58,-length*.36,0,metal,"WedgePart")
        piece(Vector3.new(width*.44,.16,length*.22),black,0,.78,-length*.30)
        light(Vector3.new(width*.34,.10,.16),0,.88,-length*.30,white)
        piece(Vector3.new(width*.66,.35,length*.66),trim,0,.22,1.1,0,metal,"WedgePart")
        for _,side in ipairs({-1,1}) do
            -- Layered armor and exposed power conduits distinguish the heavy hulls.
            piece(Vector3.new(width*.26,.18,length*.78),armor:Lerp(trim,.24),side*width*.32,.56,.13,side*.12,metal,"WedgePart")
            piece(Vector3.new(.12,.14,length*.58),accent,side*width*.36,.69,.21,side*.10,neon)
            if stage==2 then
                piece(Vector3.new(1.9,.46,2.4),armor,side*1.68,.01,-.15,side*.1)
                piece(Vector3.new(1.42,.20,2.0),black,side*1.68,.36,-.15)
                light(Vector3.new(.18,.12,1.9),side*1.95,.51,-.15)
                light(Vector3.new(.18,.12,1.9),side*1.42,.51,-.15)
            elseif stage==3 then
                piece(Vector3.new(.88,.85,2.9),armor,side*1.32,.13,.2,side*.28)
                piece(Vector3.new(.68,.31,2.6),black,side*1.32,.64,.2,side*.28)
                for i=1,4 do light(Vector3.new(.65,.13,.18),side*1.32,.84,-.92+i*.48,Color3.fromRGB(255,167,62)) end
            elseif stage==4 then
                piece(Vector3.new(1.15,.36,3.8),armor,side*1.9,.06,.12,side*.52,metal,"WedgePart")
                piece(Vector3.new(.62,.24,2.5),trim,side*1.71,.29,-.15,side*.5)
                light(Vector3.new(.17,.13,2.35),side*1.8,.48,-.1)
                light(Vector3.new(.45,.18,.5),side*2.33,.14,-1.48)
            else
                piece(Vector3.new(1.15,.50,2.8),armor,side*1.25,.02,-.1,side*.23)
                piece(Vector3.new(.82,.34,2.35),trim,side*1.25,.4,-.1,side*.23)
                light(Vector3.new(.26,.14,1.45),side*1.25,.65,-.1)
            end
            local engine=light(Vector3.new(.46,.25,1.35),side*.75,.04,1.95)
            engine.Name="EngineFlame"; engine.Transparency=.18
            local exhaust=piece(Vector3.new(.43,.13,2.7),accent,side*.75,.02,3.0,0,neon,nil,.70);exhaust.Name="EngineTrail"
            local mount=piece(Vector3.new(.72,.43,1.8),armor,side*(width*.59),.62,-length*.47,0,metal)
            local barrel=piece(Vector3.new(.31,.25,1.7),trim,side*(width*.59),.78,-length*.76,0,metal)
            barrel.Name="BossBarrel"; barrel:SetAttribute("Mount",m.PrimaryPart.CFrame:ToObjectSpace(barrel.CFrame)); barrel:SetAttribute("Side",side)
            local charge=light(Vector3.new(.34,.24,.50),side*(width*.59),.80,-length*.98,accent)
            charge.Name="BossCharge"; charge:SetAttribute("Mount",m.PrimaryPart.CFrame:ToObjectSpace(charge.CFrame)); charge:SetAttribute("Side",side)
            for i=1,3 do
                piece(Vector3.new(.25,.10,.48),black,side*(width*.35),.73,.40+i*.45,0,metal)
                piece(Vector3.new(.46,.19,.55),armor:Lerp(trim,.20),side*width*.47,.49,-length*.42+i*.56,side*.18,metal,"WedgePart")
                light(Vector3.new(.08,.09,.24),side*width*.47,.62,-length*.42+i*.56,white)
            end
            piece(Vector3.new(.22,.18,length*.74),trim,side*width*.72,.22,0,side*.12,metal)
        end
        return m
    end
    local width,length,wing=form.width,form.length,form.wing
    m.PrimaryPart=piece(Vector3.new(width,.62,length*2.05),armor,0,0,0)
    if player or heavy[kind] then
        piece(Vector3.new(width*.86,.21,length*1.25),black,0,.32,.22,0,metal)
        piece(Vector3.new(width*.74,.19,length*1.12),armor:Lerp(trim,.35),0,.43,.25,0,metal)
        for _,side in ipairs({-1,1}) do
            piece(Vector3.new(.22,.28,length*1.62),trim,side*width*.60,.18,.16,0,metal)
            piece(Vector3.new(.12,.10,length*.84),black,side*width*.47,.44,.20,0,metal)
        end
    end
    piece(Vector3.new(width*.85,.4,length*.84),trim,0,.18,-length*.85,0,metal,"WedgePart")
    piece(Vector3.new(width*.47,.35,length*.70),black,0,.54,-length*.20)
    light(Vector3.new(width*.26,.12,length*.50),0,.76,-length*.20)
    for _,side in ipairs({-1,1}) do
        local offset=width*.62+wing*.37
        local sweep=form.style=="claw" and -.52 or (form.style=="swept" and .58 or (form.style=="arc" and .39 or .18))
        piece(Vector3.new(wing,.27,length*1.38),armor,side*offset,.02,.06,side*sweep,metal,"WedgePart")
        piece(Vector3.new(wing*.74,.17,length*.68),trim,side*offset,.20,.05,side*sweep)
        light(Vector3.new(.11,.12,length*.83),side*offset,.35,.05)
        piece(Vector3.new(.38,.48,length*1.28),black,side*width*.52,.09,length*.38)
        light(Vector3.new(.22,.14,length*.78),side*width*.52,.41,length*.33)
        if form.style=="missile" or form.style=="heavy" or form.style=="carrier" then
            for i=1,2 do
                piece(Vector3.new(.36,.31,.79),black,side*(offset+.09),.37,-.28+i*.53)
                light(Vector3.new(.20,.11,.34),side*(offset+.09),.56,-.28+i*.53)
            end
        elseif form.style=="lance" then
            piece(Vector3.new(.24,.25,length*1.72),trim,side*.36,.25,-length*.55)
            light(Vector3.new(.13,.13,length*1.35),side*.36,.43,-length*.55)
        elseif form.style=="arc" then
            light(Vector3.new(.42,.14,.72),side*(offset+.63),.13,-.20)
        elseif form.style=="shield" then
            piece(Vector3.new(.35,.57,length*1.80),trim,side*(offset+.45),.20,0,side*.14)
            light(Vector3.new(.11,.15,length*1.48),side*(offset+.45),.56,0)
        elseif form.style=="tank" or form.style=="mine" then
            local tank=piece(Vector3.new(.62,.53,length*1.18),accent,side*offset,.27,.28,0,metal)
            local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.Sphere;mesh.Parent=tank
            light(Vector3.new(.22,.16,.55),side*offset,.57,.10)
        elseif form.style=="claw" then
            piece(Vector3.new(.27,.32,length*1.33),trim,side*(offset+.53),.12,-.42,-side*.25,metal,"WedgePart")
        end
        local engine=light(Vector3.new(.27,.19,1.25),side*width*.52,.05,length*1.22)
        engine.Name="EngineFlame"; engine.Transparency=.12
        local plume=piece(Vector3.new(.36,.15,2.1),accent,side*width*.52,.02,length*1.76,0,neon,nil,.73);plume.Name="EngineTrail"
        if player then
            local nozzle=piece(Vector3.new(.44,.33,.40),black,side*width*.52,.04,length*.99,0,metal); nozzle.Name="ThrusterNozzle"
            piece(Vector3.new(.54,.15,.42),trim,side*width*.52,.22,length*.96,0,metal)
            piece(Vector3.new(.22,.18,length*.82),black,side*width*.69,.20,-length*.58,0,metal)
            light(Vector3.new(.14,.10,.45),side*width*.69,.32,-length*.70,white)
            for i=1,3 do piece(Vector3.new(.17,.08,.23),black,side*(width*.36),.35,-length*.44+i*.25,0,metal) end
            light(Vector3.new(.13,.10,.21),side*(offset+.18),.39,-.37,white)
            for i=1,3 do
                piece(Vector3.new(.29,.10,.36),armor:Lerp(trim,.26),side*(offset-.13),.29,-length*.30+i*.30,side*.13,metal,"WedgePart")
                light(Vector3.new(.06,.07,.16),side*(offset-.13),.37,-length*.30+i*.30,accent)
            end
        end
    end
    if not friendly and not boss then
        -- Role-specific high-contrast recognition details; a bounded part count.
        if form.style=="lance" or form.style=="arc" then
            piece(Vector3.new(.27,.20,.88),trim,0,.52,-.60,0,metal)
            light(Vector3.new(.14,.08,.64),0,.68,-.60,accent)
        elseif form.style=="carrier" or form.style=="heavy" or form.style=="shield" then
            for _,side in ipairs({-1,1}) do
                piece(Vector3.new(.30,.25,.63),trim,side*form.width*.65,.41,-.31,0,metal)
                light(Vector3.new(.18,.08,.19),side*form.width*.65,.57,-.42,accent)
            end
        else
            piece(Vector3.new(.26,.17,.54),trim,0,.46,-.22,0,metal,"WedgePart")
        end
    end
    if player then
        -- IV: more visible characteristic hardware on each player chassis.
        if form.style=="heavy" then
            for _,side in ipairs({-1,1}) do
                piece(Vector3.new(.7,.42,1.45),trim,side*1.43,.22,.18,side*.1,metal,"WedgePart")
                light(Vector3.new(.53,.13,.17),side*1.43,.50,-.27,accent)
            end
        elseif form.style=="carrier" then
            for _,side in ipairs({-1,1}) do
                piece(Vector3.new(.52,.32,1.3),black,side*1.43,.38,.2,0,metal)
                for i=1,3 do light(Vector3.new(.35,.07,.13),side*1.43,.56,-.25+i*.31,accent) end
            end
        elseif form.style=="arc" then
            for _,side in ipairs({-1,1}) do
                piece(Vector3.new(.29,.28,1.18),trim,side*1.72,.30,-.20,side*.20,metal)
                light(Vector3.new(.18,.14,.72),side*1.72,.51,-.20,accent)
            end
        elseif form.style=="lance" then
            piece(Vector3.new(.42,.30,1.65),trim,0,.45,-1.42,0,metal)
            light(Vector3.new(.19,.12,1.20),0,.68,-1.42,accent)
        elseif form.style=="missile" then
            for _,side in ipairs({-1,1}) do for j=1,3 do
                piece(Vector3.new(.24,.24,.55),trim,side*(.82+j*.22),.35,-.3,0,metal)
                light(Vector3.new(.12,.12,.15),side*(.82+j*.22),.48,-.54,accent)
            end end
        else
            for _,side in ipairs({-1,1}) do piece(Vector3.new(.32,.22,.94),trim,side*1.02,.23,-.72,side*.25,metal,"WedgePart") end
        end
        -- V: inset ceramic plating and layered radiator geometry. No added collision.
        local ceramic=Color3.fromRGB(174,190,211)
        piece(Vector3.new(width*.38,.13,length*.38),Color3.fromRGB(44,79,107),0,.70,-length*.30,0,Enum.Material.Glass)
        for _,side in ipairs({-1,1}) do
            piece(Vector3.new(width*.20,.18,length*.82),ceramic,side*width*.28,.42,-length*.25,side*.10,metal,"WedgePart")
            piece(Vector3.new(.13,.12,length*.62),black,side*width*.73,.44,length*.17,0,metal)
            for rib=1,3 do
                piece(Vector3.new(.26,.09,.13),ceramic,side*width*.73,.51,length*.17+(rib-2)*.23,0,metal)
            end
            local ring=piece(Vector3.new(.39,.31,.24),trim,side*width*.52,.06,length*1.12,0,metal)
            ring.Name="EngineCollar"
        end
        -- Additional silhouette detail: segmented fuselage panels, vents and wing navigation lights.
        for _,side in ipairs({-1,1}) do
            for j=1,4 do piece(Vector3.new(.15,.08,.24),black,side*width*.49,.44,-length*.52+j*.26,0,metal) end
            piece(Vector3.new(.24,.12,.80),trim,side*width*.60,.46,-length*.12,side*.14,metal,"WedgePart")
            light(Vector3.new(.12,.10,.22),side*(width*.62+wing*.74),.20,.22,side==-1 and Color3.fromRGB(255,105,108) or Color3.fromRGB(92,255,174))
        end
        piece(Vector3.new(width*.30,.13,.64),trim,0,.63,length*.22,0,metal,"WedgePart")
        for _,p in ipairs(m:GetDescendants()) do
            if p:IsA("BasePart") then
                p:SetAttribute("FactoryColor",p.Color)
                if p.Name=="EngineFlame" or p.Name=="EngineTrail" then p:SetAttribute("PaintZone","trail")
                elseif p.Material==neon and p.Color==accent then p:SetAttribute("PaintZone","accent")
                elseif p.Color==armor or (p.Material==metal and p.Color~=black and p.Color~=trim) then p:SetAttribute("PaintZone","hull") end
            end
        end
    end
    return m
end
function Art.style(model,id)
    if not model or not Career.Styles[id] or model:GetAttribute("AppliedLivery")==id then return end
    model:SetAttribute("AppliedLivery",id)
    local style=Career.Styles[id]
    local old=model:FindFirstChild("LiveryDetail");if old then old:Destroy() end
    for _,p in ipairs(model:GetDescendants()) do
        if p:IsA("BasePart") then
            local original=p:GetAttribute("FactoryColor");local zone=p:GetAttribute("PaintZone")
            if original then
                if style.color and zone=="hull" then p.Color=original:Lerp(color(style.color),.85)
                elseif style.color and zone=="accent" then p.Color=color(style.color)
                elseif style.trail and zone=="trail" then p.Color=color(style.trail)
                else p.Color=original end
            end
        end
    end
    if id~="standard" and model.PrimaryPart then
        local accents=Instance.new("Folder");accents.Name="LiveryDetail";accents.Parent=model
        local core=model.PrimaryPart;local scale=model:GetScale()
        for _,side in ipairs({-1,1}) do
            local cf=core.CFrame*CFrame.new(side*core.Size.X*.62,core.Size.Y*.58,core.Size.Z*.22)*CFrame.Angles(0,side*.24,0)
            make(accents,"WedgePart",Vector3.new(.28,.20,.95)*scale,color(style.color),cf,metal)
        end
    end
end
function Art.decal(model,id)
    local spec=Identity.BySlot.decal[id or "none"]
    if not model or not spec or model:GetAttribute("HullMarking")==id then return end
    model:SetAttribute("HullMarking",id)
    local previous=model:FindFirstChild("HullMarkings");if previous then previous:Destroy() end
    if not spec.color or not model.PrimaryPart then return end
    local folder=Instance.new("Folder");folder.Name="HullMarkings";folder.Parent=model
    local core=model.PrimaryPart;local scale=model:GetScale();local c=color(spec.color)
    local y=core.Size.Y*.5+.24*scale
    for _,side in ipairs({-1,1}) do
        local x=side*core.Size.X*.26
        if id=="constellation" then
            for i=1,3 do
                local o=make(folder,"Part",Vector3.new(.12,.035,.12)*scale,c,core.CFrame*CFrame.new(x+(i%2)*.10*scale,y,-core.Size.Z*.3+i*.24*scale),neon)
                o.Shape=Enum.PartType.Ball
            end
        else
            for i=1,(id=="rescue" and 3 or 2) do
                make(folder,"Part",Vector3.new(.13,.04,.45)*scale,c,core.CFrame*CFrame.new(x,y,-core.Size.Z*.27+i*.24*scale)*CFrame.Angles(0,side*(id=="rescue" and .68 or .4),0),Enum.Material.SmoothPlastic)
            end
        end
    end
end
function Art.departure(model,id)
    local spec=Identity.BySlot.departure[id or "standard"];if not model or not spec or not spec.color then return end
    local c=color(spec.color)
    if id=="standard" then return end
    for _,p in ipairs(model:GetDescendants()) do if p:IsA("BasePart") and (p.Name=="EngineFlame" or p.Name=="EngineTrail") then p.Color=c end end
end
function Art.escapePod(parent,variant)
    local m=Instance.new("Model");m.Name="Vanguard escape capsule";m.Parent=parent
    local spec=Identity.BySlot.pod[variant or "standard"] or Identity.BySlot.pod.standard
    local core=make(m,"Part",Vector3.new(.83,.58,1.40),color(spec.color),CFrame.new(),metal);core.Shape=Enum.PartType.Ball;m.PrimaryPart=core
    local window=make(m,"Part",Vector3.new(.50,.16,.56),black,CFrame.new(0,.28,-.16),metal);window.Shape=Enum.PartType.Ball
    make(m,"Part",Vector3.new(.30,.12,.30),Color3.fromRGB(77,218,255),CFrame.new(0,.37,-.18),neon)
    make(m,"Part",Vector3.new(.34,.22,.66),Color3.fromRGB(255,191,92),CFrame.new(0,0,.85),neon,.18)
    make(m,"Part",Vector3.new(.17,.10,2.2),Color3.fromRGB(255,191,92),CFrame.new(0,0,1.85),neon,.65)
    return m
end
function Art.pose(model,phase,charge,time)
    local core=model.PrimaryPart
    if not core then return end
    for _,p in ipairs(model:GetChildren()) do
        if p.Name=="BossBarrel" or p.Name=="BossCharge" then
            local mount=p:GetAttribute("Mount")
            if mount then
                local side=p:GetAttribute("Side") or 1
                local focus=charge>0 and .18 or .07
                p.CFrame=core.CFrame*mount*CFrame.new(0,0,charge>0 and -.13 or 0)*CFrame.Angles(0,side*(focus+math.sin(time*1.3)*.035),0)
                if p.Name=="BossCharge" then p.Transparency=charge>0 and (.03+.10*math.sin(time*10)) or .66 end
            end
        elseif p.Name=="ReactorCore" then p.Transparency=charge>0 and .04 or math.clamp(.18-.035*(phase or 1)+.07*math.sin(time*(2+(phase or 1)*2)),.02,.32) end
    end
end
Art.Palettes={
    {bg={7,16,34},ambient={64,83,117},light={242,248,255},star={130,183,240},debris={56,69,94},planet={34,62,99}},
    {bg={10,11,42},ambient={74,70,137},light={215,222,255},star={159,178,255},debris={65,67,124},planet={58,47,125}},
    {bg={33,12,13},ambient={115,63,40},light={255,218,168},star={255,178,102},debris={111,67,52},planet={116,51,25}},
    {bg={12,6,29},ambient={73,44,114},light={235,198,255},star={193,144,251},debris={72,47,111},planet={55,23,89}},
    {bg={15,18,22},ambient={90,83,72},light={242,212,155},star={224,208,171},debris={83,85,76},planet={42,65,65}},
}
function Art.applyPalette(viewport,index,destination)
    local p=Art.Palettes[index]
    local route=Expeditions.Specs[destination]
    viewport.BackgroundColor3=color(p.bg):Lerp(route and color(route.color) or color(p.bg),.045); viewport.Ambient=color(p.ambient); viewport.LightColor=color(p.light)
    return p
end
function Art.scene(parent,index,destination)
    local folder=Instance.new("Folder"); folder.Name="World environment"; folder.Parent=parent
    local p=Art.Palettes[index]
    local accent=color((index==5 and Continuation.Archive or Campaign.Worlds[index]).color)
    local items={}
    local function prop(size,tint,x,y,z,angle,mat,alpha,class)
        return make(folder,class,size,tint,CFrame.new(x,y,z)*CFrame.Angles(0,angle or 0,0),mat,alpha)
    end
    local planet=prop(Vector3.new(34,16,34),color(p.planet),23,-19,-20,0,Enum.Material.SmoothPlastic,.12)
    planet.Shape=Enum.PartType.Ball
    -- Distant atmospheric rim and world-specific landmarks stay behind the play plane.
    local rim=prop(Vector3.new(36,17,36),accent,23,-19,-20,0,Enum.Material.Neon,.91);rim.Shape=Enum.PartType.Ball
    if index==1 then
        for _,side in ipairs({-1,1}) do
            prop(Vector3.new(9,.7,2.4),color(p.debris),side*24,-10,-10,side*.38,metal,.32)
            prop(Vector3.new(2.5,.75,12),color(p.debris),side*26,-10,-9,side*.38,metal,.40,"WedgePart")
        end
    elseif index==2 then
        for i=1,5 do prop(Vector3.new(1.1,.6,14),accent,-26+i*3,-17,-24+i*3,.7,neon,.85,"WedgePart") end
    elseif index==3 then
        for _,side in ipairs({-1,1}) do
            prop(Vector3.new(6,2,34),color(p.debris),side*26,-12,-7,side*.08,metal,.25)
            for j=1,4 do prop(Vector3.new(4,.17,2.8),accent,side*26,-10.8,-22+j*8,side*.08,neon,.60) end
        end
    else
        for i=1,6 do
            local x=(i%2==0 and -1 or 1)*(22+i%3*3)
            prop(Vector3.new(4,1.4,10),color(p.debris),x,-15,-34+i*10,i*.32,metal,.37,"WedgePart")
            prop(Vector3.new(.4,.16,7),accent,x,-14,-34+i*10,i*.32,neon,.64)
        end
    end
    -- Sector landmarks are behind combat and deliberately limited to twelve pieces.
    for side=-1,1,2 do
        local tint=color(p.debris)
        local x=side*25
        if index==1 then
            prop(Vector3.new(8,.65,18),tint,x,-12,8,side*.48,metal,.23,"WedgePart")
            prop(Vector3.new(5,.3,4),tint:Lerp(accent,.25),x,-11.5,12,side*.48,metal,.28)
        elseif index==2 then
            for k=1,3 do prop(Vector3.new(.35,.18,9),accent,x-side*k*1.6,-13,-10+k*8,side*.48,neon,.70) end
        elseif index==3 then
            for k=1,3 do
                prop(Vector3.new(3,.55,6),tint,x,-10,8+k*5,side*.1,metal,.25)
                prop(Vector3.new(.32,.12,4),accent,x,-9.65,8+k*5,side*.1,neon,.48)
            end
        else
            prop(Vector3.new(4,2.8,12),tint,x,-14,8,side*.3,metal,.30,"WedgePart")
            prop(Vector3.new(.22,.18,10),accent,x,-12.3,8,side*.3,neon,.55)
        end
    end
    -- Thin ring arcs on the background plane; never obscure enemies.
    local centerX=23
    for i=1,22 do
        local angle=2*math.pi*i/22
        local radius=index==4 and 19 or 22
        local r=prop(Vector3.new(.48,.14,5.5),accent,centerX+math.cos(angle)*radius,-15,-20+math.sin(angle)*radius,-angle,neon,.65)
    end
    if index==1 then
        for i=1,6 do
            local side=i%2==0 and 1 or -1
            local z=-36+i*10
            local x=side*(14+i%3*4)
            local wreck=prop(Vector3.new(4.8,.75,2.4),color(p.debris),x,-6,z,i*.64,metal,.10,"WedgePart")
            table.insert(items,{part=wreck,x=x,y=-6,z=z,angle=i*.64,spin=.11*(side),speed=2.0})
        end
    elseif index==2 then
        for i=1,14 do
            local x=(i%2==0 and -1 or 1)*(12+i%4*3)
            local z=-43+i*6.1
            local shard=prop(Vector3.new(.55,.8,4.2),accent,x,-6,z,i*.44,neon,.65,"WedgePart")
            table.insert(items,{part=shard,x=x,y=-6,z=z,angle=i*.44,spin=.18,speed=4.0,pulse=true})
        end
    elseif index==3 then
        for i=1,8 do
            local x=(i%2==0 and -1 or 1)*(13+i%3*3)
            local z=-42+i*10
            local plate=prop(Vector3.new(4.6,.55,6.8),color(p.debris),x,-6,z,i*.16,metal,.1)
            table.insert(items,{part=plate,x=x,y=-6,z=z,angle=i*.16,spin=.03,speed=2.3})
            local heat=prop(Vector3.new(.44,.18,5.9),accent,x,-5.6,z,i*.16,neon,.20)
            table.insert(items,{part=heat,x=x,y=-5.6,z=z,angle=i*.16,spin=.03,speed=2.3,pulse=true})
        end
    else
        for i=1,12 do
            local x=(i%2==0 and -1 or 1)*(13+i%3*3)
            local z=-43+i*6.7
            local obelisk=prop(Vector3.new(1.6,2.5,4.3),color(p.debris),x,-7,z,i*.41,metal,.10,"WedgePart")
            table.insert(items,{part=obelisk,x=x,y=-7,z=z,angle=i*.41,spin=.14,speed=2.8})
            local glow=prop(Vector3.new(.22,.18,3.8),accent,x,-5.5,z,i*.41,neon,.33)
            table.insert(items,{part=glow,x=x,y=-5.5,z=z,angle=i*.41,spin=.14,speed=2.8,pulse=true})
        end
    end
    if index==5 then
        -- Sepulchral relay station: alternating gold ribs and mint transmission lines.
        for i=1,10 do
            local z=-42+i*8
            for _,side in ipairs({-1,1}) do
                prop(Vector3.new(5.5,1.5,3.2),color(p.debris),side*22,-12,z,side*.22,metal,.13)
                prop(Vector3.new(.18,.22,3.5),Color3.fromRGB(144,255,224),side*20,-10.9,z,side*.22,neon,.35)
            end
        end
        for i=1,16 do local angle=i*math.pi/8;prop(Vector3.new(.38,.16,4.8),accent,math.cos(angle)*18,-14,-20+math.sin(angle)*18,-angle,neon,.45) end
    end
    -- Deeper, biome-specific environmental silhouettes add parallax without covering the combat plane.
    for i=1,8 do
        local side=i%2==0 and 1 or -1
        local x=side*(25+i%3*4);local z=-39+i*10
        if index==1 then
            prop(Vector3.new(6,.8,2.1),color(p.debris),x,-17,z,side*.68,metal,.40,"WedgePart")
            prop(Vector3.new(.18,.13,5.5),accent,x,-16.4,z,side*.68,neon,.76)
        elseif index==2 then
            prop(Vector3.new(.48,1.8,10.4),accent,x,-18,z,side*.83,neon,.68,"WedgePart")
            prop(Vector3.new(5.2,.25,2.4),color(p.planet),x,-20,z,side*.48,metal,.40)
        elseif index==3 then
            prop(Vector3.new(5.8,3.1,6.5),color(p.debris),x,-18,z,side*.10,metal,.28)
            for j=1,3 do prop(Vector3.new(4.8,.17,.38),accent,x,-16.3,z-2+j*1.1,side*.10,neon,.52) end
        else
            local spire=prop(Vector3.new(2.4,3.2,7.1),color(p.debris),x,-18,z,side*.25,metal,.24,"WedgePart")
            prop(Vector3.new(.19,.22,5.9),accent,x,-16.2,z,side*.25,neon,.54)
        end
    end
    local route=Expeditions.Specs[destination]
    if route then
        local tint=color(route.color)
        -- Bounded landmarks, kept below the combat plane.
        for i=1,8 do
            local side=i%2==0 and 1 or -1;local x=side*(19+i%3*3);local z=-36+i*9
            if destination=="shipyard" then
                prop(Vector3.new(6,1.2,9),color(p.debris),x,-11,z,.10,metal,.24)
                prop(Vector3.new(.35,.28,7.5),tint,x,-9.9,z,.10,neon,.44)
            elseif destination=="research" then
                local dish=prop(Vector3.new(4.3,.65,4.3),tint,x,-12,z,.25,metal,.24);dish.Shape=Enum.PartType.Ball
                prop(Vector3.new(.16,.3,4.4),tint,x,-11.6,z,.4,neon,.42)
            elseif destination=="blockade" or destination=="pirates" then
                prop(Vector3.new(4.4,.9,8.4),color(p.debris):Lerp(tint,.32),x,-12,z,side*.35,metal,.21,"WedgePart")
                prop(Vector3.new(.24,.22,4.8),tint,x,-11.3,z,side*.35,neon,.48)
            elseif destination=="rift" then
                for j=1,3 do prop(Vector3.new(.38,.16,8.5),tint,x+j*.75,-10,z+j*1.2,side*(.55+j*.15),neon,.68) end
            elseif destination=="graveyard" then
                local rock=prop(Vector3.new(4.2+i%3,2.7,5.1),color(p.debris),x,-11,z,i*.55,Enum.Material.Slate,.12);rock.Shape=Enum.PartType.Ball
            elseif destination=="smugglers" then
                prop(Vector3.new(3.6,.9,6.1),color(p.debris):Lerp(tint,.18),x,-11,z,i*.18,metal,.16)
                prop(Vector3.new(3.1,.12,.38),tint,x,-10.48,z,i*.18,neon,.42)
            else
                prop(Vector3.new(2.3,2.4,7.1),color(p.debris):Lerp(tint,.14),x,-12,z,i*.24,metal,.21,"WedgePart")
                prop(Vector3.new(.18,.13,5.8),tint,x,-10.65,z,i*.24,neon,.45)
            end
        end
    end
    return folder,items
end
function Art.animate(items,dt,time,move)
    for i,v in ipairs(items) do
        if move then
            v.z+=v.speed*dt; v.angle+=v.spin*dt
            if v.z>32 then v.z=-44 end
        end
        v.part.CFrame=CFrame.new(v.x,v.y,v.z)*CFrame.Angles(0,v.angle,0)
        if v.pulse then v.part.Transparency=.48+.22*math.sin(time*4+i*.7) end
    end
end
return Art
