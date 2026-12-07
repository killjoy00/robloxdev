-- One on-demand 3D cosmetic preview. No avatar fetches, remotes or animation loop.
-- Locked items can be inspected without equipping or altering profile state.
local Preview={}
local white=Color3.fromRGB(241,249,255)
local cyan=Color3.fromRGB(53,232,255)
local function new(class,parent,props)
    local o=Instance.new(class); for k,v in pairs(props) do o[k]=v end; o.Parent=parent; return o
end
local function button(parent,name,x,w)
    local b=new("TextButton",parent,{Name=name,Text=name,Position=UDim2.new(x,4,1,-48),Size=UDim2.new(w,-8,0,44),BackgroundColor3=Color3.fromRGB(32,76,105),TextColor3=white,Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0,ZIndex=12})
    new("UICorner",b,{CornerRadius=UDim.new(0,8)}); return b
end
function Preview.create(parent)
    local self={angle=math.pi+.55}
    local overlay=new("Frame",parent,{Name="Cosmetic preview",Position=UDim2.fromOffset(4,4),Size=UDim2.new(1,-8,1,-8),BackgroundColor3=Color3.fromRGB(12,25,43),BorderSizePixel=0,ZIndex=10,Visible=false,Active=true,ClipsDescendants=true})
    new("UICorner",overlay,{CornerRadius=UDim.new(0,12)})
    local title=new("TextLabel",overlay,{Name="Preview title",Position=UDim2.fromOffset(7,3),Size=UDim2.new(1,-14,0,27),TextColor3=white,BackgroundTransparency=1,TextSize=16,Font=Enum.Font.GothamBold,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=12})
    local subtitle=new("TextLabel",overlay,{Name="Preview status",Position=UDim2.fromOffset(7,30),Size=UDim2.new(1,-14,0,19),TextColor3=cyan,BackgroundTransparency=1,TextSize=12,Font=Enum.Font.GothamMedium,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=12})
    local viewport=new("ViewportFrame",overlay,{Name="3D model",Position=UDim2.fromOffset(6,50),Size=UDim2.new(1,-12,1,-102),BackgroundColor3=Color3.fromRGB(22,39,60),BorderSizePixel=0,Ambient=Color3.fromRGB(155,178,208),LightColor=white,LightDirection=Vector3.new(-1,-1,-1),ZIndex=11})
    new("UICorner",viewport,{CornerRadius=UDim.new(0,8)})
    local camera=new("Camera",viewport,{FieldOfView=37}); viewport.CurrentCamera=camera
    local world=new("WorldModel",viewport,{Name="Preview world"})
    local function cameraAt()
        local aspect=viewport.AbsoluteSize.X/math.max(1,viewport.AbsoluteSize.Y)
        local distance=aspect>0 and aspect<1 and math.min(19,12/aspect) or 12
        camera.CFrame=CFrame.lookAt(Vector3.new(math.sin(self.angle)*distance,5.0,math.cos(self.angle)*distance),Vector3.new(0,2.5,0))
    end
    button(overlay,"Rotate left",0,1/3).Activated:Connect(function() self.angle-=math.pi/6; cameraAt() end)
    button(overlay,"Rotate right",1/3,1/3).Activated:Connect(function() self.angle+=math.pi/6; cameraAt() end)
    button(overlay,"Close",2/3,1/3).Activated:Connect(function() self:hide() end)
    function self:hide()
        overlay.Visible=false
        world:ClearAllChildren()
    end
    function self:show(slot,item,unlocked,equipped)
        world:ClearAllChildren()
        title.Text=item.name
        subtitle.Text=equipped and "EQUIPPED • preview" or (unlocked and "UNLOCKED • preview" or "LOCKED • preview only")
        self.angle=math.pi+.55
        local color=item.rgb and Color3.fromRGB(table.unpack(item.rgb)) or Color3.fromRGB(255,205,70)
        local model=new("Model",world,{Name="Orb Rush mannequin"})
        local function part(name,size,cf,c,shape,mat)
            return new("Part",model,{Name=name,Size=size,CFrame=cf,Color=c,Shape=shape or Enum.PartType.Block,Material=mat or Enum.Material.SmoothPlastic,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false})
        end
        local body=Color3.fromRGB(52,84,115)
        part("Pedestal",Vector3.new(.25,6.2,6.2),CFrame.new(0,.12,0)*CFrame.Angles(0,0,math.pi/2),body,Enum.PartType.Cylinder,Enum.Material.Metal)
        part("Suit",Vector3.new(1.5,1.55,.82),CFrame.new(0,2.65,0),body)
        part("Helmet",Vector3.new(1.12,1.12,1.12),CFrame.new(0,4.05,0),white,Enum.PartType.Ball)
        part("Visor",Vector3.new(.82,.31,.18),CFrame.new(0,4.1,-.54),cyan,nil,Enum.Material.Neon)
        for side=-1,1,2 do
            part("Boot",Vector3.new(.70,.45,1.0),CFrame.new(side*.42,.63,-.10),body)
            part("Leg",Vector3.new(.55,1.30,.58),CFrame.new(side*.42,1.45,0),white)
            part("Arm",Vector3.new(.48,1.48,.48),CFrame.new(side*1.03,2.66,0)*CFrame.Angles(0,0,side*.16),body)
        end
        part("Chest energy",Vector3.new(.54,.54,.14),CFrame.new(0,2.75,-.46),color,Enum.PartType.Ball,Enum.Material.Neon)
        if slot=="trail" then
            for i=1,9 do
                local a=i*math.pi*2/9
                local pos=item.style=="comet" and Vector3.new(math.sin(a)*.7,1.4+i*.14,.65+i*.30) or Vector3.new(math.cos(a)*2.25,2.15+math.sin(a*2)*.4,math.sin(a)*2.25)
                local size=.25+(9-i)*.035
                part("Trail sample",Vector3.new(size,size,size),CFrame.new(pos),item.style=="prism" and Color3.fromHSV(i/9,.7,1) or color,Enum.PartType.Ball,Enum.Material.Neon)
            end
        elseif slot=="aura" and item.id~="none" then
            for i=1,10 do
                local a=i*math.pi*2/10
                local h=item.style=="halo" and 4.65 or (2.2+math.sin(a*2)*.8)
                part("Aura sample",Vector3.new(.23,.23,.23),CFrame.new(math.cos(a)*1.7,h,math.sin(a)*1.7),item.style=="spectrum" and Color3.fromHSV(i/10,.7,1) or color,Enum.PartType.Ball,Enum.Material.Neon)
            end
        elseif slot=="celebration" then
            for i=1,14 do
                local a=i*math.pi*2/14
                local r=item.id=="rings" and 2.4 or (1.5+i%3*.65)
                part("Victory sample",Vector3.new(.22,.5,.22),CFrame.new(math.cos(a)*r,1.5+i%4*.78,math.sin(a)*r)*CFrame.Angles(a,0,a),item.id=="prism" and Color3.fromHSV(i/14,.65,1) or (i%2==0 and color or cyan),nil,Enum.Material.Neon)
            end
        elseif slot=="title" then
            subtitle.Text=(equipped and "EQUIPPED" or (unlocked and "UNLOCKED" or "LOCKED")).." • title above your runner"
        end
        cameraAt(); overlay.Visible=true
    end
    viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if overlay.Visible then cameraAt() end end)
    parent:GetPropertyChangedSignal("Visible"):Connect(function() if not parent.Visible then self:hide() end end)
    return self
end
return Preview
