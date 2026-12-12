local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Http=game:GetService("HttpService")
local R=require(RS:WaitForChild("Shared"):WaitForChild("Rules"))
local Layout=require(RS.Shared:WaitForChild("ArenaLayout"))
local MobileLayout=require(RS.Shared:WaitForChild("MobileArenaLayout"))
local TextService=game:GetService("TextService")
local Career=require(RS.Shared:WaitForChild("Career"))
local FlagView=require(RS.Shared:WaitForChild("FlagView"))
local Audio=require(script.Parent:WaitForChild("TriviaAudio"))
local Camera=require(script.Parent:WaitForChild("ArenaCamera"))
local DailyUI=require(script.Parent:WaitForChild("DailyUI"))
local ClubUI=require(script.Parent:WaitForChild("ClubUI"))
local RoomUI=require(script.Parent:WaitForChild("RoomUI"))
local LobbyUI=require(script.Parent:WaitForChild("LobbyUI"))
local LobbyLayout=require(RS.Shared:WaitForChild("LobbyLayout"))
local Show=require(RS.Shared:WaitForChild("ShowFlow"))
local Season=require(RS.Shared:WaitForChild("Season"))
local VoteChatGuard=require(script.Parent:WaitForChild("VoteChatGuard"))
local GuiService=game:GetService("GuiService")
local StarterGui=game:GetService("StarterGui")
local Input=game:GetService("UserInputService")
local Marketplace=game:GetService("MarketplaceService")
-- Neither fixture QA nor ordinary Studio gameplay opens commerce prompts.
local localQA=Run:IsStudio()
local ShopConfig=require(RS.Shared.ShopConfig)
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
    letterLabels[i]=text(letter,"Letter",UDim2.fromScale(0,0),UDim2.fromScale(1,1),R.Letters[i].."\n"..R.AnswerSymbols[i],dark,Enum.Font.GothamBlack,26)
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
score.AnchorPoint=Vector2.new(.5,1);score.BackgroundTransparency=.22;capped(score,390,36);outline(score,C(80,100,142),1.2)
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
local resultPanel=frame(gui,"Podium",UDim2.new(.5,0,0,4),UDim2.fromOffset(390,242),dark,14)
resultPanel.AnchorPoint=Vector2.new(.5,0);outline(resultPanel,gold,1.5);resultPanel.Visible=false;resultPanel.BackgroundTransparency=.04
local resultsTitle=text(resultPanel,"Title",UDim2.fromOffset(0,0),UDim2.fromOffset(0,0),"FINAL STANDINGS",gold,Enum.Font.GothamBlack,20)
local resultSummary=text(resultPanel,"YourResult",UDim2.fromOffset(0,0),UDim2.fromOffset(0,0),"",ice,Enum.Font.GothamBold,15)
local resultClock=text(resultPanel,"NextShowClock",UDim2.fromOffset(0,0),UDim2.fromOffset(0,0),"",muted,Enum.Font.GothamMedium,13)
local podium={}
for i=1,3 do
    local card=frame(resultPanel,"Place"..i,UDim2.fromScale(.035+(i-1)*.315,.22),UDim2.fromScale(.30,.71),navy,10)
    local face=Instance.new("ImageLabel")
    face.Name="Avatar";face.BackgroundColor3=C(52,69,108);face.BorderSizePixel=0
    face.Size=UDim2.fromScale(.39,.43);face.Position=UDim2.fromScale(.305,.18);face.ScaleType=Enum.ScaleType.Fit;face.Parent=card
    local circle=Instance.new("UICorner");circle.CornerRadius=UDim.new(1,0);circle.Parent=face
    local edge=outline(card,i==1 and gold or C(78,99,143),1.6)
    local botFace=text(face,"BotPortrait",UDim2.fromScale(.03,.10),UDim2.fromScale(.94,.80),"◉  ◉\nAI",dark,Enum.Font.GothamBlack,25);botFace.Visible=false
    local scale=Instance.new("UIScale");scale.Parent=card
    podium[i]={card=card,avatar=face,botFace=botFace,edge=edge,scale=scale,label=text(card,"Placement",UDim2.fromScale(.025,.015),UDim2.fromScale(.95,.16),"",gold,Enum.Font.GothamBlack,13),name=text(card,"Name",UDim2.fromScale(.025,.60),UDim2.fromScale(.95,.20),"",ice,Enum.Font.GothamBold,16),points=text(card,"Points",UDim2.fromScale(.025,.81),UDim2.fromScale(.95,.17),"",gold,Enum.Font.GothamBlack,16)}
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
local watching=false
local resultsViewing=false
local arenaPreference=true
local function reducedMotion() local ok,value=pcall(function() return GuiService.ReducedMotionEnabled end);return ok and value==true end
local refreshView
local function showLive() return data.phase=="intro" or data.phase=="question" or data.phase=="reveal" end
local function inLobby() return player:GetAttribute("TriviaInLobby")~=false end
local function freeLobby() if data.phase=="results" then return not resultsViewing end;return inLobby() and not (watching and showLive()) end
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
local podiumPage=1
local function control(name,caption,parent)
    local b=Instance.new("TextButton")
    b.Name=name;b.Text=caption;b.BackgroundColor3=C(50,67,99)
    b.TextColor3=ice;b.Font=Enum.Font.GothamBold;b.TextScaled=true
    b.AutoButtonColor=true;b.Selectable=true;b.BorderSizePixel=0;b.Parent=parent or panel
    local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,5);corner.Parent=b
    local limit=Instance.new("UITextSizeConstraint");limit.MinTextSize=8;limit.MaxTextSize=13;limit.Parent=b
    return b
end
local toggle=control("ToggleQuestionBoard","HIDE")
local expand=control("ExpandQuestionBoard","LARGE")
local resultAgain=control("PlayAgain","PLAY AGAIN",resultPanel)
local resultClose=control("CloseResults","CLOSE",resultPanel)
local resultSound=control("ResultSound","SOUND ON",resultPanel)
local resultMore=control("MoreWinners","MORE",resultPanel);resultMore.Visible=false
local quick=frame(gui,"QuickControls",UDim2.new(.5,0,1,-42),UDim2.fromOffset(310,38),dark,5)
quick.AnchorPoint=Vector2.new(.5,1);quick.BackgroundTransparency=.25
local camBtn=control("Camera","ARENA",quick);camBtn.Size=UDim2.fromScale(.235,1)
local soundBtn=control("Sound","SOUND ON",quick);soundBtn.Position=UDim2.fromScale(.255,0);soundBtn.Size=UDim2.fromScale(.235,1)
local careerBtn=control("Career","CAREER",quick);careerBtn.Position=UDim2.fromScale(.51,0);careerBtn.Size=UDim2.fromScale(.235,1)
local dailyBtn=control("Daily","DAILY",quick);dailyBtn.Position=UDim2.fromScale(.765,0);dailyBtn.Size=UDim2.fromScale(.235,1)
local daily=DailyUI.mount(gui)
local club=ClubUI.mount(gui)
local rooms=RoomUI.mount(gui)
local clubBtn=control("Club","CLUB",quick)
local roomBtn=control("Friends","FRIENDS",quick)
local practiceBtn=control("Practice","PRACTICE",quick)
local lobbyUI
local openStation
local queueBtn=control("QueueNext","JOIN NEXT",quick)
local autoBtn=control("AutoJoin","AUTO: OFF",quick)
local modeBtn=control("Modes","VOTE / MODES",quick)
local dismissVote=function() end
local lobbyBanner=frame(gui,"StudioWelcome",UDim2.new(.5,0,0,7),UDim2.new(.94,0,0,57),dark,12)
lobbyBanner.AnchorPoint=Vector2.new(.5,0);capped(lobbyBanner,520,57);lobbyBanner.ZIndex=10;lobbyBanner.BackgroundTransparency=.08
outline(lobbyBanner,gold,1)
local lobbyTitle=text(lobbyBanner,"Welcome",UDim2.fromScale(.03,.06),UDim2.fromScale(.94,.42),"SHOWTIME STUDIO",gold,Enum.Font.GothamBlack,19);lobbyTitle.ZIndex=11
local lobbyStatus=text(lobbyBanner,"NextShow",UDim2.fromScale(.03,.50),UDim2.fromScale(.94,.42),"",ice,Enum.Font.GothamBold,14);lobbyStatus.ZIndex=11
queueBtn.Activated:Connect(function() if lobbyUI then lobbyUI.queue(player:GetAttribute("TriviaQueued")~=true) end end)
autoBtn.Activated:Connect(function() if lobbyUI then lobbyUI.autoJoin(player:GetAttribute("TriviaAutoJoin")~=true) end end)
clubBtn.Activated:Connect(function() dismissVote();if lobbyUI then lobbyUI.hide() end;rooms.hide();daily.hideIfIdle();club.open() end)
roomBtn.Activated:Connect(function() dismissVote();if lobbyUI then lobbyUI.hide() end;club.hide();daily.hideIfIdle();rooms.open() end)
dailyBtn.Activated:Connect(function() dismissVote();if lobbyUI then lobbyUI.hide() end;club.hide();rooms.hide();daily.open() end)
camBtn.Activated:Connect(function()
    if data.phase=="results" then
        resultsViewing=not resultsViewing
        if not resultsViewing then action:FireServer("skipCeremony",data.matchId);confetti:ClearAllChildren() end
        Camera.setEnabled(arenaPreference)
        if refreshView then refreshView() end;return
    end
    if inLobby() then
        if showLive() then watching=not watching;Camera.setEnabled(watching);if refreshView then refreshView() end end
    else arenaPreference=Camera.toggle();camBtn.Text=arenaPreference and "ARENA" or "FOLLOW" end
end)
local function toggleSound() local label=Audio.toggle() and "SOUND ON" or "MUTED";soundBtn.Text=label;resultSound.Text=label end
soundBtn.Activated:Connect(toggleSound);resultSound.Activated:Connect(toggleSound)
resultAgain.Activated:Connect(function()
    if data.phase=="results" and not data.private and lobbyUI and player:GetAttribute("TriviaQueued")~=true then lobbyUI.queue(true) end
end)
resultClose.Activated:Connect(function()
    resultsViewing=false;confetti:ClearAllChildren()
    if data.phase=="results" then action:FireServer("skipCeremony",data.matchId) end
    if refreshView then refreshView() end
end)
local careerPanel=frame(gui,"CareerPanel",UDim2.fromScale(.5,.5),UDim2.fromScale(.86,.51),dark,13)
careerPanel.AnchorPoint=Vector2.new(.5,.5);capped(careerPanel,620,360);careerPanel.Visible=false;careerPanel.ZIndex=20
outline(careerPanel,gold,1.5)
local title=left(text(careerPanel,"CareerTitle",UDim2.fromScale(.035,.025),UDim2.fromScale(.74,.12),"YOUR CAREER",gold,Enum.Font.GothamBlack,24));title.ZIndex=21
local close=control("Close","CLOSE",careerPanel);close.Position=UDim2.fromScale(.79,.035);close.Size=UDim2.fromScale(.18,.10);close.ZIndex=22
close.Activated:Connect(function() careerPanel.Visible=false end)
lobbyUI=LobbyUI.mount(gui,function() dismissVote();watching=false;if refreshView then refreshView() end;careerPanel.Visible=false;daily.hideIfIdle();rooms.hide();club.open("prizes") end,function() dismissVote();watching=false;if refreshView then refreshView() end;careerPanel.Visible=false;daily.hideIfIdle();rooms.hide();club.hide() end,function(id) if openStation then openStation(id) end end)
practiceBtn.Activated:Connect(function() dismissVote();lobbyUI.open(showLive() and inLobby()) end)
local careerSummary=left(text(careerPanel,"Summary",UDim2.fromScale(.035,.15),UDim2.fromScale(.93,.18),"Loading profile…",ice,Enum.Font.GothamBold,20));careerSummary.ZIndex=21
local trophyText=left(text(careerPanel,"Trophies",UDim2.fromScale(.035,.34),UDim2.fromScale(.93,.17),"Trophies",muted,Enum.Font.GothamMedium,15));trophyText.ZIndex=21
local scroller=Instance.new("ScrollingFrame");scroller.Name="Wardrobe";scroller.Position=UDim2.fromScale(.035,.52);scroller.Size=UDim2.fromScale(.93,.45)
scroller.BackgroundTransparency=1;scroller.BorderSizePixel=0;scroller.ScrollBarThickness=5;scroller.CanvasSize=UDim2.fromOffset(0,0)
scroller.AutomaticCanvasSize=Enum.AutomaticSize.Y;scroller.ZIndex=21;scroller.Parent=careerPanel
local list=Instance.new("UIListLayout");list.Padding=UDim.new(0,5);list.SortOrder=Enum.SortOrder.LayoutOrder;list.Parent=scroller
local cosmeticButtons={}
local order=0
local function rowButton(name,caption)
    order+=1
    local b=control(name,caption,scroller);b.Size=UDim2.new(1,-8,0,36);b.LayoutOrder=order;b.ZIndex=22
    return b
end
local shop=rowButton("ShowtimePack","STYLE PACK • Cosmetic only")
local purchaseRows={}
local function addPurchase(item,kind)
    local button=rowButton("Shop"..(item.key or "Party"),item.name.." • Checking availability…")
    local row={item=item,kind=kind,button=button,last=-math.huge,price=localQA and item.price or nil,busy=false}
    table.insert(purchaseRows,row)
    button.Activated:Connect(function()
        if localQA or not button.Active or not row.price or item.id<=0 then return end
        if kind=="pass" and player:GetAttribute(ShopConfig.attribute(item.key))~=true then
            pcall(function() Marketplace:PromptGamePassPurchase(player,item.id) end)
        elseif kind=="product" then pcall(function() Marketplace:PromptProductPurchase(player,item.id) end) end
    end)
end
for _,item in ipairs(ShopConfig.Passes) do addPurchase(item,"pass") end
if ShopConfig.Product.id>0 then addPurchase(ShopConfig.Product,"product") end
local redeem=rowButton("RedeemCelebration","REDEEM CELEBRATION")
redeem.Visible=ShopConfig.Product.id>0
redeem.Activated:Connect(function() if redeem.Active then action:FireServer("partyRedeem") end end)
local function updatePurchases()
    for _,row in ipairs(purchaseRows) do
        local item=row.item;local owned=row.kind=="pass" and player:GetAttribute(ShopConfig.attribute(item.key))==true
        row.button.Text=item.name..(owned and " • OWNED" or row.price and (" • "..row.price.." ROBUX") or " • Not available")..(row.kind=="pass" and (" / "..item.description) or " / one celebration credit")
        row.button.Active=not owned and row.price~=nil;row.button.AutoButtonColor=row.button.Active
        if not localQA and careerPanel.Visible and not owned and not row.busy and item.id>0 and os.clock()-row.last>=30 then
            row.busy=true;row.last=os.clock()
            task.spawn(function()
                local ok,data=pcall(function() return Marketplace:GetProductInfo(item.id,row.kind=="pass" and Enum.InfoType.GamePass or Enum.InfoType.Product) end)
                row.price=ok and type(data)=="table" and data.IsForSale==true and type(data.PriceInRobux)=="number" and data.PriceInRobux>0 and data.PriceInRobux or nil
                row.busy=false
                local nowOwned=row.kind=="pass" and player:GetAttribute(ShopConfig.attribute(item.key))==true
                row.button.Text=item.name..(nowOwned and " • OWNED" or row.price and (" • "..row.price.." ROBUX") or " • Not available")..(row.kind=="pass" and (" / "..item.description) or " / one celebration credit")
                row.button.Active=not nowOwned and row.price~=nil;row.button.AutoButtonColor=row.button.Active
            end)
        end
    end
    local count=player:GetAttribute("TriviaPartyCredits") or 0
    redeem.Text="REDEEM CELEBRATION  •  "..count.." credits";redeem.Active=count>0 and inLobby();redeem.AutoButtonColor=redeem.Active
end
local function addList(field,entries)
    order+=1
    local h=left(text(scroller,"Header"..field,UDim2.new(),UDim2.new(1,-8,0,20),string.upper(field),gold,Enum.Font.GothamBold,15))
    h.LayoutOrder=order;h.ZIndex=22
    for _,entry in ipairs(entries) do
        local b=rowButton(field..entry.id,entry.name)
        table.insert(cosmeticButtons,{button=b,field=field,entry=entry,entries=entries})
        b.Activated:Connect(function()
            if field=="reaction" then action:FireServer("react",entry.id)
            else
                if field=="buzzer" and b.Active then Audio.buzzer(entry.id) end
                action:FireServer("cosmetic",field,entry.id)
            end
        end)
    end
end
addList("outfit",Career.Outfits);addList("accessory",Career.Accessories);addList("victory",Career.Victories);addList("trail",Career.Trails);addList("pet",Career.Pets);addList("buzzer",Career.Buzzers);addList("entrance",Career.Entrances);addList("reaction",Career.Reactions)
local passPrice=localQA and 99 or nil
local seenPassId=localQA and 2110738456 or 0
local lastPriceCheck=-math.huge
local checkingPrice=false
local function getPrice()
    local id=player:GetAttribute("TriviaPassId") or 0
    if localQA or id<=0 or checkingPrice then return end
    if id~=seenPassId then
        seenPassId=id;lastPriceCheck=-math.huge;passPrice=nil
    end
    if os.clock()-lastPriceCheck<20 then return end
    lastPriceCheck=os.clock();checkingPrice=true
    task.spawn(function()
        local ok,result=pcall(function() return Marketplace:GetProductInfo(id,Enum.InfoType.GamePass) end)
        checkingPrice=false
        if player:GetAttribute("TriviaPassId")~=id then return end
        if ok and type(result)=="table" and result.IsForSale==true and type(result.PriceInRobux)=="number" and result.PriceInRobux>0 then
            passPrice=result.PriceInRobux
            if not player:GetAttribute("TriviaPremium") then shop.Text="STYLE PACK  •  "..passPrice.." ROBUX  /  cosmetic only";shop.Active=true;shop.AutoButtonColor=true end
        else
            passPrice=nil
            if not player:GetAttribute("TriviaPremium") then shop.Text="STYLE PACK • not available for purchase";shop.Active=false;shop.AutoButtonColor=false end
        end
    end)
end
shop.Activated:Connect(function()
    if localQA then return end
    local id=player:GetAttribute("TriviaPassId") or 0
    if id>0 and seenPassId==id and passPrice and not player:GetAttribute("TriviaPremium") then
        local ok=pcall(function() Marketplace:PromptGamePassPurchase(player,id) end)
        if not ok then lastPriceCheck=-math.huge;getPrice() end
    end
end)
local function careerUpdate()
    local xp=player:GetAttribute("TriviaXP") or 0
    local level=player:GetAttribute("TriviaLevel") or 1
    local premium=player:GetAttribute("TriviaPremium")==true
    local passes={};for _,item in ipairs(ShopConfig.Passes) do passes[item.key]=player:GetAttribute(ShopConfig.attribute(item.key))==true end
    local ok,clubData=pcall(function() return Http:JSONDecode(player:GetAttribute("TriviaClub") or "{}") end)
    local unlockedCosmetics=ok and type(clubData)=="table" and clubData.unlocks or {}
    local save=player:GetAttribute("TriviaSave") or ""
    if localQA then save="STUDIO SESSION ONLY • "..save end
    careerSummary.Text=string.format("LV %d • %s\n%d XP / %d next  |  %d PvP wins  •  %d AI wins",level,Career.title(level),xp,Career.threshold(math.min(100,level+1)),player:GetAttribute("TriviaWins") or 0,player:GetAttribute("TriviaBotWins") or 0)
    local unlocked={}
    for _,id in ipairs(string.split(player:GetAttribute("TriviaTrophies") or "",",")) do unlocked[id]=true end
    local trophies={}
    for _,t in ipairs(Career.Trophies) do if unlocked[t.id] then table.insert(trophies,t.name) end end
    trophyText.Text="TROPHIES "..#trophies.."/"..#Career.Trophies.."  •  "..(#trophies>0 and table.concat(trophies," / ") or "Play a full round to earn your first!").."\n"..save
    for _,r in ipairs(cosmeticButtons) do
        local b,entry=r.button,r.entry
        local spec=Career.CosmeticFields[r.field]
        local equipped=spec and player:GetAttribute(spec.attribute)==entry.id
        local ready=Career.allowed(r.entries,entry.id,level,premium,unlockedCosmetics,passes) and (r.field=="reaction" or save=="Ready" or save=="Saved")
        b.Text=entry.name..(equipped and "  •  EQUIPPED" or ready and "  •  "..(r.field=="reaction" and "PLAY" or "EQUIP") or entry.premium and "  •  STYLE PACK" or entry.pass and "  •  "..ShopConfig.Keys[entry.pass].name or entry.unlock and "  •  CLUB REWARD" or "  •  LV "..entry.level)
        b.Active=ready;b.AutoButtonColor=ready;b.BackgroundColor3=equipped and C(93,74,39) or ready and C(50,67,99) or C(33,40,58)
    end
    local id=player:GetAttribute("TriviaPassId") or 0
    shop.Text=premium and "STYLE PACK • OWNED (cosmetics only)" or passPrice and ("STYLE PACK  •  "..passPrice.." ROBUX  /  cosmetic only") or "STYLE PACK • not available yet"
    shop.Active=id>0 and passPrice~=nil and not premium;shop.AutoButtonColor=shop.Active
    if id>0 and not premium and careerPanel.Visible then getPrice() end
    updatePurchases()
end
careerBtn.Activated:Connect(function() dismissVote();lobbyUI.hide();club.hide();rooms.hide();daily.hideIfIdle();careerPanel.Visible=not careerPanel.Visible;careerUpdate();action:FireServer("premiumRefresh");if careerPanel.Visible and tostring(Input:GetLastInputType()):find("Gamepad") then GuiService.SelectedObject=close end end)
openStation=function(id)
    if daily.isLocked() or not inLobby() then return end
    dismissVote();watching=false
    if refreshView then refreshView() end
    lobbyUI.hide();careerPanel.Visible=false;club.hide();rooms.hide();daily.hideIfIdle()
    if id=="career" then careerPanel.Visible=true;careerUpdate();action:FireServer("premiumRefresh");if tostring(Input:GetLastInputType()):find("Gamepad") then GuiService.SelectedObject=close end
    elseif id=="club" then club.open("missions")
    elseif id=="daily" then daily.open()
    elseif id=="friends" then rooms.open() end
end
for _,item in ipairs(ShopConfig.Passes) do player:GetAttributeChangedSignal(ShopConfig.attribute(item.key)):Connect(careerUpdate) end
player:GetAttributeChangedSignal("TriviaPartyCredits"):Connect(careerUpdate)
for _,attr in ipairs({"TriviaXP","TriviaLevel","TriviaOutfit","TriviaAccessory","TriviaVictory","TriviaTrail","TriviaPet","TriviaBuzzer","TriviaEntrance","TriviaPremium","TriviaPassId","TriviaTrophies","TriviaSave","TriviaWins","TriviaBotWins","TriviaClub"}) do player:GetAttributeChangedSignal(attr):Connect(careerUpdate) end
local votePanel=frame(gui,"CategoryVote",UDim2.new(.5,0,1,-125),UDim2.fromOffset(320,185),dark,10)
votePanel.AnchorPoint=Vector2.new(.5,1);votePanel.Visible=false;votePanel.Active=true;votePanel.ZIndex=30;outline(votePanel,gold,1.3)
local voteScroll=Instance.new("ScrollingFrame");voteScroll.Name="VoteBody";voteScroll.BackgroundTransparency=1;voteScroll.BorderSizePixel=0;voteScroll.ScrollBarThickness=5;voteScroll.ScrollingDirection=Enum.ScrollingDirection.Y;voteScroll.CanvasSize=UDim2.new();voteScroll.ZIndex=31;voteScroll.Parent=votePanel
local voteState={match=nil,open=false}
local voteClose=control("CloseVote","CLOSE",votePanel);voteClose.ZIndex=32
local voteTitle=text(votePanel,"Title",UDim2.fromScale(.04,.03),UDim2.fromScale(.92,.15),"VOTE FOR THE NEXT SHOW",gold,Enum.Font.GothamBlack,16)
local voteButtons={}
local modeButtons={}
local modeTitle=text(voteScroll,"ModeTitle",UDim2.fromScale(.04,.51),UDim2.fromScale(.92,.15),"CHOOSE A GAME MODE",gold,Enum.Font.GothamBlack,15)
voteTitle.ZIndex=31;modeTitle.ZIndex=31
for i=1,3 do
    local b=control("Vote"..i,"",voteScroll);b.Position=UDim2.fromScale(.035+(i-1)*.315,.21);b.Size=UDim2.fromScale(.30,.27)
    voteButtons[i]=b;b.ZIndex=32;b.TextWrapped=true
    b.Activated:Connect(function()
        local item=data.voteOptions and data.voteOptions[i]
        if data.phase=="lobby" and item then action:FireServer("vote",data.matchId,item.id);Audio.event("vote") end
    end)
end
for i=1,4 do
    local b=control("Mode"..i,"",voteScroll);b.Position=UDim2.fromScale(.025+(i-1)*.242,.69);b.Size=UDim2.fromScale(.235,.28);modeButtons[i]=b;b.ZIndex=32;b.TextWrapped=true
    b.Activated:Connect(function()
        local item=data.modeOptions and data.modeOptions[i]
        if data.phase=="lobby" and item then action:FireServer("modeVote",data.matchId,item.id);Audio.event("vote") end
    end)
end
local function otherLobbyDialog()
    for _,name in ipairs({"CareerPanel","DailyCompetition","Clubhouse","FriendsRoom","LobbyWarmup","RoomInvitation"}) do
        local item=gui:FindFirstChild(name)
        if item and item:IsA("GuiObject") and item.Visible then return true end
    end
    return false
end
local function setVoteVisible(value)
    votePanel.Visible=value==true
    if not votePanel.Visible then quick.Visible=true end
    VoteChatGuard.set(votePanel.Visible)
    if not votePanel.Visible and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(votePanel) then GuiService.SelectedObject=nil end
end
dismissVote=function()
    voteState.open=false;setVoteVisible(false)
end
voteClose.Activated:Connect(dismissVote)
modeBtn.Activated:Connect(function()
    if data.phase~="lobby" or data.private or daily.isLocked() then return end
    if votePanel.Visible then dismissVote();return end
    lobbyUI.hide();careerPanel.Visible=false;club.hide();rooms.hide();daily.hideIfIdle()
    voteState.match=data.matchId;voteState.open=true
    if refreshView then refreshView() end
    if votePanel.Visible and tostring(Input:GetLastInputType()):find("Gamepad") then GuiService.SelectedObject=modeButtons[1] end
end)
local function updateVote()
    local selectedMode=player:GetAttribute("TriviaModeVoteMatch")==data.matchId and player:GetAttribute("TriviaModeVote") or nil
    for i,b in ipairs(modeButtons) do
        local item=data.modeOptions and data.modeOptions[i];b.Visible=item~=nil
        if item then b.Text=item.name..(selectedMode==item.id and " ✓" or "");b.BackgroundColor3=selectedMode==item.id and C(38,119,102) or C(50,67,99) end
    end
    local selected=player:GetAttribute("TriviaVoteMatch")==data.matchId and player:GetAttribute("TriviaVote") or nil
    for i,b in ipairs(voteButtons) do
        local item=data.voteOptions and data.voteOptions[i];b.Visible=item~=nil
        if item then b.Text=item.name..(selected==item.id and "\nYOUR VOTE" or "");b.BackgroundColor3=selected==item.id and C(98,76,37) or C(50,67,99) end
    end
end
player:GetAttributeChangedSignal("TriviaVote"):Connect(updateVote)
player:GetAttributeChangedSignal("TriviaModeVote"):Connect(updateVote)
local helpBtn=control("Help","?",quick)
helpBtn.Position=UDim2.fromScale(.82,0);helpBtn.Size=UDim2.fromScale(.18,1)
-- First-show guide uses the real round/zone/reveal state, not a scripted answer.
local tutorialOverride=nil
local function tutorialOn() return Show.tutorial(player:GetAttribute("TriviaTutorialSeen"),tutorialOverride) end
local tutorialMarker=Instance.new("Highlight")
tutorialMarker.Name="LocalTutorialSelection";tutorialMarker.DepthMode=Enum.HighlightDepthMode.Occluded
tutorialMarker.FillTransparency=.88;tutorialMarker.OutlineTransparency=.1;tutorialMarker.Enabled=false;tutorialMarker.Parent=workspace
local approachMarkers={}
for i=1,4 do
    local marker=Instance.new("Highlight")
    marker.Name="LocalGuideApproach"..i;marker.DepthMode=Enum.HighlightDepthMode.Occluded
    marker.FillTransparency=1;marker.OutlineTransparency=.28;marker.OutlineColor=colors[i]
    marker.Enabled=false;marker.Parent=workspace;approachMarkers[i]=marker
end
gui.Destroying:Connect(function() tutorialMarker:Destroy();for _,marker in ipairs(approachMarkers) do marker:Destroy() end end)
local function guideZone(zone)
    local arena=workspace:FindFirstChild("TriviaShowdown")
    local pad=zone and arena and arena:FindFirstChild("Answer "..R.Letters[zone])
    tutorialMarker.Adornee=pad
    tutorialMarker.Enabled=tutorialOn() and data.phase=="question" and not freeLobby() and pad~=nil
    if pad then tutorialMarker.FillColor=colors[zone];tutorialMarker.OutlineColor=colors[zone] end
    local competing=false
    for _,row in ipairs(data.standings or {}) do if row.id==player.UserId and row.competing then competing=true;break end end
    tutorialMarker.Enabled=tutorialMarker.Enabled and competing
    for i,marker in ipairs(approachMarkers) do
        marker.Adornee=arena and arena:FindFirstChild("Answer "..R.Letters[i])
        marker.Enabled=tutorialOn() and competing and data.phase=="question" and not freeLobby() and zone==nil and marker.Adornee~=nil
    end
end
local function tutorialText()
    local enabled=tutorialOn()
    helpBtn.Text=enabled and "GUIDE ON" or "GUIDE"
    if freeLobby() and enabled and not daily.isLocked() then
        local title,body=Show.welcome(player:GetAttribute("TriviaQueued")==true,player:GetAttribute("TriviaAutoJoin")==true,data.private)
        lobbyTitle.Text=title;lobbyStatus.Text=body
    else lobbyTitle.Text="SHOWTIME STUDIO" end
    guideZone(currentZone)
end
helpBtn.Activated:Connect(function()
    tutorialOverride=not tutorialOn()
    tutorialText()
    if refreshView then refreshView() end
end)
player:GetAttributeChangedSignal("TriviaTutorialSeen"):Connect(function()
    tutorialText()
    if refreshView then refreshView() end
end)
local predictor={}
for i,card in ipairs(cards) do
    local b=Instance.new("TextButton");b.Name="Predict";b.Text="";b.BackgroundTransparency=1;b.Size=UDim2.fromScale(1,1);b.Visible=false;b.Parent=card
    predictor[i]=b
    b.Activated:Connect(function()
        if data.phase=="question" then action:FireServer("predict",tostring(data.matchId)..":"..tostring(data.number),i) end
    end)
end
-- Only the mobile question body scrolls; timer, status and show/hide stay fixed.
local scroll=Instance.new("ScrollingFrame")
scroll.Name="ReadableQuestionBody";scroll.BackgroundTransparency=1;scroll.BorderSizePixel=0
scroll.ScrollingDirection=Enum.ScrollingDirection.Y;scroll.ScrollBarThickness=5
scroll.ScrollBarImageColor3=gold;scroll.CanvasSize=UDim2.fromOffset(0,0)
scroll.AutomaticCanvasSize=Enum.AutomaticSize.None;scroll.ClipsDescendants=true;scroll.Visible=false;scroll.Parent=panel
local scrollNotice=text(panel,"ReadMore",UDim2.fromOffset(0,0),UDim2.fromOffset(0,0),"SWIPE TO READ ALL TEXT",gold,Enum.Font.GothamBold,12)
scrollNotice.Visible=false
local bodyObjects={question,category,info,flag,table.unpack(cards)}
local lastScrollQuestion=""
local function measureMobile(key,width,size)
    local label
    if key=="question" or key=="summaryQuestion" then label=question
    elseif key=="info" then label=info
    else label=optionLabels[tonumber(string.match(key,"%d+")) or 1] end
    local result=TextService:GetTextSize(label.Text,size,label.Font,Vector2.new(math.max(20,width),10000))
    return math.ceil(result.Y)+3
end
local listSuppressed=false
local originalPlayerList=true
local function playerListForTouch(touch)
    if touch==listSuppressed then return end
    local ok=pcall(function()
        if touch then originalPlayerList=StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList) end
        if touch then StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
        else StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,originalPlayerList) end
    end)
    if ok then listSuppressed=touch end
end
local function geometry()
    local phase=data.phase
    local studio=freeLobby()
    local width,height=gui.AbsoluteSize.X,gui.AbsoluteSize.Y
    if width<=0 or height<=0 then return end
    local touch=Input.TouchEnabled or width<560
    playerListForTouch(touch)
    local visual=data.question and data.question.visual
    local mobile=not studio and (phase=="question" or phase=="intro" or phase=="reveal") and (Input.TouchEnabled or width<560)
    local g=mobile and MobileLayout.compute(width,height,phase,viewMode,visual~=nil,measureMobile) or Layout.compute(width,height,phase,viewMode,visual~=nil)
    panel.AnchorPoint=mobile and g.side and Vector2.new(1,0) or Vector2.new(.5,0)
    panel.Position=mobile and g.side and UDim2.new(1,-6,0,3) or UDim2.new(.5,0,0,3)
    for _,obj in ipairs(bodyObjects) do local parent=mobile and scroll or panel;if obj.Parent~=parent then obj.Parent=parent end end
    question.TextScaled=not mobile;info.TextScaled=not mobile;category.TextScaled=not mobile
    if mobile then question.TextSize=g.questionSize;info.TextSize=g.answerSize;category.TextSize=12 end
    scroll.Visible=mobile and not g.collapsed;scrollNotice.Visible=mobile and g.overflow
    Camera.setRegion(mobile and g.region or nil)
    local function place(obj,key)
        local r=g.rects[key];obj.Position=UDim2.fromOffset(r.x,r.y);obj.Size=UDim2.fromOffset(r.w,r.h)
    end
    panel.Size=UDim2.fromOffset(g.width,g.height)
    if mobile then
        place(scroll,"scroll");place(scrollNotice,"scrollNotice")
        scroll.CanvasSize=UDim2.new(1,0,0,g.canvas);scroll.ScrollingEnabled=g.overflow
        local key=tostring(data.matchId)..":"..phase..":"..tostring(data.number)
        if key~=lastScrollQuestion then scroll.CanvasPosition=Vector2.zero;lastScrollQuestion=key end
    else lastScrollQuestion="" end
    if data.mode=="team" then
        score.Size=UDim2.fromOffset(math.min(width-20,width<560 and math.floor(width*.76) or 390),36)
        points.Size=UDim2.fromScale(.64,.96);stats.Position=UDim2.fromScale(.67,.05);stats.Size=UDim2.fromScale(.31,.9)
    else
        score.Size=UDim2.new(.43,0,0,32)
        points.Size=UDim2.fromScale(.48,.96);stats.Position=UDim2.fromScale(.52,.05);stats.Size=UDim2.fromScale(.46,.9)
    end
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
        local label=optionLabels[i];local pill=card:FindFirstChild("LetterPill")
        label.TextScaled=not mobile
        if mobile then
            label.TextSize=g.answerSize;label.Position=UDim2.fromOffset(32,5);label.Size=UDim2.new(1,-37,1,-10)
            pill.Position=UDim2.new(0,4,.5,-15);pill.Size=UDim2.fromOffset(24,30)
        else
            label.Position=UDim2.fromScale(.205,.05);label.Size=UDim2.fromScale(.77,.9)
            pill.Position=UDim2.fromScale(.025,.1);pill.Size=UDim2.fromScale(.15,.8)
        end
        card.Visible=questionPhase==true and not g.collapsed
    end
    question.Visible=not g.collapsed
    info.Visible=not questionPhase and not g.collapsed
    category.Visible=not g.collapsed and g.rects.category.h>0 or (not mobile and g.wide)
    toggle.Visible=live or mobile
    expand.Visible=(live or mobile) and not g.collapsed
    toggle.Text=g.collapsed and "SHOW" or "HIDE"
    expand.Text=g.expanded and "SMALL" or mobile and "READ +" or "LARGE"
    panel.Visible=not studio;score.Visible=not studio
    local finale=phase=="results" and resultsViewing and not daily.isLocked() and not otherLobbyDialog()
    resultPanel.Visible=finale
    if finale then panel.Visible=false;score.Visible=false end
    lobbyBanner.Visible=studio and not finale
    board.Visible=not studio and (phase=="lobby" or phase=="waiting") and width>=850
    local lobby=studio or phase=="lobby" or phase=="waiting" or phase=="results"
    local roomSetup=player:GetAttribute("TriviaRoomSetup")==true
    local dailyBusy=daily.isLocked() or player:GetAttribute("TriviaDailyBusy")==true
    careerBtn.Visible=lobby and not dailyBusy and not roomSetup;clubBtn.Visible=careerBtn.Visible;roomBtn.Visible=(lobby or roomSetup) and not dailyBusy
    dailyBtn.Visible=lobby and not data.private and not dailyBusy and not roomSetup
    local active=false
    for _,r in ipairs(data.standings or {}) do if r.id==player.UserId and r.active and not r.eliminated then active=true;break end end
    practiceBtn.Visible=not data.private and not dailyBusy and not roomSetup and (lobby or not active)
    practiceBtn.Text=showLive() and inLobby() and "WARM-UP" or "PRACTICE"
    queueBtn.Visible=(inLobby() or phase=="results") and not data.private and not dailyBusy and not roomSetup and (not active or phase=="results" or phase=="lobby")
    autoBtn.Visible=queueBtn.Visible
    local queued=player:GetAttribute("TriviaQueued")==true
    local auto=player:GetAttribute("TriviaAutoJoin")==true
    queueBtn.Text=queued and "LEAVE QUEUE" or "JOIN NEXT"
    queueBtn.BackgroundColor3=queued and C(36,117,100) or C(87,57,113)
    autoBtn.Text=auto and "AUTO: ON" or "AUTO: OFF"
    autoBtn.BackgroundColor3=auto and C(36,117,100) or C(50,67,99)
    camBtn.Visible=not inLobby() or showLive() or phase=="results"
    camBtn.Text=phase=="results" and "RESULTS" or inLobby() and (watching and "LOBBY VIEW" or "WATCH") or (Camera.enabled() and "ARENA" or "FOLLOW")
    helpBtn.Visible=phase~="results" and not roomSetup and not dailyBusy
    lobbyUI.arena(active and not lobby)
    local canVote=phase=="lobby" and not data.private and #(data.voteOptions or {})>0 and not dailyBusy and not roomSetup
    modeBtn.Visible=canVote
    if not canVote then dismissVote();voteState.match=nil
    else
        if voteState.match~=data.matchId then voteState.match=data.matchId;voteState.open=not tutorialOn() and not otherLobbyDialog() end
        if otherLobbyDialog() then voteState.open=false end
        setVoteVisible(voteState.open)
    end
    modeBtn.Text=votePanel.Visible and "CLOSE VOTE" or "VOTE / MODES"
    modeBtn.BackgroundColor3=C(92,73,40)
    local buttons={}
    for _,b in ipairs({modeBtn,camBtn,soundBtn,queueBtn,autoBtn,practiceBtn,careerBtn,clubBtn,dailyBtn,roomBtn,helpBtn}) do if b.Visible then table.insert(buttons,b) end end
    local dock=LobbyLayout.quickGeometry(width,height,#buttons,touch,mobile and not lobby)
    quick.AnchorPoint=Vector2.new(.5,1);quick.Position=UDim2.new(.5,0,1,-42)
    score.AnchorPoint=Vector2.new(.5,1);score.Position=UDim2.new(.5,0,1,-6)
    if mobile and not lobby then
        score.Size=UDim2.fromOffset(math.min(200,math.floor(width*.58)),32)
        if g.side then
            dock=LobbyLayout.arenaDock(width,height,g.width,#buttons)
            quick.AnchorPoint=Vector2.zero;quick.Position=UDim2.fromOffset(dock.x,dock.y)
            score.AnchorPoint=Vector2.zero;score.Position=UDim2.fromOffset(dock.x,dock.scoreY)
            score.Size=UDim2.fromOffset(math.min(200,dock.width),32)
            g.region.top=math.min(g.region.bottom-28,dock.scoreY+38)
            Camera.setRegion(g.region)
        end
    end
    quick.Size=UDim2.fromOffset(dock.width,dock.height)
    for i,b in ipairs(buttons) do
        local col=(i-1)%dock.cols;local row=math.floor((i-1)/dock.cols)
        b.Position=UDim2.fromOffset(math.floor(col*dock.width/dock.cols)+2,row*dock.rowHeight+2)
        b.Size=UDim2.fromOffset(math.floor(dock.width/dock.cols)-4,dock.rowHeight-4)
    end
    local ballot=LobbyLayout.voteGeometry(width,height,dock.height)
    quick.Visible=not finale and not (votePanel.Visible and ballot.hideDock)
    votePanel.Position=UDim2.new(.5,0,1,-ballot.bottom);votePanel.Size=UDim2.fromOffset(ballot.width,ballot.height)
    voteScroll.Position=UDim2.fromOffset(ballot.scroll.x,ballot.scroll.y)
    voteScroll.Size=UDim2.fromOffset(ballot.scroll.w,ballot.scroll.h)
    voteScroll.CanvasSize=UDim2.new(1,0,0,ballot.canvas);voteScroll.ScrollingEnabled=ballot.overflow
    local function placeBallot(obj,name)
        local r=ballot.rects[name];obj.Position=UDim2.fromOffset(r.x,r.y);obj.Size=UDim2.fromOffset(r.w,r.h)
    end
    placeBallot(voteTitle,"title");placeBallot(voteClose,"close");placeBallot(modeTitle,"modeTitle")
    for i,b in ipairs(voteButtons) do placeBallot(b,"theme"..i) end
    for i,b in ipairs(modeButtons) do placeBallot(b,"mode"..i) end
    if not lobby then careerPanel.Visible=false;daily.hideIfIdle();club.hide() end
    rooms.phase(not lobby and not roomSetup)
    updateVote();tutorialText()
    if finale then
        local more=#(data.winners or {})>3
        local g=Show.resultLayout(width,height,more)
        resultMore.Visible=more
        resultPanel.AnchorPoint=g.side and Vector2.new(1,0) or Vector2.new(.5,0)
        resultPanel.Position=g.side and UDim2.new(1,-4,0,4) or UDim2.new(.5,0,0,4)
        resultPanel.Size=UDim2.fromOffset(g.width,g.height)
        local function put(obj,key) local r=g.rects[key];obj.Position=UDim2.fromOffset(r.x,r.y);obj.Size=UDim2.fromOffset(r.w,r.h) end
        put(resultsTitle,"title");put(resultSummary,"summary");put(resultClock,"clock")
        for i,card in ipairs(podium) do put(card.card,"card"..i) end
        put(resultAgain,"again");put(resultClose,"close");put(resultSound,"sound");if more then put(resultMore,"more") end
        local queued=player:GetAttribute("TriviaQueued")==true
        resultAgain.Text=data.private and "NEXT PRIVATE SHOW" or queued and "NEXT SHOW QUEUED" or "PLAY AGAIN"
        resultAgain.Active=not data.private and not queued;resultAgain.AutoButtonColor=resultAgain.Active;resultAgain.Selectable=resultAgain.Active
        resultSound.Text=Audio.enabled() and "SOUND ON" or "MUTED"
        Camera.setPodiumRegion(g.region)
    else Camera.setPodiumRegion(nil) end
    if phase=="results" then Camera.phase(finale and "results" or "waiting") end
    eventLabel.Visible=not studio and width>=850 and not live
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
Input.InputBegan:Connect(function(input,processed)
    if processed or daily.isLocked() then return end
    if input.KeyCode==Enum.KeyCode.ButtonR1 and (data.phase=="lobby" or data.phase=="waiting" or data.phase=="results") then
        GuiService.SelectedObject=modeBtn.Visible and modeBtn or careerBtn.Visible and careerBtn or roomBtn.Visible and roomBtn or camBtn
        return
    end
    if data.phase=="question" or data.phase=="intro" then
        if input.KeyCode==Enum.KeyCode.ButtonY then viewMode=viewMode=="collapsed" and "compact" or "collapsed";geometry()
        elseif input.KeyCode==Enum.KeyCode.ButtonX then viewMode=viewMode=="expanded" and "compact" or "expanded";geometry() end
    end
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
    stats.TextColor3=ice
    if data.mode=="survival" then
        stats.Text=s.active and ((s.lives or 0).." LIVES  /  "..s.correct.." CORRECT") or "SURVIVAL SHOWDOWN"
        stats.TextColor3=(s.lives or 0)<=1 and coral or green
        return
    elseif data.mode=="rapid" then stats.Text=s.correct.." / 5  •  "..s.streak.." STREAK";return end
    if data.mode=="team" and data.team then
        points.Text=string.format("RED %.2f  /  BLUE %.2f",data.team[1].average,data.team[2].average)
        points.TextScaled=true
        stats.Text=s.team and ((s.team==1 and "RED" or "BLUE").."  •  "..s.points.." PTS") or "TEAM SHOWDOWN"
        stats.TextColor3=s.team==1 and coral or s.team==2 and C(104,184,255) or ice
        return
    end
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
local function showPodium(rows,immediate)
    podiumVersion+=1
    local version=podiumVersion
    local winnerSet={}
    for _,id in ipairs(data.winners or {}) do winnerSet[id]=true end
    local ranked=Season.podium(rows,data.winners or {},data.mode,data.played)
    local page,pages,number=Show.podiumPage(ranked,data.winners or {},podiumPage)
    podiumPage=number;resultMore.Text=number.."/"..pages.." WINNERS"
    for i,card in ipairs(podium) do
        local row=page[i];card.card.Visible=false;card.scale.Scale=.92
        if row then
            card.label.Text=Show.podiumLabel(row,data.winners or {},data.mode)
            card.label.TextColor3=winnerSet[row.id] and gold or muted
            local function reveal()
                if podiumVersion~=version or data.phase~="results" then return end
                card.card.Visible=true
                if reducedMotion() then card.scale.Scale=1
                else Tween:Create(card.scale,TweenInfo.new(.22,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play() end
            end
            if immediate or reducedMotion() then reveal() else task.delay(Show.Ceremony.reveal+(3-i)*.20,reveal) end
            card.edge.Color=winnerSet[row.id] and gold or C(78,99,143)
            card.name.Text=(winnerSet[row.id] and "★ " or "")..row.name
            card.points.Text=tostring(row.points).." PTS"
            card.avatar.Image=""
            card.avatar.BackgroundColor3=row.bot and C(80,155,171) or C(52,69,108)
            card.botFace.Visible=row.bot==true
            if not row.bot then
                task.spawn(function()
                    if localQA then return end
                    local ok,uri=pcall(function() return Players:GetUserThumbnailAsync(row.id,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size150x150) end)
                    if ok and podiumVersion==version then card.avatar.Image=uri end
                end)
            end
        end
    end
end
resultMore.Activated:Connect(function()
    if data.phase~="results" or not resultsViewing then return end
    local pages=math.max(1,math.ceil(#(data.winners or {})/3))
    podiumPage=podiumPage%pages+1
    showPodium(data.standings or {},true)
end)
local function resultProgress(row)
    local summary=Show.personal(row,data.private)
    if data.private or not row.active then return summary end
    local raw=player:GetAttribute("TriviaResultProgress")
    local ok,r=pcall(function() return Http:JSONDecode(raw or "{}") end)
    if not ok or type(r)~="table" or r.matchId~=data.matchId then return summary end
    if r.state=="failed" then return summary.." • SAVE UNAVAILABLE" end
    if r.state~="saved" then return summary end
    local milestones={}
    if (r.xp or 0)>0 then table.insert(milestones,"+"..r.xp.." XP") end
    if r.levelUp then table.insert(milestones,"LEVEL "..r.level) end
    if #(r.trophies or {})>0 then table.insert(milestones,#r.trophies.." NEW TROPHIES") end
    if #(r.unlocks or {})>0 then table.insert(milestones,#r.unlocks.." NEW REWARDS") end
    if r.graduated then table.insert(milestones,"GUIDE COMPLETE!") end
    return #milestones>0 and summary.."\n"..table.concat(milestones," • ") or summary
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
    if changed then
        phaseLength=math.max(.1,(data.deadline or 0)-workspace:GetServerTimeNow());prevKey=key;currentZone=nil;lastTick=-1
        if data.phase=="question" and (Input.TouchEnabled or gui.AbsoluteSize.X<560) then viewMode="compact" end
    end
    if changed then
        if data.phase=="results" then
            local r=own()
            resultsViewing=(r.active or not inLobby() or watching) and not daily.isLocked() and not otherLobbyDialog()
            -- Keep the contestant’s existing arena/follow camera preference.
            if reducedMotion() or not resultsViewing then action:FireServer("skipCeremony",data.matchId) end
        else resultsViewing=false;confetti:ClearAllChildren() end
    end
    Camera.phase((daily.isLocked() or freeLobby()) and "waiting" or data.phase)
    Audio.setLobby(freeLobby())
    if not freeLobby() then Audio.phase(key) elseif not daily.isLocked() then Audio.phase("studio") end
    Audio.start()
    if changed and freeLobby() and data.phase=="results" then Audio.ambient("crowd") end
    eventLabel.Text=string.upper((data.mode=="survival" and "Survival Showdown" or data.mode=="rapid" and "Rapid Fire" or data.mode=="team" and "Team Showdown" or "Classic").." / "..(data.event or "Mixed"))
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
        seg.Visible=i<=(data.total or R.Rounds)
        seg.BackgroundColor3=i<n and C(70,174,146) or i==n and gold or C(54,69,99)
    end
    if isIntro and q then
        eyebrow.Text=data.spec.tiebreak and "SUDDEN DEATH" or string.format("Q %02d / %02d",data.number,data.total)
        category.Text=string.upper(q.tier).."  /  "..(data.spec.tiebreak and "TIED LEADERS" or tostring(data.spec.multiplier).."× POINTS")
        question.Text=string.upper(q.category)
        info.Text=data.mode=="survival" and "Three lives. A wrong or skipped answer costs one." or data.mode=="rapid" and "Nine seconds to pick. Five questions." or data.spec.speed and "Think fast. Shorter clock!" or data.spec.tiebreak and "One more question to break the tie." or "Get ready to choose a platform."
        if tutorialOn() and s.competing then info.Text=Show.intro(data.mode,data.number,data.spec) end
        status.Text=s.competing and "GET READY" or "SPECTATOR • predict the answer"
        if changed and not freeLobby() then Audio.event("ready",key..":ready") end
    elseif isQuestion and q then
        eyebrow.Text=data.spec.tiebreak and "TIEBREAKER" or string.format("Q %02d / %02d",data.number,data.total)
        category.Text=string.upper(q.category).."  /  "..string.upper(q.tier)
        question.Text=q.prompt
        status.Text=s.competing and (tutorialOn() and Show.choice(currentZone,R.Letters,data.number) or currentZone and ("ON "..R.answerLabel(currentZone).." • CHANGE OR STAY TO LOCK") or "Move to A, B, C or D") or "SPECTATOR • tap an answer"
        if changed and not freeLobby() then Audio.event("question",key..":start") end
    elseif isReveal and q then
        eyebrow.Text=data.teamSwing and ((data.teamSwing==1 and "RED" or "BLUE").." TAKES LEAD!") or "THE ANSWER IS"
        category.Text=string.upper(q.category)
        question.Text=R.answerLabel(q.correct).."  /  "..q.answers[q.correct];question.TextColor3=green
        local picks=data.distribution or {0,0,0,0}
        category.Text=string.format("PICKS  A %d  •  B %d  •  C %d  •  D %d%s",picks[1],picks[2],picks[3],picks[4],(data.skipped or 0)>0 and ("  •  "..data.skipped.." skipped") or "")
        info.Text=q.explanation
        local r=(data.results or {})[tostring(player.UserId)]
        if data.mode=="survival" and s.active and s.lives==0 then
            status.Text="OUT OF LIVES • WATCH OR EXPLORE";status.TextColor3=coral
        elseif r and r.selection==q.correct then
            status.Text=data.spec.tiebreak and "CORRECT • still in contention" or (R.answerLabel(r.selection).." LOCKED • +"..r.earned.." PTS")
            status.TextColor3=green
        elseif r then status.Text=r.selection==0 and "NO ANSWER LOCKED" or (R.answerLabel(r.selection).." LOCKED • INCORRECT");status.TextColor3=coral
        else
            local prediction=(data.predictions or {})[tostring(player.UserId)]
            if prediction then status.Text=(prediction.correct and "PREDICTION CORRECT" or "PREDICTION MISSED").." / "..prediction.points.." of "..prediction.total;status.TextColor3=prediction.correct and green or coral
            else status.Text="SPECTATOR • predict the next answer" end
        end
        if tutorialOn() and r then
            status.Text=Show.reveal(r.selection,q.correct,r.earned,R.Letters,data.mode,s.lives,data.spec.tiebreak)
            if not data.private and not s.eliminated and not data.spec.tiebreak then
                info.Text=q.explanation.."\n"..Show.guideProgress(s.guideLocks or 0)
            end
        end
        guideZone(nil)
        if changed then
            local prediction=(data.predictions or {})[tostring(player.UserId)]
            if (r or prediction) and not freeLobby() then
                Audio.event("lock",key..":lock")
                task.delay(.19,function()
                    if prevKey~=key or freeLobby() then return end
                    if r then Audio.result(r.selection,q.correct,s.streak,data.mode=="survival" and s.lives==0,data.teamSwing,key..":result")
                    elseif prediction then Audio.event(prediction.correct and "correct" or "wrong",key..":result") end
                end)
            end
        end
    elseif isResults then
        eyebrow.Text="FINAL RESULTS"
        local won=table.find(data.winners or {},player.UserId)~=nil
        local names={}
        for _,id in ipairs(data.winners or {}) do for _,r in ipairs(rows) do if r.id==id then table.insert(names,r.name) end end end
        category.Text=won and "YOU ARE THE CHAMPION" or "SHOWDOWN COMPLETE"
        question.Text=#names>0 and table.concat(names," & ") or "Great round!"
        if data.mode=="team" then
            local side=data.teamWinner or 0
            local name=side==1 and "RED" or "BLUE"
            question.Text=side>0 and (name.." TEAM WINS!") or data.teamResult=="incomplete" and "Team match incomplete" or "Team draw!"
            category.Text=won and "YOUR TEAM WON" or "TEAM SHOWDOWN COMPLETE"
            resultsTitle.Text=side>0 and (name.." TEAM  /  TOP SCORERS") or "TEAM SHOWDOWN  /  TOP SCORERS"
        else resultsTitle.Text=data.mode=="survival" and "SURVIVAL RESULTS" or data.mode=="rapid" and "RAPID FIRE RESULTS" or "FINAL STANDINGS" end
        resultsTitle.Text=Show.outcome(data.mode,data.winners or {},data.teamWinner,data.teamResult,player.UserId)
        if #(data.winners or {})>3 then resultsTitle.Text..=" • "..#data.winners.." WINNERS" end
        resultSummary.Text=resultProgress(s)
        question.TextColor3=gold
        info.Text=s.active and string.format("%d points  •  %d / %d correct  •  %d streak",s.points,s.correct,data.mode=="survival" and s.attempts or data.total or R.Rounds,s.streak) or (player:GetAttribute("TriviaQueued")==true and "You are queued for the next show." or "Join the next show when ready.")
        status.Text="NEXT MATCH SOON  /  "..(player:GetAttribute("TriviaSave") or "")
        if changed then
            podiumPage=1;showPodium(rows,reducedMotion())
            if won and resultsViewing then
                task.delay(reducedMotion() and 0 or Show.Ceremony.champion,function()
                    if prevKey==key and resultsViewing then
                        if not reducedMotion() then celebrate() end
                        Audio.event("victory",key..":winner")
                    end
                end)
            elseif s.active and resultsViewing then Audio.event("finish",key..":finish") end
        end
    else
        eyebrow.Text="EZ TRIVIA / SHOWDOWN"
        category.Text="THE LIVE QUIZ SHOW"
        question.Text=data.private and "Friends-only practice" or data.phase=="lobby" and (data.teamNext and "Next: Team Showdown!" or "Choose the next show!") or "Ready to play?"
        info.Text=data.private and "10 questions • private practice\nNo competitive scores or match rewards. Friends returns to public play." or "10 questions • run onto A, B, C or D\nPractice, daily quiz, Club and hidden stars between matches."
        status.Text="NEXT MATCH STARTING"
    end
    scoreUpdate()
    careerUpdate()
    geometry()
end
refreshView=read
state:GetPropertyChangedSignal("Value"):Connect(read)
player:GetAttributeChangedSignal("TriviaInLobby"):Connect(function()
    watching=false
    Camera.setEnabled(not inLobby() and arenaPreference or false)
    read()
end)
player:GetAttributeChangedSignal("TriviaAutoJoin"):Connect(geometry)
player:GetAttributeChangedSignal("TriviaQueued"):Connect(geometry)
player:GetAttributeChangedSignal("TriviaBest"):Connect(scoreUpdate)
player:GetAttributeChangedSignal("TriviaResultProgress"):Connect(function() if data.phase=="results" then resultSummary.Text=resultProgress(own()) end end)
player:GetAttributeChangedSignal("TriviaSave"):Connect(function()
    if data.phase=="results" then status.Text="NEXT MATCH SOON  /  "..(player:GetAttribute("TriviaSave") or "") end
end)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(geometry)
player:GetAttributeChangedSignal("TriviaDailyBusy"):Connect(function() Camera.phase((player:GetAttribute("TriviaDailyBusy") or freeLobby()) and "waiting" or data.phase);geometry() end)
player:GetAttributeChangedSignal("TriviaRoomSetup"):Connect(geometry)
for _,name in ipairs({"CareerPanel","DailyCompetition","Clubhouse","FriendsRoom","LobbyWarmup","RoomInvitation"}) do
    local dialog=gui:FindFirstChild(name)
    if dialog and dialog:IsA("GuiObject") then dialog:GetPropertyChangedSignal("Visible"):Connect(function() if dialog.Visible then dismissVote();if resultsViewing then resultsViewing=false;confetti:ClearAllChildren();action:FireServer("skipCeremony",data.matchId);geometry() end end end) end
end
geometry()
read()
Run.RenderStepped:Connect(function()
    local remaining=math.max(0,(data.deadline or 0)-workspace:GetServerTimeNow())
    timer.Text=data.deadline and data.deadline>0 and string.format("%02d",math.ceil(remaining)) or "--"
    bar.Size=UDim2.fromScale(math.clamp(remaining/phaseLength,0,1),1)
    bar.BackgroundColor3=remaining<=3 and coral or gold
    timer.TextColor3=remaining<=3 and coral or gold
    local seconds=math.ceil(remaining)
    if data.phase=="results" and resultsViewing then
        local elapsed=math.max(0,R.ResultsSeconds-remaining)
        local step=Show.ceremonyStep(elapsed,reducedMotion())
        if step=="anticipation" then resultsTitle.Text="THE FINAL STANDINGS..."
        elseif step=="finalists" then resultsTitle.Text="MEET THE FINALISTS"
        else
            resultsTitle.Text=Show.outcome(data.mode,data.winners or {},data.teamWinner,data.teamResult,player.UserId)
            if #(data.winners or {})>3 then resultsTitle.Text..=" • "..#data.winners.." WINNERS" end
        end
        resultClock.Text="NEXT SHOW IN "..seconds.."s  •  "..(data.private and "PRACTICE ONLY" or player:GetAttribute("TriviaSave") or "")
    end
    if freeLobby() then
        local auto=player:GetAttribute("TriviaAutoJoin")==true
        local queued=player:GetAttribute("TriviaQueued")==true
        local busy=player:GetAttribute("TriviaDailyBusy")==true or player:GetAttribute("TriviaRoomSetup")==true
        local nextShow=data.phase=="lobby" and ("NEXT SHOW IN "..seconds.."s") or showLive() and "SHOW IN PROGRESS" or data.phase=="results" and ("NEXT SHOW IN "..seconds.."s") or "STUDIO OPEN"
        if tutorialOn() and not busy and (data.phase=="lobby" or data.phase=="waiting") then
            local title,body=Show.welcome(queued,auto,data.private);lobbyTitle.Text=title;lobbyStatus.Text=nextShow.." • "..body
        else lobbyTitle.Text="SHOWTIME STUDIO";lobbyStatus.Text=nextShow.."  •  "..(busy and "ACTIVITY IN PROGRESS" or queued and (auto and "QUEUED • AUTO ON" or "QUEUED • ONE SHOW") or (auto and "SKIPPING NEXT • AUTO ON" or "EXPLORING")) end
        return
    end
    if data.phase=="question" and seconds>=1 and seconds<=3 and seconds~=lastTick then lastTick=seconds;Audio.timer(seconds) end
    if data.phase=="question" and own().competing then
        local char=player.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        local zone=nil
        if root then local p=root.Position;zone=R.zone(p.X,p.Y,p.Z) end
        if zone~=currentZone then
            currentZone=zone
            guideZone(zone)
            if zone and os.clock()-lastChoiceAudio>.6 then Audio.buzzer(player:GetAttribute("TriviaBuzzer"));lastChoiceAudio=os.clock() end
            for i,s in ipairs(outlines) do
                s.Thickness=i==zone and 3 or 1.4
                cards[i].BackgroundColor3=i==zone and colors[i]:Lerp(navy,.55) or navy
            end
            status.Text=tutorialOn() and Show.choice(zone,R.Letters,data.number) or zone and ("ON "..R.answerLabel(zone).." • CHANGE OR STAY TO LOCK") or "RUN TO AN ANSWER PLATFORM"
            status.TextColor3=zone and colors[zone] or ice
        end
        if remaining<=0 then status.Text="LOCKING ANSWERS…";guideZone(nil);for _,marker in ipairs(approachMarkers) do marker.Enabled=false end end
    elseif data.phase=="question" then
        local token=tostring(data.matchId)..":"..tostring(data.number)
        local selected=player:GetAttribute("TriviaPredictionRound")==token and player:GetAttribute("TriviaPrediction") or nil
        for i,s in ipairs(outlines) do s.Thickness=i==selected and 3 or 1.4;cards[i].BackgroundColor3=i==selected and colors[i]:Lerp(navy,.55) or navy end
        status.Text=remaining<=0 and "PREDICTIONS LOCKED" or selected and ("PREDICTING "..R.Letters[selected].." / tap to change") or "SPECTATOR • tap an answer"
        status.TextColor3=selected and colors[selected] or ice
    end
end)
