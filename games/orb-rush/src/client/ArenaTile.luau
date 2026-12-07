-- Original miniature 3D arena illustrations. Compact ballots keep full names
-- readable; larger screens reveal an actual miniature scene, not a tiny icon.
local UI=require(script.Parent.UI)
local V={}
local names={stadium="Neon Stadium",sky="Sky Circuit",temple="Lost Temple",reactor="Reactor Core",frost="Frost Station",harbor="Sunset Harbor"}
local shades={stadium=Color3.fromRGB(53,224,255),sky=Color3.fromRGB(125,169,255),temple=Color3.fromRGB(100,237,164),reactor=Color3.fromRGB(255,117,71),frost=Color3.fromRGB(139,225,255),harbor=Color3.fromRGB(255,187,102)}
local function miniature(view,id,accent)
    local world=UI.new("WorldModel",view,{Name="Illustrated arena"})
    local camera=UI.new("Camera",view,{FieldOfView=34,CFrame=CFrame.lookAt(Vector3.new(17,13,20),Vector3.new(0,1.2,0))}); view.CurrentCamera=camera
    local dark=UI.color.dark:Lerp(accent,.20)
    local metal=Color3.fromRGB(76,92,116)
    local function p(name,x,y,z,w,h,d,color,angle,material,shape)
        return UI.new("Part",world,{Name=name,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,
            CFrame=CFrame.new(x,y,z)*CFrame.Angles(0,angle or 0,0),Size=Vector3.new(w,h,d),Color=color,Material=material or Enum.Material.SmoothPlastic,Shape=shape or Enum.PartType.Block})
    end
    p("Arena deck",0,-.5,0,16,1,13,dark)
    p("Gold bank",0,.10,0,3.8,.2,3.8,UI.color.gold,math.pi/4,Enum.Material.Neon)
    for side=-1,1,2 do p("Track trim",side*7.7,.12,0,.20,.20,12.6,accent,0,Enum.Material.Neon) end
    if id=="stadium" then
        for side=-1,1,2 do
            for i=1,3 do p("Grandstand",side*(5+i*.85),i*.45,-3,1.1,i*.9,5,metal) end
            p("Sprint lane",side*4,.16,0,1.7,.15,7,accent,0,Enum.Material.Neon)
        end
    elseif id=="sky" then
        for side=-1,1,2 do p("Raised deck",side*4.8,2.6,-1,4,.5,5,metal); p("Emitter",side*4.8,1.9,-1,2.6,.25,2.6,accent,0,Enum.Material.Neon) end
        p("Sky shuttle",0,2.7,-1,5.2,.45,2.8,accent)
    elseif id=="temple" then
        for side=-1,1,2 do p("Ruin column",side*4,2.1,-3,1.2,4.2,1.3,Color3.fromRGB(147,137,100)); p("Gold capital",side*4,4.25,-3,1.7,.4,1.8,UI.color.gold) end
        p("Ancient arch",0,4.5,-3,9,.8,1.7,metal); p("Ruin gate",0,1.8,-3,3.1,3.6,.5,accent)
    elseif id=="reactor" then
        for side=-1,1,2 do p("Reactor vessel",side*4,2.2,-2,3,4.4,3,metal); p("Energy core",side*4,2.4,-.4,1.8,2.4,.2,accent,0,Enum.Material.Neon) end
        p("Coolant lane",0,.13,-3,3,.15,4.5,accent,0,Enum.Material.Neon)
    elseif id=="frost" then
        for i=1,5 do local side=i%2==0 and 1 or -1; p("Crystal",side*(2+i*.7),1.2+i*.23,-3+i*.5,1.2,2.4+i*.46,1.2,accent,math.pi/4,Enum.Material.Glass) end
        p("Ice bridge",0,1.3,-3,5.8,.45,2,metal)
    else
        for side=-1,1,2 do p("Cargo container",side*4.6,1,-1,3.3,2,5,accent); p("Crane mast",side*6.2,3,-4,.55,6,.55,metal) end
        p("Crane span",0,5.8,-4,12,.45,.55,metal); p("Cargo shuttle",0,1,-4,3.1,.55,2.6,UI.color.gold)
    end
    for i=1,4 do p("Orb",math.cos(i*1.57)*3.7,.7,math.sin(i*1.57)*3.7,.55,.55,.55,i==3 and UI.color.purple or UI.color.cyan,0,Enum.Material.Neon,Enum.PartType.Ball) end
end
function V.create(button,id)
    button.Text=""
    local accent=shades[id]
    local picture=UI.new("ViewportFrame",button,{Name="Arena miniature",BackgroundColor3=UI.color.dark,BorderSizePixel=0,
        Ambient=Color3.fromRGB(168,185,210),LightColor=UI.color.white,LightDirection=Vector3.new(-1,-1,-1),Visible=false})
    UI.round(picture,6)
    local built=false
    local name=UI.label(button,"Arena name",names[id],UDim2.fromOffset(3,3),UDim2.new(1,-6,0,26),12,UI.color.white,true)
    name.TextWrapped=true; name.TextTruncate=Enum.TextTruncate.None
    local count=UI.label(button,"Votes","0 votes",UDim2.fromOffset(3,29),UDim2.new(1,-6,0,13),10,UI.color.muted,false)
    local self={}
    function self.layout(expanded)
        if expanded and not built then miniature(picture,id,accent); built=true end
        picture.Visible=expanded
        picture.Position=UDim2.fromOffset(4,4); picture.Size=UDim2.new(1,-8,0,60)
        name.Position=UDim2.fromOffset(3,expanded and 66 or 2)
        name.Size=UDim2.new(1,-6,0,expanded and 28 or 26)
        name.TextSize=12
        count.Position=UDim2.fromOffset(3,expanded and 95 or 28)
    end
    function self.update(votes,selected)
        name.TextColor3=selected and accent or UI.color.white
        count.Text=tostring(votes).." votes"
        button.BackgroundColor3=selected and UI.color.selected or UI.color.button
    end
    self.layout(false)
    return self
end
return V
