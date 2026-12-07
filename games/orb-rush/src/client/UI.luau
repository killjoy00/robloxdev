-- Orb Rush UI design tokens and reusable primitives. No gameplay state.
local UI={}
UI.color={
    white=Color3.fromRGB(241,249,255),muted=Color3.fromRGB(173,194,219),
    cyan=Color3.fromRGB(53,232,255),gold=Color3.fromRGB(255,205,70),purple=Color3.fromRGB(192,106,255),
    dark=Color3.fromRGB(13,25,45),panel=Color3.fromRGB(25,43,65),button=Color3.fromRGB(37,58,87),
    selected=Color3.fromRGB(26,112,132),stroke=Color3.fromRGB(94,140,176)
}
UI.mode={solo=UI.color.cyan,teams=Color3.fromRGB(116,226,170),vault=UI.color.gold,haul=UI.color.purple}
UI.radius={card=12,control=9,row=8}
function UI.new(class,parent,props)
    local obj=Instance.new(class)
    for k,v in pairs(props or {}) do obj[k]=v end
    obj.Parent=parent
    return obj
end
function UI.round(obj,r)
    return UI.new("UICorner",obj,{CornerRadius=UDim.new(0,r or UI.radius.control)})
end
function UI.label(parent,name,value,pos,size,fontSize,color,bold,align)
    return UI.new("TextLabel",parent,{Name=name,Text=value,Position=pos,Size=size,BackgroundTransparency=1,
        Font=bold and Enum.Font.GothamBold or Enum.Font.GothamMedium,TextColor3=color or UI.color.white,
        TextSize=fontSize,TextXAlignment=align or Enum.TextXAlignment.Center,TextTruncate=Enum.TextTruncate.AtEnd})
end
function UI.button(parent,name,value,pos,size,color)
    local b=UI.new("TextButton",parent,{Name=name,Text=value,Position=pos,Size=size,BackgroundColor3=color or UI.color.button,
        TextColor3=UI.color.white,TextSize=14,Font=Enum.Font.GothamBold,AutoButtonColor=true,BorderSizePixel=0})
    UI.round(b,UI.radius.control); return b
end
function UI.card(parent,name,pos,size,anchor)
    local f=UI.new("Frame",parent,{Name=name,Position=pos,Size=size,AnchorPoint=anchor or Vector2.zero,
        BackgroundColor3=UI.color.dark,BackgroundTransparency=.10,BorderSizePixel=0})
    UI.round(f,UI.radius.card)
    UI.new("UIStroke",f,{Color=UI.color.cyan,Transparency=.65,Thickness=1})
    return f
end
return UI
