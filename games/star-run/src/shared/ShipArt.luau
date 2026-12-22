-- Shared Roblox-native hulls: viewport combat and world-space hangar displays.
local RS=game:GetService("ReplicatedStorage")
local Campaign=require(RS:WaitForChild("Shared"):WaitForChild("Campaign"))
local Art={}
local Career=require(RS:WaitForChild("Shared"):WaitForChild("Career"))
local Identity=Career.Identity
local Expeditions=require(RS:WaitForChild("Shared"):WaitForChild("Expeditions"))
local Continuation=require(RS:WaitForChild("Shared"):WaitForChild("Continuation"))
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
    local stage=enemyWorld[kind] or worldIndex or 1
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
    if player then
        for _,p in ipairs(m:GetChildren()) do
            if p:IsA("BasePart") then
                p:SetAttribute("FactoryColor",p.Color)
                if p.Name=="EngineFlame" or p.Name=="EngineTrail" then p:SetAttribute("PaintZone","trail")
                elseif p.Material==neon then p:SetAttribute("PaintZone","accent")
                elseif p.Color~=black and p.Color~=white and p.Color~=tints.L and p.Color~=tints.G then p:SetAttribute("PaintZone","hull") end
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
        local key=kind..":"..(enemyWorld[kind] or worldIndex or 1)..(low and ":low" or "")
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
                elseif style.color and zone=="accent" then p.Color=color(style.color)
                elseif style.trail and zone=="trail" then p.Color=color(style.trail)
                else p.Color=original end
            end
        end
    end
    if id~="standard" and model.PrimaryPart then
        local accents=Instance.new("Folder");accents.Name="LiveryDetail";accents.Parent=model
        local deck=decks[model]
        if deck then
            -- Twin racing stripes laid along the fuselage plates.
            local scale=deck.scale*model:GetScale();local frame=model.PrimaryPart.CFrame*CFrame.new(0,.10*scale,0)
            for side=-1,1,2 do panel(accents,deck.surface,{.09,-.62,.20,-.34,.20,.62,.09,.74},color(style.color):Lerp(white,.35),scale,frame,side) end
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
    local frame=model.PrimaryPart.CFrame*CFrame.new(0,.10*scale,0)
    for side=-1,1,2 do
        if id=="constellation" then
            for i=1,3 do
                local x,z=.24+(i%2)*.09,-.30+i*.22
                make(folder,"Part",Vector3.new(.11,.05,.11)*scale,c,frame*CFrame.new(Vector3.new(x*side,surfaceHeight(deck.surface,x,z)+.06,z)*scale),neon).Shape=Enum.PartType.Ball
            end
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
    {bg={7,16,34},ambient={64,83,117},light={242,248,255},star={130,183,240},debris={56,69,94},planet={34,62,99}},
    {bg={10,11,42},ambient={74,70,137},light={215,222,255},star={159,178,255},debris={65,67,124},planet={58,47,125}},
    {bg={33,12,13},ambient={115,63,40},light={255,218,168},star={255,178,102},debris={111,67,52},planet={116,51,25}},
    {bg={12,6,29},ambient={73,44,114},light={235,198,255},star={193,144,251},debris={72,47,111},planet={55,23,89}},
    {bg={15,18,22},ambient={90,83,72},light={242,212,155},star={224,208,171},debris={83,85,76},planet={42,65,65}},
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
    {x=24,z=-19,r=16,bands=3,ring=21},
    {x=-25,z=-22,r=14,bands=4,ring=19},
    {x=25,z=-20,r=18,bands=0,cracks=true},
    {x=22,z=-21,r=11,bands=0,ring=15,hole=true},
    {x=-24,z=-18,r=13,bands=2,ring=18},
}
-- Two or three large landmarks per sector: blueprint, x, z, scale, yaw.
local landmarks={
    {{"carrier",-25,-14,5.2,.7},{"ion_frigate",27,14,4.4,-2.3},{"gunship",-20,20,3.6,2.5}},
    {{"arc_spire",26,-6,5.4,-.5},{"station",-27,12,4.6,.3},{"disruptor",22,22,3.4,2.2}},
    {{"forge_turret",-26,-10,6.4,.4},{"station",28,12,5.0,.2},{"slag_bomber",-22,22,3.8,2.7}},
    {{"echo_carrier",-26,-8,5.0,.8},{"gravity_sentinel",27,12,5.2,.2},{"phase_stalker",-21,22,4.0,-2.4}},
    {{"archive_relay",26,-10,6.0,.4},{"archive_shard",-25,4,6.2,.5},{"archive_relay",21,20,3.6,.9}},
}
local routes={
    shipyard={"carrier","station"},research={"disruptor","module"},blockade={"gunship","shieldguard"},pirates={"rusher","gunship"},
    rift={"archive_shard","storm_weaver"},graveyard={"boulder","boulder"},smugglers={"module","missile_bomber"},
}
function Art.scene(parent,index,destination)
    local folder=Instance.new("Folder"); folder.Name="World environment"
    local p=Art.Palettes[index];local rng=Random.new(index*71+7)
    local accent=color((index==5 and Continuation.Archive or Campaign.Worlds[index]).color)
    local bg,debris,surface=color(p.bg),color(p.debris),color(p.planet)
    local items={}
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
    if w.hole then
        -- A collapsed star: bright accretion shells around a black core.
        for i=1,4 do ball(w.x,-24+i*.4,w.z,w.r*(1.75-i*.15),1,w.r*(1.75-i*.15),accent:Lerp(white,i*.08),neon,.94-i*.04) end
        ball(w.x,-19,w.z,w.r,4,w.r,Color3.fromRGB(3,2,8),neon)
    else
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
        if w.cracks then
            -- Three branching lava rifts.
            for rift=1,3 do
                local x,z,a=w.x+(rift-2)*w.r*.42,w.z-w.r*.5,.5*(rift-2)
                for i=1,6 do
                    a+=(i%2==0 and -1 or 1)*(.55+.12*rift)
                    local nx,nz=x+math.sin(a)*w.r*.18,z+math.cos(a)*w.r*.18
                    prop(Vector3.new(.34-i*.03,.1,w.r*.19),accent:Lerp(surface,.35),CFrame.lookAt(Vector3.new((x+nx)*.5,-16,(z+nz)*.5),Vector3.new(nx,-16,nz)),neon,.25)
                    x,z=nx,nz
                end
            end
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
    local hull=debris:Lerp(bg,.68);local glow=accent:Lerp(bg,.74)
    for _,v in ipairs(landmarks[index]) do
        derelict(folder,v[1],CFrame.new(v[2],-13,v[3])*CFrame.Angles(-.20,v[5],0),v[4]*.85,hull,bg:Lerp(debris,.14),index~=1 and glow or nil)
    end
    -- Drifting pieces. A tilted block reads as a faceted rock or crystal from above.
    for i=1,16 do
        local side=i%2==0 and 1 or -1
        local x,z=side*rng:NextNumber(11,31),-44+i*4.7
        local tilt=CFrame.Angles(rng:NextNumber(.4,1.1),0,rng:NextNumber(.4,1.1))
        local item
        if index==2 then
            local long=rng:NextNumber(2.6,6)
            item=prop(Vector3.new(.62,.62,long),accent:Lerp(bg,.66),CFrame.new(x,-8,z),i%3==0 and neon or plastic,i%3==0 and .35 or 0);tilt=CFrame.Angles(.12,0,math.pi/4)
        elseif index==3 then
            item=prop(Vector3.new(rng:NextNumber(1.2,3),.9,rng:NextNumber(1.2,2.8)),i%4==0 and accent:Lerp(bg,.62) or debris:Lerp(bg,.42),CFrame.new(x,-8,z),i%4==0 and neon or Enum.Material.Slate)
        elseif index>=4 then
            item=prop(Vector3.new(.9,.9,rng:NextNumber(2.4,5.4)),i%4==0 and glow or debris:Lerp(bg,.42),CFrame.new(x,-8,z),i%4==0 and neon or plastic);tilt=CFrame.Angles(.2,0,math.pi/4)
        else
            local r=rng:NextNumber(.9,2.6)
            item=prop(Vector3.new(r*1.2,r,r*1.35),debris:Lerp(bg,.36),CFrame.new(x,-8,z),Enum.Material.Slate)
        end
        table.insert(items,{part=item,x=x,y=-8-i%3,z=z,angle=i*.7,spin=rng:NextNumber(-.2,.2),speed=rng:NextNumber(2,3.8),tilt=tilt,pulse=index==2 and i%3==0})
    end
    local route=Expeditions.Specs[destination]
    if route then
        local tint=color(route.color);local set=routes[destination] or {"archive_shard","module"}
        for i=1,4 do
            local side=i%2==0 and 1 or -1;local kind=set[(i-1)%2+1]
            local at=CFrame.new(side*(15+i*1.6),-11,-34+i*13)*CFrame.Angles(.1,i*.8,.1)
            if kind=="boulder" then prop(Vector3.new(4.6,4,5.2),debris:Lerp(bg,.2),at*CFrame.Angles(.7,0,.6),Enum.Material.Slate)
            else derelict(folder,kind,at,2.1,hull:Lerp(tint,.16),bg:Lerp(debris,.14),tint:Lerp(bg,.60)) end
        end
    end
    folder.Parent=parent
    return folder,items
end
function Art.animate(items,dt,time,move)
    for i,v in ipairs(items) do
        if move then
            v.z+=v.speed*dt; v.angle+=v.spin*dt
            if v.z>32 then v.z=-44 end
        end
        v.part.CFrame=CFrame.new(v.x,v.y,v.z)*CFrame.Angles(0,v.angle,0)*v.tilt
        if v.pulse then v.part.Transparency=.48+.22*math.sin(time*4+i*.7) end
    end
end
return Art
