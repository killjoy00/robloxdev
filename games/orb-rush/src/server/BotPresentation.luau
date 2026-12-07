-- Robot construction and bespoke locomotion, bank and victory poses.
local RS=game:GetService("ReplicatedStorage")
local Match=require(RS.Shared.Match)
local Visual={}
local names={"Nova","Bolt","Comet","Pixel","Echo","Dash"}
local colors={Color3.fromRGB(255,105,113),Color3.fromRGB(113,209,255),Color3.fromRGB(255,184,70),Color3.fromRGB(178,127,255),Color3.fromRGB(101,228,155),Color3.fromRGB(242,136,216)}
local function piece(model,name,size,color,offset,shape)
    local p=Instance.new("Part"); p.Name=name; p.Size=size; p.Color=color; p.Material=Enum.Material.SmoothPlastic
    p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false
    if shape then p.Shape=shape end
    p.CFrame=CFrame.new(offset); p.Parent=model
    return p
end
function Visual.create(parent,index,pos)
    local color=colors[index]
    local model=Instance.new("Model"); model.Name=names[index].." [BOT]"
    local root=piece(model,"HumanoidRootPart",Vector3.new(2,2,1),color,Vector3.zero); root.Transparency=1; model.PrimaryPart=root
    local body=piece(model,"Body",Vector3.new(2.1,1.8,1.35),color,Vector3.new(0,.1,0))
    local head=piece(model,"Head",Vector3.new(1.65,1.4,1.65),Color3.fromRGB(224,238,255),Vector3.new(0,1.7,0),Enum.PartType.Ball)
    local visor=piece(model,"Visor",Vector3.new(1.25,.36,.25),color,Vector3.new(0,1.72,-.76)); visor.Material=Enum.Material.Neon
    local leftArm=piece(model,"Left arm",Vector3.new(.65,1.55,.7),color,Vector3.new(-1.42,.02,0))
    local rightArm=piece(model,"Right arm",Vector3.new(.65,1.55,.7),color,Vector3.new(1.42,.02,0))
    local chest=piece(model,"Chest core",Vector3.new(.6,.6,.18),color,Vector3.new(0,.25,-.76),Enum.PartType.Ball); chest.Material=Enum.Material.Neon
    local leftBoot=piece(model,"Left boot",Vector3.new(.78,.45,1.15),Color3.fromRGB(35,48,70),Vector3.new(-.55,-2.19,-.15))
    local rightBoot=piece(model,"Right boot",Vector3.new(.78,.45,1.15),Color3.fromRGB(35,48,70),Vector3.new(.55,-2.19,-.15))
    local left=piece(model,"Left leg",Vector3.new(.75,1.55,.8),color,Vector3.new(-.55,-1.55,0))
    local right=piece(model,"Right leg",Vector3.new(.75,1.55,.8),color,Vector3.new(.55,-1.55,0))
    local gui=Instance.new("BillboardGui"); gui.Size=UDim2.fromOffset(120,28); gui.StudsOffset=Vector3.new(0,3,0); gui.MaxDistance=65; gui.Parent=root
    local t=Instance.new("TextLabel"); t.Size=UDim2.fromScale(1,1); t.BackgroundTransparency=1; t.Text=names[index].." [BOT]"; t.TextColor3=color; t.TextStrokeTransparency=.2; t.Font=Enum.Font.GothamBold; t.TextSize=14; t.Parent=gui
    model.Parent=parent; model:PivotTo(CFrame.new(pos))
    return {id=-10000-index,name=names[index].." [BOT]",model=model,root=root,left=left,right=right,leftArm=leftArm,rightArm=rightArm,leftBoot=leftBoot,rightBoot=rightBoot,body=body,head=head,visor=visor,chest=chest,pos=pos,profile=Match.BotProfiles[index],target=nil,retarget=0,stride=0,nextDash=0,stuck=0,avoid={},banking=false}
end
function Visual.animate(bot,cf,moving,dt,now)
    if not bot.model.Parent then return end
    if moving then bot.stride+=dt*13 end
    local stride=moving and math.sin(bot.stride)*.6 or 0
    local bob=moving and math.abs(math.sin(bot.stride))*.14 or math.sin(now*2.2)*.035
    local lean=(bot.boostUntil or 0)>now and -.24 or (moving and -.08 or 0)
    local event=bot.pose
    local age=now-(bot.poseAt or -100)
    local bank=event=="bank" and age>=0 and age<.58 and math.sin(age/.58*math.pi) or 0
    local win=event=="victory" and age>=0 and age<3.6 and math.sin(age*5)*.12+1 or 0
    local torso=cf*CFrame.new(0,bob,0)*CFrame.Angles(lean,0,win*.06)
    bot.body.CFrame=torso*CFrame.new(0,.1,0)
    bot.head.CFrame=torso*CFrame.new(0,1.7,0)
    bot.visor.CFrame=torso*CFrame.new(0,1.72,-.76)
    bot.chest.CFrame=torso*CFrame.new(0,.25,-.76)
    local leftHip=cf*CFrame.new(-.55,-.75,0)*CFrame.Angles(stride,0,0)
    local rightHip=cf*CFrame.new(.55,-.75,0)*CFrame.Angles(-stride,0,0)
    bot.left.CFrame=leftHip*CFrame.new(0,-.8,0)
    bot.right.CFrame=rightHip*CFrame.new(0,-.8,0)
    bot.leftBoot.CFrame=leftHip*CFrame.new(0,-1.44,-.15)
    bot.rightBoot.CFrame=rightHip*CFrame.new(0,-1.44,-.15)
    bot.leftArm.CFrame=torso*CFrame.new(-1.42,.7,0)*CFrame.Angles(-stride*.75-1.12*bank-1.6*win,0,-.65*win)*CFrame.new(0,-.68,0)
    bot.rightArm.CFrame=torso*CFrame.new(1.42,.7,0)*CFrame.Angles(stride*.75-1.12*bank-1.6*win,0,.65*win)*CFrame.new(0,-.68,0)
end
function Visual.pose(bot,event,now)
    bot.pose=event; bot.poseAt=now
end
return Visual
