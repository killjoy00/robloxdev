-- Art-directed lighting and large-scale backdrop composition. No playable collision.
local Lighting=game:GetService("Lighting")
local Tags=game:GetService("CollectionService")
local Look={}
local white=Color3.fromRGB(237,246,255)
local schemes={
    stadium={hour=19.4,brightness=2.8,ambient=.43,outdoor=.64,bloom=.13,density=.10,haze=.24,contrast=.08,saturation=.06,fill=Color3.fromRGB(174,209,255),sky=Color3.fromRGB(146,174,229)},
    sky={hour=16.5,brightness=3.1,ambient=.46,outdoor=.66,bloom=.10,density=.19,haze=.32,contrast=.035,saturation=.04,fill=Color3.fromRGB(205,229,255),sky=Color3.fromRGB(174,214,255)},
    temple={hour=14.3,brightness=2.7,ambient=.38,outdoor=.62,bloom=.08,density=.14,haze=.42,contrast=.07,saturation=.035,fill=Color3.fromRGB(246,229,189),sky=Color3.fromRGB(231,220,179)},
    reactor={hour=21.7,brightness=2.6,ambient=.45,outdoor=.60,bloom=.15,density=.12,haze=.26,contrast=.10,saturation=-.025,fill=Color3.fromRGB(199,214,235),sky=Color3.fromRGB(172,188,217)},
    frost={hour=8.4,brightness=3.0,ambient=.45,outdoor=.68,bloom=.09,density=.16,haze=.40,contrast=.035,saturation=-.04,fill=Color3.fromRGB(205,237,255),sky=Color3.fromRGB(184,222,255)},
    harbor={hour=17.7,brightness=2.9,ambient=.40,outdoor=.64,bloom=.12,density=.13,haze=.35,contrast=.06,saturation=.06,fill=Color3.fromRGB(252,217,198),sky=Color3.fromRGB(244,199,180)},
}
function Look.light(id,theme)
    local cfg=schemes[id]
    Lighting.ClockTime=cfg.hour; Lighting.Brightness=cfg.brightness
    Lighting.Ambient=theme.ground:Lerp(cfg.fill,cfg.ambient)
    Lighting.OutdoorAmbient=theme.ground:Lerp(cfg.fill,cfg.outdoor)
    Lighting.EnvironmentDiffuseScale=.74; Lighting.EnvironmentSpecularScale=.38
    Lighting.ShadowSoftness=.35
    local bloom=Lighting:FindFirstChild("OrbRushBloom") or Instance.new("BloomEffect")
    bloom.Name="OrbRushBloom"; bloom.Intensity=cfg.bloom*.42; bloom.Size=9; bloom.Threshold=2.15; bloom.Parent=Lighting
    local atmosphere=Lighting:FindFirstChild("OrbRushAtmosphere") or Instance.new("Atmosphere")
    atmosphere.Name="OrbRushAtmosphere"; atmosphere.Density=cfg.density*.78; atmosphere.Haze=cfg.haze*.68
    atmosphere.Color=cfg.sky; atmosphere.Decay=theme.ground:Lerp(white,.62); atmosphere.Glare=.008; atmosphere.Parent=Lighting
    local grade=Lighting:FindFirstChild("OrbRushGrade") or Instance.new("ColorCorrectionEffect")
    grade.Name="OrbRushGrade"; grade.Brightness=.025; grade.Contrast=.035+cfg.contrast*.45; grade.Saturation=cfg.saturation*.65
    grade.TintColor=white:Lerp(cfg.fill,.10); grade.Parent=Lighting
end
function Look.decorate(map,id,theme,part,sign)
    local folder=Instance.new("Folder"); folder.Name="Art direction backdrop"; folder.Parent=map
    local function p(name,x,y,z,sx,sy,sz,c,mat)
        local obj=part(folder,name,Vector3.new(sx,sy,sz),CFrame.new(x,y,z),c,mat or Enum.Material.Metal,false)
        -- Keep primary silhouettes present at every quality; cull secondary detail.
        if name=="Heat exchanger stripe" or name=="Distant cloud" or name=="Cargo hook line" or name=="Cargo hook" or name=="Research canopy trim" then
            obj:SetAttribute("DetailDistance",165); Tags:AddTag(obj,"OrbRushSceneDetail")
        end
        if name=="Distant cloud" then obj:SetAttribute("SceneMotion","float")
        elseif name=="Cargo hook" then obj:SetAttribute("SceneMotion","sweep")
        elseif name=="Harbor water" then obj:SetAttribute("DetailDistance",220); obj:SetAttribute("SceneMotion","water"); Tags:AddTag(obj,"OrbRushSceneDetail") end
        return obj
    end
    local accent=theme.accent
    for side=-1,1,2 do
        local rotor=p("Scenic energy rotor",side*68,12,0,4,.4,4,theme.accent,Enum.Material.Neon)
        rotor.Shape=Enum.PartType.Cylinder; rotor.CFrame*=CFrame.Angles(0,0,math.pi/2); rotor.Transparency=.25
        rotor:SetAttribute("DetailDistance",160); rotor:SetAttribute("SceneMotion",id=="sky" and "float" or "rotor"); Tags:AddTag(rotor,"OrbRushSceneDetail")
    end
    local base=theme.ground:Lerp(white,.12)
    local deep=theme.ground:Lerp(Color3.new(0,0,0),.20)
    for side=-1,1,2 do
        local anchor=p("Atmospheric detail emitter",side*62,6,-28,.2,.2,.2,theme.accent)
        anchor.Transparency=1; anchor:SetAttribute("DetailDistance",100); anchor:SetAttribute("SceneEmitter",true); Tags:AddTag(anchor,"OrbRushSceneDetail")
        local a=Instance.new("Attachment"); a.Parent=anchor
        local emitter=Instance.new("ParticleEmitter"); emitter.Name="Arena atmosphere"; emitter.Texture="rbxasset://textures/particles/sparkles_main.dds"
        emitter.Color=ColorSequence.new(theme.accent:Lerp(white,.45)); emitter.Rate=id=="reactor" and 2 or 1
        emitter.Lifetime=NumberRange.new(2.2,3.2); emitter.Speed=NumberRange.new(.45,1.5); emitter.SpreadAngle=Vector2.new(30,30)
        emitter.LightEmission=.65; emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.12),NumberSequenceKeypoint.new(.45,.36),NumberSequenceKeypoint.new(1,.04)})
        emitter.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.35,.38),NumberSequenceKeypoint.new(1,1)})
        emitter.Enabled=false; emitter.Parent=a
    end
    -- Pair of asymmetrical landmark silhouettes at the outer corners, not on the field.
    if id=="stadium" then
        for side=-1,1,2 do
            for tier=1,3 do
                p("Grandstand tier",side*(78+tier*5),tier*2.5,-19,5.5,tier*5,78,base,Enum.Material.Concrete)
            end
            for _,z in ipairs({-46,22}) do
                p("Stadium light mast",side*69,15,z,1.1,30,1.1,deep)
                p("Stadium light panel",side*67.8,29,z,1.4,3,9,white,Enum.Material.Neon).Transparency=.13
            end
        end
        sign(folder,"Stadium identity",Vector3.new(-64,12,-36),"NEON STADIUM","SPRINT CIRCUIT",accent,300)
    elseif id=="sky" then
        for side=-1,1,2 do
            for i=1,4 do
                local z=-57+i*26
                local platform=p("Floating support",side*(84+i%2*6),-3-i*.9,z,20,5,17,base)
                p("Anti-gravity emitter",platform.Position.X,platform.Position.Y-3.1,z,9,.9,9,accent,Enum.Material.Neon).Transparency=.28
                local cloud=p("Distant cloud",side*98,-9+i%2*4,z+7,24,5,20,white,Enum.Material.SmoothPlastic)
                cloud.Shape=Enum.PartType.Ball; cloud.Transparency=.35
            end
        end
        sign(folder,"Sky identity",Vector3.new(-67,11,-40),"SKY CIRCUIT","AERIAL SHUTTLE",accent,300)
    elseif id=="temple" then
        for side=-1,1,2 do
            for tier=1,4 do
                p("Ancient step pyramid",side*88,tier*2.0,-27,31-tier*5,4,38-tier*6,Color3.fromRGB(133,125,94),Enum.Material.Sandstone)
            end
            for i=1,4 do
                local z=4+i*13
                p("Ruin pillar shaft",side*82,5,z,3.2,10,3.2,base,Enum.Material.Sandstone)
                p("Ruin pillar capital",side*82,10.2,z,4.2,1.2,4.2,Color3.fromRGB(160,145,102),Enum.Material.Sandstone)
            end
        end
        sign(folder,"Temple identity",Vector3.new(-67,11,-40),"LOST TEMPLE","RUIN GATE",accent,300)
    elseif id=="reactor" then
        for side=-1,1,2 do
            p("Power hall",side*89,8,-20,13,16,56,deep,Enum.Material.Metal)
            for i=1,5 do
                local z=-46+i*9
                p("Heat exchanger",side*81.8,9,z,1.2,11,5,base)
                p("Heat exchanger stripe",side*80.9,9,z,.12,8,.35,accent,Enum.Material.Neon).Transparency=.30
            end
            p("Stack",side*93,18,22,5,36,5,base)
            p("Stack band",side*93,35.8,22,5.3,1,5.3,accent,Enum.Material.Neon).Transparency=.25
        end
        sign(folder,"Reactor identity",Vector3.new(-67,11,-40),"REACTOR CORE","COOLANT FLOW",accent,300)
    elseif id=="frost" then
        for side=-1,1,2 do
            for i=1,5 do
                local height=12+(i%3)*7
                local mountain=p("Glacial silhouette",side*(87+i%2*7),height/2-4,-56+i*22,17,height,18,Color3.fromRGB(141,186,215),Enum.Material.Ice)
                mountain.CFrame*=CFrame.Angles(0,math.rad(i*14),side*.24)
                mountain.Transparency=.18
            end
            p("Research canopy",side*82,8,28,12,1.0,36,white,Enum.Material.Metal)
            p("Research canopy trim",side*75.5,7.9,28,.5,.4,36,accent,Enum.Material.Neon)
        end
        sign(folder,"Frost identity",Vector3.new(-67,11,-40),"FROST STATION","ICE GLIDE",accent,300)
    else
        for side=-1,1,2 do
            p("Harbor water",side*90,-2.1,0,61,.3,154,Color3.fromRGB(49,99,133),Enum.Material.Glass).Transparency=.28
            p("Cargo quay",side*82,-.4,-22,19,1.2,65,base,Enum.Material.WoodPlanks)
            for i=1,3 do
                local z=-44+i*19
                p("Crane back tower",side*94,16,z,3,32,3,deep)
                p("Crane arm",side*86,31.5,z,18,1.4,1.8,base)
                p("Cargo hook line",side*78,25,z,.2,13,.2,accent)
                p("Cargo hook",side*78,18.5,z,1.2,1.2,1.2,accent)
            end
        end
        sign(folder,"Harbor identity",Vector3.new(-67,11,-40),"SUNSET HARBOR","CARGO SHUTTLE",accent,300)
    end
end
return Look
