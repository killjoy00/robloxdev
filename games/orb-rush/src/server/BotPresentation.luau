-- Articulated runner rig. All limbs are presentation-only and anchored.
-- Root/scoring/navigation remain the same. Every imported segment has a fallback.
local RS=game:GetService("ReplicatedStorage")
local Tags=game:GetService("CollectionService")
local Match=require(RS.Shared.Match)
local Personas=require(RS.Shared.BotPersonas)
local Motion=require(RS.Shared.RunnerChoreography)
local Imported=require(script.Parent.ImportedModels)
local Visual={}
local names={"Nova","Bolt","Comet","Pixel","Echo","Dash"}
local personalities={"Ace","Sprinter","Explorer","Tinkerer","Navigator","Racer"}
-- Strong personal armor colors persist in team modes; team assignment is
-- restricted to emissive face/chest, badge and outline. Six distinct profiles.
local styles={
    {name="Vanguard",color=Color3.fromRGB(229,64,86),trim=Color3.fromRGB(255,175,150),head=Vector3.new(2.25,1.42,1.86),body=Vector3.new(2.18,1.80,1.52),eyes={.38,.27,.34},crest="crest",shoulder=1.03},
    {name="Jet",color=Color3.fromRGB(29,120,224),trim=Color3.fromRGB(112,224,255),head=Vector3.new(1.82,1.72,1.70),body=Vector3.new(1.78,1.95,1.44),eyes={.27,.36,.27},crest="fins",shoulder=.88},
    {name="Atlas",color=Color3.fromRGB(224,141,34),trim=Color3.fromRGB(255,221,120),head=Vector3.new(2.30,1.62,1.94),body=Vector3.new(2.38,1.86,1.64),eyes={.29,.32,.36},crest="discs",shoulder=1.15},
    {name="Circuit",color=Color3.fromRGB(126,63,205),trim=Color3.fromRGB(219,169,255),head=Vector3.new(1.94,1.47,1.65),body=Vector3.new(1.96,1.65,1.42),eyes={.34,.20,.31},crest="antenna",shoulder=.94},
    {name="Scout",color=Color3.fromRGB(24,151,106),trim=Color3.fromRGB(133,255,195),head=Vector3.new(1.83,1.56,1.82),body=Vector3.new(1.82,1.73,1.38),eyes={.24,.40,.28},crest="sensor",shoulder=.84},
    {name="Velocity",color=Color3.fromRGB(198,52,151),trim=Color3.fromRGB(255,157,219),head=Vector3.new(2.28,1.23,1.92),body=Vector3.new(2.07,1.63,1.54),eyes={.43,.23,.35},crest="wings",shoulder=.96},
}
local colors={}
for i,style in ipairs(styles) do colors[i]=style.color end
local dark=Color3.fromRGB(35,48,70)
local function piece(model,name,size,color,offset,shape)
    local p=Instance.new("Part"); p.Name=name; p.Size=size; p.Color=color; p.Material=Enum.Material.SmoothPlastic
    p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
    if shape then p.Shape=shape end
    p.CFrame=CFrame.new(offset); p.Parent=model
    return p
end
local ceramic=Color3.fromRGB(217,231,244)
local graphite=Color3.fromRGB(30,42,58)
local function shell(model,name,key,size,color,pos,shape,neutral)
    local p=piece(model,name,size,color,pos,shape or Enum.PartType.Ball)
    local result={part=p,art=nil,offset=nil,size=size}
    local function attach()
        if result.art or not p.Parent then return end
        local tint=nil -- tint is applied once after reading authored material values
        local art=Imported.clone(key,model,p.Position-Vector3.new(0,size.Y/2,0),math.max(size.X,size.Z),size.Y,tint)
        if not art then return end
        local center,bounds=art:GetBoundingBox()
        result.size=bounds
        -- Center the actual silhouette on its rig pivot, not the floor.
        art.WorldPivot=CFrame.new(center.Position)
        art:PivotTo(p.CFrame)
        result.offset=CFrame.identity
        result.art=art; p.Transparency=1
        for _,mesh in ipairs(art:GetDescendants()) do
            if mesh:IsA("MeshPart") then
                if not neutral then
                    local v=math.max(mesh.Color.R,mesh.Color.G,mesh.Color.B)
                    for _,child in ipairs(mesh:GetChildren()) do
                        if child:IsA("SurfaceAppearance") or child:IsA("Decal") or child:IsA("Texture") then child:Destroy() end
                    end
                    mesh.TextureID=""
                    mesh.Color=v<.32 and Color3.fromRGB(27,36,51) or (v<.62 and color:Lerp(graphite,.40) or color)
                    mesh.Material=Enum.Material.SmoothPlastic; mesh.Reflectance=v<.32 and .06 or .15
                end
                Tags:AddTag(mesh,"OrbRushInterpolate")
            end
        end
    end
    attach()
    if not result.art then Imported.whenReady(key,model,attach) end
    return result
end
local function move(s,cf)
    s.part.CFrame=cf
    if s.art then s.art:PivotTo(cf*s.offset) end
end
local function joint(model,name,size,pos)
    local p=piece(model,name,Vector3.new(size,size,size),dark,pos,Enum.PartType.Ball)
    p.Material=Enum.Material.Metal; return p
end
function Visual.create(parent,index,pos,headless)
    local style=styles[index]; local color=style.color
    local model=Instance.new("Model"); model.Name=names[index].." [BOT]"
    local root=piece(model,"HumanoidRootPart",Vector3.new(2,2,1),color,Vector3.zero); root.Transparency=1; model.PrimaryPart=root
    if headless then
        model.Parent=parent; model:PivotTo(CFrame.new(pos))
        return {id=-10000-index,name=names[index].." [BOT]",model=model,root=root,pos=pos,profile=Personas.profile(index),persona=Personas.List[index],headless=true,target=nil,retarget=0,nextDash=0,stuck=0,avoid={},banking=false}
    end
    local body=shell(model,"Body","companion-torso",style.body,color,Vector3.new(0,.12,0),Enum.PartType.Ball,false)
    local head=shell(model,"Head","companion-head",style.head,color,Vector3.new(0,1.73,0),Enum.PartType.Ball,false)
    -- A real opaque dark visor in front of the imported shell, with clearly
    -- visible luminous expression. Never hide it behind a mesh mask.
    local visor=piece(model,"Face glass",Vector3.new(1.58,.86,.40),Color3.fromRGB(13,22,38),Vector3.new(0,1.70,-.56),Enum.PartType.Ball)
    visor.Material=Enum.Material.SmoothPlastic; visor.Reflectance=.19
    local accents={}
    local function accent(name,size,offset,shape,mat,tint)
        local part=piece(model,name,size,tint or style.trim,Vector3.zero,shape or Enum.PartType.Ball)
        part.Material=mat or Enum.Material.Metal; part.Reflectance=.13
        part.CFrame=CFrame.new(0,1.73,0)*offset
        table.insert(accents,{part=part,offset=offset})
        return part
    end
    -- Accessories are deliberately simple, broad helmet silhouettes, not
    -- generic clutter attached to every character.
    if style.crest=="crest" then
        accent("Vanguard dorsal crest",Vector3.new(.46,.67,1.32),CFrame.new(0,.78,.12)*CFrame.Angles(-.30,0,0),Enum.PartType.Ball,nil,color)
    elseif style.crest=="fins" then
        for sign=-1,1,2 do accent("Jet swept ear",Vector3.new(.35,.89,.58),CFrame.new(sign*.76,.52,.17)*CFrame.Angles(-.35,0,sign*-.30),Enum.PartType.Ball,nil,style.trim) end
    elseif style.crest=="discs" then
        for sign=-1,1,2 do
            accent("Atlas ear armor",Vector3.new(.30,.93,.93),CFrame.new(sign*1.04,0,.05),Enum.PartType.Cylinder,nil,style.trim)
        end
    elseif style.crest=="antenna" then
        accent("Circuit antenna",Vector3.new(.13,.64,.13),CFrame.new(.49,.79,0)*CFrame.Angles(0,0,-.25),Enum.PartType.Block,nil,style.trim)
        accent("Circuit signal cube",Vector3.one*.32,CFrame.new(.57,1.07,0)*CFrame.Angles(0,.3,.2),Enum.PartType.Block,Enum.Material.Neon,style.trim)
    elseif style.crest=="sensor" then
        accent("Scout optical mast",Vector3.new(.18,.56,.18),CFrame.new(0,.77,.10),Enum.PartType.Block,nil,style.trim)
        accent("Scout sensor",Vector3.new(.49,.40,.49),CFrame.new(0,1.02,.10),Enum.PartType.Ball,Enum.Material.Neon,style.trim)
    else
        for sign=-1,1,2 do accent("Velocity wing",Vector3.new(.28,.40,1.17),CFrame.new(sign*.88,.12,.45)*CFrame.Angles(-.20,sign*.30,sign*.15),Enum.PartType.Ball,nil,style.trim) end
    end
    local eyes={}
    for i,sign in ipairs({-1,1}) do
        local eye=piece(model,"Expression eye "..i,Vector3.new(.30,.38,.10),style.trim,Vector3.new(sign*.30,1.76,-.91),index==4 and Enum.PartType.Block or Enum.PartType.Ball)
        eye.Material=Enum.Material.Neon; eyes[i]=eye
    end
    local mouth=piece(model,"Expression smile",Vector3.new(.30,.075,.075),color,Vector3.new(0,1.44,-.90),Enum.PartType.Ball); mouth.Material=Enum.Material.Neon
    local chest=piece(model,"Chest core",Vector3.new(.58,.58,.14),style.trim,Vector3.new(0,.26,-.73),(index==3 or index==4) and Enum.PartType.Block or Enum.PartType.Ball); chest.Material=Enum.Material.Neon
    local sides={}
    for _,sign in ipairs({-1,1}) do
        local x=sign*1.28
        local side={
            sign=sign,
            shoulder=shell(model,"Shoulder","companion-shoulder",Vector3.new(.96,.72,.90)*style.shoulder,color,Vector3.new(x,.62,0),Enum.PartType.Ball,false),
            upper=shell(model,"Upper arm","companion-arm",Vector3.new(.62,.84,.64),graphite,Vector3.new(x,.05,0),Enum.PartType.Ball,false),
            gauntlet=shell(model,"Gauntlet","companion-hand",Vector3.new(.75,.82,.74),color,Vector3.new(x,-.77,0),Enum.PartType.Ball,false),
            elbow=joint(model,"Elbow bearing",.39,Vector3.new(x,-.4,0)),
            thigh=shell(model,"Thigh","companion-thigh",Vector3.new(.76,.98,.78),graphite,Vector3.new(sign*.54,-1.08,0),Enum.PartType.Ball,false),
            shin=shell(model,"Shin","companion-shin",Vector3.new(.75,.96,.81),color,Vector3.new(sign*.54,-2.04,0),Enum.PartType.Ball,false),
            knee=joint(model,"Knee bearing",.46,Vector3.new(sign*.54,-1.56,0)),
            boot=shell(model,"Boot","companion-boot",Vector3.new(.86,.60,1.32),style.trim,Vector3.new(sign*.54,-2.62,-.10),Enum.PartType.Ball,false),
        }
        -- Enamel shoulder badge, attached flush to the animated shell.
        side.badge=piece(model,"Shoulder enamel",Vector3.new(.50,.29,.12),color,Vector3.new(x,.66,-.43),Enum.PartType.Ball)
        side.badge.Material=Enum.Material.SmoothPlastic; side.badge.Reflectance=.10
        table.insert(sides,side)
    end
    local gui=Instance.new("BillboardGui"); gui.Size=UDim2.fromOffset(110,23); gui.StudsOffset=Vector3.new(0,3.05,0); gui.MaxDistance=23; gui.AlwaysOnTop=false; gui.Parent=root
    local t=Instance.new("TextLabel"); t.Size=UDim2.fromScale(1,1); t.BackgroundTransparency=1; t.Text=names[index].." · Bot"; t.TextColor3=color; t.TextStrokeTransparency=.50; t.Font=Enum.Font.GothamMedium; t.TextSize=12; t.Parent=gui
    model:SetAttribute("OrbRushPersonality",personalities[index]); model:SetAttribute("OrbRushBotStyle",style.name)
    model:SetAttribute("OrbRushPlaystyle",Personas.List[index].label)
    for _,p in ipairs(model:GetDescendants()) do if p:IsA("BasePart") and p~=root then Tags:AddTag(p,"OrbRushInterpolate") end end
    model.Parent=parent; model:PivotTo(CFrame.new(pos))
    local bot={id=-10000-index,name=names[index].." [BOT]",model=model,root=root,body=body,head=head,visor=visor,eyes=eyes,mouth=mouth,chest=chest,nameLabel=t,sides=sides,color=color,style=style,accents=accents,pos=pos,personality=index,runBlend=0,
        profile=Personas.profile(index),persona=Personas.List[index],target=nil,retarget=0,stride=0,nextDash=0,stuck=0,avoid={},banking=false,visualAt=nil,visualPosition=pos,visualForward=nil,visualSpeed=0,visualTurn=0}
    -- Initialize accents/face at their real pose before the first movement tick.
    return bot
end
local duration={dash=.36,bank=.58,victory=3.6,jump=.85}
function Visual.animate(bot,cf,moving,dt,now)
    if not bot.model.Parent then return end
    local elapsed=bot.visualAt and math.clamp(now-bot.visualAt,0,.2) or math.clamp(dt,0,.2)
    bot.visualAt=now
    local delta=cf.Position-bot.visualPosition
    local travelled=Vector3.new(delta.X,0,delta.Z).Magnitude
    bot.visualPosition=cf.Position
    local speed=moving and elapsed>.001 and math.min(54,travelled/elapsed) or 0
    local alpha=1-math.exp(-elapsed*10)
    local oldSpeed=bot.visualSpeed
    bot.visualSpeed+=(speed-bot.visualSpeed)*alpha
    bot.runBlend+=((moving and math.clamp(speed/12,0,1) or 0)-bot.runBlend)*alpha
    local turn=bot.visualForward and bot.visualForward:Cross(cf.LookVector).Y or 0
    bot.visualForward=cf.LookVector
    bot.visualTurn+=(math.clamp(turn*3,-1,1)-bot.visualTurn)*alpha
    -- Phase follows distance rather than server frame count. No teleported step.
    local cycle=({6.9,6.5,7.2,6.8,7.4,6.6})[bot.personality]
    if moving and travelled<9 then bot.stride=(bot.stride+travelled/cycle*math.pi*2)%(math.pi*2) end
    local event=bot.pose
    local age=now-(bot.poseAt or -100)
    if not duration[event] or age<0 or age>=duration[event] then event=nil; age=0 end
    if not event and (bot.boostUntil or 0)>now then event="dash"; age=math.max(0,.28-(bot.boostUntil-now)) end
    local normalized=event and math.clamp(age/duration[event],0,1) or 0
    local sample=Motion.runSample(bot.stride,bot.runBlend,bot.visualTurn,math.clamp((bot.visualSpeed-oldSpeed)/6,-1,1),normalized,event,bot.personality,now)
    local victory=sample.victory
    local torso=cf*CFrame.new(0,sample.bob,0)*CFrame.Angles(sample.pitch,sample.twist,sample.roll)
    move(bot.body,torso*CFrame.new(0,.1,0))
    local headCF=torso*CFrame.new(0,1.73,0)*CFrame.Angles(sample.headPitch,-sample.twist*.65,0)
    move(bot.head,headCF)
    local hs=bot.head.size
    local faceZ=-hs.Z*.5-.07
    bot.visor.Size=Vector3.new(hs.X*.88,hs.Y*.63,.42)
    bot.visor.CFrame=headCF*CFrame.new(0,-.035,faceZ)
    bot.visor.Transparency=0
    for _,item in ipairs(bot.accents) do item.part.CFrame=headCF*item.offset end
    local blink=(now+bot.personality*.73)%4.8
    local openness=blink<.13 and (.20+.80*math.abs(blink-.065)/.065) or 1
    local eyeStyle=bot.style.eyes
    local height=eyeStyle[2]*openness*(1-.38*sample.dash)
    local team=bot.model:GetAttribute("OrbRushTeam")
    local accent=team=="cyan" and Color3.fromRGB(53,232,255) or (team=="gold" and Color3.fromRGB(255,205,70) or bot.style.trim)
    bot.chest.Color=accent; bot.mouth.Color=accent
    -- The nameplate agrees with the team-colored armor and face.
    bot.nameLabel.TextColor3=accent:Lerp(Color3.new(1,1,1),.15)
    for i,eye in ipairs(bot.eyes) do
        local sign=i==1 and -1 or 1
        eye.Size=Vector3.new(eyeStyle[1],height,.10)
        eye.Color=accent:Lerp(Color3.new(1,1,1),.20)
        eye.CFrame=headCF*CFrame.new(sign*eyeStyle[3],.035,faceZ-.205)*CFrame.Angles(0,sign*.10,sign*(.13*sample.cheer-.17*sample.dash))
    end
    bot.mouth.Size=Vector3.new(.25+.20*sample.cheer,.075+.035*sample.cheer,.075)
    bot.mouth.CFrame=headCF*CFrame.new(0,-hs.Y*.21,faceZ-.20)
    bot.chest.CFrame=torso*CFrame.new(0,.26,-bot.body.size.Z*.5-.08)*CFrame.Angles(0,0,bot.personality==3 and math.pi/4 or 0)
    for _,side in ipairs(bot.sides) do
        local sign=side.sign
        local shoulder=torso*CFrame.new(sign*(bot.style.body.X*.5+.28),.64,0)
        -- Choreography raises arms with negative angles (the R15 shoulder convention);
        -- on this rig +X swings the arm forward and up, so victory terms flip here,
        -- scaled so short robot arms reach overhead instead of stopping at the chest.
        local swing=sign*sample.arm+.75*sample.dash-1.18*sample.bank-1.6*(sign<0 and victory.left or victory.right)
        local arm=shoulder*CFrame.Angles(swing,sign*.08*sample.bank,sign*(.11+.24*sample.bank+victory.wide))
        local shoulderCF=shoulder*CFrame.Angles(swing*.28,0,sign*.15)
        move(side.shoulder,shoulderCF)
        side.badge.CFrame=shoulderCF*CFrame.new(0,.035,-.44); side.badge.Color=accent
        move(side.upper,arm*CFrame.new(0,-.43,0))
        local elbow=arm*CFrame.new(0,-.86,0)
        side.elbow.CFrame=elbow
        local forearm=elbow*CFrame.Angles(-sample.elbow-.38*sample.bank-(sign<0 and victory.leftElbow or victory.rightElbow),0,0)
        move(side.gauntlet,forearm*CFrame.new(0,-.41,0))
        local phase=bot.stride+(sign==1 and math.pi or 0)
        local z,lift=Motion.foot(phase,bot.runBlend,bot.personality)
        z=z+sign*.18*sample.dash
        lift=lift+.10*sample.bank+victory.kneel
        local a,b=.99,1.01
        local hip=cf*CFrame.new(sign*.54,-.58+sample.bob*.4,0)
        local kneeAngle,flex=Motion.leg(-1.94+lift-sample.bob*.4,z,a,b)
        local thighCF=hip*CFrame.Angles(kneeAngle,0,0)
        move(side.thigh,thighCF*CFrame.new(0,-a/2,0))
        local kneeCF=thighCF*CFrame.new(0,-a,0)
        side.knee.CFrame=kneeCF
        local shinCF=kneeCF*CFrame.Angles(flex,0,0)
        move(side.shin,shinCF*CFrame.new(0,-b/2,0))
        local ankle=shinCF*CFrame.new(0,-b,0)
        local foot=CFrame.new(ankle.Position)*cf.Rotation*CFrame.Angles(.16*math.sin(phase)*bot.runBlend,0,0)
        move(side.boot,foot*CFrame.new(0,-.22,-.10))
    end
end
function Visual.pose(bot,event,now) bot.pose=event; bot.poseAt=now end
return Visual
