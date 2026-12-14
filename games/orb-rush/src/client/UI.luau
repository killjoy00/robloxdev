local ModeRegistry=require(game:GetService("ReplicatedStorage").Shared.ModeRegistry)
-- ORB RUSH // Midnight alloy visual system.
-- Shared typography, edge lighting, semantic color, and structured score rows.
local UI={}
UI.color={
    white=Color3.fromRGB(244,249,255),muted=Color3.fromRGB(190,207,226),
    cyan=Color3.fromRGB(66,230,255),gold=Color3.fromRGB(255,208,84),purple=Color3.fromRGB(198,124,255),
    dark=Color3.fromRGB(10,20,36),panel=Color3.fromRGB(24,39,57),button=Color3.fromRGB(35,55,78),
    selected=Color3.fromRGB(25,105,128),stroke=Color3.fromRGB(96,135,163),
    success=Color3.fromRGB(112,230,175),silver=Color3.fromRGB(202,218,237),bronze=Color3.fromRGB(229,167,111),
}
UI.mode={solo=UI.color.cyan,teams=UI.color.success,vault=UI.color.gold,haul=UI.color.purple,coop=Color3.fromRGB(74,240,195),power=Color3.fromRGB(255,149,91)}
UI.radius={card=10,control=7,row=5}
UI.font={display=Enum.Font.GothamBold,heading=Enum.Font.GothamMedium,body=Enum.Font.Gotham}
function UI.new(class,parent,props)
    local obj=Instance.new(class)
    for k,v in pairs(props or {}) do obj[k]=v end
    obj.Parent=parent
    return obj
end
function UI.round(obj,r)
    return UI.new("UICorner",obj,{CornerRadius=UDim.new(0,r or UI.radius.control)})
end
function UI.edge(obj,color,transparency,thickness)
    return UI.new("UIStroke",obj,{Color=color or UI.color.stroke,Transparency=transparency or .58,Thickness=thickness or 1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
function UI.finish(obj,subtle)
    return UI.new("UIGradient",obj,{Rotation=90,Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,Color3.new(1,1,1)),
        ColorSequenceKeypoint.new(1,subtle and Color3.fromRGB(218,226,242) or Color3.fromRGB(176,197,225))
    })})
end
function UI.label(parent,name,value,pos,size,fontSize,color,bold,align)
    return UI.new("TextLabel",parent,{Name=name,Text=value,Position=pos,Size=size,BackgroundTransparency=1,
        Font=bold and UI.font.heading or UI.font.body,TextColor3=color or UI.color.white,
        TextSize=fontSize,TextXAlignment=align or Enum.TextXAlignment.Center,TextTruncate=Enum.TextTruncate.AtEnd})
end
function UI.button(parent,name,value,pos,size,color)
    local b=UI.new("TextButton",parent,{Name=name,Text=value,Position=pos,Size=size,BackgroundColor3=color or UI.color.button,
        TextColor3=UI.color.white,TextSize=14,Font=UI.font.heading,AutoButtonColor=true,BorderSizePixel=0})
    UI.round(b,UI.radius.control); UI.edge(b,UI.color.stroke,.82); return b
end
function UI.card(parent,name,pos,size,anchor)
    local f=UI.new("Frame",parent,{Name=name,Position=pos,Size=size,AnchorPoint=anchor or Vector2.zero,
        BackgroundColor3=UI.color.dark,BackgroundTransparency=.045,BorderSizePixel=0})
    UI.round(f,UI.radius.card); UI.edge(f,UI.color.stroke,.78)
    return f
end
function UI.scoreRow(parent,name)
    local row=UI.new("Frame",parent,{Name=name,BackgroundColor3=UI.color.panel,BackgroundTransparency=.30,BorderSizePixel=0})
    UI.round(row,UI.radius.row)
    local mark=UI.label(row,"Place","",UDim2.fromOffset(3,0),UDim2.new(0,25,1,0),12,UI.color.muted,true)
    local runner=UI.label(row,"Runner","",UDim2.fromOffset(32,0),UDim2.new(1,-78,1,0),13,UI.color.white,true,Enum.TextXAlignment.Left)
    local score=UI.label(row,"Score","",UDim2.new(1,-44,0,0),UDim2.new(0,40,1,0),14,UI.color.white,true,Enum.TextXAlignment.Right)
    mark.Font=UI.font.display; score.Font=UI.font.display
    return row
end
function UI.resizeScoreRow(row,height,podium,large)
    local scoreW=podium and 77 or 43
    local rankW=podium and 33 or 26
    local mark,runner,score=row.Place,row.Runner,row.Score
    mark.Size=UDim2.new(0,rankW,1,0)
    runner.Position=UDim2.fromOffset(rankW+8,0); runner.Size=UDim2.new(1,-rankW-scoreW-15,1,0)
    score.Position=UDim2.new(1,-scoreW-6,0,0); score.Size=UDim2.new(0,scoreW,1,0)
    mark.TextSize=height<21 and 11 or 14
    runner.TextSize=(height<21 and 11 or (podium and 15 or 13))+(large and height>=23 and 1 or 0)
    score.TextSize=height<21 and 12 or (podium and 16 or 14)
end
function UI.setScoreRow(row,data,userId,mode,podium)
    local rank,name,score=row.Place,row.Runner,row.Score
    if not data then rank.Text=""; name.Text=""; score.Text=""; row.BackgroundTransparency=1; return end
    local own=data.id==userId
    local color=data.team=="cyan" and UI.color.cyan or (data.team=="gold" and UI.color.gold or (own and UI.color.gold or UI.color.white))
    local medal=data.rank==1 and UI.color.gold or (data.rank==2 and UI.color.silver or (data.rank==3 and UI.color.bronze or UI.color.muted))
    rank.Text="#"..data.rank; rank.TextColor3=medal
    name.Text=data.name; name.TextColor3=color
    score.Text=tostring(data.objective)..(podium and ModeRegistry.get(mode).podiumSuffix or "")
    score.TextColor3=color
    row.BackgroundColor3=own and UI.color.selected or UI.color.panel
    row.BackgroundTransparency=own and .12 or (data.rank==1 and .18 or .42)
end
return UI
