-- Original native jewel geometry: no asset streaming dependency or duplicate
-- shells. The invisible root is the only scoring/position object.
local J={}
local styles={
    cyan={name="Azure pearl",core=Color3.fromRGB(26,173,231),rim=Color3.fromRGB(94,241,255),highlight=Color3.fromRGB(204,253,255),radius=.90},
    gold={name="Solar pearl",core=Color3.fromRGB(235,144,21),rim=Color3.fromRGB(255,220,89),highlight=Color3.fromRGB(255,249,196),radius=1.01},
    purple={name="Amethyst star",core=Color3.fromRGB(131,51,221),rim=Color3.fromRGB(222,137,255),highlight=Color3.fromRGB(245,209,255),radius=1.12},
}
function J.build(root,kind)
    local style=styles[kind]; if not style then return false end
    if root:FindFirstChild("Orb jewel") then return true end
    local model=Instance.new("Model"); model.Name="Orb jewel"; model:SetAttribute("JewelStyle",style.name)
    local function piece(name,shape,size,offset,mat,color,shine)
        local p=Instance.new("Part"); p.Name=name; p.Shape=shape; p.Size=size
        p.Material=mat; p.Color=color; p.Reflectance=shine or 0
        p.Anchored=true; p.CanCollide=false; p.CanQuery=false; p.CanTouch=false; p.CastShadow=false; p.Massless=true
        p.CFrame=root.CFrame*offset; p:SetAttribute("OrbRushOrbOffset",offset); p.Parent=model
        local w=Instance.new("WeldConstraint"); w.Part0=root; w.Part1=p; w.Parent=p; p.Anchored=false
        return p
    end
    local r=style.radius
    -- A saturated glossy sphere, not a pale neon block. A small convex
    -- energy cap and opposite glint establish real 3D surface depth.
    local core=piece("Polished jewel core",Enum.PartType.Ball,Vector3.one*(r*2),CFrame.identity,Enum.Material.SmoothPlastic,style.core,.17)
    local cap=CFrame.new(-r*.44,r*.58,-r*.52)*CFrame.Angles(-.53,0,-.35)
    piece("Luminous inset",Enum.PartType.Ball,Vector3.new(r*.70,r*.42,r*.23),cap,Enum.Material.Neon,style.rim)
    piece("Specular glint",Enum.PartType.Ball,Vector3.new(r*.31,r*.17,r*.09),cap*CFrame.new(-r*.07,r*.085,-r*.125),Enum.Material.Neon,style.highlight)
    if kind~="cyan" then
        local radius=r+(kind=="gold" and .27 or .42)
        local tilt=CFrame.Angles(math.rad(kind=="gold" and 26 or 61),0,math.rad(kind=="gold" and -23 or 28))
        local count=12
        for i=1,count do
            local a=(i-1)*math.pi*2/count
            local b=i*math.pi*2/count
            local p=Vector3.new(math.cos(a)*radius,0,math.sin(a)*radius)
            local q=Vector3.new(math.cos(b)*radius,0,math.sin(b)*radius)
            local cf=tilt*CFrame.lookAt((p+q)/2,q)
            piece("Crown band "..i,Enum.PartType.Block,Vector3.new(.135,.14,(q-p).Magnitude+.035),cf,Enum.Material.Metal,style.rim,.24)
        end
        if kind=="purple" then
            for _,side in ipairs({-1,1}) do
                local cf=tilt*CFrame.new(side*radius,0,0)*CFrame.Angles(0,0,math.pi/4)
                piece("Star facet",Enum.PartType.Block,Vector3.new(.43,.43,.43),cf,Enum.Material.Neon,style.highlight)
            end
        end
    end
    model.WorldPivot=root.CFrame; model.Parent=root
    root.Transparency=1
    return true
end
return J
