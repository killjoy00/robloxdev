-- Draws the run card at the top of the results. Facts come from RunCard, and
-- sizes from RunCard.layout, so the card fits a phone held sideways.
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Card=require(shared:WaitForChild("RunCard"))
local Art=require(shared:WaitForChild("ShipArt"))
local Typography=require(shared:WaitForChild("Typography"))
local UX=require(script.Parent:WaitForChild("UX"))
local V={}
local cyan=Color3.fromRGB(100,232,250)
local amber=Color3.fromRGB(255,210,123)
local white=Color3.fromRGB(245,249,255)
local muted=Color3.fromRGB(176,201,221)
local function new(class,parent,props)
    local o=Instance.new(class);for k,v in pairs(props) do o[k]=v end;o.Parent=parent;return o
end
local function place(o,r) o.Position=UDim2.fromOffset(r.x,r.y);o.Size=UDim2.fromOffset(r.w,r.h) end
local function label(parent,r,value,size,color,bold)
    local l=new("TextLabel",parent,{BackgroundTransparency=1,Text=value,TextColor3=color,Font=bold and Enum.Font.SourceSansBold or Enum.Font.SourceSans,TextScaled=false,TextSize=size,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=8})
    place(l,r);return Typography.set(l,size,13)
end
function V.draw(parent,r,width,simulator,paint,decal)
    local data=Card.build(r,simulator);local m=Card.layout(width,#data.weapons)
    local card=new("Frame",parent,{Name="RunCard",Size=UDim2.new(1,0,0,m.h),BackgroundColor3=Color3.fromRGB(13,26,46),BorderSizePixel=0,LayoutOrder=0,ZIndex=7})
    new("UIStroke",card,{Color=cyan,Transparency=.35,Thickness=1})
    local view=new("ViewportFrame",card,{Name="Ship",BackgroundColor3=Color3.fromRGB(8,17,36),BorderSizePixel=0,Ambient=Color3.fromRGB(150,160,185),LightColor=white,LightDirection=Vector3.new(-.4,-1,-.5),ZIndex=8})
    place(view,m.ship)
    local ship=Art.ship(new("WorldModel",view,{}),"player",data.ship,1)
    Art.style(ship,paint);Art.decal(ship,decal)
    local frame,size=ship:GetBoundingBox()
    local reach=math.max(size.X,size.Z)*.5/math.tan(math.rad(15))
    local camera=new("Camera",view,{FieldOfView=30})
    camera.CFrame=CFrame.lookAt(frame.Position+Vector3.new(.45,1,.5).Unit*reach*1.12,frame.Position)
    view.CurrentCamera=camera
    label(card,m.title,data.title,20,white,true)
    for i,stat in ipairs(data.stats) do
        local at=m.stats[i]
        label(card,{x=at.x,y=at.y,w=at.w,h=16},stat[1],14,muted)
        label(card,{x=at.x,y=at.y+15,w=at.w,h=at.h-15},stat[2],24,i==3 and amber or white,true)
    end
    for i,weapon in ipairs(data.weapons) do
        local at=m.weapons[i]
        UX.icon(card,{x=at.x,y=at.y+2,w=26,h=26},weapon.id,amber,8)
        label(card,{x=at.x+32,y=at.y-1,w=at.w-34,h=17},weapon.name,14,white,true)
        label(card,{x=at.x+32,y=at.y+15,w=at.w-34,h=16},weapon.detail,14,muted)
    end
    return card
end
return V
