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
    piece(model,"Body",Vector3.new(2.1,1.8,1.35),color,Vector3.new(0,.1,0))
    piece(model,"Head",Vector3.new(1.65,1.4,1.65),Color3.fromRGB(224,238,255),Vector3.new(0,1.7,0),Enum.PartType.Ball)
    local visor=piece(model,"Visor",Vector3.new(1.25,.36,.25),color,Vector3.new(0,1.72,-.76)); visor.Material=Enum.Material.Neon
    piece(model,"Left arm",Vector3.new(.65,1.55,.7),color,Vector3.new(-1.42,.02,0))
    piece(model,"Right arm",Vector3.new(.65,1.55,.7),color,Vector3.new(1.42,.02,0))
    local left=piece(model,"Left leg",Vector3.new(.75,1.55,.8),color,Vector3.new(-.55,-1.55,0))
    local right=piece(model,"Right leg",Vector3.new(.75,1.55,.8),color,Vector3.new(.55,-1.55,0))
    local gui=Instance.new("BillboardGui"); gui.Size=UDim2.fromOffset(120,28); gui.StudsOffset=Vector3.new(0,3,0); gui.MaxDistance=65; gui.Parent=root
    local t=Instance.new("TextLabel"); t.Size=UDim2.fromScale(1,1); t.BackgroundTransparency=1; t.Text=names[index].." [BOT]"; t.TextColor3=color; t.TextStrokeTransparency=.2; t.Font=Enum.Font.GothamBold; t.TextSize=14; t.Parent=gui
    model.Parent=parent; model:PivotTo(CFrame.new(pos))
    return {id=-index,name=names[index].." [BOT]",model=model,root=root,left=left,right=right,pos=pos,threshold=({8,12,10,7,11,9})[index],speed=({17,21,19,16,20,18})[index],bias=({.8,1.4,1.1,.4,1.6,.6})[index],target=nil,retarget=0,stride=0,nextDash=0}
end
local function planar(v) return Vector3.new(v.X,0,v.Z) end
function Bots.step(bot,score,orbs,bank,remaining,now,dt,mapFolder)
    if not bot.model.Parent then return end
    local toBank=planar(bank-bot.pos).Magnitude
    local shouldBank=score.carry>=bot.threshold or (remaining<=math.max(5,toBank/bot.speed+2) and score.carry>0)
    if shouldBank then bot.target=nil end
    if not shouldBank and (now>=bot.retarget or not bot.target or not bot.target.Parent) then
        bot.retarget=now+.45
        local best,utility=nil,-math.huge
        for _,orb in ipairs(orbs:GetChildren()) do
            local kind=orb:GetAttribute("Kind")
            local value=kind=="purple" and 5 or (kind=="gold" and 3 or 1)
            if not orb:GetAttribute("Elevated") and value+score.carry<=12 then
                local dist=planar(orb.Position-bot.pos).Magnitude
                local u=value*bot.bias*4-dist
                if u>utility then best,utility=orb,u end
            end
        end
        bot.target=best
    end
    local dest=shouldBank and bank or (bot.target and bot.target.Parent and bot.target.Position or bank)
    local diff=planar(dest-bot.pos)
    if diff.Magnitude<.35 then return end
    local dir=diff.Unit
    local speed=bot.speed
    -- Faster bots occasionally dash along the same routes as players.
    if now>=bot.nextDash and diff.Magnitude>18 then
        bot.nextDash=now+4.5; bot.boostUntil=now+.28
    end
    if (bot.boostUntil or 0)>now then speed=39 end
    local distance=math.min(speed*dt,diff.Magnitude)
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Include; params.FilterDescendantsInstances={mapFolder}; params.RespectCanCollide=true
    -- Avoid walls and steep geometry; ramps are followed by sampling ground height.
    local current=bot.pos
    local bestPos=nil
    for _,turn in ipairs({0,.65,-.65,1.3,-1.3}) do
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
    if not bestPos then bot.retarget=0; return end
    local facing=planar(bestPos-current)
    bot.pos=bestPos
    if facing.Magnitude>.001 then
        local cf=CFrame.lookAt(bestPos,bestPos+facing)
        bot.model:PivotTo(cf); bot.stride+=dt*13
        local stride=math.sin(bot.stride)*.6
        bot.left.CFrame=cf*CFrame.new(-.55,-1.55,0)*CFrame.Angles(stride,0,0)
        bot.right.CFrame=cf*CFrame.new(.55,-1.55,0)*CFrame.Angles(-stride,0,0)
    end
end
return Bots
