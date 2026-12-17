-- Authored, theme-specific route geometry. Central bank/spawns stay clear.
local Plan=require(game:GetService("ReplicatedStorage").Shared.RoutePlan)
local Layout=require(game:GetService("ReplicatedStorage").Shared.ArenaLayoutPlan)
local Rules=require(game:GetService("ReplicatedStorage").Shared.Rules)
local Rush=require(game:GetService("ReplicatedStorage").Shared.RushRules)
local Identity=require(game:GetService("ReplicatedStorage").Shared.IdentityRules)
local Routes={}
-- Screen the real static map before adding any obstacle. Both ordinary
-- walking alternatives and all launch-trigger offsets must remain clear.
-- One coherent terrace, not a collection of decorative dead-end devices.
function Routes.bankCut(map,id,theme,part,Clarity)
    local cfg=Identity.Config[id]
    local spec=Plan.ReturnCut
    local audit=Plan.cutAudit(cfg.vertical,workspace.Gravity,Rules.BaseSpeed,Rush.RailSpeed,Rules.BankRadius,cfg.glide or 1.25)
    if not audit.qualified then return nil end
    local solids=Clarity.solids(map.folder,map.mechanism)
    local mech=map.mechanism
    if not mech.retired then
        -- Reserve the active mechanism's entire envelope, even when it is
        -- noncolliding or the gate is temporarily open.
        local half=mech.lane and 11 or 4
        table.insert(solids,{part=mech.folder,bounds={x=mech.origin.X,y=3,z=mech.origin.Z,hx=5,hy=3,hz=half}})
    end
    local ray=RaycastParams.new(); ray.FilterType=Enum.RaycastFilterType.Include
    ray.FilterDescendantsInstances={map.folder}; ray.RespectCanCollide=true
    local function ground(p,obstacles,r)
        if math.abs(p.X)>54.1 or math.abs(p.Z)>54.1 then return false end
        if Clarity.obstruction({x=p.X,y=0,z=p.Z,radius=r or 1.5,height=5.5},obstacles) then return false end
        local hit=workspace:Raycast(p+Vector3.new(0,2,0),Vector3.new(0,-4,0),ray)
        return hit~=nil and math.abs(hit.Position.Y)<.55
    end
    local function walk(a,b,obstacles)
        local n=math.max(1,math.ceil((b-a).Magnitude/1.4))
        for j=0,n do if not ground(a:Lerp(b,j/n),obstacles) then return false end end
        return true
    end
    local north,south=-Vector3.zAxis,Vector3.zAxis
    local dirs=(id=="sky" or id=="harbor") and {south,north,Vector3.xAxis,-Vector3.xAxis} or {north,south,Vector3.xAxis,-Vector3.xAxis}
    for _,outward in ipairs(dirs) do
        local right=Vector3.new(outward.Z,0,-outward.X)
        local function pt(x,z) return right*x+outward*z end
        local wall=pt(0,spec.depth)
        local halfX=math.abs(right.X)*spec.half+math.abs(outward.X)*spec.thickness/2
        local halfZ=math.abs(right.Z)*spec.half+math.abs(outward.Z)*spec.thickness/2
        local free=true
        for x=-spec.half,spec.half,1 do
            if not ground(pt(x,spec.depth),solids,1.05) then free=false; break end
        end
        local proposed=table.clone(solids)
        table.insert(proposed,{part=map.folder,bounds={x=wall.X,y=spec.height/2,z=wall.Z,hx=halfX,hy=spec.height/2,hz=halfZ}})
        local entry=pt(0,spec.entry); local seed=pt(0,spec.runup)
        local flight=2*cfg.vertical/workspace.Gravity
        local landing=pt(0,spec.entry-Rush.RailSpeed*flight)
        if free then
            for _,x in ipairs({-2,0,2}) do for _,z in ipairs({52,53,54}) do
                if not walk(pt(x,z),seed,proposed) or not walk(seed,entry,proposed) then free=false end
                -- Validate both measured walking bypass polylines, not an
                -- assumed longer route or a made-up pathfinding penalty.
                for _,side in ipairs({-1,1}) do
                    local ex=side*(spec.half+spec.clearance)
                    local a=pt(ex,spec.depth+spec.thickness/2+spec.clearance)
                    local b=pt(ex,spec.depth-spec.thickness/2-spec.clearance)
                    local endPos=b.Unit*Rules.BankRadius
                    if not walk(pt(x,z),a,proposed) or not walk(a,b,proposed) or not walk(b,endPos,proposed) then free=false end
                end
            end end
        end
        if free then
            -- The live entry trigger tolerates offsets; verify every edge of
            -- that envelope and its bankward egress, with conservative torso
            -- clearance. The same fixed launch impulse is used by all runners.
            for _,along in ipairs({-2.4,0,2.4}) do for _,across in ipairs({-1.25,0,1.25}) do
                local start=entry+outward*along+right*across
                for j=0,math.ceil(flight/.025) do
                    local t=math.min(flight,j*.025)
                    local q=start-outward*(Rush.RailSpeed*t)
                    local h=cfg.vertical*t-.5*workspace.Gravity*t*t
                    if Clarity.obstruction({x=q.X,y=h,z=q.Z,radius=1.5,height=5.5},proposed) then free=false end
                end
                local finish=landing+outward*along+right*across
                if not ground(finish,proposed) or not walk(finish,finish.Unit*Rules.BankRadius,proposed) then free=false end
            end end
        end
        if free then
            local folder=Instance.new("Folder"); folder.Name="Bank return terrace"; folder.Parent=map.folder
            local cf=CFrame.lookAt(wall+Vector3.new(0,spec.height/2,0),wall+Vector3.new(0,spec.height/2,0)+outward)
            local material=id=="temple" and Enum.Material.Sandstone or (id=="frost" and Enum.Material.Ice or (id=="harbor" and Enum.Material.WoodPlanks or Enum.Material.Metal))
            local divider=part(folder,"Return terrace divider",Vector3.new(spec.half*2,spec.height,spec.thickness),cf,theme.ground:Lerp(Color3.fromRGB(18,25,35),.28),material,true)
            divider:SetAttribute("OrbRushBankCut",true)
            part(folder,"Terrace coping",Vector3.new(spec.half*2,.12,spec.thickness+.10),cf+Vector3.new(0,spec.height/2+.04,0),theme.accent:Lerp(theme.ground,.50),Enum.Material.SmoothPlastic,false)
            -- A quiet matte outer court reads as one intentional pickup
            -- terrace, not another neon lane. Noncolliding visual only.
            local court=pt(0,(spec.depth+spec.thickness/2+55)/2)
            local courtCf=CFrame.lookAt(court+Vector3.new(0,.018,0),court+Vector3.new(0,.018,0)+outward)
            part(folder,"Return court inlay",Vector3.new(spec.half*2-.6,.025,55-spec.depth-spec.thickness/2),courtCf,theme.ground:Lerp(theme.accent,.11),Enum.Material.SmoothPlastic,false)
            -- The only bright markings identify the two walking exits.
            for _,side in ipairs({-1,1}) do
                local marker=pt(side*(spec.half+2.4),spec.depth)
                part(folder,"Walkaround entry",Vector3.new(1.1,.06,4),CFrame.lookAt(marker+Vector3.new(0,.05,0),marker+Vector3.new(0,.05,0)+outward),theme.accent:Lerp(theme.ground,.45),Enum.Material.SmoothPlastic,false)
            end
            return {entry=entry,direction=-outward,landing=landing,seed=seed,outward=outward,right=right,bankJourney=true,audit=audit,wall=wall}
        end
    end
    -- No wall and no launch ring when either geometry or timing fails.
    return nil
end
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
            -- The route carries the arena's card accent (thin, soft glow); the
            -- gold bank and orbs stay the brightest things on the field.
            part(folder,name.." edge light",Vector3.new(.22,.10,half*2),CFrame.lookAt(edge,edge+direction),theme.accent,Enum.Material.Neon,false).Transparency=.42
        end
        -- All top surfaces are collectible routes, not scenery. One reward
        -- node per deck, plus a permanent floor-level return path.
        table.insert(orbNodes,{pos=center+Vector3.new(0,2,0),elevated=true})
        table.insert(route.landmarks,{name=name,pos=center})
        table.insert(route.decks,routeDeck)
    end
    -- Physical deck outlines communicate the route. No redundant floor paths.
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
    if id=="stadium" then
        table.insert(pads,pad(map,Vector3.new(0,0,-37),"speed"))
        table.insert(landmarks,{name="Sprint lane",pos=Vector3.new(0,0,-40)})
    elseif id=="sky" then
        deck("Sky bridge",0,-42,22,8,5.2,Enum.Material.Metal)
        table.insert(pads,pad(map,Vector3.new(0,5.2,-42),"jump"))
    elseif id=="temple" then
        table.insert(landmarks,{name="Open courtyard",pos=Vector3.new(0,0,-44)})
    elseif id=="reactor" then
        table.insert(pads,pad(map,Vector3.new(0,0,-41),"speed"))
        table.insert(landmarks,{name="Coolant corridor",pos=Vector3.new(0,0,-43)})
    elseif id=="frost" then
        deck("Research walk",0,-36,15,7,3.8,Enum.Material.Metal)
        table.insert(landmarks,{name="Research walk",pos=Vector3.new(0,0,-36)})
    else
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
