local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Http=game:GetService("HttpService")
local R=require(RS:WaitForChild("Shared"):WaitForChild("Rules"))
local player=Players.LocalPlayer
local state=RS:WaitForChild("EZTriviaState")
local colors={Color3.fromRGB(55,135,255),Color3.fromRGB(230,75,147),Color3.fromRGB(29,190,160),Color3.fromRGB(255,165,62)}
local dark=Color3.fromRGB(22,25,47)
local muted=Color3.fromRGB(197,204,238)
local green=Color3.fromRGB(89,255,132)
local gui=Instance.new("ScreenGui")
gui.Name="TriviaShowdown";gui.ResetOnSpawn=false;gui.IgnoreGuiInset=false;gui.Parent=player:WaitForChild("PlayerGui")
local function round(p,r)
    local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r);c.Parent=p
end
local function frame(p,name,pos,size,color)
    local f=Instance.new("Frame");f.Name=name;f.Position=pos;f.Size=size
    f.BackgroundColor3=color;f.BorderSizePixel=0;f.Parent=p;round(f,12);return f
end
local function text(p,name,pos,size,content,color,font,maxSize)
    local l=Instance.new("TextLabel")
    l.Name=name;l.Position=pos;l.Size=size;l.BackgroundTransparency=1
    l.Text=content;l.TextColor3=color;l.TextScaled=true;l.TextWrapped=true
    l.Font=font or Enum.Font.GothamBold;l.Parent=p
    local c=Instance.new("UITextSizeConstraint");c.MinTextSize=10;c.MaxTextSize=maxSize or 28;c.Parent=l
    return l
end
local panel=frame(gui,"Main",UDim2.fromScale(.05,.015),UDim2.fromScale(.9,.43),dark)
panel.BackgroundTransparency=.08
local limit=Instance.new("UISizeConstraint");limit.MaxSize=Vector2.new(920,400);limit.Parent=panel
panel.AnchorPoint=Vector2.new(.5,0);panel.Position=UDim2.fromScale(.5,.015)
local header=text(panel,"Header",UDim2.fromScale(.04,.025),UDim2.fromScale(.69,.11),"EZ TRIVIA  /  SHOWDOWN",Color3.fromRGB(255,225,120),Enum.Font.GothamBlack,22)
header.TextXAlignment=Enum.TextXAlignment.Left
local timer=text(panel,"Timer",UDim2.fromScale(.74,.025),UDim2.fromScale(.22,.11),"",Color3.new(1,1,1),Enum.Font.GothamBlack,28)
local track=frame(panel,"TimerTrack",UDim2.fromScale(.04,.145),UDim2.fromScale(.92,.015),Color3.fromRGB(54,58,95))
local bar=frame(track,"TimeLeft",UDim2.fromScale(0,0),UDim2.fromScale(1,1),Color3.fromRGB(255,220,110))
local prompt=text(panel,"Question",UDim2.fromScale(.04,.18),UDim2.fromScale(.92,.29),"Welcome to EZ Trivia!",Color3.new(1,1,1),Enum.Font.GothamBold,32)
local cards={}
local optionLabels={}
local outlines={}
for i=1,4 do
    local x=i%2==1 and .04 or .51
    local y=i<=2 and .49 or .72
    local card=frame(panel,"Answer"..i,UDim2.fromScale(x,y),UDim2.fromScale(.45,.20),colors[i])
    cards[i]=card
    local badge=text(card,"Letter",UDim2.fromScale(.03,.08),UDim2.fromScale(.16,.84),R.Letters[i],Color3.new(1,1,1),Enum.Font.GothamBlack,25)
    optionLabels[i]=text(card,"Option",UDim2.fromScale(.2,.08),UDim2.fromScale(.76,.84),"",Color3.new(1,1,1),Enum.Font.GothamBold,24)
    local stroke=Instance.new("UIStroke");stroke.Color=Color3.new(1,1,1);stroke.Thickness=4;stroke.Enabled=false;stroke.Parent=card
    outlines[i]=stroke
end
local info=text(panel,"Info",UDim2.fromScale(.05,.49),UDim2.fromScale(.9,.46),"Walk onto a colored answer zone before time runs out.",muted,Enum.Font.GothamMedium,25)
local bottom=frame(gui,"Status",UDim2.fromScale(.5,.47),UDim2.fromScale(.72,.075),dark)
bottom.AnchorPoint=Vector2.new(.5,0);bottom.BackgroundTransparency=.12
local status=text(bottom,"StatusText",UDim2.fromScale(.02,.05),UDim2.fromScale(.96,.9),"Get ready!",Color3.new(1,1,1),Enum.Font.GothamBold,20)
local score=frame(gui,"Score",UDim2.fromScale(.5,.88),UDim2.fromScale(.48,.07),dark)
score.AnchorPoint=Vector2.new(.5,0)
local scoreLabel=text(score,"ScoreText",UDim2.fromScale(.025,.05),UDim2.fromScale(.95,.9),"0 PTS",Color3.new(1,1,1),Enum.Font.GothamBold,18)
local data={phase="waiting"}
local phaseStart=0
local phaseLength=1
local prevKey=""
local currentZone=nil

local function own()
    for _,row in ipairs(data.standings or {}) do if row.id==player.UserId then return row end end
    return {points=0,correct=0,streak=0,attempts=0}
end
local function updateScore()
    local s=own()
    local best=player:GetAttribute("TriviaBest")
    scoreLabel.Text=string.format("%d PTS  •  %d correct%s",s.points,s.correct,best and ("  •  Best "..best) or "")
end
local function read()
    local ok,new=pcall(function() return Http:JSONDecode(state.Value) end)
    if not ok or type(new)~="table" or not new.phase then return end
    data=new
    local key=tostring(data.matchId)..":"..data.phase..":"..tostring(data.number)
    if key~=prevKey then phaseStart=workspace:GetServerTimeNow();phaseLength=math.max(1,(data.deadline or phaseStart)-phaseStart);prevKey=key end
    local q=data.question
    local showCards=data.phase=="question"
    for i,card in ipairs(cards) do
        card.Visible=showCards
        card.BackgroundColor3=colors[i]
        outlines[i].Enabled=false
        if q then optionLabels[i].Text=q.answers[i] end
    end
    info.Visible=not showCards
    header.Text="EZ TRIVIA  /  SHOWDOWN"
    prompt.TextColor3=Color3.new(1,1,1)
    status.TextColor3=Color3.new(1,1,1)
    if data.phase=="question" and q then
        header.Text=string.format("%02d / %02d  •  %s  •  %s",data.number,data.total,q.category,string.upper(q.tier))
        prompt.Text=q.prompt
        status.Text="Walk onto the answer you choose"
    elseif data.phase=="reveal" and q then
        header.Text=string.format("ANSWER  %02d / %02d  •  %s",data.number,data.total,q.category)
        prompt.Text=R.Letters[q.correct].."  •  "..q.answers[q.correct]
        prompt.TextColor3=green
        info.Text=q.explanation
        local result=(data.results or {})[tostring(player.UserId)]
        if result and result.earned>0 then
            status.Text="CORRECT!  +"..result.earned.." pts";status.TextColor3=green
        elseif result then
            status.Text=result.selection==0 and "No answer locked" or "Not this time — next question!"
        else status.Text="Join the next question" end
    elseif data.phase=="results" then
        local names={}
        for _,id in ipairs(data.winners or {}) do
            for _,row in ipairs(data.standings or {}) do if row.id==id then table.insert(names,row.name) end end
        end
        header.Text="EZ TRIVIA  /  FINAL RESULTS"
        prompt.Text=#names>0 and ("Winner: "..table.concat(names,", ")) or "Round complete!"
        local lines={}
        for i,row in ipairs(data.standings or {}) do
            if i>5 then break end
            table.insert(lines,string.format("%d. %s   %d pts   (%d/%d)",i,row.name,row.points,row.correct,row.attempts))
        end
        info.Text=table.concat(lines,"\n")
        status.Text=own().attempts==R.Rounds and "Next match soon • "..(player:GetAttribute("TriviaSave") or "") or "Next match soon • full rounds save your best"
    else
        prompt.Text="Welcome to EZ Trivia!"
        info.Text="10 questions • 10 different categories\nRun onto A, B, C or D before time runs out.\nCorrect answers build your scoring streak!"
        status.Text="Next match starting soon"
    end
    updateScore()
end
state:GetPropertyChangedSignal("Value"):Connect(read)
player:GetAttributeChangedSignal("TriviaBest"):Connect(updateScore)
player:GetAttributeChangedSignal("TriviaSave"):Connect(function()
    if data.phase=="results" and own().attempts==R.Rounds then status.Text="Next match soon • "..(player:GetAttribute("TriviaSave") or "") end
end)
read()
Run.RenderStepped:Connect(function()
    local left=math.max(0,(data.deadline or 0)-workspace:GetServerTimeNow())
    timer.Text=data.deadline and data.deadline>0 and string.format("%02ds",math.ceil(left)) or ""
    bar.Size=UDim2.fromScale(math.clamp(left/phaseLength,0,1),1)
    bar.BackgroundColor3=left<=3 and Color3.fromRGB(255,99,95) or Color3.fromRGB(255,220,110)
    if data.phase=="question" then
        local char=player.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        local zone=nil
        if root then local p=root.Position;zone=R.zone(p.X,p.Y,p.Z) end
        for i,stroke in ipairs(outlines) do stroke.Enabled=i==zone end
        status.Text=zone and ("CHOOSING  "..R.Letters[zone].."  •  Stay until the timer ends") or "Walk onto the answer you choose"
        status.TextColor3=zone and colors[zone] or Color3.new(1,1,1)
    end
end)
