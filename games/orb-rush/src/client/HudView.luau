-- Owns all screen widgets and vote button connections, not match policy.
local RS=game:GetService("ReplicatedStorage")
local Rules=require(RS.Shared.Rules)
local Arcade=require(RS.Shared.Arcade)
local CareerPanel=require(script.Parent.CareerPanel)
local Presentation=require(script.Parent.Presentation)
local PlayerCamera=require(script.Parent.PlayerCamera)
local CharacterMotion=require(script.Parent.CharacterMotion)
local MiniMap=require(script.Parent.MiniMap)
local View={}
function View.create(player,actionEvent,bots)
local white=Color3.fromRGB(241,249,255)
local muted=Color3.fromRGB(173,194,219)
local cyan=Color3.fromRGB(53,232,255)
local gold=Color3.fromRGB(255,205,70)
local purple=Color3.fromRGB(192,106,255)
local dark=Color3.fromRGB(13,25,45)
local colors={cyan=cyan,gold=gold,purple=purple}
local gui=Instance.new("ScreenGui"); gui.Name="OrbRushHUD"; gui.ResetOnSpawn=false; gui.DisplayOrder=5; gui.Parent=player:WaitForChild("PlayerGui")
local function rounded(p,r)
    local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,r or 10); c.Parent=p
end
local function card(name,pos,size,anchor,parent)
    local f=Instance.new("Frame"); f.Name=name; f.Position=pos; f.Size=size; f.AnchorPoint=anchor or Vector2.zero
    f.BackgroundColor3=dark; f.BackgroundTransparency=.10; f.BorderSizePixel=0; f.Parent=parent or gui
    rounded(f,12)
    local b=Instance.new("UIStroke"); b.Color=cyan; b.Transparency=.65; b.Thickness=1; b.Parent=f
    return f
end
local function label(p,name,text,pos,size,fontSize,color,bold,align)
    local l=Instance.new("TextLabel"); l.Name=name; l.Text=text; l.Position=pos; l.Size=size; l.BackgroundTransparency=1
    l.Font=bold and Enum.Font.GothamBold or Enum.Font.GothamMedium; l.TextColor3=color or white; l.TextSize=fontSize
    l.TextXAlignment=align or Enum.TextXAlignment.Center; l.TextTruncate=Enum.TextTruncate.AtEnd; l.Parent=p
    return l
end
local function button(p,name,text,pos,size,color)
    local b=Instance.new("TextButton"); b.Name=name; b.Text=text; b.Position=pos; b.Size=size; b.BackgroundColor3=color or Color3.fromRGB(37,58,87)
    b.TextColor3=white; b.TextSize=14; b.Font=Enum.Font.GothamBold; b.AutoButtonColor=true; b.BorderSizePixel=0; b.Parent=p
    rounded(b,9); return b
end
local top=card("Match HUD",UDim2.new(.5,0,0,8),UDim2.new(.94,0,0,104),Vector2.new(.5,0))
local topMax=Instance.new("UISizeConstraint"); topMax.MaxSize=Vector2.new(560,104); topMax.Parent=top
local stage=label(top,"Stage","ORB RUSH",UDim2.new(0,10,0,6),UDim2.new(.50,-48,0,24),15,cyan,true,Enum.TextXAlignment.Left)
local timer=label(top,"Timer","--",UDim2.new(.50,-36,0,4),UDim2.new(0,72,0,30),24,white,true)
local timerRule=Instance.new("Frame"); timerRule.Name="Time accent"; timerRule.AnchorPoint=Vector2.new(.5,0); timerRule.Position=UDim2.new(.5,0,0,32); timerRule.Size=UDim2.fromOffset(48,2); timerRule.BackgroundColor3=cyan; timerRule.BorderSizePixel=0; timerRule.Parent=top; rounded(timerRule,1)
local rank=label(top,"Rank","",UDim2.new(.50,38,0,6),UDim2.new(.50,-48,0,24),15,gold,true,Enum.TextXAlignment.Right)
local bank=label(top,"Bank","BANK 0",UDim2.new(0,12,0,34),UDim2.new(.48,-12,0,24),20,gold,true,Enum.TextXAlignment.Left)
local carry=label(top,"Carry","CARRY 0/12",UDim2.new(.5,0,0,34),UDim2.new(.50,-12,0,24),18,white,true,Enum.TextXAlignment.Right)
local meter=Instance.new("Frame"); meter.Name="Carry meter"; meter.Position=UDim2.new(0,12,0,62); meter.Size=UDim2.new(1,-24,0,12); meter.BackgroundColor3=Color3.fromRGB(40,58,84); meter.BorderSizePixel=0; meter.ClipsDescendants=true; meter.Parent=top; rounded(meter,6)
local fill=Instance.new("Frame"); fill.Size=UDim2.fromScale(0,1); fill.BackgroundColor3=cyan; fill.BorderSizePixel=0; fill.Parent=meter; rounded(fill,6)
local meterGlow=Instance.new("UIGradient"); meterGlow.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(120,154,191)),ColorSequenceKeypoint.new(.65,Color3.new(1,1,1)),ColorSequenceKeypoint.new(1,Color3.fromRGB(208,247,255))}); meterGlow.Parent=fill
local carryTicks={}
for i=1,Rules.Capacity-1 do
    local tick=Instance.new("Frame"); tick.Name="Capacity tick"; tick.Position=UDim2.new(i/Rules.Capacity,-1,0,0); tick.Size=UDim2.new(0,2,1,0); tick.BackgroundColor3=dark; tick.BackgroundTransparency=.28; tick.BorderSizePixel=0; tick.ZIndex=3; tick.Parent=meter; table.insert(carryTicks,tick)
end
local hint=label(top,"Hint","Collect glowing orbs • bank at the gold circle",UDim2.new(0,12,0,78),UDim2.new(1,-24,0,20),13,muted,false)
local toast=label(gui,"Feedback","",UDim2.new(.5,0,0,119),UDim2.new(.94,0,0,34),16,gold,true)
toast.AnchorPoint=Vector2.new(.5,0); toast.BackgroundColor3=dark; toast.BackgroundTransparency=.18; toast.TextStrokeTransparency=.65; toast.Visible=false; toast.ZIndex=4; rounded(toast,9)
local toastStroke=Instance.new("UIStroke"); toastStroke.Color=gold; toastStroke.Transparency=.52; toastStroke.Thickness=1; toastStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border; toastStroke.Parent=toast
local lead=card("Standings",UDim2.new(1,-10,0,120),UDim2.fromOffset(198,157),Vector2.new(1,0))
label(lead,"Heading","LEADERS",UDim2.fromOffset(12,8),UDim2.new(1,-24,0,20),14,cyan,true,Enum.TextXAlignment.Left)
local leaderRows={}
for i=1,5 do
    leaderRows[i]=label(lead,"Leader "..i,"",UDim2.fromOffset(12,29+(i-1)*23),UDim2.new(1,-24,0,22),14,white,false,Enum.TextXAlignment.Left)
end
local toggle=button(gui,"Standings toggle","Scores",UDim2.new(1,-10,0,118),UDim2.fromOffset(76,34))
toggle.AnchorPoint=Vector2.new(1,0)
local dash=button(gui,"Dash","DASH",UDim2.new(1,-18,1,-185),UDim2.fromOffset(88,60),Color3.fromRGB(22,114,151))
dash.AnchorPoint=Vector2.new(1,1); dash.TextSize=17
local dashSub=label(dash,"Cooldown","Q / X",UDim2.new(0,0,1,-18),UDim2.new(1,0,0,15),11,muted,false)
local dashCharge=Instance.new("Frame"); dashCharge.Name="Dash charge"; dashCharge.Position=UDim2.new(0,6,1,-5); dashCharge.Size=UDim2.new(1,-12,0,3); dashCharge.BackgroundColor3=cyan; dashCharge.BorderSizePixel=0; dashCharge.Parent=dash; rounded(dashCharge,2)
local mute=button(gui,"Audio toggle","Sound on",UDim2.new(0,10,0,118),UDim2.fromOffset(82,32))
mute.TextSize=12
local vote=card("Lobby vote",UDim2.new(.5,0,0,166),UDim2.new(.94,0,0,116),Vector2.new(.5,0))
local voteMax=Instance.new("UISizeConstraint"); voteMax.MaxSize=Vector2.new(500,116); voteMax.Parent=vote
local voteButtons,modeButtons,voteTabs={},{},{}
local mapNames={stadium="Stadium",sky="Sky Circuit",temple="Lost Temple",reactor="Reactor Core",frost="Frost Station",harbor="Sunset Harbor"}
local mapInfo={stadium="Pulse boost lane",sky="Moving sky shuttle",temple="Timed ruin gate",reactor="Coolant conveyor",frost="Ice glide lane",harbor="Moving cargo shuttle"}
local votePage=1
local function updateVotePage()
    for i,id in ipairs(Rules.Maps) do voteButtons[id].Visible=votePage==math.ceil(i/3) end
    for _,btn in pairs(modeButtons) do btn.Visible=votePage==3 end
    for i,btn in ipairs(voteTabs) do btn.BackgroundColor3=votePage==i and Color3.fromRGB(26,112,132) or Color3.fromRGB(37,58,87) end
end
for i,name in ipairs({"Maps 1–3","Maps 4–6","Mode"}) do
    local btn=button(vote,"Vote tab "..i,name,UDim2.new((i-1)/3,5,0,4),UDim2.new(1/3,-10,0,44))
    btn.TextSize=12; voteTabs[i]=btn
    btn.Activated:Connect(function() votePage=i; updateVotePage() end)
end
for i,id in ipairs(Rules.Maps) do
    local btn=button(vote,id,mapNames[id],UDim2.new(((i-1)%3)/3,5,0,52),UDim2.new(1/3,-10,0,44))
    btn.TextSize=12; btn.TextWrapped=true
    btn.Activated:Connect(function() actionEvent:FireServer("vote",id) end)
    voteButtons[id]=btn
end
for i,id in ipairs(Arcade.ModeOrder) do
    local btn=button(vote,id,Arcade.ModeInfo[id].name,UDim2.new((i-1)/4,3,0,52),UDim2.new(.25,-6,0,44))
    btn.TextSize=11; btn.TextWrapped=true; modeButtons[id]=btn
    btn.Activated:Connect(function() actionEvent:FireServer("mode",id) end)
end
updateVotePage()
local voteSub=label(vote,"Map info","Vote for an arena and mode",UDim2.new(0,8,0,96),UDim2.new(1,-16,0,16),11,muted,false)
local careerToggle=button(gui,"Career toggle","Career",UDim2.new(0,10,0,155),UDim2.fromOffset(82,32))
local queueToggle=button(gui,"Queue toggle","Join next",UDim2.new(1,-112,0,118),UDim2.fromOffset(104,44))
local career=card("Career",UDim2.new(0,10,0,191),UDim2.fromOffset(360,320))
local presentation=Presentation.create(player,gui)
local cameraFX=PlayerCamera.create(player,bots)
local characterMotion=CharacterMotion.start(player)
local minimap=MiniMap.create(gui)
local spectate=button(gui,"Spectate","Watch",UDim2.fromOffset(8,170),UDim2.fromOffset(104,44))
spectate.Visible=false
local careerPanel=CareerPanel.create(career,actionEvent,presentation)
local result=card("Round results",UDim2.new(.5,0,0,162),UDim2.new(.94,0,0,194),Vector2.new(.5,0))
local resultMax=Instance.new("UISizeConstraint"); resultMax.MaxSize=Vector2.new(460,194); resultMax.Parent=result
local winner=label(result,"Winner","ROUND COMPLETE",UDim2.new(0,12,0,10),UDim2.new(1,-24,0,29),18,gold,true)
local podiumRows={}
for i=1,3 do
    podiumRows[i]=label(result,"Place "..i,"",UDim2.fromOffset(15,45+(i-1)*27),UDim2.new(1,-30,0,25),16,white,true)
end
local awards=label(result,"Awards","",UDim2.new(0,10,0,129),UDim2.new(1,-20,0,24),13,cyan,true)
local haulAward=label(result,"Haul award","",UDim2.new(0,10,0,154),UDim2.new(1,-20,0,23),13,muted,false)
local resultPersonal=label(result,"Personal reward","",UDim2.new(0,10,1,-24),UDim2.new(1,-20,0,22),13,gold,true)
local guide=card("Direction",UDim2.new(.5,0,1,-22),UDim2.fromOffset(236,48),Vector2.new(.5,1))
local arrow=label(guide,"Arrow","↑",UDim2.fromOffset(7,2),UDim2.fromOffset(42,44),28,gold,true)
local guideText=label(guide,"Target","BANK",UDim2.fromOffset(52,2),UDim2.new(1,-58,1,-4),14,gold,true,Enum.TextXAlignment.Left)
    return {white=white,muted=muted,cyan=cyan,gold=gold,purple=purple,dark=dark,colors=colors,gui=gui,top=top,topMax=topMax,stage=stage,timer=timer,timerRule=timerRule,rank=rank,bank=bank,carry=carry,meter=meter,fill=fill,carryTicks=carryTicks,hint=hint,toast=toast,toastStroke=toastStroke,lead=lead,leaderRows=leaderRows,toggle=toggle,dash=dash,dashSub=dashSub,dashCharge=dashCharge,mute=mute,vote=vote,voteMax=voteMax,voteButtons=voteButtons,modeButtons=modeButtons,voteTabs=voteTabs,mapNames=mapNames,mapInfo=mapInfo,voteSub=voteSub,careerToggle=careerToggle,queueToggle=queueToggle,career=career,presentation=presentation,cameraFX=cameraFX,characterMotion=characterMotion,minimap=minimap,spectate=spectate,careerPanel=careerPanel,result=result,resultMax=resultMax,winner=winner,podiumRows=podiumRows,awards=awards,haulAward=haulAward,resultPersonal=resultPersonal,guide=guide,arrow=arrow,guideText=guideText,votePage=function() return votePage end}
end
return View
