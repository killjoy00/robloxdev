-- Authored, theme-specific route geometry. Central bank/spawns stay clear.
local Plan=require(game:GetService("ReplicatedStorage").Shared.RoutePlan)
local Layout=require(game:GetService("ReplicatedStorage").Shared.ArenaLayoutPlan)
local Routes={}
function Routes.topology(map,id,theme,part,ramp,orbNodes)
    local cfg=Layout.Maps[id]; local folder=Instance.new("Folder"); folder.Name="Playable topology - "..cfg.name; folder.Parent=map
    local route={name=cfg.name,folder=folder,decks={},landmarks={}}
    local mat=Enum.Material[cfg.material]
    local color=theme.ground:Lerp(theme.accent,.27)
    for _,spec in ipairs(cfg.decks) do
        local name,x,z,w,d,h,axis,run=table.unpack(spec)
        local center=Vector3.new(x,h,z); local direction=axis=="x" and Vector3.xAxis or Vector3.zAxis
        local half=(axis=="x" and w or d)/2; local across=axis=="x" and d or w
        local deck=part(folder,name,Vector3.new(w,1,d),CFrame.new(center-Vector3.new(0,.5,0)),color,mat,true)
        deck:SetAttribute("OrbRushRouteDeck",true)
        local routeDeck={part=deck,pos=center,ramps={},axis=direction,half=half,run=run}
        for _,side in ipairs({-1,1}) do
            local outward=direction*side
            local top=center+outward*half-Vector3.new(0,.35,0)
            local base=Vector3.new(top.X,0.35,top.Z)+outward*run
            local surface=ramp(folder,base,top,across,color); surface.Name=name.." access ramp"
            table.insert(routeDeck.ramps,{part=surface,base=base,top=top})
        end
        local right=Vector3.new(direction.Z,0,-direction.X)
        for _,side in ipairs({-1,1}) do
            local edge=center+right*(across/2-.15)*side+Vector3.new(0,.06,0)
            part(folder,name.." edge light",Vector3.new(.16,.10,half*2),CFrame.lookAt(edge,edge+direction),theme.accent,Enum.Material.Neon,false).Transparency=.28
        end
        -- All top surfaces are collectible routes, not scenery. One reward
        -- node per deck, plus a permanent floor-level return path.
        table.insert(orbNodes,{pos=center+Vector3.new(0,2,0),elevated=true})
        table.insert(route.landmarks,{name=name,pos=center})
        table.insert(route.decks,routeDeck)
    end
    local markings=Instance.new("Folder"); markings.Name="Arena-specific route markings"; markings.Parent=folder
    for _,path in ipairs(cfg.lanes) do
        for j=2,#path do
            local a=Vector3.new(path[j-1][1],.065,path[j-1][2]); local b=Vector3.new(path[j][1],.065,path[j][2])
            local strip=part(markings,cfg.name.." route",Vector3.new(.30,.06,(b-a).Magnitude),CFrame.lookAt((a+b)*.5,b),theme.accent,Enum.Material.Neon,false)
            strip.Transparency=.40
            for n=1,math.floor((b-a).Magnitude/7) do
                local p=a:Lerp(b,n/(math.floor((b-a).Magnitude/7)+1)); local arrow=part(markings,"Route direction",Vector3.new(1.8,.04,.35),CFrame.lookAt(p,p+b-a),theme.accent,Enum.Material.Neon,false); arrow.Transparency=.55
            end
        end
    end
    return route
end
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
    -- Keep real decks/ramps, remove decorative collidable dividers,
    -- machinery, walls and cargo that used to interrupt pad approaches.
    -- Floor markings preserve the themed route identities.
    local function stripe(name,x,z,w,d,color)
        local p=block(name,x,.035,z,w,.045,d,Enum.Material.SmoothPlastic,false,color or theme.accent)
        p.Transparency=.68
    end
    if id=="stadium" then
        for _,x in ipairs({-18,18}) do stripe("Sprint lane edge",x,-39,.3,18) end
        stripe("North sprint lane",0,-41,12,20)
        table.insert(pads,pad(map,Vector3.new(0,0,-37),"speed"))
        table.insert(landmarks,{name="Sprint lane",pos=Vector3.new(0,0,-40)})
    elseif id=="sky" then
        deck("Sky bridge",0,-42,22,8,5.2,Enum.Material.Metal)
        table.insert(pads,pad(map,Vector3.new(0,5.2,-42),"jump"))
    elseif id=="temple" then
        for _,x in ipairs({-19,0,19}) do stripe("Courtyard mosaic",x,-43,4,4) end
        table.insert(landmarks,{name="Open courtyard",pos=Vector3.new(0,0,-44)})
    elseif id=="reactor" then
        for _,x in ipairs({-17,17}) do stripe("Coolant floor stripe",x,-43,.5,12) end
        table.insert(pads,pad(map,Vector3.new(0,0,-41),"speed"))
        table.insert(landmarks,{name="Coolant corridor",pos=Vector3.new(0,0,-43)})
    elseif id=="frost" then
        deck("Research walk",0,-36,15,7,3.8,Enum.Material.Metal)
        table.insert(landmarks,{name="Research walk",pos=Vector3.new(0,0,-36)})
    else
        for _,x in ipairs({-25,-9,9,25}) do stripe("Cargo lane",x,-42,.28,12) end
        table.insert(landmarks,{name="Cargo lanes",pos=Vector3.new(0,0,-42)})
    end
    for _,link in ipairs(id=="sky" and Plan.connectors(id) or {}) do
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
