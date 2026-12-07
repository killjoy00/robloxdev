-- Small original illustrated map tiles; readable without remote image assets.
local UI=require(script.Parent.UI)
local V={}
local names={stadium="Neon",sky="Sky",temple="Temple",reactor="Reactor",frost="Frost",harbor="Harbor"}
local shades={stadium=Color3.fromRGB(53,224,255),sky=Color3.fromRGB(125,169,255),temple=Color3.fromRGB(100,237,164),reactor=Color3.fromRGB(255,117,71),frost=Color3.fromRGB(139,225,255),harbor=Color3.fromRGB(255,187,102)}
function V.create(button,id)
    button.Text=""
    local accent=shades[id]
    local icon=UI.new("Frame",button,{Name="Arena illustration",Position=UDim2.fromOffset(4,8),Size=UDim2.fromOffset(26,28),BackgroundColor3=UI.color.dark,BorderSizePixel=0,ClipsDescendants=true})
    UI.round(icon,5)
    local function shape(x,y,w,h,angle,filled)
        local p=UI.new("Frame",icon,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),Rotation=angle or 0,BackgroundColor3=accent,BorderSizePixel=0,BackgroundTransparency=filled==false and 1 or .08})
        UI.round(p,2)
        if filled==false then UI.new("UIStroke",p,{Color=accent,Thickness=1}) end
        return p
    end
    if id=="stadium" then shape(4,6,18,16,0,false); shape(8,9,10,10,0,false); shape(11,3,4,22,0)
    elseif id=="sky" then shape(3,6,9,6,-20); shape(15,16,8,6,-20); shape(10,12,9,4,28)
    elseif id=="temple" then shape(4,7,4,16); shape(18,7,4,16); shape(3,5,20,4); shape(10,11,6,10,0,false)
    elseif id=="reactor" then shape(4,5,6,18); shape(16,5,6,18); shape(9,11,8,5)
    elseif id=="frost" then shape(8,3,10,17,35); shape(3,13,8,10,35); shape(16,13,7,11,-35)
    else shape(4,16,10,7); shape(16,4,4,20); shape(6,4,14,4); shape(7,7,2,7) end
    local name=UI.label(button,"Arena short name",names[id],UDim2.fromOffset(34,3),UDim2.new(1,-37,0,20),12,UI.color.white,true,Enum.TextXAlignment.Left)
    local count=UI.label(button,"Votes","0 votes",UDim2.fromOffset(34,23),UDim2.new(1,-37,0,16),10,UI.color.muted,false,Enum.TextXAlignment.Left)
    return function(votes,selected)
        name.TextColor3=selected and accent or UI.color.white
        count.Text=tostring(votes).." votes"
        button.BackgroundColor3=selected and UI.color.selected or UI.color.button
    end
end
return V
