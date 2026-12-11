-- A local 3D instructional runner demonstrates each actual training action.
-- Never participates in scoring, movement validation or player input.
local D=require(game:GetService("ReplicatedStorage").Shared.TutorialDemo)
local Demo={}
local cyan=Color3.fromRGB(53,232,255)
local gold=Color3.fromRGB(255,205,70)
local violet=Color3.fromRGB(192,106,255)
function Demo.create(parent)
    local model=Instance.new("Model"); model.Name="Local training demonstration"
    local function part(name,size,color,shape)
        local p=Instance.new("Part"); p.Name=name; p.Size=size; p.Color=color; p.Shape=shape or Enum.PartType.Block
        p.Material=Enum.Material.Neon; p.Transparency=.28; p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false; p.Parent=model
        return p
    end
    local torso=part("Hologram torso",Vector3.new(1.1,1.15,.62),cyan)
    local head=part("Hologram helmet",Vector3.new(.82,.82,.82),cyan,Enum.PartType.Ball)
    local arms={part("Arm",Vector3.new(.30,.96,.30),cyan),part("Arm",Vector3.new(.30,.96,.30),cyan)}
    local legs={part("Leg",Vector3.new(.36,1.05,.36),cyan),part("Leg",Vector3.new(.36,1.05,.36),cyan)}
    local orb=part("Example orb",Vector3.new(.68,.68,.68),gold,Enum.PartType.Ball)
    local trail={}
    for i=1,3 do trail[i]=part("Dash afterimage",Vector3.new(.9,.12,.65),violet) end
    local label=Instance.new("BillboardGui"); label.Name="Example label"; label.Size=UDim2.fromOffset(138,26); label.StudsOffset=Vector3.new(0,1.3,0); label.MaxDistance=42; label.Parent=head
    local text=Instance.new("TextLabel"); text.Size=UDim2.fromScale(1,1); text.BackgroundTransparency=1; text.TextColor3=cyan; text.TextStrokeTransparency=.20; text.TextSize=13; text.Font=Enum.Font.GothamBold; text.Parent=label
    local self={}
    function self.hide() model.Parent=nil end
    function self.update(step,state,root,t,motion)
        if not state.practiceOrb or not state.practiceBank or not state.practiceBoost or not root then self.hide(); return end
        local target=step==0 and state.practiceOrb or (step==1 and state.practiceBoost or state.practiceBank)
        if (root.Position-target).Magnitude>50 then self.hide(); return end
        -- Offset the example to one side of the real pickup/bank path.
        local finish=Vector3.new(target.X,1.9,target.Z+5)
        local start=finish-Vector3.new(step==1 and 8 or 4.5,0,0)
        local sample=D.sample(step,t,motion)
        local pos=start:Lerp(finish,sample.progress)
        local cf=CFrame.lookAt(pos,pos+Vector3.new(1,0,0))*CFrame.Angles(-sample.lean,0,0)
        local color=step==0 and cyan or (step==2 and gold or violet)
        local stride=math.sin(sample.stride)*.55
        torso.CFrame=cf; head.CFrame=cf*CFrame.new(0,.98,0)
        for i=1,2 do
            local side=i==1 and -1 or 1
            arms[i].CFrame=cf*CFrame.new(side*.75,.35,0)*CFrame.Angles(side*stride,0,0)*CFrame.new(0,-.38,0)
            legs[i].CFrame=cf*CFrame.new(side*.31,-.55,0)*CFrame.Angles(-side*stride,0,0)*CFrame.new(0,-.42,0)
            arms[i].Color=color; legs[i].Color=color
        end
        torso.Color=color; head.Color=color
        text.Text=step==0 and "EXAMPLE: COLLECT" or (step==1 and "EXAMPLE: SPEED PAD" or "EXAMPLE: BANK")
        text.TextColor3=color
        if step==0 then
            orb.Transparency=.18; orb.Position=sample.carry and pos+Vector3.new(0,1.5,0) or finish+Vector3.new(0,.6,0)
        elseif step==2 then
            orb.Transparency=sample.transfer>=1 and 1 or .18
            orb.Position=sample.carry and pos+Vector3.new(0,1.4,0) or (finish+Vector3.new(0,1.4,0)):Lerp(target+Vector3.new(0,.7,0),sample.transfer)
        else orb.Transparency=.18; orb.Position=pos+Vector3.new(0,1.4,0) end
        for i,p in ipairs(trail) do
            p.Transparency=step==1 and motion and sample.progress>0 and sample.progress<1 and (.32+i*.16) or 1
            p.CFrame=cf*CFrame.new(0,-1.2,i*1.15)
        end
        model.Parent=parent
    end
    return self
end
return Demo
