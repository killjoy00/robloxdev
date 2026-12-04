local T={}
local C=Color3.fromRGB
T.Palettes={
    studio={floor={24,36,63},wall={27,39,67},accent={255,220,119},sky={105,123,158},time=19},
    space={floor={19,25,51},wall={26,31,67},accent={144,122,255},sky={91,100,163},time=0},
    island={floor={34,75,76},wall={29,92,104},accent={255,197,110},sky={167,181,174},time=16},
    castle={floor={57,48,68},wall={74,64,85},accent={230,176,92},sky={145,126,155},time=17},
}
local function p(parent,name,size,cf,col,material,shape)
    local o=Instance.new("Part");o.Name=name;o.Size=size;o.CFrame=cf;o.Color=col
    o.Anchored=true;o.CanCollide=false;o.CanTouch=false;o.CanQuery=false
    o.Material=material or Enum.Material.SmoothPlastic
    if shape then o.Shape=shape end
    o.Parent=parent;return o
end
function T.apply(stage,key)
    local theme=T.Palettes[key] or T.Palettes.studio
    if stage.scenery then stage.scenery:Destroy() end
    local m=Instance.new("Model");m.Name="Theme scenery";m.Parent=stage.model;stage.scenery=m
    local function rgb(a) return C(a[1],a[2],a[3]) end
    local floor=stage.model:FindFirstChild("Studio floor");if floor then floor.Color=rgb(theme.floor) end
    for _,part in ipairs(stage.model:GetChildren()) do
        if part:IsA("BasePart") then
            if part.Name=="Side wall" or part.Name=="End wall" then part.Color=rgb(theme.wall)
            elseif part.Name=="Side ribbon" or part.Name=="End wall ribbon" then part.Color=rgb(theme.accent) end
        end
    end
    local lighting=game:GetService("Lighting");lighting.ClockTime=theme.time;lighting.Ambient=rgb(theme.sky);lighting.OutdoorAmbient=rgb(theme.sky)
    lighting.Brightness=key=="space" and 2.2 or key=="island" and 3.0 or 2.7
    for _,light in ipairs(stage.lights) do light.Color=rgb(theme.accent):Lerp(C(240,246,255),.72) end
    -- Distinct scenic silhouettes, all beyond the playable 80x80 floor.
    if key=="space" then
        for _,side in ipairs({-1,1}) do
            for j=-2,2 do
                local z=j*13
                p(m,"Hull rib",Vector3.new(.4,10,1.2),CFrame.new(side*48,8,z),C(105,115,155),Enum.Material.Metal)
                p(m,"Docking beacon",Vector3.new(.65,.65,.65),CFrame.new(side*48,13.2,z),C(95,244,210),Enum.Material.Neon,Enum.PartType.Ball)
            end
        end
        for _,side in ipairs({-1,1}) do
            p(m,"Station wing",Vector3.new(8,6,40),CFrame.new(side*49,6,0),C(72,89,137),Enum.Material.Metal)
            for j=-3,3 do p(m,"Station window",Vector3.new(.4,2.8,4),CFrame.new(side*44.8,7,j*5),C(95,205,246),Enum.Material.Neon) end
        end
        for i=1,6 do
            local x=(i-3.5)*16;local z=-54-(i%2)*6
            p(m,"Planet",Vector3.new(7+i%3*3,7+i%3*3,7+i%3*3),CFrame.new(x,19+i%3*4,z),C(78+i*23,91+i*12,176+i*8),Enum.Material.Neon,Enum.PartType.Ball)
        end
        for i=1,28 do
            p(m,"Star",Vector3.new(.5,.5,.5),CFrame.new((i*37%110)-55,18+i*13%24,-62),C(223,235,255),Enum.Material.Neon,Enum.PartType.Ball)
        end
    elseif key=="island" then
        for _,side in ipairs({-1,1}) do
            p(m,"Sand shore",Vector3.new(11,1,84),CFrame.new(side*46,-.5,0),C(232,205,146),Enum.Material.Sand)
            for j=-2,2 do
                p(m,"Beach umbrella pole",Vector3.new(.18,5,.18),CFrame.new(side*47,2,j*14),C(235,226,188))
                p(m,"Beach umbrella",Vector3.new(4,.65,4),CFrame.new(side*47,4.6,j*14),j%2==0 and C(251,146,117) or C(73,189,191),Enum.Material.SmoothPlastic,Enum.PartType.Ball)
            end
        end
        for _,x in ipairs({-46,-35,35,46}) do
            local z=-46
            p(m,"Palm trunk",Vector3.new(1.3,12,1.3),CFrame.new(x,5,z)*CFrame.Angles(0,0,math.rad(x>0 and 8 or -8)),C(137,92,57))
            for i=1,6 do
                local a=i*math.pi/3
                p(m,"Palm leaf",Vector3.new(2,.5,8),CFrame.new(x+math.sin(a)*3.3,11,z+math.cos(a)*3.3)*CFrame.Angles(.22,a,0),C(58,161,101))
            end
        end
        for i=1,9 do
            local x=(i-5)*11;local z=48+(i%3)*5
            p(m,"Sea foam",Vector3.new(6,.11,1.2),CFrame.new(x,-1.42,z),C(187,234,228))
        end
        p(m,"Ocean",Vector3.new(136,.4,136),CFrame.new(0,-1.7,0),C(38,148,178),Enum.Material.SmoothPlastic)
    elseif key=="castle" then
        for _,side in ipairs({-1,1}) do
            p(m,"Outer rampart",Vector3.new(4,8,70),CFrame.new(side*48,3.5,0),C(107,95,117),Enum.Material.Slate)
            for j=-5,5 do p(m,"Rampart crenel",Vector3.new(4,2,3),CFrame.new(side*48,8,j*6),C(130,118,140),Enum.Material.Slate) end
        end
        for i=1,5 do
            local x=(i-3)*15
            p(m,"Castle arch pier",Vector3.new(2.5,9,2),CFrame.new(x,4,-48),C(127,114,138),Enum.Material.Slate)
            p(m,"Torch",Vector3.new(.65,1.2,.65),CFrame.new(x,6.4,-46.6),C(255,177,81),Enum.Material.Neon)
        end
        for _,x in ipairs({-46,46}) do
            for _,z in ipairs({-46,46}) do
                p(m,"Castle tower",Vector3.new(8,17,8),CFrame.new(x,8,z),C(112,101,126),Enum.Material.Slate)
                for dx=-1,1 do for dz=-1,1 do if math.abs(dx)==1 or math.abs(dz)==1 then
                    p(m,"Battlement",Vector3.new(2,2,2),CFrame.new(x+dx*3,17,z+dz*3),C(133,120,145),Enum.Material.Slate)
                end end end
                p(m,"Golden banner",Vector3.new(3.5,7,.3),CFrame.new(x,11,z<0 and z+4.2 or z-4.2),C(183,112,56))
            end
        end
    end
end
return T
