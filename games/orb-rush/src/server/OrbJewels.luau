-- Original native jewel geometry: no asset streaming dependency or duplicate
-- shells. The invisible root is the only scoring/position object.
--
-- Each orb is a self-lit energy core inside a glossy tinted shell, so it reads
-- in every arena's lighting (night Stadium/Reactor, dusk Harbor) and against
-- warm floors (Temple, Harbor). Value climbs with size and ornament: a plain
-- cyan pearl, a gold pearl with a bright ring, a larger purple star with a
-- tilted ring and facets.
local J={}
local styles={
    cyan={name="Azure pearl",core=Color3.fromRGB(70,222,255),shell=Color3.fromRGB(28,160,232),rim=Color3.fromRGB(150,246,255),highlight=Color3.fromRGB(226,254,255),radius=.90},
    gold={name="Solar pearl",core=Color3.fromRGB(255,150,0),shell=Color3.fromRGB(214,118,8),rim=Color3.fromRGB(255,196,60),highlight=Color3.fromRGB(255,250,214),radius=1.08},
    purple={name="Amethyst star",core=Color3.fromRGB(128,40,255),shell=Color3.fromRGB(96,30,196),rim=Color3.fromRGB(196,120,255),highlight=Color3.fromRGB(250,224,255),radius=1.18},
}
J.Styles=styles
function J.build(root,kind)
    local style=styles[kind]; if not style then return false end
    if root:FindFirstChild("Orb jewel") then return true end
    local model=Instance.new("Model"); model.Name="Orb jewel"; model:SetAttribute("JewelStyle",style.name)
    local function piece(name,shape,size,offset,mat,color,shine,transparency)
        local p=Instance.new("Part"); p.Name=name; p.Shape=shape; p.Size=size
        p.Material=mat; p.Color=color; p.Reflectance=shine or 0; p.Transparency=transparency or 0
        p.Anchored=true; p.CanCollide=false; p.CanQuery=false; p.CanTouch=false; p.CastShadow=false; p.Massless=true
        p.CFrame=root.CFrame*offset; p:SetAttribute("OrbRushOrbOffset",offset); p.Parent=model
        local w=Instance.new("WeldConstraint"); w.Part0=root; w.Part1=p; w.Parent=p; p.Anchored=false
        return p
    end
    local r=style.radius
    -- Glossy tinted shell around a Neon core: Neon is unlit, so the orb keeps
    -- its color at night, and the shell's reflectance keeps a 3D surface.
    piece("Polished jewel core",Enum.PartType.Ball,Vector3.one*(r*2),CFrame.identity,Enum.Material.SmoothPlastic,style.shell,.28,.42)
    piece("Energy core",Enum.PartType.Ball,Vector3.one*(r*1.5),CFrame.identity,Enum.Material.Neon,style.core)
    local cap=CFrame.new(-r*.42,r*.56,-r*.50)*CFrame.Angles(-.53,0,-.35)
    piece("Specular glint",Enum.PartType.Ball,Vector3.new(r*.42,r*.22,r*.10),cap,Enum.Material.Neon,style.highlight)
    if kind~="cyan" then
        local radius=r+(kind=="gold" and .30 or .36)
        local tilt=CFrame.Angles(math.rad(kind=="gold" and 26 or 61),0,math.rad(kind=="gold" and -23 or 28))
        local count=12
        for i=1,count do
            local a=(i-1)*math.pi*2/count
            local b=i*math.pi*2/count
            local p=Vector3.new(math.cos(a)*radius,0,math.sin(a)*radius)
            local q=Vector3.new(math.cos(b)*radius,0,math.sin(b)*radius)
            local cf=tilt*CFrame.lookAt((p+q)/2,q)
            piece("Crown band "..i,Enum.PartType.Block,Vector3.new(.22,.20,(q-p).Magnitude+.04),cf,Enum.Material.Neon,style.rim)
        end
        if kind=="purple" then
            for _,side in ipairs({-1,1}) do
                local cf=tilt*CFrame.new(side*radius,0,0)*CFrame.Angles(0,0,math.pi/4)
                piece("Star facet",Enum.PartType.Block,Vector3.new(.40,.40,.40),cf,Enum.Material.Neon,style.highlight)
            end
        end
    end
    model.WorldPivot=root.CFrame; model.Parent=root
    root.Transparency=1
    return true
end
return J
