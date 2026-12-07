-- Authored, theme-specific route geometry. Central bank/spawns stay clear.
local Plan=require(game:GetService("ReplicatedStorage").Shared.RoutePlan)
local Routes={}
function Routes.build(map,id,theme,part,ramp,pad,pads,orbNodes)
    local landmarks={}
    local function block(name,x,y,z,sx,sy,sz,material,collide,color)
        return part(map,name,Vector3.new(sx,sy,sz),CFrame.new(x,y,z),color or theme.ground:Lerp(theme.accent,.22),material or Enum.Material.Metal,collide)
    end
    local function deck(name,x,z,w,d,h,mat)
        block(name,x,h-.5,z,w,1,d,mat,true)
        local left=Vector3.new(x-w/2-10,.35,z)
        local right=Vector3.new(x+w/2+10,.35,z)
        ramp(map,left,Vector3.new(x-w/2,h-.35,z),d,theme.ground:Lerp(theme.accent,.2))
        ramp(map,right,Vector3.new(x+w/2,h-.35,z),d,theme.ground:Lerp(theme.accent,.2))
        block(name.." light",x,h+.06,z-d/2+.15,w,.12,.24,Enum.Material.Neon,false,theme.accent)
        block(name.." light",x,h+.06,z+d/2-.15,w,.12,.24,Enum.Material.Neon,false,theme.accent)
        table.insert(orbNodes,{pos=Vector3.new(x,h+2,z),elevated=true})
        table.insert(landmarks,{name=name,pos=Vector3.new(x,0,z)})
    end
    if id=="stadium" then
        -- A split north sprint circuit and inner/outer lane choice.
        for _,x in ipairs({-18,18}) do
            block("Track divider",x,1.4,-39,2,2.8,18,Enum.Material.Metal,true)
            block("Track edge",x,2.9,-39,2.1,.15,18,Enum.Material.Neon,false,theme.accent)
        end
        block("North sprint lane",0,.09,-41,12,.12,20,Enum.Material.Neon,false,theme.accent).Transparency=.65
        table.insert(pads,pad(map,Vector3.new(0,0,-37),"speed"))
        table.insert(landmarks,{name="Sprint lane",pos=Vector3.new(0,0,-40)})
    elseif id=="sky" then
        -- Elevated cross-deck gives a continuous alternative to the ground route.
        deck("Sky bridge",0,-42,22,8,5.2,Enum.Material.Metal)
        table.insert(pads,pad(map,Vector3.new(0,5.2,-42),"jump"))
    elseif id=="temple" then
        -- Branching north ruin courtyard with three accessible archways.
        for _,x in ipairs({-19,0,19}) do
            block("Ruined pillar",x,2,-43,3,4,4,Enum.Material.Sandstone,true)
            block("Ancient lintel",x,4.3,-43,4.2,.55,5.2,Enum.Material.Sandstone,false,theme.accent)
        end
        for _,x in ipairs({-11,11}) do
            block("Courtyard wall",x,1.3,-48,10,2.6,1.8,Enum.Material.Sandstone,true)
        end
        table.insert(landmarks,{name="Ruined courtyard",pos=Vector3.new(0,0,-44)})
    elseif id=="reactor" then
        -- Parallel machinery islands force a choice of open lanes.
        for _,x in ipairs({-17,17}) do
            block("Coolant manifold",x,1.8,-43,9,3.6,12,Enum.Material.Metal,true)
            for j=1,3 do block("Manifold vent",x,3.7,-47+j*3,8,.16,.45,Enum.Material.Neon,false,theme.accent) end
        end
        table.insert(pads,pad(map,Vector3.new(0,0,-41),"speed"))
        table.insert(landmarks,{name="Coolant corridor",pos=Vector3.new(0,0,-43)})
    elseif id=="frost" then
        -- Research tunnel with a ground opening and a raised alternate walkway.
        for _,x in ipairs({-16,16}) do
            block("Ice tunnel wall",x,2.2,-43,4,4.4,14,Enum.Material.Ice,true)
        end
        block("Ice canopy",0,8,-43,31,1,14,Enum.Material.Ice,false).Transparency=.55
        deck("Research walk",0,-36,15,7,3.8,Enum.Material.Metal)
        table.insert(landmarks,{name="Ice tunnel",pos=Vector3.new(0,0,-44)})
    else
        -- Container slalom, with sightlines through cargo gaps.
        for i,x in ipairs({-25,-9,9,25}) do
            local z=i%2==0 and -47 or -38
            block("Cargo container",x,1.6,z,7.5,3.2,7,Enum.Material.Metal,true)
            for j=-1,1 do block("Container rib",x+j*2.4,1.6,z-3.55,.18,3.1,.12,Enum.Material.Metal,false,theme.accent) end
        end
        table.insert(landmarks,{name="Container slalom",pos=Vector3.new(0,0,-42)})
    end
    for _,link in ipairs(Plan.connectors(id)) do
        if link.bridge then
            local pos=Vector3.new(table.unpack(link.bridge)); local size=Vector3.new(table.unpack(link.size))
            part(map,"Sky connector",size,CFrame.new(pos),theme.ground:Lerp(theme.accent,.25),Enum.Material.Metal,true)
            for side=-1,1,2 do part(map,"Sky connector edge",Vector3.new(.18,.14,size.Z),CFrame.new(pos+Vector3.new(side*2.35,.58,0)),theme.accent,Enum.Material.Neon,false) end
        else
            local from=Vector3.new(table.unpack(link.from)); local to=Vector3.new(table.unpack(link.to))
            local surface=ramp(map,from,to,link.width,theme.ground:Lerp(theme.accent,.26))
            for side=-1,1,2 do
                part(map,"Connector rail light",Vector3.new(.16,.12,surface.Size.Z),surface.CFrame*CFrame.new(side*(link.width/2-.2),.59,0),theme.accent,Enum.Material.Neon,false)
            end
            table.insert(landmarks,{name="Interior connector",pos=to})
        end
    end
    return landmarks
end
return Routes
