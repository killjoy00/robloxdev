-- Shared Roblox-native hulls: viewport combat and world-space hangar displays.
local RS=game:GetService("ReplicatedStorage")
local Campaign=require(RS:WaitForChild("Shared"):WaitForChild("Campaign"))
local Art={}
local Career=require(RS:WaitForChild("Shared"):WaitForChild("Career"))
local Identity=Career.Identity
local Expeditions=require(RS:WaitForChild("Shared"):WaitForChild("Expeditions"))
local Continuation=require(RS:WaitForChild("Shared"):WaitForChild("Continuation"))
local Endless=Continuation.Endless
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
local Hulls=require(RS:WaitForChild("Shared"):WaitForChild("Hulls"))
local plastic=Enum.Material.SmoothPlastic
local enemyWorld={
    ion_frigate=2,corroder=2,disruptor=2,arc_spire=2,storm_weaver=2,boss2=2,
    forge_turret=3,slag_bomber=3,ember_hunter=3,splitter=3,splitling=3,boss3=3,
    phase_stalker=4,void_lancer=4,gravity_sentinel=4,echo_carrier=4,boss4=4,
    archive_relay=5,archive_shard=5,archive_courier=5,boss_warden=5,
}
local heavy={gunship=true,carrier=true,shieldguard=true,station=true,arc_spire=true,forge_turret=true,slag_bomber=true,gravity_sentinel=true,echo_carrier=true}
local identity=CFrame.new()
-- One angled plate: any 3D triangle becomes one or two thin wedges. Slivers are skipped.
local function plate(parent,a,b,c,thickness,tint,frame,alpha)
    local ab,ac,bc=b-a,c-a,c-b
    local d1,d2,d3=ab:Dot(ab),ac:Dot(ac),bc:Dot(bc)
    if d1>d2 and d1>d3 then a,c=c,a elseif d2>d3 and d2>d1 then a,b=b,a end
    ab,ac,bc=b-a,c-a,c-b
    local cross=ac:Cross(ab)
    if cross.Magnitude<.0004 then return end
    local right=cross.Unit;local up=bc:Cross(right).Unit;local back=bc.Unit
    local height=math.abs(ab:Dot(up));local sink=right*(right.Y>0 and -1 or 1)*thickness*.5
    local w1,w2=math.abs(ab:Dot(back)),math.abs(ac:Dot(back))
    if w1>.02 then make(parent,"WedgePart",Vector3.new(thickness,height,w1),tint,frame*CFrame.fromMatrix((a+b)*.5+sink,right,up,back),plastic,alpha) end
    if w2>.02 then make(parent,"WedgePart",Vector3.new(thickness,height,w2),tint,frame*CFrame.fromMatrix((a+c)*.5+sink,-right,up,-back),plastic,alpha) end
end
-- Surface heights let panels, lights and liveries follow the plates beneath them.
local decks=setmetatable({},{__mode="k"})
local function surfaceHeight(surface,x,z)
    x=math.abs(x);local best
    for _,t in ipairs(surface) do
        if t.radius then
            if (x-t.x)^2+(z-t.z)^2<=t.radius^2 then best=math.max(best or t.y,t.y) end
        else
            local a,b,c=t[1],t[2],t[3]
            local d=(b.Z-c.Z)*(a.X-c.X)+(c.X-b.X)*(a.Z-c.Z)
            if math.abs(d)>1e-6 then
                local u=((b.Z-c.Z)*(x-c.X)+(c.X-b.X)*(z-c.Z))/d
                local v=((c.Z-a.Z)*(x-c.X)+(a.X-c.X)*(z-c.Z))/d
                if u>-.02 and v>-.02 and u+v<1.02 then
                    local y=u*a.Y+v*b.Y+(1-u-v)*c.Y;best=math.max(best or y,y)
                end
            end
        end
    end
    return best or .1
end
local function strip(parent,surface,x1,z1,x2,z2,width,tint,scale,frame,side)
    local a=Vector3.new(x1*side,surfaceHeight(surface,x1,z1)+.035,z1)*scale
    local b=Vector3.new(x2*side,surfaceHeight(surface,x2,z2)+.035,z2)*scale
    return make(parent,"Part",Vector3.new(width*scale,.05*scale,(b-a).Magnitude),tint,frame*CFrame.lookAt((a+b)*.5,b),neon)
end
local function panel(parent,surface,points,tint,scale,frame,side)
    local v={}
    for i=1,#points,2 do table.insert(v,Vector3.new(points[i]*side,surfaceHeight(surface,points[i],points[i+1])+.03,points[i+1])*scale) end
    for i=2,#v-1 do plate(parent,v[1],v[i],v[i+1],.05*scale,tint,frame) end
end
local function sphere(p)
    local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.Sphere;mesh.Parent=p;return p
end
local function assemble(m,ops,tints,scale,frame,belly)
    local surface={}
    local function point(x,y,z) return Vector3.new(x,y,z)*scale end
    local function face(a,b,c,thickness,tint)
        table.insert(surface,{a,b,c})
        for side=-1,1,2 do
            local flip=Vector3.new(side,1,1)
            plate(m,a*flip*scale,b*flip*scale,c*flip*scale,thickness*scale,tint,frame)
        end
    end
    local function each(x,fn) if x==0 then fn(1) else fn(-1);fn(1) end end
    for _,op in ipairs(ops) do
        local kind=op[1]
        if kind=="h" then
            for i=2,#op-1 do
                local p,q=op[i],op[i+1]
                local s1,s2=Vector3.new(0,p[4],p[1]),Vector3.new(0,q[4],q[1])
                local e1,e2=Vector3.new(p[2],p[3],p[1]),Vector3.new(q[2],q[3],q[1])
                -- Alternate shades between fuselage sections so facets read at combat size.
                local tint=i%2==0 and tints.A or tints.A:Lerp(tints.L,.16)
                if p[2]>0 then face(s1,e1,e2,.12,tint) end
                if q[2]>0 then face(s1,e2,s2,.12,tint) end
                if belly then
                    for side=-1,1,2 do
                        local flip=Vector3.new(side,1,1)
                        local k1,k2=Vector3.new(0,math.min(.0,-p[4]*.6),p[1]),Vector3.new(0,math.min(0,-q[4]*.6),q[1])
                        if p[2]>0 then plate(m,k1*scale,e1*flip*scale,e2*flip*scale,.05*scale,tints.B,frame) end
                        if q[2]>0 then plate(m,k1*scale,e2*flip*scale,k2*scale,.05*scale,tints.B,frame) end
                    end
                end
            end
        elseif kind=="w" then
            local v={}
            for i=3,#op do table.insert(v,Vector3.new(op[i][1],op[i][3],op[i][2])) end
            for i=2,#v-1 do face(v[1],v[i],v[i+1],.11,tints[op[2]]) end
        elseif kind=="p" then
            local points=table.move(op,3,#op,1,{})
            for side=-1,1,2 do panel(m,surface,points,tints[op[2]],scale,frame,side) end
        elseif kind=="l" then
            each(op[2]==0 and op[4]==0 and 0 or 1,function(side) strip(m,surface,op[2],op[3],op[4],op[5],op[6],tints.N,scale,frame,side) end)
        elseif kind=="g" then
            local x,z1,z2,r=op[2],op[3],op[4],op[5]
            local y=surfaceHeight(surface,x,z2)+r*.7
            each(x,function(side)
                make(m,"Part",Vector3.new(z2-z1,r*2,r*2)*scale,tints.K,frame*CFrame.new(point(x*side,y,(z1+z2)*.5))*CFrame.Angles(0,math.pi/2,0),plastic).Shape=Enum.PartType.Cylinder
                make(m,"Part",Vector3.new((z2-z1)*.22,r*2.7,r*2.7)*scale,tints.L,frame*CFrame.new(point(x*side,y,z1+(z2-z1)*.15))*CFrame.Angles(0,math.pi/2,0),plastic).Shape=Enum.PartType.Cylinder
            end)
        elseif kind=="d" then
            local x,z,r,h=op[3],op[4],op[5],op[6]
            local y=surfaceHeight(surface,x,z)
            each(x,function(side)
                make(m,"Part",Vector3.new(h+.12,r*2,r*2)*scale,tints[op[2]],frame*CFrame.new(point(x*side,y+h*.5-.06,z))*CFrame.Angles(0,0,math.pi/2),op[2]=="N" and neon or plastic).Shape=Enum.PartType.Cylinder
            end)
            table.insert(surface,{radius=r,x=x,z=z,y=y+h})
        elseif kind=="o" then
            local x,z,rx,rz,h=op[3],op[4],op[5],op[6],op[7]
            -- Height is how far the dome stands above the surface beneath it.
            local y=surfaceHeight(surface,x,z)
            each(x,function(side)
                sphere(make(m,"Part",Vector3.new(rx*2,h*1.7,rz*2)*scale,tints[op[2]],frame*CFrame.new(point(x*side,y+h*.15,z)),op[2]=="N" and neon or plastic))
            end)
        elseif kind=="r" then
            local r,width,count,cz=op[3],op[4],op[5],op[6] or 0
            local length=2*(r+width*.5)*math.tan(math.pi/count)
            local y=surfaceHeight(surface,r,cz)
            for i=1,count do
                local angle=(i-.5)*2*math.pi/count
                local tint=tints[op[2]]
                make(m,"Part",Vector3.new(length,.20,width)*scale,i%2==0 and tint or tint:Lerp(tints.K,.18),frame*CFrame.new(point(math.sin(angle)*r,y+.02,cz+math.cos(angle)*r))*CFrame.Angles(0,angle,0),plastic)
            end
            table.insert(surface,{radius=r+width*.5,x=0,z=cz,y=y+.12})
        elseif kind=="c" then
            local z1,z2,w=op[2],op[3],op[4]
            local z=(z1+z2)*.5;local y=surfaceHeight(surface,0,z)
            sphere(make(m,"Part",Vector3.new(w*2.5,.34,(z2-z1)*1.16)*scale,tints.K,frame*CFrame.new(point(0,y-.03,z)),plastic))
            sphere(make(m,"Part",Vector3.new(w*2,.38,z2-z1)*scale,tints.G,frame*CFrame.new(point(0,y,z)),plastic))
            sphere(make(m,"Part",Vector3.new(w*.62,.12,(z2-z1)*.40)*scale,tints.W,frame*CFrame.new(point(-w*.25,y+.15,z-(z2-z1)*.12)),plastic,.25))
        elseif kind=="e" then
            local x,z,w,length=op[2],op[3],op[4],op[5]
            each(x,function(side)
                local c=x*side
                make(m,"Part",Vector3.new(.34,w*1.25,w*1.25)*scale,tints.K,frame*CFrame.new(point(c,.12,z-.05))*CFrame.Angles(0,math.pi/2,0),plastic).Shape=Enum.PartType.Cylinder
                local core=sphere(make(m,"Part",Vector3.new(w*.80,.14,length*.62)*scale,tints.W:Lerp(tints.N,.35),frame*CFrame.new(point(c,.16,z+length*.24)),neon,.12));core.Name="EngineFlame"
                local before=#m:GetChildren()
                plate(m,point(c-w*.62,.08,z+.02),point(c+w*.62,.08,z+.02),point(c,.04,z+length*1.45),.04*scale,tints.N,frame,.7)
                local children=m:GetChildren()
                for i=before+1,#children do children[i].Material=neon;children[i].Name="EngineTrail" end
            end)
        end
    end
    return surface
end
local function hostileScale(kind)
    return Campaign.isBoss(kind) and 2.25 or kind=="module" and .95 or heavy[kind] and 1.3 or .94
end
local function build(kind,shipId,worldIndex)
    local m=Instance.new("Model")
    m.Name=kind
    local player=kind=="player"
    local friendly=player or kind=="escort"
    local boss=Campaign.isBoss(kind) and Hulls.Boss[kind] or nil
    local spec=Campaign.Ships[shipId or "vanguard"] or Campaign.Ships.vanguard
    -- Scenes above 5 are Endless areas, where bosses are Ascendant.
    local area=worldIndex and worldIndex>5 and Endless.Areas[worldIndex-5] or nil
    local ascendant=boss and area
    local stage=enemyWorld[kind] or area and 1 or worldIndex or 1
    local accent=friendly and color(player and spec.color or {102,255,209}) or (stage==1 and Color3.fromRGB(255,104,99) or color((stage==5 and Continuation.Archive or Campaign.Worlds[stage]).color))
    local scale=player and 1.19 or (kind=="escort" and .47 or hostileScale(kind))
    if kind=="boulder" then
        -- A cluster of overlapping rocks; the first is the pivot.
        local rock=Color3.fromRGB(146,134,142)
        m.PrimaryPart=sphere(make(m,"Part",Vector3.new(1.5,1.0,1.7)*scale,rock,identity,Enum.Material.Slate))
        for i,v in ipairs({{.42,.10,-.42,1.0,.5},{-.46,.05,.34,1.05,1.3},{.36,.12,.52,.82,2.2},{-.40,.14,-.48,.74,.9},{.02,.30,.04,.92,1.8}}) do
            make(m,"Part",Vector3.new(v[4],.62,v[4]*.86)*scale,rock:Lerp(white,i*.025),CFrame.new(v[1]*scale,v[2]*scale,v[3]*scale)*CFrame.Angles(.3*i,v[5],.22*i),Enum.Material.Slate)
        end
        return m
    end
    local tints
    if friendly then
        tints={A=Color3.fromRGB(104,130,170):Lerp(accent,.20),B=Color3.fromRGB(48,62,92):Lerp(accent,.10),L=Color3.fromRGB(226,236,248)}
    elseif stage==5 then
        tints={A=Color3.fromRGB(128,108,66),B=Color3.fromRGB(62,56,50),L=Color3.fromRGB(226,208,160)}
    else
        tints={A=Color3.fromRGB(84,62,82):Lerp(accent,.34),B=Color3.fromRGB(44,36,56):Lerp(accent,.16),L=Color3.fromRGB(206,186,192):Lerp(accent,.22)}
    end
    if ascendant then
        -- Black armor with gold edges and the area's own glow.
        accent=color(area.color)
        tints={A=Color3.fromRGB(52,46,62):Lerp(accent,.10),B=Color3.fromRGB(26,23,34),L=Color3.fromRGB(238,190,92)}
    end
    tints.K=black;tints.N=accent;tints.W=white;tints.G=Color3.fromRGB(38,92,138)
    -- The core stays unrotated so PivotTo(heading) points hostile noses at the player.
    local frame=friendly and identity or CFrame.Angles(0,math.pi,0)
    local ops=Hulls.get(kind,spec.id) or Hulls.Enemy.fighter
    local size
    if boss then size=Vector3.new(boss.core[1],.40,boss.core[2])
    elseif ops[1][1]=="h" then
        local rows=ops[1];local widest=0
        for i=2,#rows do widest=math.max(widest,rows[i][2]) end
        size=Vector3.new(widest*1.3,.30,(rows[#rows-1][1]-rows[3][1]))
    else size=Vector3.new(.6,.24,.6) end
    local core=make(m,"Part",size*scale,tints.B,CFrame.new(0,-.10*scale,0),plastic);core.Name="Core"
    m.PrimaryPart=core
    local surface=assemble(m,ops,tints,scale,frame,player)
    if boss then
        local v=boss.reactor;local y=surfaceHeight(surface,v[1],v[2])
        sphere(make(m,"Part",Vector3.new(v[3]*1.45,.34,v[4]*1.32)*scale,black,frame*CFrame.new(Vector3.new(v[1],y,v[2])*scale),plastic))
        local reactor=sphere(make(m,"Part",Vector3.new(v[3],.46,v[4])*scale,accent,frame*CFrame.new(Vector3.new(v[1],y+.04,v[2])*scale),neon));reactor.Name="ReactorCore"
        local x,z1,z2=boss.barrel[1],boss.barrel[2],boss.barrel[3]
        local top=surfaceHeight(surface,x,z1)+.12
        local turn=CFrame.Angles(0,math.pi/2,0)
        for side=-1,1,2 do
            local function mounted(name,r,length,z,tint,material)
                local at=frame*CFrame.new(Vector3.new(x*side,top,z)*scale)
                local p=make(m,"Part",Vector3.new(length,r*2,r*2)*scale,tint,at*turn,material);p.Shape=Enum.PartType.Cylinder
                p.Name=name;p:SetAttribute("Mount",core.CFrame:ToObjectSpace(at));p:SetAttribute("Turn",turn);p:SetAttribute("Side",side)
            end
            mounted("BossBarrel",.24,.85,z1+.10,tints.A,plastic)
            mounted("BossBarrel",.15,z1-z2,(z1+z2)*.5,tints.L,plastic)
            mounted("BossBarrel",.20,.26,z2+.26,tints.K,plastic)
            mounted("BossCharge",.13,.34,z2-.06,accent,neon)
        end
    end
    if ascendant then
        -- A crown of blades around the hull. Drawn in hull units, so it fits every boss.
        for side=-1,1,2 do
            for i,v in ipairs({{1.15,-1.75,.42,1.5},{2.05,-1.15,.95,1.25},{2.55,-.15,1.45,1.05},{2.35,.95,2.0,.95}}) do
                local at=frame*CFrame.new(Vector3.new(side*v[1],-.12,v[2])*scale)*CFrame.Angles(0,-side*v[3],0)
                make(m,"WedgePart",Vector3.new(.10,.34,v[4])*scale,tints.L,at*CFrame.Angles(0,0,math.pi/2),plastic).Name="Crown"
                make(m,"Part",Vector3.new(.07,.10,v[4]*.72)*scale,accent,at*CFrame.new(0,.12*scale,.08*scale),neon).Name="Crown light"
            end
        end
    end
    if player then
        for _,p in ipairs(m:GetChildren()) do
            if p:IsA("BasePart") then
                p:SetAttribute("FactoryColor",p.Color)
                if p.Name=="EngineFlame" or p.Name=="EngineTrail" then p:SetAttribute("PaintZone","trail")
                elseif p.Material==neon then p:SetAttribute("PaintZone","accent")
                elseif p.Color~=black and p.Color~=white and p.Color~=tints.L and p.Color~=tints.G then p:SetAttribute("PaintZone","hull")
                elseif p.Color==tints.L then p:SetAttribute("PaintZone","panel") end
            end
        end
    end
    decks[m]={surface=surface,scale=scale}
    return m
end
-- Hostile hulls repeat constantly, so each is built once and then copied. Low detail
-- drops small trim while keeping the silhouette, engines and weapons.
local templates={}
function Art.ship(parent,kind,shipId,worldIndex,low)
    local m
    if kind=="player" then m=build(kind,shipId,worldIndex)
    else
        local look=worldIndex and worldIndex>5 and (Campaign.isBoss(kind) and worldIndex or enemyWorld[kind] or 1) or enemyWorld[kind] or worldIndex or 1
        local key=kind..":"..look..(low and ":low" or "")
        local template=templates[key]
        if not template then
            template=build(kind,shipId,worldIndex);templates[key]=template
            if low then
                local limit=.62*(kind=="escort" and .47 or hostileScale(kind))
                for _,p in ipairs(template:GetChildren()) do
                    if p~=template.PrimaryPart and p.Name=="Hull detail" and math.max(p.Size.X,p.Size.Y,p.Size.Z)<limit then p:Destroy() end
                end
            end
        end
        m=template:Clone()
    end
    m.Parent=parent
    return m
end
-- Stripes as half outlines {x,z, ...} from the nose (negative z) to the tail.
local function stripes(pattern)
    local out={}
    local function both(points) table.insert(out,{-1,points});table.insert(out,{1,points}) end
    if pattern=="center" then both({0,-.88,.10,-.62,.10,.74,0,.84})
    elseif pattern=="bars" then for _,z in ipairs({-.34,.02,.38}) do both({0,z,.36,z+.07,.36,z+.20,0,z+.13}) end
    elseif pattern=="sash" then table.insert(out,{-1,{0,0,.44,-.34,.44,-.12,0,.22}});table.insert(out,{1,{0,0,.44,.34,.44,.56,0,.22}})
    else both({.09,-.62,.20,-.34,.20,.62,.09,.74}) end
    return out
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
                elseif style.color and zone=="accent" then p.Color=color(style.accent or style.color)
                elseif style.stripe and zone=="panel" then p.Color=color(style.stripe)
                elseif style.trail and zone=="trail" then p.Color=color(style.trail)
                else p.Color=original end
                if zone=="hull" then p.Reflectance=style.metal and .10 or 0 end
            end
        end
    end
    if id~="standard" and model.PrimaryPart then
        local accents=Instance.new("Folder");accents.Name="LiveryDetail";accents.Parent=model
        local deck=decks[model]
        if deck then
            -- Painted onto the fuselage plates.
            local scale=deck.scale*model:GetScale();local frame=model.PrimaryPart.CFrame*CFrame.new(0,.10*scale,0)
            local tint=style.stripe and color(style.stripe) or color(style.color):Lerp(white,.35)
            for _,half in ipairs(stripes(style.pattern)) do panel(accents,deck.surface,half[2],tint,scale,frame,half[1]) end
            if style.glow then for _,p in ipairs(accents:GetDescendants()) do if p:IsA("BasePart") then p.Material=neon end end end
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
    local deck=decks[model];if not deck then return end
    local scale=deck.scale*model:GetScale();local c=color(spec.color)
    -- Just above the paint stripes, so the two never flicker together.
    local frame=model.PrimaryPart.CFrame*CFrame.new(0,.12*scale,0)
    for side=-1,1,2 do
        if id=="constellation" then
            for i=1,3 do
                local x,z=.24+(i%2)*.09,-.30+i*.22
                sphere(make(folder,"Part",Vector3.new(.13,.10,.13)*scale,c,frame*CFrame.new(Vector3.new(x*side,surfaceHeight(deck.surface,x,z)+.06,z)*scale),neon))
            end
        elseif spec.shape=="bolt" then
            panel(folder,deck.surface,{.30,-.34,.40,-.30,.32,.02,.22,.02},c,scale,frame,side)
            panel(folder,deck.surface,{.22,.02,.40,-.04,.26,.46,.28,.12},c,scale,frame,side)
        elseif spec.shape=="comet" then
            panel(folder,deck.surface,{.18,-.42,.34,-.36,.26,.62},c,scale,frame,side)
            panel(folder,deck.surface,{.38,-.14,.52,-.08,.44,.50},c,scale,frame,side)
        else
            for i=1,(id=="rescue" and 3 or 2) do
                local z=-.34+i*.24
                panel(folder,deck.surface,{.22,z,.36,z+.14,.36,z+.24,.22,z+.10},c,scale,frame,side)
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
    local shell,trim=color(spec.color),Color3.fromRGB(226,236,248)
    local core=make(m,"Part",Vector3.new(.60,.24,.90),shell,CFrame.new(0,-.10,0),plastic);core.Name="Core";m.PrimaryPart=core
    assemble(m,Hulls.Pod,{A=shell:Lerp(black,.18),B=shell:Lerp(black,.55),L=trim,K=black,N=Color3.fromRGB(255,191,92),W=white,G=Color3.fromRGB(38,92,138)},1,identity,true)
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
                p.CFrame=core.CFrame*mount*CFrame.new(0,0,charge>0 and -.13 or 0)*CFrame.Angles(0,side*(focus+math.sin(time*1.3)*.035),0)*(p:GetAttribute("Turn") or identity)
                if p.Name=="BossCharge" then p.Transparency=charge>0 and (.03+.10*math.sin(time*10)) or .66 end
            end
        elseif p.Name=="ReactorCore" then p.Transparency=charge>0 and .04 or math.clamp(.18-.035*(phase or 1)+.07*math.sin(time*(2+(phase or 1)*2)),.02,.32) end
    end
end
Art.Palettes={
    {bg={13,18,24},ambient={84,84,88},light={255,244,226},star={176,196,214},debris={128,110,88},planet={36,82,100}},
    {bg={18,36,70},ambient={84,104,150},light={222,236,255},star={190,214,255},debris={62,90,150},planet={34,56,108},stars=0,rocks=false},
    {bg={36,12,8},ambient={112,70,52},light={255,214,168},star={255,178,102},debris={82,60,54},planet={96,50,8},stars=0,rocks=false},
    {bg={5,3,12},ambient={66,46,96},light={226,196,255},star={193,144,251},debris={50,38,78},planet={96,34,128},stars=.35,rocks=false},
    {bg={15,18,22},ambient={90,83,72},light={242,212,155},star={224,208,171},debris={83,85,76},planet={42,65,65}},
    -- Endless areas.
    {bg={26,9,14},ambient={96,72,76},light={255,214,200},star={240,150,140},debris={112,84,88},planet={86,58,62},stars=.6,rocks=false},
    {bg={4,24,26},ambient={62,100,92},light={214,255,232},star={170,255,214},debris={26,92,132},planet={14,96,74},stars=.8,rocks=false},
    {bg={20,9,13},ambient={104,82,70},light={255,232,190},star={255,216,160},debris={58,42,46},planet={176,44,24},stars=.4,rocks=false},
    {bg={7,6,16},ambient={78,66,104},light={240,222,255},star={214,196,255},debris={255,176,112},planet={118,48,150},stars=1,rocks=false},
}
function Art.applyPalette(viewport,index,destination)
    local p=Art.Palettes[index]
    local route=Expeditions.Specs[destination]
    viewport.BackgroundColor3=color(p.bg):Lerp(route and color(route.color) or color(p.bg),.045); viewport.Ambient=color(p.ambient); viewport.LightColor=color(p.light)
    return p
end
-- A dim, engine-less hull used as scenery. Same blueprints as the fleet, far below combat.
local function derelict(parent,kind,cf,scale,base,shade,glow)
    local m=Instance.new("Model");m.Name="Derelict"
    local ops={}
    for _,op in ipairs(Hulls.get(kind)) do
        if op[1]~="e" and op[1]~="g" and op[1]~="p" and op[1]~="c" and (glow or op[1]~="l") then table.insert(ops,op) end
    end
    assemble(m,ops,{A=base,B=base:Lerp(shade,.45),L=base:Lerp(white,.10),K=shade,N=glow or shade,W=base,G=shade},scale,cf)
    m.Parent=parent
    return m
end
local planets={
    [1]={x=24,z=-19,r=14,bands=3},
    [5]={x=-24,z=-18,r=13,bands=2,ring=18},
}
-- Large landmarks: blueprint, x, z, scale, yaw.
local landmarks={
    [1]={{"carrier",-25,-14,5.2,.7},{"ion_frigate",27,14,4.4,-2.3},{"gunship",-20,20,3.6,2.5}},
    [5]={{"archive_relay",26,-10,6.0,.4},{"archive_shard",-25,4,6.2,.5},{"archive_relay",21,20,3.6,.9}},
}
local routes={
    shipyard={"carrier","station"},research={"disruptor","module"},blockade={"gunship","shieldguard"},pirates={"rusher","gunship"},
    rift={"archive_shard","storm_weaver"},graveyard={"boulder","boulder"},smugglers={"module","missile_bomber"},
}
local function cluster(parent,name)
    local m=Instance.new("Model");m.Name=name;m.Parent=parent;return m
end
-- Overlapping lumps with craters on the side facing the camera.
local function boulder(parent,rng,r,tint)
    local m=cluster(parent,"Boulder")
    for i=1,3 do
        local a,out=i*2.1+rng:NextNumber(-.4,.4),i==1 and 0 or .36*r
        local s=(i==1 and 1 or .80)*r
        local at=CFrame.new(math.sin(a)*out,0,math.cos(a)*out)*CFrame.Angles(0,a,0)
        sphere(make(m,"Part",Vector3.new(rng:NextNumber(1.5,2.0),1.3,rng:NextNumber(1.3,1.7))*s,tint,at,Enum.Material.Slate))
        local c=s*rng:NextNumber(.34,.52)
        sphere(make(m,"Part",Vector3.new(c*1.2,.12*s,c),tint:Lerp(black,.55),at*CFrame.new(.16*s,.62*s,.12*s),plastic))
    end
    m.WorldPivot=identity
    return m
end
-- Rows of ground that scroll past and repeat past the edge of the screen.
local rows,rowDepth=10,11
local function ground(folder,items,speed,fill)
    for i=1,rows do
        local m=cluster(folder,"Ground row");fill(m,i);m.WorldPivot=identity
        table.insert(items,{part=m,x=0,y=0,z=-62+(i-1)*rowDepth,angle=0,spin=0,speed=speed,tilt=identity,last=48,span=rows*rowDepth})
    end
end
local scenery={}
-- Ion Storm: above a thunderhead, with a cyclone turning below.
scenery[2]=function(folder,items,p,accent,rng)
    local deep,cloud,bg=color(p.planet),color(p.debris),color(p.bg)
    -- Flat discs of one color merge, so a stack of three shades gives a cloud with a lit top.
    local function puff(m,x,y,z,rx,rz,tint) sphere(make(m,"Part",Vector3.new(rx*2,.05,rz*2),tint,CFrame.new(x,y,z),plastic)) end
    local cyclone=cluster(folder,"Cyclone")
    for arm=0,2 do
        for k=1,17 do
            local a,r=arm*2*math.pi/3+k*.32,3.4+k*1.5
            local x,z,s=20+math.sin(a)*r,-18+math.cos(a)*r,2+k*.24
            puff(cyclone,x,-34,z,s*1.25,s*1.2,bg:Lerp(deep,.75))
            puff(cyclone,x-.3*s,-33,z-.3*s,s*.80,s*.72,deep:Lerp(cloud,.62-k*.025))
        end
    end
    puff(cyclone,20,-32,-18,3.4,3.4,bg:Lerp(black,.7))
    for i=1,14 do
        local side=i%2==0 and 1 or -1
        local wide=i>9
        local m=cluster(folder,"Cloud bank");local size=rng:NextNumber(3.4,5.6)
        local lit=rng:NextNumber(0,.2)
        for j=1,5 do
            local a=j*1.26+rng:NextNumber(-.3,.3)
            local r=size*rng:NextNumber(.55,1.0)
            local s=size*rng:NextNumber(.58,.88)
            local x,z=math.sin(a)*r*1.7,math.cos(a)*r*.75
            puff(m,x+.10*size,0,z+.16*size,s*1.3,s*1.08,bg:Lerp(black,.30))
            puff(m,x,.4,z,s*1.25,s,deep:Lerp(cloud,.40+lit))
            if j>1 then puff(m,x-.16*size,.8,z-.20*size,s*.95,s*.68,deep:Lerp(cloud,.78+lit)) end
        end
        m.WorldPivot=identity
        local x=side*(wide and rng:NextNumber(38,72) or rng:NextNumber(14,34))
        table.insert(items,{part=m,x=x,y=-14-i%3*3,z=-50+(i*37%90),angle=rng:NextNumber(-.5,.5),spin=0,speed=3.4-i%3*.7,tilt=identity})
    end
    for i=1,5 do
        local m=cluster(folder,"Lightning");local bolt={}
        local x,z,a=(i%2==0 and 1 or -1)*rng:NextNumber(13,24),-34+i*9,rng:NextNumber(-.7,.7)
        local function segment(x1,z1,x2,z2,w)
            local from,to=Vector3.new(x1,-9,z1),Vector3.new(x2,-9,z2)
            local s=make(m,"Part",Vector3.new(w,.1,(to-from).Magnitude+w),accent:Lerp(white,.45),CFrame.lookAt((from+to)*.5,to),neon,1)
            table.insert(bolt,s)
        end
        for k=1,7 do
            local turn=a+(k%2==0 and -.75 or .65)
            local nx,nz=x+math.sin(turn)*1.9,z+math.cos(turn)*1.9
            segment(x,z,nx,nz,.26-k*.02)
            if k==3 or k==5 then segment(nx,nz,nx+math.sin(turn-1.1)*2.4,nz+math.cos(turn-1.1)*2.4,.10) end
            x,z=nx,nz
        end
        table.insert(items,{flash=bolt,offset=i*.37})
    end
end
-- Solar Foundry: a steel deck laid over molten rock.
scenery[3]=function(folder,items,p,accent,rng)
    local steel,bg=color(p.debris),color(p.bg)
    make(folder,"Part",Vector3.new(180,.1,140),color(p.planet),CFrame.new(0,-27,-5),neon)
    for i=1,14 do
        local x,z=rng:NextNumber(-60,60),rng:NextNumber(-42,32)
        for shell=1,2 do sphere(make(folder,"Part",Vector3.new(16-shell*5,.1,11-shell*4),accent,CFrame.new(x,-26.9+shell*.1,z),plastic,.78)) end
    end
    ground(folder,items,3.2,function(m,row)
        for col=-5,5 do
            local x=col*13+(row%2)*3
            if rng:NextNumber()>(math.abs(col)<=1 and .10 or .24) then
                local top=-22+rng:NextNumber(-.7,.7)
                local tint=steel:Lerp(bg,rng:NextNumber(.30,.60))
                local w,d=13-rng:NextNumber(.7,1.6),rowDepth-rng:NextNumber(.7,1.4)
                make(m,"Part",Vector3.new(w,2,d),tint,CFrame.new(x,top-1,0),plastic)
                make(m,"Part",Vector3.new(w-1.6,.3,d-1.6),tint:Lerp(white,.05),CFrame.new(x,top+.1,0),plastic)
                local kind=(row*3+col*5)%7
                if math.abs(col)>=1 and kind==0 then
                    local up=CFrame.Angles(0,0,math.pi/2)
                    make(m,"Part",Vector3.new(4,6.4,6.4),tint:Lerp(black,.25),CFrame.new(x,top+2,0)*up,plastic).Shape=Enum.PartType.Cylinder
                    make(m,"Part",Vector3.new(.2,4.4,4.4),accent:Lerp(bg,.62),CFrame.new(x,top+4,0)*up,neon).Shape=Enum.PartType.Cylinder
                    make(m,"Part",Vector3.new(6.6,.5,.7),tint,CFrame.new(x,top+4.2,0),plastic)
                elseif kind==2 or kind==5 then
                    for slot=-1,1 do make(m,"Part",Vector3.new(4.6,.1,.42),accent:Lerp(bg,.62),CFrame.new(x,top+.3,slot*1.5),neon) end
                elseif math.abs(col)>=1 and kind==3 then
                    for pipe=-1,1,2 do make(m,"Part",Vector3.new(12.6,1,1),tint:Lerp(white,.10),CFrame.new(x,top+.7,pipe*1.6),plastic).Shape=Enum.PartType.Cylinder end
                end
            end
        end
    end)
end
-- Void Citadel: a trench between fortress walls, open to a collapsed star.
scenery[4]=function(folder,items,p,accent,rng)
    local stone,bg=color(p.debris),color(p.bg)
    local function disc(r,y,tint,alpha) sphere(make(folder,"Part",Vector3.new(r*2,.4,r*2),tint,CFrame.new(0,y,-20),neon,alpha)) end
    for i=1,5 do disc(15.5-i*1.3,-40+i*.5,accent:Lerp(bg,.70-i*.03),.86-i*.04) end
    disc(8.3,-37,accent:Lerp(bg,.62),0);disc(7.8,-36.5,Color3.fromRGB(2,1,5),0)
    ground(folder,items,3.0,function(m,row)
        for side=-1,1,2 do
            local tint=stone:Lerp(bg,row%2==0 and .30 or .42)
            local function slab(from,to,h,y,d,c,mat) return make(m,"Part",Vector3.new(to-from,h,d),c,CFrame.new(side*(from+to)*.5,y,0),mat or plastic) end
            slab(18,90,5,-24,10.7,tint:Lerp(black,.35))
            slab(22.5,90,4,-20,9.0,tint)
            slab(29,90,3,-17,7.2,tint:Lerp(white,.06))
            slab(19.4,20.0,.1,-21.4,7.4,accent:Lerp(bg,.55),neon)
            if row%2==0 then
                -- Buttress blades point into the trench.
                local blade=make(m,"WedgePart",Vector3.new(2.6,9,3.4),tint:Lerp(white,.04),CFrame.new(side*15.6,-22.4,0)*CFrame.Angles(0,side*math.pi/2,0)*CFrame.Angles(math.pi/2,0,0),plastic)
                blade.Name="Buttress"
                make(m,"Part",Vector3.new(5.6,6,5.6),tint:Lerp(black,.2),CFrame.new(side*33,-14.5,0)*CFrame.Angles(0,math.pi/4,0),plastic)
                make(m,"Part",Vector3.new(2.6,.2,2.6),accent:Lerp(bg,.50),CFrame.new(side*33,-11.4,0)*CFrame.Angles(0,math.pi/4,0),neon)
            else
                for window=-1,1 do slab(24.2,27.4,.1,-17.9,.5,accent:Lerp(bg,.64),neon).CFrame+=Vector3.new(0,0,window*2) end
                slab(42,56,3,-14,5,tint:Lerp(black,.15));slab(44,54,.1,-12.4,.5,accent:Lerp(bg,.35),neon)
            end
        end
    end)
end
-- Endless areas. Each sits far below the fight and stays darker than any ship.
-- Ship Graveyard: the campaign's bosses, dead and drifting, over a broken moon.
scenery[6]=function(folder,items,p,accent,rng)
    local bg,steel,rock=color(p.bg),color(p.debris),color(p.planet)
    for i=1,3 do
        local x,z=rng:NextNumber(-26,26),rng:NextNumber(-30,18)
        for shell=1,7 do sphere(make(folder,"Part",Vector3.new(46-shell*5,.05,32-shell*3.6),accent,CFrame.new(x,-38+shell*.1,z),neon,.982)) end
    end
    -- The moon is split in two, with rubble in the gap.
    for side=-1,1,2 do
        local at=CFrame.new(-21+side*7.5,-30,-15+side*2)*CFrame.Angles(0,.35,0)
        sphere(make(folder,"Part",Vector3.new(23,6,27),rock:Lerp(bg,side<0 and .15 or .30),at,Enum.Material.Slate))
        for i=1,5 do sphere(make(folder,"Part",Vector3.new(4.4-i*.4,.3,3.8-i*.3),rock:Lerp(black,.45),at*CFrame.new(rng:NextNumber(-6,6),2.7,rng:NextNumber(-8,8)),plastic)) end
        for i=1,6 do make(folder,"Part",Vector3.new(.7,.1,3.4),accent:Lerp(bg,.72),at*CFrame.new(-side*(9.6-math.abs(i-3.5)*.55),2.2,(i-3.5)*3.5)*CFrame.Angles(0,side*(i-3.5)*.10,0),neon) end
    end
    for i=1,16 do boulder(folder,rng,rng:NextNumber(.6,1.5),rock:Lerp(bg,.25)):PivotTo(CFrame.new(-21+rng:NextNumber(-3,3),-24,-32+i*2.2)*CFrame.Angles(0,i,0)) end
    for i,v in ipairs({{"boss2",22,-20,5.4,.7},{"boss",-17,13,4.8,-2.2},{"boss3",25,13,4.6,2.6},{"boss4",3,-33,4.4,-.5}}) do
        derelict(folder,v[1],CFrame.new(v[2],-19-i,v[3])*CFrame.Angles(-.16,v[5],.10),v[4],steel:Lerp(bg,.62),bg:Lerp(steel,.10))
    end
    local kinds={"carrier","gunship","echo_carrier","interceptor","forge_turret","sniper"}
    for i=1,12 do
        local side=i%2==0 and 1 or -1
        local m=derelict(folder,kinds[i%#kinds+1],identity,rng:NextNumber(1.5,2.6),steel:Lerp(bg,.50),bg:Lerp(steel,.15));m.WorldPivot=identity
        table.insert(items,{part=m,x=side*rng:NextNumber(9,34),y=-10-i%3,z=-50+(i*37%90),angle=i*1.3,spin=rng:NextNumber(-.16,.16),speed=rng:NextNumber(1.8,3.2),tilt=CFrame.Angles(rng:NextNumber(-.3,.3),0,rng:NextNumber(-.3,.3))})
    end
end
-- Green Nebula: northern lights that drift past, with crystal-studded rocks in front.
scenery[7]=function(folder,items,p,accent,rng)
    local bg,deep,blue=color(p.bg),color(p.planet),color(p.debris)
    for i=1,5 do
        local x,z=rng:NextNumber(-34,34),rng:NextNumber(-34,24)
        for shell=1,7 do sphere(make(folder,"Part",Vector3.new(50-shell*6,.05,36-shell*4.4),i%2==0 and deep or blue,CFrame.new(x,-40+i*.8+shell*.1,z)*CFrame.Angles(0,i*.6,0),neon,.955)) end
    end
    for band=1,3 do
        local m=cluster(folder,"Curtain");local phase=band*1.7
        for i=-20,19 do
            local function wave(k) return math.sin(k*.42+phase)*4.2+math.sin(k*.17+phase*2)*3 end
            local a,b=Vector3.new(i*5.4,0,wave(i)),Vector3.new((i+1)*5.4,0,wave(i+1))
            local at=CFrame.lookAt((a+b)*.5,b);local length=(b-a).Magnitude+.25
            local tint=accent:Lerp(blue,(math.sin(i*.4+phase)+1)*.35)
            -- Solid shades that fade to the background, so the joins between pieces don't show.
            for layer=1,7 do make(m,"Part",Vector3.new(1.2,.05,length),tint:Lerp(bg,.57+layer*.055),at+Vector3.new(0,-layer*.12,-(layer-1)*.92),neon) end
        end
        m.WorldPivot=identity
        table.insert(items,{part=m,x=0,y=-24-band*2,z=-52+band*33,angle=band%2==0 and .16 or -.12,spin=0,speed=1.5+band*.25,tilt=identity,last=50,span=100})
    end
    for i=1,14 do
        local side=i%2==0 and 1 or -1
        local s=rng:NextNumber(1.0,2.4);local m=boulder(folder,rng,s,deep:Lerp(bg,.45))
        for k=1,4 do
            local size=s*rng:NextNumber(.45,.85)
            local at=CFrame.new(rng:NextNumber(-.5,.5)*s,.75*s,rng:NextNumber(-.5,.5)*s)*CFrame.Angles(0,k*1.9+i,0)*CFrame.Angles(0,0,math.pi/4)
            make(m,"Part",Vector3.new(.20*size,.20*size,size*1.5),accent:Lerp(bg,.30+k*.08),at,plastic)
        end
        table.insert(items,{part=m,x=side*rng:NextNumber(12,34),y=-9-i%3,z=-48+(i*41%90),angle=i,spin=rng:NextNumber(-.18,.18),speed=rng:NextNumber(2.2,3.6),tilt=CFrame.Angles(.2,0,.1)})
    end
end
-- Dying Sun: a dark red giant fills one side of the sky. Kept dim so shots stand out.
scenery[8]=function(folder,items,p,accent,rng)
    local bg,rock,ember=color(p.bg),color(p.debris),color(p.planet)
    local x,z,r=-33,-19,30
    local function disc(radius,y,tint,alpha) sphere(make(folder,"Part",Vector3.new(radius*2,.2,radius*2),tint,CFrame.new(x,y,z),neon,alpha)) end
    for i=1,12 do disc(r*(1.9-i*.07),-48+i*.2,bg:Lerp(ember,i*.014)) end
    for i=1,14 do disc(r*(1.02-i*.05),-44+i*.2,bg:Lerp(ember:Lerp(accent,math.max(0,i-7)/7*.12),.27+i*.018)) end
    -- Cracks where the surface is cooling.
    for i=1,26 do
        local a,d=i*2.39996,r*(.20+.70*((i*7)%13)/13)
        local at=CFrame.new(x+math.sin(a)*d,-40.5,z+math.cos(a)*d)*CFrame.Angles(0,a+1.2,0)
        for k=0,2 do
            at=at*CFrame.Angles(0,rng:NextNumber(-.7,.7),0)
            local long=rng:NextNumber(1.6,3.4)
            make(folder,"Part",Vector3.new(.55-k*.14,.1,long),bg:Lerp(ember,.16),at*CFrame.new(0,0,-long*.5),neon)
            at=at*CFrame.new(0,0,-long*.94)
        end
    end
    -- Embers blowing off the sun, and rocks lit from its side.
    for i=1,16 do
        local e=make(folder,"Part",Vector3.new(.16,.06,rng:NextNumber(.8,2.0)),ember:Lerp(accent,.25),identity,plastic,.25)
        table.insert(items,{part=e,x=rng:NextNumber(-30,34),y=-14-i%4,z=-50+(i*29%92),angle=rng:NextNumber(-.5,-.2),spin=0,speed=rng:NextNumber(6,10),tilt=identity})
    end
    for i=1,16 do
        local side=i%3==0 and -1 or 1
        local m=boulder(folder,rng,rng:NextNumber(1.1,3.2),rock:Lerp(bg,rng:NextNumber(.10,.40)))
        table.insert(items,{part=m,x=side*rng:NextNumber(9,36),y=-9-i%4,z=-50+(i*37%92),angle=i*.8,spin=rng:NextNumber(-.2,.2),speed=rng:NextNumber(2.4,4.4),tilt=CFrame.Angles(rng:NextNumber(-.3,.3),0,rng:NextNumber(-.3,.3))})
    end
end
-- Black Hole: a bright, tilted ring around nothing, with rocks being pulled in.
scenery[9]=function(folder,items,p,accent,rng)
    local bg,violet,gold=color(p.bg),color(p.planet),color(p.debris)
    local at=CFrame.new(13,-36,-13)*CFrame.Angles(0,-.45,0)
    local function oval(rx,rz,y,tint,alpha,mat) sphere(make(folder,"Part",Vector3.new(rx*2,.2,rz*2),tint,at*CFrame.new(0,y,0),mat or neon,alpha)) end
    for i=1,6 do oval(40-i*2.4,24-i*1.4,-3+i*.15,violet,.955) end
    for i=1,11 do local u=i/11;oval(33-i*1.55,17.5-i*.72,-1+i*.12,violet:Lerp(gold,u):Lerp(bg,.72-u*.22),i<4 and .55 or 0) end
    -- Gaps in the ring, so it reads as spinning gas instead of a flat plate.
    for i=1,54 do
        local a=i*2.39996;local d=.62+.36*((i*7)%10)/10
        local x,z=math.sin(a)*32*d,math.cos(a)*17*d
        make(folder,"Part",Vector3.new(.30+(i%3)*.16,.05,3.2+(i%4)*1.5),i%3==0 and gold:Lerp(white,.25):Lerp(bg,.30) or bg:Lerp(violet,.30),at*CFrame.new(x,.6,z)*CFrame.Angles(0,math.atan2(math.cos(a)*32,-math.sin(a)*17),0),neon,.25)
    end
    oval(13.9,10.35,.8,gold:Lerp(white,.25):Lerp(bg,.30),0);oval(13.4,9.9,1.0,Color3.fromRGB(0,0,0),0)
    for i=1,18 do
        local side=i%2==0 and 1 or -1
        local m=boulder(folder,rng,rng:NextNumber(.7,2.4),violet:Lerp(bg,rng:NextNumber(.45,.70)))
        table.insert(items,{part=m,x=side*rng:NextNumber(9,34),y=-10-i%3,z=-50+(i*37%92),angle=i,spin=rng:NextNumber(-.5,.5),speed=rng:NextNumber(3.4,6),tilt=CFrame.Angles(rng:NextNumber(-.4,.4),0,rng:NextNumber(-.4,.4))})
    end
end
-- Scenes 6 to 9 are Endless areas; 5 is the Archive.
local function sceneColor(index)
    if index==5 then return Continuation.Archive.color end
    return index>5 and Endless.Areas[index-5].color or Campaign.Worlds[index].color
end
function Art.scene(parent,index,destination)
    local folder=Instance.new("Folder"); folder.Name="World environment"
    local p=Art.Palettes[index];local rng=Random.new(index*71+7)
    local accent=color(sceneColor(index))
    local bg,debris,surface=color(p.bg),color(p.debris),color(p.planet)
    local items={}
    local hull=debris:Lerp(bg,.68);local glow=accent:Lerp(bg,.74)
    if scenery[index] then scenery[index](folder,items,p,accent,rng) else
    local function prop(size,tint,cf,mat,alpha,class) return make(folder,class,size,tint,cf,mat or plastic,alpha) end
    local function ball(x,y,z,rx,ry,rz,tint,mat,alpha) return sphere(prop(Vector3.new(rx*2,ry*2,rz*2),tint,CFrame.new(x,y,z),mat,alpha)) end
    -- Soft nebula: wide, faint shells that overlap into a gradient.
    for i=1,4 do
        local x,z=rng:NextNumber(-30,30),rng:NextNumber(-30,22)
        local tint=i%2==0 and accent or surface:Lerp(accent,.35)
        local rx,rz=rng:NextNumber(16,26),rng:NextNumber(12,19)
        for shell=1,8 do ball(x,-34+i+shell*.1,z,rx*(1-shell*.11),.05,rz*(1-shell*.11),tint,neon,.985) end
    end
    local w=planets[index]
    ball(w.x,-25,w.z,w.r*1.10,6,w.r*1.10,accent,neon,.88)
    ball(w.x,-24,w.z,w.r,7,w.r,surface,plastic)
    -- Offset discs just above the globe step it from a day side to a night side.
    for i=1,4 do
        local shift=w.r*.045*i
        ball(w.x-shift,-16.9+i*.1,w.z-shift,w.r*(.98-i*.075),.04,w.r*(.98-i*.075),surface:Lerp(accent,.45),plastic,.80)
    end
    for i=1,w.bands do
        local dz=(i-(w.bands+1)/2)*w.r*.42;local half=math.sqrt(math.max(1,w.r^2-dz^2))*.90
        ball(w.x,-16.2,w.z+dz,half,.5,w.r*.055,surface:Lerp(white,.22),plastic,.62)
    end
    if index==1 then
        -- The planet's rings are the belt itself: two sweeps of broken rock.
        for i=1,104 do
            local outer=i>56
            local a=i*2.39996;local r=(outer and 33 or 19.5)+rng:NextNumber(-1,1)*(outer and 3.2 or 1.7)
            local s=rng:NextNumber(.5,1.2)*(outer and 1.35 or 1)
            local rock=prop(Vector3.new(s*1.7,s,s*1.2),debris:Lerp(bg,rng:NextNumber(.25,.60)),CFrame.new(w.x+math.sin(a)*r,-15,w.z+math.cos(a)*r)*CFrame.Angles(a,a*2,a*3),Enum.Material.Slate,0,i%3==0 and "WedgePart" or "Part")
            if i%3~=0 then sphere(rock) end
        end
    end
    if w.ring then
        -- Closed rings: segments are cut to meet, so no dashes show.
        for band=1,2 do
            local r=w.ring+band*1.1;local count=36
            for i=1,count do
                local a=2*math.pi*i/count
                prop(Vector3.new(2*r*math.tan(math.pi/count)+.05,.12,band==1 and .75 or .28),accent:Lerp(bg,band==1 and .76 or .60),CFrame.new(w.x+math.sin(a)*r,-15-band*.1,w.z+math.cos(a)*r)*CFrame.Angles(0,a,0),neon)
            end
        end
    end
    for _,v in ipairs(landmarks[index]) do
        derelict(folder,v[1],CFrame.new(v[2],-13,v[3])*CFrame.Angles(-.20,v[5],0),v[4]*.85,hull,bg:Lerp(debris,.14),index~=1 and glow or nil)
    end
    -- Drifting pieces. A tilted block reads as a faceted rock or crystal from above.
    for i=1,index==1 and 24 or 16 do
        local side=i%2==0 and 1 or -1
        local x,z=side*(i>16 and rng:NextNumber(34,66) or rng:NextNumber(11,31)),-44+(i*4.7)%76
        local tilt=CFrame.Angles(rng:NextNumber(-.2,.2),0,rng:NextNumber(-.2,.2))
        local item
        if index==5 then
            item=prop(Vector3.new(.9,.9,rng:NextNumber(2.4,5.4)),i%4==0 and glow or debris:Lerp(bg,.42),CFrame.new(x,-8,z),i%4==0 and neon or plastic);tilt=CFrame.Angles(.2,0,math.pi/4)
        else item=boulder(folder,rng,rng:NextNumber(1.1,3.2),debris:Lerp(bg,.38)) end
        table.insert(items,{part=item,x=x,y=-8-i%3,z=z,angle=i*.7,spin=rng:NextNumber(-.2,.2),speed=rng:NextNumber(2,3.8),tilt=tilt})
    end
    end
    local route=Expeditions.Specs[destination]
    if route then
        local tint=color(route.color);local set=routes[destination] or {"archive_shard","module"}
        for i=1,4 do
            local side=i%2==0 and 1 or -1;local kind=set[(i-1)%2+1]
            local at=CFrame.new(side*(15+i*1.6),-11,-34+i*13)*CFrame.Angles(.1,i*.8,.1)
            if kind=="boulder" then boulder(folder,rng,3.8,debris:Lerp(bg,.3)):PivotTo(at)
            else derelict(folder,kind,at,2.1,hull:Lerp(tint,.16),bg:Lerp(debris,.14),tint:Lerp(bg,.60)) end
        end
    end
    folder.Parent=parent
    return folder,items
end
function Art.animate(items,dt,time,move)
    for i,v in ipairs(items) do
        if v.flash then
            -- A slow fade instead of a strobe; it holds dim when motion is reduced.
            local t=(time*.16+v.offset)%1
            local alpha=move and (t<.14 and .15+.85*t/.14 or 1) or .72
            if v.alpha~=alpha then v.alpha=alpha;for _,p in ipairs(v.flash) do p.Transparency=alpha end end
        else
            if move then
                v.z+=v.speed*dt; v.angle+=v.spin*dt
                if v.z>(v.last or 40) then v.z-=v.span or 90 end
            end
            v.part:PivotTo(CFrame.new(v.x,v.y,v.z)*CFrame.Angles(0,v.angle,0)*v.tilt)
        end
    end
end
return Art
