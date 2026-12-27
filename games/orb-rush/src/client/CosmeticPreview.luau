-- One on-demand 3D cosmetic preview. No avatar fetches or remotes.
-- Locked items can be inspected without equipping or altering profile state.
-- Celebrations replay the real podium effect on a loop while the mannequin cheers.
local Preview={}
local UI=require(script.Parent.UI)
local Run=game:GetService("RunService")
local Celebration=require(game:GetService("ReplicatedStorage").Shared.CelebrationPreview)
local white,cyan=UI.color.white,UI.color.cyan
local new=UI.new
local function button(parent,name,x,w)
    local b=new("TextButton",parent,{Name=name,Text=name,Position=UDim2.new(x,4,1,-48),Size=UDim2.new(w,-8,0,44),BackgroundColor3=Color3.fromRGB(32,76,105),TextColor3=white,Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0,ZIndex=12})
    new("UICorner",b,{CornerRadius=UDim.new(0,8)}); return b
end
function Preview.create(parent)
    local self={angle=math.pi+.55,motion=true,animated={},slot=nil,celebration=nil}
    local overlay=new("Frame",parent,{Name="Cosmetic preview",Position=UDim2.fromOffset(4,4),Size=UDim2.new(1,-8,1,-8),BackgroundColor3=Color3.fromRGB(12,25,43),BorderSizePixel=0,ZIndex=10,Visible=false,Active=true,ClipsDescendants=true})
    new("UICorner",overlay,{CornerRadius=UDim.new(0,12)}); UI.edge(overlay,UI.color.cyan,.35)
    local title=new("TextLabel",overlay,{Name="Preview title",Position=UDim2.fromOffset(7,3),Size=UDim2.new(1,-14,0,27),TextColor3=white,BackgroundTransparency=1,TextSize=16,Font=Enum.Font.GothamBold,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=12})
    local subtitle=new("TextLabel",overlay,{Name="Preview status",Position=UDim2.fromOffset(7,30),Size=UDim2.new(1,-14,0,36),TextWrapped=true,TextColor3=cyan,BackgroundTransparency=1,TextSize=12,Font=Enum.Font.GothamMedium,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=12})
    local viewport=new("ViewportFrame",overlay,{Name="3D model",Position=UDim2.fromOffset(6,68),Size=UDim2.new(1,-12,1,-120),BackgroundColor3=Color3.fromRGB(22,39,60),BorderSizePixel=0,Ambient=Color3.fromRGB(155,178,208),LightColor=white,LightDirection=Vector3.new(-1,-1,-1),ZIndex=11})
    new("UICorner",viewport,{CornerRadius=UDim.new(0,8)})
    local camera=new("Camera",viewport,{FieldOfView=37}); viewport.CurrentCamera=camera
    local world=new("WorldModel",viewport,{Name="Preview world"})
    local function cameraAt()
        local aspect=viewport.AbsoluteSize.X/math.max(1,viewport.AbsoluteSize.Y)
        local distance=aspect>0 and aspect<1 and math.min(19,12/aspect) or 12
        camera.CFrame=CFrame.lookAt(Vector3.new(math.sin(self.angle)*distance,5.0,math.cos(self.angle)*distance),Vector3.new(0,2.5,0))
    end
    button(overlay,"Rotate left",0,.22).Activated:Connect(function() self.angle-=math.pi/6; cameraAt() end)
    button(overlay,"Rotate right",.22,.22).Activated:Connect(function() self.angle+=math.pi/6; cameraAt() end)
    local cta=button(overlay,"Action",.44,.36); cta.Visible=false
    cta.Activated:Connect(function() if self.action and cta.Active then self.action() end end)
    button(overlay,"Close",.80,.20).Activated:Connect(function() self:hide() end)
    function self:hide()
        overlay.Visible=false
        table.clear(self.animated); self.slot=nil; self.celebration=nil; self.action=nil; cta.Visible=false
        world:ClearAllChildren()
    end
    function self:show(slot,item,unlocked,equipped,details,actionText,onAction)
        world:ClearAllChildren(); table.clear(self.animated); self.slot=slot; self.celebration=nil
        title.Text=item.name
        subtitle.Text=equipped and "EQUIPPED • preview" or (unlocked and "UNLOCKED • preview" or "LOCKED • preview only")
        if details then subtitle.Text=details end
        self.action=onAction; cta.Visible=actionText~=nil; cta.Text=actionText or ""; cta.Active=onAction~=nil; cta.AutoButtonColor=cta.Active; cta.BackgroundColor3=cta.Active and UI.color.selected or UI.color.panel
        self.angle=math.pi+.55
        local color=item.rgb and Color3.fromRGB(table.unpack(item.rgb)) or Color3.fromRGB(255,205,70)
        local model=new("Model",world,{Name="Orb Rush mannequin"})
        local function part(name,size,cf,c,shape,mat)
            return new("Part",model,{Name=name,Size=size,CFrame=cf,Color=c,Shape=shape or Enum.PartType.Block,Material=mat or Enum.Material.SmoothPlastic,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false})
        end
        local body=slot=="outfit" and Color3.fromRGB(28,38,53):Lerp(color,.24) or Color3.fromRGB(52,84,115)
        local alloy=slot=="outfit" and color or Color3.fromRGB(145,166,190)
        part("Pedestal",Vector3.new(.25,6.2,6.2),CFrame.new(0,.12,0)*CFrame.Angles(0,0,math.pi/2),body,Enum.PartType.Cylinder,Enum.Material.Metal)
        part("Suit",Vector3.new(1.45,1.46,.90),CFrame.new(0,2.65,0),body,nil,Enum.Material.Metal)
        part("Chest armor",Vector3.new(1.24,.72,.25),CFrame.new(0,2.85,-.49),alloy,nil,Enum.Material.Metal)
        part("Waist belt",Vector3.new(1.29,.22,.98),CFrame.new(0,1.98,0),color,nil,Enum.Material.Neon)
        part("Helmet",Vector3.new(1.12,1.12,1.12),CFrame.new(0,4.05,0),white,Enum.PartType.Ball)
        part("Visor",Vector3.new(.82,.31,.18),CFrame.new(0,4.1,-.54),slot=="outfit" and color or cyan,nil,Enum.Material.Neon)
        for side=-1,1,2 do
            part("Boot",Vector3.new(.68,.42,1.03),CFrame.new(side*.43,.40,-.10),body,nil,Enum.Material.Metal)
            part("Thigh",Vector3.new(.56,.66,.62),CFrame.new(side*.43,1.62,0),alloy,nil,Enum.Material.Metal)
            part("Knee",Vector3.new(.42,.42,.42),CFrame.new(side*.43,1.25,0),body,Enum.PartType.Ball)
            part("Shin",Vector3.new(.55,.70,.66),CFrame.new(side*.43,.88,0),alloy,nil,Enum.Material.Metal)
            part("Shoulder",Vector3.new(.66,.50,.65),CFrame.new(side*.94,3.17,0),alloy,Enum.PartType.Ball,Enum.Material.Metal)
            local arm=CFrame.new(side*.99,2.96,0)*CFrame.Angles(0,0,side*.16)
            part("Upper arm",Vector3.new(.42,.59,.50),arm*CFrame.new(0,-.30,0),body,nil,Enum.Material.Metal)
            part("Elbow",Vector3.new(.33,.33,.33),arm*CFrame.new(0,-.65,0),body,Enum.PartType.Ball)
            part("Gauntlet",Vector3.new(.47,.62,.52),arm*CFrame.new(0,-.97,0),alloy,nil,Enum.Material.Metal)
        end
        part("Chest energy",Vector3.new(.54,.54,.14),CFrame.new(0,2.75,-.46),color,Enum.PartType.Ball,Enum.Material.Neon)
        if slot=="trail" then
            for i=1,9 do
                local a=i*math.pi*2/9
                local pos=item.style=="comet" and Vector3.new(math.sin(a)*.7,1.4+i*.14,.65+i*.30) or Vector3.new(math.cos(a)*2.25,2.15+math.sin(a*2)*.4,math.sin(a)*2.25)
                local size=.25+(9-i)*.035
                part("Trail sample",Vector3.new(size,size,size),CFrame.new(pos),item.style=="prism" and Color3.fromHSV(i/9,.7,1) or item.rgb2 and i%2==0 and Color3.fromRGB(table.unpack(item.rgb2)) or color,Enum.PartType.Ball,Enum.Material.Neon)
            end
        elseif slot=="aura" and item.id~="none" then
            for i=1,10 do
                local a=i*math.pi*2/10
                local h=item.style=="halo" and 4.65 or (2.2+math.sin(a*2)*.8)
                part("Aura sample",Vector3.new(.23,.23,.23),CFrame.new(math.cos(a)*1.7,h,math.sin(a)*1.7),item.style=="spectrum" and Color3.fromHSV(i/10,.7,1) or color,Enum.PartType.Ball,Enum.Material.Neon)
            end
        elseif slot=="deposit" then
            for i=1,12 do
                local a=i*math.pi/6
                local radius=item.id=="shockwave" and 2.7 or (1.4+i%3*.42)
                local y=item.id=="firework" and (1.2+i%4*.6) or (item.id=="crown" and (i%2==0 and 1.5 or .6) or .38)
                local tint=item.id=="prism" and Color3.fromHSV(i/12,.7,1) or color
                part("Victory sample",Vector3.new(.24,.16,.65),CFrame.new(math.cos(a)*radius,y,math.sin(a)*radius)*CFrame.Angles(0,-a,0),tint,nil,Enum.Material.Neon)
            end
        elseif slot=="celebration" then
            -- Part pools for the replayed effect, and the arm parts that cheer.
            local c={events=Celebration.events(item.id),balls={},rings={},arms={},startedAt=os.clock()}
            for _=1,Celebration.Balls do
                table.insert(c.balls,part("Celebration spark",Vector3.new(.2,.2,.2),CFrame.new(0,-50,0),color,Enum.PartType.Ball,Enum.Material.Neon))
            end
            for _=1,Celebration.Rings do
                table.insert(c.rings,part("Celebration ring",Vector3.new(.06,1,1),CFrame.new(0,-50,0),color,Enum.PartType.Cylinder,Enum.Material.Neon))
            end
            for _,p in ipairs(model:GetChildren()) do
                if p.Name=="Upper arm" or p.Name=="Elbow" or p.Name=="Gauntlet" then
                    local side=p.Position.X<0 and -1 or 1
                    table.insert(c.arms,{part=p,base=p.CFrame,side=side,pivot=CFrame.new(side*.99,2.96,0)})
                end
            end
            self.celebration=c
        elseif slot=="title" and not details then
            subtitle.Text=(equipped and "EQUIPPED" or (unlocked and "UNLOCKED" or "LOCKED")).." • title above your runner"
        end
        for _,p in ipairs(model:GetChildren()) do
            if p:IsA("BasePart") and (p.Name=="Trail sample" or p.Name=="Aura sample" or p.Name=="Victory sample") then
                table.insert(self.animated,{part=p,base=p.CFrame,size=p.Size})
            end
        end
        cameraAt(); overlay.Visible=true
    end
    function self:setMotion(value) self.motion=value==true end
    local function celebrate(c)
        -- Still frame (reduced motion): mid-effect with the arms up.
        local t=self.motion and (os.clock()-c.startedAt)%Celebration.Period or .55
        local balls,rings=0,0
        for _,s in ipairs(Celebration.sample(c.events,t)) do
            local pos=Vector3.new(s.pos[1],s.pos[2],s.pos[3])
            local p
            if s.kind=="ring" then
                rings+=1; p=c.rings[rings]
                if p then p.Size=Vector3.new(.06,s.size,s.size); p.CFrame=CFrame.new(pos)*CFrame.Angles(0,0,math.pi/2) end
            else
                balls+=1; p=c.balls[balls]
                if p then p.Size=Vector3.new(s.size,s.size,s.size); p.CFrame=CFrame.new(pos) end
            end
            if p then p.Color=Color3.fromRGB(s.rgb[1],s.rgb[2],s.rgb[3]); p.Transparency=s.transparency end
        end
        for i=balls+1,#c.balls do c.balls[i].Transparency=1 end
        for i=rings+1,#c.rings do c.rings[i].Transparency=1 end
        -- Arms swing forward and up overhead (front is -Z), slightly out to the sides.
        local w=Celebration.lift(t)
        for _,arm in ipairs(c.arms) do
            arm.part.CFrame=arm.pivot*CFrame.Angles(2.6*w,0,arm.side*.3*w)*arm.pivot:Inverse()*arm.base
        end
    end
    local connection=Run.Heartbeat:Connect(function()
        if not overlay.Visible then return end
        if self.celebration then celebrate(self.celebration) end
        local t=self.motion and os.clock() or 0
        for i,e in ipairs(self.animated) do
            if e.part.Parent then
                local a=self.slot=="celebration" and t*1.4 or t*.85
                e.part.CFrame=CFrame.Angles(0,a,0)*e.base
                e.part.Size=e.size*(self.motion and (.90+.16*math.sin(t*4+i*.7)) or 1)
            end
        end
    end)
    overlay.Destroying:Connect(function() connection:Disconnect() end)
    viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if overlay.Visible then cameraAt() end end)
    parent:GetPropertyChangedSignal("Visible"):Connect(function() if not parent.Visible then self:hide() end end)
    return self
end
return Preview
