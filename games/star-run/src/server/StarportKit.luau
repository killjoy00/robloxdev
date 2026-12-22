-- Shape and sign builders for Starport One. Everything is anchored; only parts
-- marked solid take part in collisions and camera occlusion.
local TextService=game:GetService("TextService")
local Typography=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Typography"))
local K={}
local V,CF,RGB=Vector3.new,CFrame.new,Color3.fromRGB
local Smooth=Enum.SurfaceType.Smooth
K.Neon=Enum.Material.Neon;K.Metal=Enum.Material.Metal;K.Grate=Enum.Material.DiamondPlate;K.Glass=Enum.Material.Glass
K.Palette={ink=RGB(20,26,37),coal=RGB(33,41,55),slate=RGB(58,70,89),steel=RGB(96,111,132),silver=RGB(143,158,176),hull=RGB(160,169,181),
    bronze=RGB(158,113,71),rust=RGB(176,82,52),cream=RGB(232,236,236),lamp=RGB(255,226,184),cool=RGB(196,228,255),
    cyan=RGB(83,218,239),blue=RGB(91,157,219),amber=RGB(255,176,72),mint=RGB(98,229,170),pink=RGB(247,144,201),purple=RGB(178,154,244),red=RGB(255,92,84),leaf=RGB(78,156,104)}
local palette=K.Palette
-- Neon renders paler than its colour value, so saturate it to keep its hue.
local function glow(tint)
    local h,s,v=tint:ToHSV()
    if h>.06 and h<.17 and s>.35 then h-=.03 end -- amber would drift to yellow
    return Color3.fromHSV(h,s>.35 and math.min(1,s*1.28) or s,v*.86)
end
local function finish(o,parent,name,size,pose,tint,material,solid)
    o.Name=name;o.Size=size;o.CFrame=typeof(pose)=="CFrame" and pose or CF(pose)
    o.Color=material==K.Neon and glow(tint) or tint;o.Material=material or Enum.Material.SmoothPlastic
    o.Anchored=true;o.CanCollide=solid==true;o.CanTouch=false;o.CanQuery=solid==true;o.CastShadow=false
    o.TopSurface=Smooth;o.BottomSurface=Smooth;o.Parent=parent
    return o
end
function K.part(parent,name,size,pose,tint,material,solid,shape)
    local o=Instance.new("Part");if shape then o.Shape=shape end
    return finish(o,parent,name,size,pose,tint,material,solid)
end
function K.block(parent,name,sx,sy,sz,x,y,z,tint,material,solid)
    return K.part(parent,name,V(sx,sy,sz),CF(x,y,z),tint,material,solid)
end
function K.ball(parent,name,size,pose,tint,material,solid)
    return K.part(parent,name,V(size,size,size),pose,tint,material,solid,Enum.PartType.Ball)
end
-- The full-height edge of a wedge is at local +Z; the slope falls toward -Z.
function K.wedge(parent,name,size,pose,tint,material,solid)
    return finish(Instance.new("WedgePart"),parent,name,size,pose,tint,material,solid)
end
-- An upright wedge whose tall edge faces the given flat direction.
function K.slope(parent,name,width,height,depth,position,toward,tint,material,solid)
    local z=V(toward.X,0,toward.Z).Unit
    return K.wedge(parent,name,V(width,height,depth),CFrame.fromMatrix(position,Vector3.yAxis:Cross(z),Vector3.yAxis,z),tint,material,solid)
end
-- Box between two points. In the X/Y plane, width runs along Z.
function K.beam(parent,name,a,b,width,height,tint,material,solid)
    local d=b-a;local up=math.abs(d.Unit.Y)>.98 and Vector3.xAxis or Vector3.yAxis
    return K.part(parent,name,V(width,height,d.Magnitude),CFrame.lookAt((a+b)/2,b,up),tint,material,solid)
end
function K.tube(parent,name,a,b,diameter,tint,material,solid)
    local d=b-a;local up=math.abs(d.Unit.Y)>.98 and Vector3.xAxis or Vector3.yAxis
    return K.part(parent,name,V(d.Magnitude,diameter,diameter),CFrame.lookAt((a+b)/2,b,up)*CFrame.Angles(0,math.pi/2,0),tint,material,solid,Enum.PartType.Cylinder)
end
function K.disc(parent,name,diameter,height,pose,tint,material,solid)
    pose=typeof(pose)=="CFrame" and pose or CF(pose)
    return K.part(parent,name,V(height,diameter,diameter),pose*CFrame.Angles(0,0,math.pi/2),tint,material,solid,Enum.PartType.Cylinder)
end
-- Slab with cut corners: width on local X, depth on local Z, height on local Y.
function K.oct(parent,name,pose,width,depth,height,cut,tint,material,solid)
    pose=typeof(pose)=="CFrame" and pose or CF(pose)
    K.part(parent,name,V(width,height,depth-2*cut),pose,tint,material,solid)
    for _,z in ipairs({-1,1}) do
        K.part(parent,name,V(width-2*cut,height,cut),pose*CF(0,0,z*(depth-cut)/2),tint,material,solid)
        for _,x in ipairs({-1,1}) do
            K.wedge(parent,name,V(height,cut,cut),pose*CFrame.fromMatrix(V(x*(width-cut)/2,0,z*(depth-cut)/2),V(0,x*z,0),V(x,0,0),V(0,0,-z)),tint,material,solid)
        end
    end
end
-- Flat ring of straight segments; gap leaves dashes.
function K.ring(parent,name,pose,radius,width,height,count,tint,material,gap,from,to)
    pose=typeof(pose)=="CFrame" and pose or CF(pose)
    from=from or 0;to=to or math.pi*2
    local step=(to-from)/count
    for i=1,count do
        local a=from+(i-.5)*step
        K.part(parent,name,V(width,height,2*radius*math.sin(math.abs(step)/2)*(gap or 1)),pose*CFrame.Angles(0,-a,0)*CF(radius,0,0),tint,material)
    end
end
-- Diagonal warning band on local X, facing local Z.
function K.hazard(parent,pose,length,height)
    K.part(parent,"Warning band",V(length,height,.12),pose,palette.ink)
    local count=math.max(2,math.floor(length/(height*1.5)))
    for i=1,count do
        K.part(parent,"Warning stripe",V(height*.46,height*1.02,.05),pose*CF((i-.5)*length/count-length/2,0,.07)*CFrame.Angles(0,0,-.6),palette.amber)
    end
    for _,s in ipairs({-1,1}) do K.part(parent,"Warning lip",V(length+.2,height*.22,.22),pose*CF(0,s*height*.56,.05),palette.slate,K.Metal) end
end
function K.light(part,tint,brightness,range)
    local l=Instance.new("PointLight");l.Color=tint;l.Brightness=brightness*.65;l.Range=range;l.Shadows=false;l.Parent=part
    return l
end
-- Panes use plain transparent plastic: Glass would hide the see-through
-- rings, haze and trails behind it.
function K.pane(parent,name,sx,sy,sz,x,y,z,clear,solid)
    local o=K.block(parent,name,sx,sy,sz,x,y,z,palette.blue,nil,solid);o.Transparency=clear
    return o
end
function K.lamp(parent,position,tint,brightness,range)
    local o=K.part(parent,"Light source",V(.2,.2,.2),position,tint);o.Transparency=1
    return K.light(o,tint,brightness,range)
end
-- High-density signs: explicit integer text sizes on bounded, fixed canvases.
-- Measure real glyph bounds against the fixed canvas, including live leaderboard updates.
function K.sign(parent,name,sx,sy,x,y,z,title,subtitle,c,face)
    local plate=K.block(parent,name,sx,sy,.24,x,y,z,palette.ink)
    local density=math.min(90,math.floor(1536/math.max(sx,sy)),math.floor(96/(sy*(subtitle~="" and .43 or .68))))
    local w,h=math.floor(sx*density),math.floor(sy*density)
    local g=Instance.new("SurfaceGui");g.Name="CrispSign";g.Face=face or Enum.NormalId.Back;g.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize;g.CanvasSize=Vector2.new(w,h);g.LightInfluence=0;g.MaxDistance=180;g.Parent=plate
    local bg=Instance.new("Frame");bg.Size=UDim2.fromScale(1,1);bg.BackgroundColor3=palette.ink;bg.BorderSizePixel=0;bg.Parent=g
    local bar=Instance.new("Frame");bar.Size=UDim2.new(1,0,0,math.max(3,math.floor(h*.035)));bar.Position=UDim2.fromScale(0,1);bar.AnchorPoint=Vector2.new(0,1);bar.BackgroundColor3=c;bar.BorderSizePixel=0;bar.Parent=bg
    local function line(id,t,top,height,size,col,font,wrap)
        local l=Instance.new("TextLabel");l.Name=id;l.BackgroundTransparency=1;l.Position=UDim2.fromScale(.045,top);l.Size=UDim2.fromScale(.91,height)
        l.Text=t;l.TextColor3=col;l.TextScaled=false;l.TextSize=math.floor(math.clamp(size,14,96));l.TextWrapped=wrap==true;l.TextStrokeTransparency=1
        if not wrap then l.TextTruncate=Enum.TextTruncate.AtEnd end
        l.Font=font;l.TextXAlignment=Enum.TextXAlignment.Center;l.TextYAlignment=Enum.TextYAlignment.Center;l.Parent=bg
        return l
    end
    line("Title",title,.04,subtitle~="" and .54 or .92,h*(subtitle~="" and .43 or .68),c,Enum.Font.SourceSansBold,false)
    local sub=line("Subtitle",subtitle,.60,.34,h*.25,palette.cream,Enum.Font.SourceSans,true)
    if string.sub(name,1,8)=="Ranking_" then
        sub.Position=UDim2.fromScale(.045,.37);sub.Size=UDim2.fromScale(.91,.59);sub.TextSize=math.floor(h*.13);sub.TextYAlignment=Enum.TextYAlignment.Top
        local titleLabel=bg:FindFirstChild("Title");titleLabel.Position=UDim2.fromScale(.045,.02);titleLabel.Size=UDim2.fromScale(.91,.32);titleLabel.TextSize=math.floor(h*.23)
    end
    for _,label in ipairs({bg:FindFirstChild("Title"),sub}) do
        local preferred=label.TextSize
        local width=math.floor(w*label.Size.X.Scale)-6
        local height=math.floor(h*label.Size.Y.Scale)-4
        local function fit()
            label.TextSize=Typography.choose(preferred,math.min(preferred,14),width,height,function(size,available)
                local bounds=TextService:GetTextSize(label.Text,size,label.Font,Vector2.new(label.TextWrapped and available or 100000,100000))
                return bounds.X,bounds.Y
            end)
        end
        fit();label:GetPropertyChangedSignal("Text"):Connect(fit)
    end
    return plate
end
-- Cut-corner housing behind a sign.
function K.bezel(parent,sx,sy,x,y,z,tint,back)
    K.oct(parent,"Sign housing",CF(x,y,z+(back or -1)*.26)*CFrame.Angles(math.pi/2,0,0),sx+1.1,sy+.9,.34,math.min(.9,sy*.3),tint or palette.steel,K.Metal)
end
return K
