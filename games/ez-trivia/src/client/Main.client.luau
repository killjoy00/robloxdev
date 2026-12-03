local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Http=game:GetService("HttpService")
local R=require(RS:WaitForChild("Shared"):WaitForChild("Rules"))
local Layout=require(RS.Shared:WaitForChild("ArenaLayout"))
local Career=require(RS.Shared:WaitForChild("Career"))
local FlagView=require(RS.Shared:WaitForChild("FlagView"))
local Audio=require(script.Parent:WaitForChild("TriviaAudio"))
local Camera=require(script.Parent:WaitForChild("ArenaCamera"))
local player=Players.LocalPlayer
local state=RS:WaitForChild("EZTriviaState")
local action=RS:WaitForChild("EZTriviaAction")
local C=Color3.fromRGB
local colors={C(57,151,255),C(247,91,155),C(39,210,181),C(255,174,67)}
local dark=C(15,22,41)
local navy=C(24,36,63)
local ice=C(239,246,255)
local muted=C(174,190,222)
local gold=C(255,220,119)
local green=C(86,244,159)
local coral=C(255,119,130)
local gui=Instance.new("ScreenGui")
gui.Name="TriviaShowdown";gui.ResetOnSpawn=false;gui.IgnoreGuiInset=false;gui.Parent=player:WaitForChild("PlayerGui")
local function frame(p,name,pos,size,color,r)
    local f=Instance.new("Frame");f.Name=name;f.Position=pos;f.Size=size
    f.BackgroundColor3=color;f.BorderSizePixel=0;f.Parent=p
    local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r or 10);c.Parent=f
    return f
end
local function text(p,name,pos,size,content,color,font,maxSize)
    local l=Instance.new("TextLabel")
    l.Name=name;l.Position=pos;l.Size=size;l.BackgroundTransparency=1
    l.Text=content;l.TextColor3=color;l.TextScaled=true;l.TextWrapped=true
    l.Font=font or Enum.Font.GothamBold;l.Parent=p
    local c=Instance.new("UITextSizeConstraint");c.MinTextSize=9;c.MaxTextSize=maxSize or 24;c.Parent=l
    return l
end
local function outline(p,color,thickness)
    local s=Instance.new("UIStroke");s.Color=color;s.Thickness=thickness;s.Parent=p;return s
end
local function gradient(p,top,bottom)
    local g=Instance.new("UIGradient");g.Rotation=90;g.Color=ColorSequence.new(top,bottom);g.Parent=p
end
local function left(t) t.TextXAlignment=Enum.TextXAlignment.Left;return t end
local function capped(p,x,y)
    local l=Instance.new("UISizeConstraint");l.MaxSize=Vector2.new(x,y);l.Parent=p
end
local panel=frame(gui,"Broadcast",UDim2.new(.5,0,0,3),UDim2.fromOffset(600,110),dark,10)
panel.AnchorPoint=Vector2.new(.5,0);panel.BackgroundTransparency=.13;outline(panel,C(64,87,133),1.2)
local eyebrow=left(text(panel,"Show",UDim2.fromScale(.035,.025),UDim2.fromScale(.45,.1),"EZ TRIVIA",gold,Enum.Font.GothamBlack,15))
local chip=frame(panel,"RoundType",UDim2.fromScale(.49,.03),UDim2.fromScale(.31,.095),C(58,73,110),6)
local chipText=text(chip,"RoundLabel",UDim2.fromScale(.025,.03),UDim2.fromScale(.95,.94),"QUICK FIRE",ice,Enum.Font.GothamBlack,15)
local timer=text(panel,"Clock",UDim2.fromScale(.82,.015),UDim2.fromScale(.145,.13),"",gold,Enum.Font.GothamBlack,32)
local track=frame(panel,"TimeTrack",UDim2.fromScale(.035,.145),UDim2.fromScale(.93,.019),C(63,79,115),4)
local bar=frame(track,"TimeRemaining",UDim2.fromScale(0,0),UDim2.fromScale(1,1),gold,4)
local category=left(text(panel,"Category",UDim2.fromScale(.04,.179),UDim2.fromScale(.92,.09),"",muted,Enum.Font.GothamMedium,17))
local question=text(panel,"Question",UDim2.fromScale(.035,.277),UDim2.fromScale(.93,.24),"Welcome to the show!",ice,Enum.Font.GothamBlack,30)
local cards,optionLabels,outlines,letterLabels={},{},{},{}
for i=1,4 do
    local x=i%2==1 and .035 or .515
    local y=i<=2 and .55 or .77
    local card=frame(panel,"Answer"..i,UDim2.fromScale(x,y),UDim2.fromScale(.45,.193),navy,9)
    cards[i]=card
    local letter=frame(card,"LetterPill",UDim2.fromScale(.025,.1),UDim2.fromScale(.15,.8),colors[i],7)
    letterLabels[i]=text(letter,"Letter",UDim2.fromScale(0,0),UDim2.fromScale(1,1),R.Letters[i],dark,Enum.Font.GothamBlack,26)
    optionLabels[i]=left(text(card,"Option",UDim2.fromScale(.205,.05),UDim2.fromScale(.77,.9),"",ice,Enum.Font.GothamBold,22))
    local s=outline(card,colors[i],1.4);outlines[i]=s
end
local info=text(panel,"Info",UDim2.fromScale(.04,.55),UDim2.fromScale(.92,.4),"",ice,Enum.Font.GothamMedium,23)
local progress=frame(panel,"RoundProgress",UDim2.fromOffset(0,0),UDim2.fromOffset(96,16),dark,5)
progress.BackgroundTransparency=1
local segments={}
for i=1,10 do
    segments[i]=frame(progress,"Question"..i,UDim2.fromScale((i-1)/10+.006,.22),UDim2.fromScale(.086,.56),C(54,69,99),4)
end
local statusBox=frame(panel,"AnswerStatus",UDim2.fromOffset(0,0),UDim2.fromOffset(250,16),dark,5)
statusBox.BackgroundTransparency=1
local status=text(statusBox,"Status",UDim2.fromScale(.025,.045),UDim2.fromScale(.95,.91),"Get ready!",ice,Enum.Font.GothamBold,15)
local score=frame(gui,"Scoreboard",UDim2.new(.5,0,1,-6),UDim2.new(.43,0,0,32),dark,8)
score.AnchorPoint=Vector2.new(.5,1);score.BackgroundTransparency=.22;capped(score,330,36);outline(score,C(80,100,142),1.2)
local points=text(score,"Points",UDim2.fromScale(.02,.02),UDim2.fromScale(.48,.96),"0 PTS",gold,Enum.Font.GothamBlack,19)
local stats=text(score,"Stats",UDim2.fromScale(.52,.05),UDim2.fromScale(.46,.9),"0 CORRECT",ice,Enum.Font.GothamBold,12)
local board=frame(gui,"Standings",UDim2.fromScale(.985,.51),UDim2.fromScale(.235,.27),dark,12)
board.AnchorPoint=Vector2.new(1,0);capped(board,245,218);outline(board,C(68,88,133),1.3)
local boardTitle=left(text(board,"Title",UDim2.fromScale(.05,.025),UDim2.fromScale(.9,.14),"LIVE  /  TOP 5",gold,Enum.Font.GothamBlack,15))
local rankLabels={}
for i=1,5 do
    local row=frame(board,"Rank"..i,UDim2.fromScale(.04,.18+(i-1)*.155),UDim2.fromScale(.92,.14),navy,6)
    rankLabels[i]={row=row,name=left(text(row,"Name",UDim2.fromScale(.035,.05),UDim2.fromScale(.66,.9),"",ice,Enum.Font.GothamBold,15)),score=text(row,"Score",UDim2.fromScale(.71,.05),UDim2.fromScale(.26,.9),"",gold,Enum.Font.GothamBold,16)}
end
local resultPanel=frame(gui,"Podium",UDim2.fromScale(.5,.51),UDim2.fromScale(.86,.31),dark,14)
resultPanel.AnchorPoint=Vector2.new(.5,0);capped(resultPanel,690,245);outline(resultPanel,gold,1.5);resultPanel.Visible=false
local resultsTitle=text(resultPanel,"Title",UDim2.fromScale(.03,.02),UDim2.fromScale(.94,.15),"FINAL STANDINGS",gold,Enum.Font.GothamBlack,19)
local podium={}
for i=1,3 do
    local card=frame(resultPanel,"Place"..i,UDim2.fromScale(.035+(i-1)*.315,.22),UDim2.fromScale(.30,.71),navy,10)
    local face=Instance.new("ImageLabel")
    face.Name="Avatar";face.BackgroundColor3=C(52,69,108);face.BorderSizePixel=0
    face.Size=UDim2.fromScale(.43,.43);face.Position=UDim2.fromScale(.285,.07);face.ScaleType=Enum.ScaleType.Fit;face.Parent=card
    local circle=Instance.new("UICorner");circle.CornerRadius=UDim.new(1,0);circle.Parent=face
    local edge=outline(card,i==1 and gold or C(78,99,143),1.6)
    local botFace=text(face,"BotPortrait",UDim2.fromScale(.03,.10),UDim2.fromScale(.94,.80),"◉  ◉\nAI",dark,Enum.Font.GothamBlack,25);botFace.Visible=false
    podium[i]={card=card,avatar=face,botFace=botFace,edge=edge,name=text(card,"Name",UDim2.fromScale(.025,.54),UDim2.fromScale(.95,.21),"",ice,Enum.Font.GothamBold,20),points=text(card,"Points",UDim2.fromScale(.025,.77),UDim2.fromScale(.95,.19),"",gold,Enum.Font.GothamBlack,20)}
end
local confetti=Instance.new("Frame")
confetti.Name="Celebration";confetti.BackgroundTransparency=1;confetti.Size=UDim2.fromScale(1,1);confetti.ClipsDescendants=true;confetti.ZIndex=10;confetti.Parent=gui
local function celebrate()
    for i=1,24 do
        local piece=Instance.new("Frame");piece.Size=UDim2.fromOffset(7,11);piece.BorderSizePixel=0
        piece.BackgroundColor3=({gold,colors[1],colors[2],colors[3],ice})[(i-1)%5+1]
        piece.Position=UDim2.fromScale(.2+.6*((i*37)%101)/100,-.08);piece.Rotation=i*23
        piece.ZIndex=11;piece.Parent=confetti
        local t=Tween:Create(piece,TweenInfo.new(1.8+(i%4)*.25,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Position=UDim2.fromScale(math.clamp(piece.Position.X.Scale+((i%7)-3)*.04,0,1),1.08),Rotation=piece.Rotation+280,BackgroundTransparency=.4})
        t.Completed:Connect(function() piece:Destroy() end);t:Play()
    end
end
local data={phase="waiting"}
local lastTick=-1
local lastChoiceAudio=0
local flag=frame(panel,"VisualFlag",UDim2.fromOffset(0,0),UDim2.fromOffset(80,50),ice,0)
flag.ClipsDescendants=true;flag.Visible=false
local eventLabel=left(text(gui,"EventLabel",UDim2.new(0,8,1,-38),UDim2.fromOffset(165,18),"",gold,Enum.Font.GothamBold,13))
eventLabel.Visible=false
local viewMode="compact"
local phaseLength=1
local prevKey=""
local currentZone=nil
local podiumVersion=0
local function control(name,caption,parent)
    local b=Instance.new("TextButton")
    b.Name=name;b.Text=caption;b.BackgroundColor3=C(50,67,99)
    b.TextColor3=ice;b.Font=Enum.Font.GothamBold;b.TextScaled=true
    b.AutoButtonColor=true;b.BorderSizePixel=0;b.Parent=parent or panel
    local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,5);corner.Parent=b
    local limit=Instance.new("UITextSizeConstraint");limit.MinTextSize=8;limit.MaxTextSize=13;limit.Parent=b
    return b
end
local toggle=control("ToggleQuestionBoard","HIDE")
local expand=control("ExpandQuestionBoard","LARGE")
local quick=frame(gui,"QuickControls",UDim2.new(.5,0,1,-42),UDim2.fromOffset(188,22),dark,5)
quick.AnchorPoint=Vector2.new(.5,1);quick.BackgroundTransparency=.25
local camBtn=control("Camera","ARENA",quick);camBtn.Size=UDim2.fromScale(.31,1)
local soundBtn=control("Sound","SOUND ON",quick);soundBtn.Position=UDim2.fromScale(.335,0);soundBtn.Size=UDim2.fromScale(.33,1)
local careerBtn=control("Career","CAREER",quick);careerBtn.Position=UDim2.fromScale(.69,0);careerBtn.Size=UDim2.fromScale(.31,1)
camBtn.Activated:Connect(function() camBtn.Text=Camera.toggle() and "ARENA" or "FOLLOW" end)
soundBtn.Activated:Connect(function() soundBtn.Text=Audio.toggle() and "SOUND ON" or "MUTED" end)
local careerPanel=frame(gui,"CareerPanel",UDim2.fromScale(.5,.5),UDim2.fromScale(.86,.51),dark,13)
careerPanel.AnchorPoint=Vector2.new(.5,.5);capped(careerPanel,620,360);careerPanel.Visible=false;careerPanel.ZIndex=20
outline(careerPanel,gold,1.5)
local title=left(text(careerPanel,"CareerTitle",UDim2.fromScale(.035,.025),UDim2.fromScale(.74,.12),"YOUR CAREER",gold,Enum.Font.GothamBlack,24));title.ZIndex=21
local close=control("Close","CLOSE",careerPanel);close.Position=UDim2.fromScale(.79,.035);close.Size=UDim2.fromScale(.18,.10);close.ZIndex=22
close.Activated:Connect(function() careerPanel.Visible=false end)
local careerSummary=left(text(careerPanel,"Summary",UDim2.fromScale(.035,.15),UDim2.fromScale(.93,.18),"Loading profile…",ice,Enum.Font.GothamBold,20));careerSummary.ZIndex=21
local trophyText=left(text(careerPanel,"Trophies",UDim2.fromScale(.035,.34),UDim2.fromScale(.93,.17),"Trophies",muted,Enum.Font.GothamMedium,15));trophyText.ZIndex=21
local outfitHeader=left(text(careerPanel,"OutfitHeader",UDim2.fromScale(.035,.52),UDim2.fromScale(.93,.07),"UNLOCKABLE OUTFITS",gold,Enum.Font.GothamBold,15));outfitHeader.ZIndex=21
local outfitButtons={}
for i,entry in ipairs(Career.Outfits) do
    local b=control("Outfit"..i,entry.name,careerPanel);b.Position=UDim2.fromScale(.035+(i-1)*.235,.6);b.Size=UDim2.fromScale(.225,.14);b.ZIndex=22
    outfitButtons[i]=b
    b.Activated:Connect(function() action:FireServer("equip",entry.id) end)
end
local reactHeader=left(text(careerPanel,"ReactionHeader",UDim2.fromScale(.035,.755),UDim2.fromScale(.93,.07),"REACTIONS",gold,Enum.Font.GothamBold,15));reactHeader.ZIndex=21
local reactButtons={}
for i,entry in ipairs(Career.Reactions) do
    local b=control("Reaction"..i,entry.name,careerPanel);b.Position=UDim2.fromScale(.035+(i-1)*.315,.83);b.Size=UDim2.fromScale(.30,.12);b.ZIndex=22
    reactButtons[i]=b
    b.Activated:Connect(function() action:FireServer("react",entry.id) end)
end
local function careerUpdate()
    local xp=player:GetAttribute("TriviaXP") or 0
    local level=player:GetAttribute("TriviaLevel") or 1
    local equipped=player:GetAttribute("TriviaOutfit") or "classic"
    local save=player:GetAttribute("TriviaSave") or ""
    careerSummary.Text=string.format("LV %d • %s\n%d XP / %d next  |  %d PvP wins  •  %d AI wins",level,Career.title(level),xp,Career.threshold(math.min(100,level+1)),player:GetAttribute("TriviaWins") or 0,player:GetAttribute("TriviaBotWins") or 0)
    local unlocked={}
    for _,id in ipairs(string.split(player:GetAttribute("TriviaTrophies") or "",",")) do unlocked[id]=true end
    local trophies={}
    for _,t in ipairs(Career.Trophies) do if unlocked[t.id] then table.insert(trophies,t.name) end end
    trophyText.Text="TROPHIES "..#trophies.."/"..#Career.Trophies.."  •  "..(#trophies>0 and table.concat(trophies," / ") or "Play a full round to earn your first!").."\n"..save
    for i,entry in ipairs(Career.Outfits) do
        local b=outfitButtons[i];local ready=Career.allowed(Career.Outfits,entry.id,level) and (save=="Ready" or save=="Saved")
        b.Text=entry.name..(equipped==entry.id and "\nEQUIPPED" or ready and "\nEQUIP" or "\nLV "..entry.level)
        b.Active=ready;b.AutoButtonColor=ready;b.BackgroundColor3=equipped==entry.id and C(93,74,39) or ready and C(50,67,99) or C(33,40,58)
    end
    for i,entry in ipairs(Career.Reactions) do
        local b=reactButtons[i];local ready=Career.allowed(Career.Reactions,entry.id,level)
        b.Text=entry.name..(ready and "" or " / LV "..entry.level);b.Active=ready;b.AutoButtonColor=ready
    end
end
careerBtn.Activated:Connect(function() careerPanel.Visible=not careerPanel.Visible;careerUpdate() end)
for _,attr in ipairs({"TriviaXP","TriviaLevel","TriviaOutfit","TriviaTrophies","TriviaSave","TriviaWins","TriviaBotWins"}) do player:GetAttributeChangedSignal(attr):Connect(careerUpdate) end
local predictor={}
for i,card in ipairs(cards) do
    local b=Instance.new("TextButton");b.Name="Predict";b.Text="";b.BackgroundTransparency=1;b.Size=UDim2.fromScale(1,1);b.Visible=false;b.Parent=card
    predictor[i]=b
    b.Activated:Connect(function()
        if data.phase=="question" then action:FireServer("predict",tostring(data.matchId)..":"..tostring(data.number),i) end
    end)
end
local function geometry()
    local phase=data.phase
    local width,height=gui.AbsoluteSize.X,gui.AbsoluteSize.Y
    if width<=0 or height<=0 then return end
    local visual=data.question and data.question.visual
    local g=Layout.compute(width,height,phase,viewMode,visual~=nil)
    local function place(obj,key)
        local r=g.rects[key];obj.Position=UDim2.fromOffset(r.x,r.y);obj.Size=UDim2.fromOffset(r.w,r.h)
    end
    panel.Size=UDim2.fromOffset(g.width,g.height)
    place(eyebrow,"eyebrow");place(chip,"chip");place(timer,"timer")
    place(track,"track");place(category,"category");place(toggle,"toggle");place(expand,"expand")
    place(progress,"progress");place(statusBox,"status")
    local questionPhase=phase=="question" and data.question and data.question.answers~=nil
    local live=phase=="question" or phase=="intro"
    place(question,questionPhase and "question" or "summaryQuestion")
    place(info,"info")
    flag.Visible=visual~=nil and not g.collapsed
    if flag.Visible then
        local r=g.rects.flag
        local scale=math.min(r.w/visual.w,r.h/visual.h)
        local fw,fh=math.floor(visual.w*scale),math.floor(visual.h*scale)
        flag.Size=UDim2.fromOffset(fw,fh);flag.Position=UDim2.fromOffset(r.x+math.floor((r.w-fw)/2),r.y+math.floor((r.h-fh)/2))
    end
    for i,card in ipairs(cards) do
        place(card,"answer"..i)
        card.Visible=questionPhase==true and not g.collapsed
    end
    question.Visible=not g.collapsed
    info.Visible=not questionPhase and not g.collapsed
    category.Visible=g.wide or not g.collapsed
    toggle.Visible=live
    expand.Visible=live and not g.collapsed
    toggle.Text=g.collapsed and "SHOW" or "HIDE"
    expand.Text=g.expanded and "SMALL" or "LARGE"
    board.Visible=(phase=="lobby" or phase=="waiting") and width>=850
    careerBtn.Visible=phase=="lobby" or phase=="waiting" or phase=="results"
    if not careerBtn.Visible then careerPanel.Visible=false end
    eventLabel.Visible=width>=850 and not live
    -- The viewport center and native touch-control corners remain unoccupied
    -- throughout all active question, intro and reveal phases.
end
toggle.Activated:Connect(function()
    viewMode=viewMode=="collapsed" and "compact" or "collapsed"
    geometry()
end)
expand.Activated:Connect(function()
    viewMode=viewMode=="expanded" and "compact" or "expanded"
    geometry()
end)
local function own()
    for _,row in ipairs(data.standings or {}) do if row.id==player.UserId then return row end end
    return {points=0,correct=0,streak=0,attempts=0,active=false,competing=false}
end
local function scoreUpdate()
    local s=own()
    points.Text=string.format("%d PTS",s.points)
    if not s.active and (s.predictionCount or 0)>0 then points.Text=string.format("%d / %d PICKS",s.predictionCorrect or 0,s.predictionCount) end
    local best=player:GetAttribute("TriviaBest")
    stats.Text=string.format("%d CORRECT  /  %d STREAK%s",s.correct,s.streak,best and ("\nBEST "..best) or "")
    if not s.active and (s.predictionCount or 0)>0 then stats.Text="SPECTATOR PICKS" end
end
local function showStandings()
    local active={}
    for _,row in ipairs(data.standings or {}) do if row.active then table.insert(active,row) end end
    for i,widgets in ipairs(rankLabels) do
        local row=active[i];widgets.row.Visible=row~=nil
        if row then
            widgets.row.BackgroundColor3=row.id==player.UserId and C(49,75,110) or navy
            widgets.name.Text=tostring(i).."  "..row.name;widgets.score.Text=tostring(row.points)
        end
    end
    return active
end
local function showPodium(rows)
    podiumVersion+=1
    local version=podiumVersion
    local winnerSet={}
    for _,id in ipairs(data.winners or {}) do winnerSet[id]=true end
    local ranked={}
    for _,row in ipairs(rows) do if row.attempts==R.Rounds then table.insert(ranked,row) end end
    table.sort(ranked,function(a,b)
        local aw,bw=winnerSet[a.id]==true,winnerSet[b.id]==true
        if aw~=bw then return aw end
        if a.points~=b.points then return a.points>b.points end
        return a.id<b.id
    end)
    for i,card in ipairs(podium) do
        local row=ranked[i];card.card.Visible=row~=nil
        if row then
            card.edge.Color=winnerSet[row.id] and gold or C(78,99,143)
            card.name.Text=(winnerSet[row.id] and "★ " or "")..row.name
            card.points.Text=tostring(row.points).." PTS"
            card.avatar.Image=""
            card.avatar.BackgroundColor3=row.bot and C(80,155,171) or C(52,69,108)
            card.botFace.Visible=row.bot==true
            if not row.bot then
                task.spawn(function()
                    local ok,uri=pcall(function() return Players:GetUserThumbnailAsync(row.id,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size150x150) end)
                    if ok and podiumVersion==version then card.avatar.Image=uri end
                end)
            end
        end
    end
end
local function applySpec()
    local spec=data.spec
    local mode=spec and spec.name or "SHOWDOWN"
    chipText.Text=mode
    chip.BackgroundColor3=mode=="SPEED ROUND" and C(34,109,113) or mode=="DOUBLE POINTS" and C(116,78,31) or mode=="FINAL SHOWDOWN" and C(122,60,103) or mode=="SUDDEN DEATH" and C(119,60,72) or C(58,73,110)
end
local function read()
    local ok,new=pcall(function() return Http:JSONDecode(state.Value) end)
    if not ok or type(new)~="table" or not new.phase then return end
    data=new
    local key=tostring(data.matchId)..":"..data.phase..":"..tostring(data.number)
    local changed=key~=prevKey
    if changed then phaseLength=math.max(.1,(data.deadline or 0)-workspace:GetServerTimeNow());prevKey=key;currentZone=nil;lastTick=-1 end
    Camera.phase(data.phase)
    Audio.start()
    eventLabel.Text=string.upper(data.event or "Classic Showdown")
    local q=data.question
    local s=own()
    local isQuestion=data.phase=="question"
    local isIntro=data.phase=="intro"
    local isReveal=data.phase=="reveal"
    local isResults=data.phase=="results"
    local showCards=isQuestion and q and q.answers~=nil
    for i,card in ipairs(cards) do
        card.Visible=showCards==true;card.BackgroundColor3=navy
        outlines[i].Color=colors[i];outlines[i].Thickness=1.4
        if showCards then optionLabels[i].Text=q.answers[i] end
        predictor[i].Visible=showCards==true and not s.competing
    end
    info.Visible=not showCards
    FlagView.draw(flag,q and q.visual or nil)
    question.TextColor3=ice;status.TextColor3=ice;category.Text=""
    local rows=showStandings()
    resultPanel.Visible=isResults
    applySpec()
    for i,seg in ipairs(segments) do
        local n=data.number or 0
        seg.BackgroundColor3=i<n and C(70,174,146) or i==n and gold or C(54,69,99)
    end
    if isIntro and q then
        eyebrow.Text=data.spec.tiebreak and "SUDDEN DEATH" or string.format("Q %02d / %02d",data.number,data.total)
        category.Text=string.upper(q.tier).."  /  "..(data.spec.tiebreak and "TIED LEADERS" or tostring(data.spec.multiplier).."× POINTS")
        question.Text=string.upper(q.category)
        info.Text=data.spec.speed and "Think fast. Shorter clock!" or data.spec.tiebreak and "One more question to break the tie." or "Get ready to choose a platform."
        status.Text=s.competing and "GET READY" or "SPECTATOR • predict the answer"
        if changed then Audio.play("intro") end
    elseif isQuestion and q then
        eyebrow.Text=data.spec.tiebreak and "TIEBREAKER" or string.format("Q %02d / %02d",data.number,data.total)
        category.Text=string.upper(q.category).."  /  "..string.upper(q.tier)
        question.Text=q.prompt
        status.Text=s.competing and "Choose a colored platform" or "SPECTATOR • tap an answer"
    elseif isReveal and q then
        eyebrow.Text="THE ANSWER IS"
        category.Text=string.upper(q.category)
        question.Text=R.Letters[q.correct].."  /  "..q.answers[q.correct];question.TextColor3=green
        info.Text=q.explanation
        local r=(data.results or {})[tostring(player.UserId)]
        if r and r.selection==q.correct then
            status.Text=data.spec.tiebreak and "CORRECT • still in contention" or ("CORRECT!  +"..r.earned.." PTS  /  "..s.streak.." STREAK")
            status.TextColor3=green
        elseif r then status.Text=r.selection==0 and "NO ANSWER LOCKED" or "KEEP GOING • NEXT QUESTION";status.TextColor3=coral
        else
            local prediction=(data.predictions or {})[tostring(player.UserId)]
            if prediction then status.Text=(prediction.correct and "PREDICTION CORRECT" or "PREDICTION MISSED").." / "..prediction.points.." of "..prediction.total;status.TextColor3=prediction.correct and green or coral
            else status.Text="SPECTATOR • predict the next answer" end
        end
        if changed then
            local prediction=(data.predictions or {})[tostring(player.UserId)]
            if r or prediction then Audio.play((r and r.selection==q.correct or prediction and prediction.correct) and "correct" or "wrong") end
        end
    elseif isResults then
        eyebrow.Text="FINAL RESULTS"
        local won=table.find(data.winners or {},player.UserId)~=nil
        local names={}
        for _,id in ipairs(data.winners or {}) do for _,r in ipairs(rows) do if r.id==id then table.insert(names,r.name) end end end
        category.Text=won and "YOU ARE THE CHAMPION" or "SHOWDOWN COMPLETE"
        question.Text=#names>0 and table.concat(names," & ") or "Great round!"
        question.TextColor3=gold
        info.Text=s.active and string.format("%d points  •  %d / %d correct  •  %d streak",s.points,s.correct,R.Rounds,s.streak) or "You're up in the next match."
        status.Text="NEXT MATCH SOON  /  "..(player:GetAttribute("TriviaSave") or "")
        if changed then
            showPodium(rows)
            if won then celebrate();Audio.play("victory") end
            if #(data.winners or {})>0 then
                task.delay(won and 1.1 or .2,function() if data.phase=="results" then Audio.play("crowd") end end)
            end
        end
    else
        eyebrow.Text="EZ TRIVIA / SHOWDOWN"
        category.Text="THE LIVE QUIZ SHOW"
        question.Text=data.event or "Ready to play?"
        info.Text="10 questions • run onto A, B, C or D\nSolo vs AI or compete with friends. Earn XP and outfits."
        status.Text="NEXT MATCH STARTING"
    end
    scoreUpdate()
    careerUpdate()
    geometry()
end
state:GetPropertyChangedSignal("Value"):Connect(read)
player:GetAttributeChangedSignal("TriviaBest"):Connect(scoreUpdate)
player:GetAttributeChangedSignal("TriviaSave"):Connect(function()
    if data.phase=="results" then status.Text="NEXT MATCH SOON  /  "..(player:GetAttribute("TriviaSave") or "") end
end)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(geometry)
geometry()
read()
Run.RenderStepped:Connect(function()
    local remaining=math.max(0,(data.deadline or 0)-workspace:GetServerTimeNow())
    timer.Text=data.deadline and data.deadline>0 and string.format("%02d",math.ceil(remaining)) or "--"
    bar.Size=UDim2.fromScale(math.clamp(remaining/phaseLength,0,1),1)
    bar.BackgroundColor3=remaining<=3 and coral or gold
    timer.TextColor3=remaining<=3 and coral or gold
    local seconds=math.ceil(remaining)
    if data.phase=="question" and seconds>=1 and seconds<=3 and seconds~=lastTick then lastTick=seconds;Audio.play("tick") end
    if data.phase=="question" and own().competing then
        local char=player.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        local zone=nil
        if root then local p=root.Position;zone=R.zone(p.X,p.Y,p.Z) end
        if zone~=currentZone then
            currentZone=zone
            if zone and os.clock()-lastChoiceAudio>.6 then Audio.play("choose");lastChoiceAudio=os.clock() end
            for i,s in ipairs(outlines) do
                s.Thickness=i==zone and 3 or 1.4
                cards[i].BackgroundColor3=i==zone and colors[i]:Lerp(navy,.55) or navy
            end
            status.Text=zone and ("CHOOSING "..R.Letters[zone].."  /  STAY UNTIL LOCK") or "RUN TO AN ANSWER PLATFORM"
            status.TextColor3=zone and colors[zone] or ice
        end
        if remaining<=0 then status.Text="LOCKING ANSWERS…" end
    elseif data.phase=="question" then
        local token=tostring(data.matchId)..":"..tostring(data.number)
        local selected=player:GetAttribute("TriviaPredictionRound")==token and player:GetAttribute("TriviaPrediction") or nil
        for i,s in ipairs(outlines) do s.Thickness=i==selected and 3 or 1.4;cards[i].BackgroundColor3=i==selected and colors[i]:Lerp(navy,.55) or navy end
        status.Text=remaining<=0 and "PREDICTIONS LOCKED" or selected and ("PREDICTING "..R.Letters[selected].." / tap to change") or "SPECTATOR • tap an answer"
        status.TextColor3=selected and colors[selected] or ice
    end
end)
