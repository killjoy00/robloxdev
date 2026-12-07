local RS=game:GetService("ReplicatedStorage")
local Rules=require(RS.Shared.Rules)
local Match=require(RS.Shared.Match)
local Nav=require(script.Parent:WaitForChild("BotNavigation"))
local Bots={}
local names={"Nova","Bolt","Comet","Pixel","Echo","Dash"}
local colors={Color3.fromRGB(255,105,113),Color3.fromRGB(113,209,255),Color3.fromRGB(255,184,70),Color3.fromRGB(178,127,255),Color3.fromRGB(101,228,155),Color3.fromRGB(242,136,216)}
local function piece(model,name,size,color,offset,shape)
    local p=Instance.new("Part"); p.Name=name; p.Size=size; p.Color=color; p.Material=Enum.Material.SmoothPlastic
    p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false
    if shape then p.Shape=shape end
    p.CFrame=CFrame.new(offset); p.Parent=model
    return p
end
function Bots.create(parent,index,pos)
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
local function planar(v) return Vector3.new(v.X,0,v.Z) end
function Bots.step(bot,score,orbs,bank,remaining,now,dt,mapFolder,mode)
    if not bot.model.Parent then return end
    local toBank=planar(bank-bot.pos).Magnitude
    local profile=bot.profile
    local shouldBank=(bot.banking and score.carry>0) or Match.shouldBank(score,profile,toBank,remaining)
    if mode=="haul" and remaining>10 then shouldBank=score.carry==Rules.Capacity end
    if shouldBank then bot.target=nil; bot.banking=true else bot.banking=false end
    local pursuingElevation=bot.target and bot.target.Parent and bot.target:GetAttribute("Elevated") and bot.nav and not bot.nav.failed
    if not shouldBank and ((now>=bot.retarget and not pursuingElevation) or not bot.target or not bot.target.Parent) then
        bot.retarget=now+profile.think
        local best,utility=nil,-math.huge
        for _,orb in ipairs(orbs:GetChildren()) do
            local kind=orb:GetAttribute("Kind")
            if (bot.avoid[orb] or 0)<=now then
                local dist=planar(orb.Position-bot.pos).Magnitude+math.abs(orb.Position.Y-bot.pos.Y)*2
                local u=Match.targetUtility(profile,score,kind,dist,planar(orb.Position-bank).Magnitude,remaining)
                if u>utility then best,utility=orb,u end
            end
        end
        bot.target=best
        for orb,untilTime in pairs(bot.avoid) do if not orb.Parent or now>=untilTime then bot.avoid[orb]=nil end end
        if not best and score.carry>0 and (mode~="haul" or remaining<=10) then shouldBank=true; bot.banking=true end
    end
    local goal=shouldBank and bank or (bot.target and bot.target.Parent and bot.target.Position or bank)
    local elevated=not shouldBank and bot.target and bot.target.Parent and bot.target:GetAttribute("Elevated")
    local dest,failed=Nav.destination(bot,goal,now,elevated==true or bot.pos.Y>4.8 or bot.stuck>.65)
    if failed and elevated then bot.avoid[bot.target]=now+8; bot.target=nil; bot.retarget=0; Nav.reset(bot); return end
    local diff=planar(dest-bot.pos)
    if diff.Magnitude<.35 then return end
    local dir=diff.Unit
    local speed=profile.speed
    -- Faster bots occasionally dash along the same routes as players.
    if now>=bot.nextDash and diff.Magnitude>18 then
        bot.nextDash=now+profile.dash; bot.boostUntil=now+.28
    end
    if (bot.boostUntil or 0)>now then speed=39 end
    local distance=math.min(speed*dt,diff.Magnitude)
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Include; params.FilterDescendantsInstances={mapFolder}; params.RespectCanCollide=true
    -- Avoid walls and steep geometry; ramps are followed by sampling ground height.
    local current=bot.pos
    local bestPos=nil
    local turns=bot.id%2==0 and {0,.65,-.65,1.3,-1.3,2.1,-2.1,math.pi} or {0,-.65,.65,-1.3,1.3,-2.1,2.1,math.pi}
    for _,turn in ipairs(turns) do
        local rotated=CFrame.Angles(0,turn,0):VectorToWorldSpace(dir)
        local candidate=current+rotated*distance
        local hit=workspace:Raycast(candidate+Vector3.new(0,10,0),Vector3.new(0,-24,0),params)
        if hit and math.abs(hit.Position.Y-(current.Y-3))<2.5 and math.abs(candidate.X)<55 and math.abs(candidate.Z)<55 then
            local wall=workspace:Raycast(current,rotated*(distance+.7),params)
            if not wall or wall.Normal.Y>.35 then
                bestPos=Vector3.new(candidate.X,hit.Position.Y+3,candidate.Z); break
            end
        end
    end
    local progress=bestPos and (diff.Magnitude-planar(dest-bestPos).Magnitude) or 0
    if progress<distance*.12 then bot.stuck+=dt else bot.stuck=math.max(0,bot.stuck-dt*2) end
    if bot.stuck>1.8 then
        if bot.target then bot.avoid[bot.target]=now+5; bot.target=nil; bot.retarget=0 end
        Nav.reset(bot); bot.stuck=0
    end
    if not bestPos then bot.retarget=0; return end
    local facing=planar(bestPos-current)
    bot.pos=bestPos
    if facing.Magnitude>.001 then
        local cf=CFrame.lookAt(bestPos,bestPos+facing)
        bot.model:PivotTo(cf); bot.stride+=dt*13
        local stride=math.sin(bot.stride)*.6
        local bob=math.abs(math.sin(bot.stride))*.14
        local lean=(bot.boostUntil or 0)>now and -.24 or -.08
        local torso=cf*CFrame.new(0,bob,0)*CFrame.Angles(lean,0,0)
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
        bot.leftArm.CFrame=torso*CFrame.new(-1.42,.7,0)*CFrame.Angles(-stride*.75,0,0)*CFrame.new(0,-.68,0)
        bot.rightArm.CFrame=torso*CFrame.new(1.42,.7,0)*CFrame.Angles(stride*.75,0,0)*CFrame.new(0,-.68,0)
    end
end
return Bots
