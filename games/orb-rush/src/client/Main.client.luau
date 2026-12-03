local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
local event=RS:WaitForChild("OrbRushState")
local gui=Instance.new("ScreenGui"); gui.Name="OrbRushHUD"; gui.ResetOnSpawn=false; gui.Parent=player:WaitForChild("PlayerGui")
local function card(name,pos,size)
    local f=Instance.new("Frame"); f.Name=name; f.Position=pos; f.Size=size; f.BackgroundColor3=Color3.fromRGB(15,22,42); f.BackgroundTransparency=.15; f.BorderSizePixel=0; f.Parent=gui
    local corner=Instance.new("UICorner"); corner.CornerRadius=UDim.new(0,12); corner.Parent=f
    local border=Instance.new("UIStroke"); border.Color=Color3.fromRGB(84,192,224); border.Transparency=.45; border.Parent=f
    return f
end
local function label(parent,pos,size,content,color,max)
    local l=Instance.new("TextLabel"); l.Position=pos; l.Size=size; l.Text=content; l.BackgroundTransparency=1; l.Font=Enum.Font.GothamBold; l.TextColor3=color; l.TextScaled=true; l.TextWrapped=true; l.Parent=parent
    local limit=Instance.new("UITextSizeConstraint"); limit.MinTextSize=9; limit.MaxTextSize=max; limit.Parent=l
    return l
end
local white=Color3.fromRGB(235,248,255); local cyan=Color3.fromRGB(67,229,255); local gold=Color3.fromRGB(255,207,79)
local top=card("Round",UDim2.fromScale(.20,.018),UDim2.fromScale(.60,.15))
local title=label(top,UDim2.fromScale(.03,.04),UDim2.fromScale(.94,.29),"ORB RUSH",cyan,24)
local score=label(top,UDim2.fromScale(.03,.36),UDim2.fromScale(.94,.29),"BANK 0  •  CARRY 0/12",gold,21)
local tip=label(top,UDim2.fromScale(.03,.69),UDim2.fromScale(.94,.27),"Collect glowing orbs. Bank at the gold center.",white,13)
local rank=card("Ranking",UDim2.fromScale(.70,.185),UDim2.fromScale(.28,.18))
local standings=label(rank,UDim2.fromScale(.04,.05),UDim2.fromScale(.92,.90),"LEADERS",white,14)
standings.TextXAlignment=Enum.TextXAlignment.Left; standings.TextYAlignment=Enum.TextYAlignment.Top
event.OnClientEvent:Connect(function(s)
    title.Text=s.phase.."  /  "..s.seconds.."s"
    score.Text="BANK "..s.bank.."   •   CARRY "..s.carry.."/12"
    tip.Text=s.carry==12 and "CARRY FULL! Return to the gold bank." or s.result
    local rows={"TOP SCORES  •  BEST "..s.best}
    for i,v in ipairs(s.leaders) do table.insert(rows,i..". "..v.name.."  "..v.points) end
    standings.Text=table.concat(rows,"\n")
end)
