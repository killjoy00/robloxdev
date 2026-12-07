-- Articulated runner rig. All limbs are presentation-only and anchored.
-- Root/scoring/navigation remain the same. Every imported segment has a fallback.
local RS=game:GetService("ReplicatedStorage")
local Tags=game:GetService("CollectionService")
local Match=require(RS.Shared.Match)
local Motion=require(RS.Shared.RunnerChoreography)
local Imported=require(script.Parent.ImportedModels)
local Visual={}
local names={"Nova","Bolt","Comet","Pixel","Echo","Dash"}
local personalities={"Ace","Sprinter","Explorer","Tinkerer","Navigator","Racer"}
local colors={Color3.fromRGB(255,105,113),Color3.fromRGB(113,209,255),Color3.fromRGB(255,184,70),Color3.fromRGB(178,127,255),Color3.fromRGB(101,228,155),Color3.fromRGB(242,136,216)}
local dark=Color3.fromRGB(35,48,70)
local function piece(model,name,size,color,offset,shape)
    local p=Instance.new("Part"); p.Name=name; p.Size=size; p.Color=color; p.Material=Enum.Material.SmoothPlastic
    p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
    if shape then p.Shape=shape end
    p.CFrame=CFrame.new(offset); p.Parent=model
    return p
end
local function shell(model,name,key,size,color,pos,shape)
    local p=piece(model,name,size,color,pos,shape)
    local art=Imported.clone(key,model,pos-Vector3.new(0,size.Y/2,0),math.max(size.X,size.Z),size.Y,color)
    local offset=art and p.CFrame:ToObjectSpace(art:GetPivot())
    if art then p.Transparency=1 end
    return {part=p,art=art,offset=offset}
end
local function move(s,cf)
    s.part.CFrame=cf
    if s.art then s.art:PivotTo(cf*s.offset) end
end
local function joint(model,name,size,pos)
    local p=piece(model,name,Vector3.new(size,size,size),dark,pos,Enum.PartType.Ball)
    p.Material=Enum.Material.Metal; return p
end
function Visual.create(parent,index,pos)
    local color=colors[index]
    local model=Instance.new("Model"); model.Name=names[index].." [BOT]"
    local root=piece(model,"HumanoidRootPart",Vector3.new(2,2,1),color,Vector3.zero); root.Transparency=1; model.PrimaryPart=root
    local body=shell(model,"Body","runner-armor",Vector3.new(2.1,1.8,1.35),color,Vector3.new(0,.1,0))
    local head=shell(model,"Head","runner-helmet",Vector3.new(1.65,1.4,1.65),Color3.fromRGB(224,238,255),Vector3.new(0,1.7,0),Enum.PartType.Ball)
    local visor=piece(model,"Visor",Vector3.new(1.25,.36,.25),color,Vector3.new(0,1.72,-.76)); visor.Material=Enum.Material.Neon
    if head.art then visor.Transparency=1 end
    local chest=piece(model,"Chest core",Vector3.new(.6,.6,.18),color,Vector3.new(0,.25,-.76),Enum.PartType.Ball); chest.Material=Enum.Material.Neon
    local sides={}
    for _,sign in ipairs({-1,1}) do
        local x=sign*1.28
        local side={
            sign=sign,
            shoulder=shell(model,"Shoulder","runner-shoulder",Vector3.new(.92,.70,.80),color,Vector3.new(x,.62,0),Enum.PartType.Ball),
            upper=shell(model,"Upper arm","runner-upper-arm",Vector3.new(.70,.84,.68),color,Vector3.new(x,.05,0)),
            gauntlet=shell(model,"Gauntlet","runner-gauntlet",Vector3.new(.74,.82,.82),color,Vector3.new(x,-.77,0)),
            elbow=joint(model,"Elbow bearing",.39,Vector3.new(x,-.4,0)),
            thigh=shell(model,"Thigh","runner-thigh",Vector3.new(.78,.98,.76),color,Vector3.new(sign*.54,-1.08,0)),
            shin=shell(model,"Shin","runner-shin",Vector3.new(.76,.96,.82),color,Vector3.new(sign*.54,-2.04,0)),
            knee=joint(model,"Knee bearing",.46,Vector3.new(sign*.54,-1.56,0)),
            boot=shell(model,"Boot","runner-boot",Vector3.new(.82,.53,1.22),dark,Vector3.new(sign*.54,-2.62,-.10)),
        }
        table.insert(sides,side)
    end
    local gui=Instance.new("BillboardGui"); gui.Size=UDim2.fromOffset(140,39); gui.StudsOffset=Vector3.new(0,3.1,0); gui.MaxDistance=65; gui.Parent=root
    local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,0,0,22); t.BackgroundTransparency=1; t.Text=names[index].." [BOT]"; t.TextColor3=color; t.TextStrokeTransparency=.2; t.Font=Enum.Font.GothamBold; t.TextSize=14; t.Parent=gui
    local subtitle=Instance.new("TextLabel"); subtitle.Size=UDim2.new(1,0,0,15); subtitle.Position=UDim2.fromOffset(0,22); subtitle.BackgroundTransparency=1; subtitle.Text=personalities[index]:upper(); subtitle.TextColor3=Color3.fromRGB(195,218,236); subtitle.TextStrokeTransparency=.35; subtitle.Font=Enum.Font.GothamMedium; subtitle.TextSize=10; subtitle.Parent=gui
    model:SetAttribute("OrbRushPersonality",personalities[index])
    for _,p in ipairs(model:GetDescendants()) do if p:IsA("BasePart") and p~=root then Tags:AddTag(p,"OrbRushInterpolate") end end
    model.Parent=parent; model:PivotTo(CFrame.new(pos))
    return {id=-10000-index,name=names[index].." [BOT]",model=model,root=root,body=body,head=head,visor=visor,chest=chest,sides=sides,pos=pos,personality=index,runBlend=0,
        profile=Match.BotProfiles[index],target=nil,retarget=0,stride=0,nextDash=0,stuck=0,avoid={},banking=false,visualAt=nil,visualPosition=pos,visualForward=nil,visualSpeed=0,visualTurn=0}
end
local duration={dash=.36,bank=.58,victory=3.6}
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
    local headCF=torso*CFrame.new(0,1.7,0)*CFrame.Angles(sample.headPitch,-sample.twist*.65,0)
    move(bot.head,headCF)
    bot.visor.CFrame=headCF*CFrame.new(0,.02,-.76)
    bot.chest.CFrame=torso*CFrame.new(0,.25,-.76)
    for _,side in ipairs(bot.sides) do
        local sign=side.sign
        local shoulder=torso*CFrame.new(sign*1.24,.64,0)
        local swing=sign*sample.arm+.75*sample.dash-1.18*sample.bank+(sign<0 and victory.left or victory.right)
        local arm=shoulder*CFrame.Angles(swing,sign*.08*sample.bank,sign*(.11+.24*sample.bank+victory.wide))
        move(side.shoulder,shoulder*CFrame.Angles(swing*.28,0,sign*.15))
        move(side.upper,arm*CFrame.new(0,-.43,0))
        local elbow=arm*CFrame.new(0,-.86,0)
        side.elbow.CFrame=elbow
        local forearm=elbow*CFrame.Angles(-sample.elbow-.38*sample.bank+(sign<0 and victory.leftElbow or victory.rightElbow),0,0)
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
