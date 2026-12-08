-- Art-directed exterior set pieces with coherent moving assemblies.
-- No collision, raycast, touch or movement of authoritative objects.
local Tags=game:GetService("CollectionService")
local K={}
function K.build(map,id,theme)
    local folder=Instance.new("Folder"); folder.Name="Animated arena set pieces"; folder.Parent=map.scenery
    local base=theme.ground:Lerp(Color3.fromRGB(38,47,61),.25)
    local white=Color3.fromRGB(233,242,249)
    local accent=theme.accent
    local result={folder=folder,parts={},kinds={}}
    local function piece(name,pivot,offset,size,color,material,kind,phase,rotation,alpha)
        local p=Instance.new("Part"); p.Name=name; p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
        p.Size=size; p.CFrame=CFrame.new(pivot+offset)*(rotation or CFrame.identity); p.Color=color; p.Material=material or Enum.Material.Metal
        p.Transparency=alpha or 0; p:SetAttribute("DetailDistance",240)
        p:SetAttribute("SceneMotion",kind); p:SetAttribute("ScenePivot",pivot); p:SetAttribute("ScenePhase",phase or 0); p:SetAttribute("SceneAlpha",p.Transparency)
        p.Parent=folder
        Tags:AddTag(p,"OrbRushSceneDetail")
        table.insert(result.parts,p); result.kinds[kind]=true
        return p
    end
    local function v(x,y,z) return Vector3.new(x,y,z) end
    if id=="stadium" then
        -- Pace cars circulate behind the grandstands; staggered timing
        -- lights read as a running score strip rather than a strobe.
        for side=-1,1,2 do
            local p=v(0,1.2,side*82)
            local phase=side==1 and 0 or math.pi*3
            piece("Pace vehicle chassis",p,v(0,0,0),v(8,1.3,3.6),base,nil,"pace",phase)
            piece("Pace vehicle cockpit",p,v(-.7,1.0,0),v(3.4,1.1,2.5),white,Enum.Material.Glass,"pace",phase,nil,.15)
            piece("Pace vehicle luminous nose",p,v(4.1,0,0),v(.25,.65,3.1),accent,Enum.Material.Neon,"pace",phase)
        end
        for n=1,9 do
            local p=v((n-5)*7,20,-77)
            piece("Race gantry chase panel",p,v(0,0,0),v(5.3,.6,.25),accent,Enum.Material.Neon,"raceLight",-n*.6,nil,.38)
        end
    elseif id=="sky" then
        for side=-1,1,2 do
            local p=v(side*20,12,side*87)
            local phase=side==1 and 0 or 4
            piece("Survey drone fuselage",p,v(0,0,0),v(4.5,1.2,2.2),white,nil,"skyDrone",phase)
            piece("Survey drone wing",p,v(0,0,0),v(1.1,.23,8.5),base,nil,"skyDrone",phase)
            for s=-1,1,2 do piece("Survey drone thruster",p,v(-.8,-.5,s*3),v(1.8,.55,1.5),accent,Enum.Material.Neon,"skyDrone",phase) end
            local engine=v(side*20,1,-89)
            for j=1,6 do
                local angle=j*math.pi/3
                piece("Suspension engine vane",engine,v(math.cos(angle)*4,0,math.sin(angle)*4),v(2,.4,1.2),accent,Enum.Material.Neon,"skyEngine",phase,CFrame.Angles(0,-angle,0),.18)
            end
        end
    elseif id=="temple" then
        local center=v(0,15,-89)
        piece("Levitating relic",center,v(0,0,0),v(4.5,4.5,4.5),accent,Enum.Material.Neon,"relic",0,CFrame.Angles(0,math.pi/4,math.pi/4),.15)
        for j=1,12 do
            local angle=j*math.pi/6
            piece("Orbiting sanctuary glyph",center,v(math.cos(angle)*6,math.sin(angle)*6,0),v(1.15,.42,.45),Color3.fromRGB(224,193,110),Enum.Material.Neon,"glyph",0,CFrame.Angles(0,0,angle),.2)
        end
        for side=-1,1,2 do
            local p=v(side*22,9,84)
            piece("Relic court floating shard",p,v(0,0,0),v(2.2,3.5,2.2),accent,Enum.Material.Neon,"relic",side*2,CFrame.Angles(0,0,.4),.25)
        end
    elseif id=="reactor" then
        for side=-1,1,2 do
            local p=v(side*18,12,-84)
            local hub=piece("Vent turbine hub",p,v(0,0,0),v(2,2,1.2),white,nil,"turbine",side*1.1)
            for j=1,6 do
                local angle=j*math.pi/3
                piece("Vent turbine blade",p,v(math.cos(angle)*3.2,math.sin(angle)*3.2,0),v(4.1,.58,.65),base,nil,"turbine",side*1.1,CFrame.Angles(0,0,angle+.28))
            end
            local p2=v(side*31,10,82)
            piece("Coolant piston rod",p2,v(0,0,0),v(1.6,8,1.6),white,nil,"piston",side*2)
            piece("Coolant piston collar",p2,v(0,4,0),v(3.4,1.4,3.4),accent,Enum.Material.Neon,"piston",side*2)
        end
    elseif id=="frost" then
        for side=-1,1,2 do
            local p=v(side*19,11,-83)
            piece("Polar radar dish",p,v(0,1,0),v(6.5,.8,4.5),white,Enum.Material.Metal,"scanner",side*2,CFrame.Angles(.5,0,0))
            piece("Polar radar receiver",p,v(0,1.7,2),v(.5,.5,2.6),accent,Enum.Material.Neon,"scanner",side*2)
        end
        for j=1,7 do
            local p=v((j-4)*7,4+(j%3)*2,84)
            piece("Ice shelf glint",p,v(0,0,0),v(.6,2.7,.6),accent,Enum.Material.Neon,"crystal",j*.9,CFrame.Angles(0,0,.18*(j%2==0 and 1 or -1)),.4)
        end
    else
        for side=-1,1,2 do
            local p=v(side*13,12,-84)
            local phase=side*3
            piece("Crane moving trolley",p,v(0,12.5,0),v(3.2,1.1,2.2),base,nil,"cargo",phase)
            piece("Crane suspended cable",p,v(0,6,0),v(.22,12,.22),white,nil,"cargo",phase)
            piece("Crane spreader bar",p,v(0,-.3,0),v(7,.65,3.3),accent,nil,"cargo",phase)
            piece("Crane suspended container",p,v(0,-2.0,0),v(6.8,2.7,3.2),base,Enum.Material.Metal,"cargo",phase)
            for n=1,3 do piece("Container rib",p,v((n-2)*2,-2,1.65),v(.16,2.5,.12),white,nil,"cargo",phase) end
        end
        for n=1,5 do
            local p=v((n-3)*12,-.4,83)
            piece("Harbor wake",p,v(0,0,0),v(9,.05,.38),accent,Enum.Material.Neon,"waterWake",n*.8,nil,.65)
        end
    end
    map.kinetics=result
    return result
end
return K
