-- Reusable layered environment kit. All parts are presentation-only.
local Art={}
local function cube(parent,part,name,cf,size,color,mat)
    return part(parent,name,size,cf,color,mat,false)
end
function Art.pylon(parent,part,position,height,color,base)
    local cf=CFrame.new(position)
    cube(parent,part,"Pylon plinth",cf*CFrame.new(0,.3,0),Vector3.new(5,.6,5),base,Enum.Material.Metal)
    cube(parent,part,"Pylon collar",cf*CFrame.new(0,.85,0),Vector3.new(3.7,.5,3.7),base:Lerp(color,.18),Enum.Material.Metal)
    local body=cube(parent,part,"Pylon body",cf*CFrame.new(0,height/2+1,0),Vector3.new(2.5,height,2.5),base,Enum.Material.Metal)
    for i=1,4 do
        local face=cf*CFrame.Angles(0,i*math.pi/2,0)*CFrame.new(0,height/2+1,-1.29)
        cube(parent,part,"Pylon face inset",face,Vector3.new(1.8,height-.65,.08),base:Lerp(Color3.new(0,0,0),.26),Enum.Material.Metal)
        cube(parent,part,"Pylon energy strip",face*CFrame.new(0,0,-.06),Vector3.new(.22,height-.95,.10),color,Enum.Material.Neon).Transparency=.18
    end
    cube(parent,part,"Pylon top collar",cf*CFrame.new(0,height+1.2,0),Vector3.new(3.3,.45,3.3),base,Enum.Material.Metal)
    local cap=cube(parent,part,"Landmark crown",cf*CFrame.new(0,height+1.7,0),Vector3.new(3.1,.55,3.1),color,Enum.Material.Neon)
    cap.Transparency=.22
    return body
end
function Art.vault(parent,part,center,color)
    -- Broken, elevated crown leaves the center open for camera and traversal.
    for i=1,12 do
        local a=i*math.pi/6
        local cf=CFrame.new(center+Vector3.new(math.cos(a)*10.1,5.7,math.sin(a)*10.1))*CFrame.Angles(0,-a,0)
        cube(parent,part,"Vault crown housing",cf,Vector3.new(.55,.55,3.5),Color3.fromRGB(62,53,61),Enum.Material.Metal)
        cube(parent,part,"Vault ring segment",cf*CFrame.new(0,.33,0),Vector3.new(.28,.12,3.2),color,Enum.Material.Neon).Transparency=.26
    end
end
function Art.pad(parent,part,pos,color)
    for i=1,6 do
        local a=i*math.pi/3
        local cf=CFrame.new(pos+Vector3.new(math.cos(a)*3.55,.20,math.sin(a)*3.55))*CFrame.Angles(0,-a,0)
        cube(parent,part,"Pad socket",cf,Vector3.new(.45,.32,1.22),Color3.fromRGB(52,67,86),Enum.Material.Metal)
        cube(parent,part,"Pad socket light",cf*CFrame.new(0,.2,0),Vector3.new(.26,.07,.92),color,Enum.Material.Neon)
    end
end
return Art
