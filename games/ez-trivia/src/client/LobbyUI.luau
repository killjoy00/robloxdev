local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Gui=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local Players=game:GetService("Players")
local remote=RS:WaitForChild("EZTriviaLobby")
local Audio=require(script.Parent.TriviaAudio)
local FlagView=require(RS.Shared.FlagView)
local C=Color3.fromRGB
local dark=C(17,27,48);local blue=C(44,65,101);local gold=C(255,220,119);local ice=C(235,246,255);local mint=C(110,236,199)
local M={}
local function control(parent,class,name,content,x,y,w,h)
    local p=Instance.new(class);p.Name=name;p.Position=UDim2.fromScale(x,y);p.Size=UDim2.fromScale(w,h);p.BorderSizePixel=0;p.BackgroundColor3=blue;p.ZIndex=81;p.Parent=parent
    if p:IsA("TextLabel") or p:IsA("TextButton") then
        p.Text=content;p.TextColor3=ice;p.TextScaled=true;p.TextWrapped=true;p.Font=Enum.Font.GothamBold
        local size=Instance.new("UITextSizeConstraint");size.MinTextSize=10;size.MaxTextSize=19;size.Parent=p
        if p:IsA("TextLabel") then p.BackgroundTransparency=1 else p.Selectable=true end
    end
    local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=p
    return p
end
function M.mount(gui,openPrizes,onOpen,onStation)
    local panel=control(gui,"Frame","LobbyWarmup","",.5,.50,.88,.58);panel.AnchorPoint=Vector2.new(.5,.5);panel.BackgroundColor3=dark;panel.Visible=false;panel.ZIndex=80
    local cap=Instance.new("UISizeConstraint");cap.MaxSize=Vector2.new(660,425);cap.Parent=panel
    local title=control(panel,"TextLabel","Title","WARM-UP QUIZ",.035,.02,.71,.10);title.TextColor3=gold
    local close=control(panel,"TextButton","Close","CLOSE",.78,.025,.18,.09)
    local subtitle=control(panel,"TextLabel","Subtitle","Three questions. No ranked points.",.035,.14,.93,.11)
    local question=control(panel,"TextLabel","Question","",.035,.26,.93,.20)
    local visual=Instance.new("Frame");visual.Name="Arcade Flag";visual.Position=UDim2.fromScale(.06,.26);visual.Size=UDim2.fromScale(.25,.20);visual.BackgroundTransparency=1;visual.ZIndex=82;visual.Visible=false;visual.Parent=panel
    local score=control(panel,"TextLabel","Result","",.035,.87,.93,.10);score.TextColor3=gold
    local retry=control(panel,"TextButton","Retry","PLAY AGAIN",.18,.58,.64,.13);retry.Visible=false
    local prizes=control(panel,"TextButton","Prizes","VIEW PRIZES",.18,.73,.64,.12);prizes.Visible=false
    local toast=control(gui,"TextLabel","DiscoveryToast","",.5,.19,.80,.055);toast.AnchorPoint=Vector2.new(.5,0);toast.BackgroundTransparency=.05;toast.BackgroundColor3=dark;toast.TextColor3=gold;toast.ZIndex=90;toast.Visible=false
    local toastCap=Instance.new("UISizeConstraint");toastCap.MaxSize=Vector2.new(430,50);toastCap.Parent=toast
    local version=0
    local function notice(text)
        if not text or text=="" then return end
        version+=1;local v=version;toast.Text=text;toast.Visible=true
        task.delay(3,function() if version==v then toast.Visible=false end end)
    end
    local state={phase="closed"};local buttons={};local clicked=false;local lastCue=""
    for i=1,4 do
        local b=control(panel,"TextButton","Answer"..i,"",.035+((i-1)%2)*.47,.49+math.floor((i-1)/2)*.18,.455,.16);buttons[i]=b
        b.Activated:Connect(function()
            if state.phase=="question" and not clicked and workspace:GetServerTimeNow()<state.deadline then
                clicked=true
                remote:FireServer("answer",state.token,state.index,i)
                Audio.buzzer(Players.LocalPlayer:GetAttribute("TriviaBuzzer"))
            end
        end)
    end
    local function hide(tell)
        if tell and panel.Visible and state.phase~="complete" then remote:FireServer("close") end
        panel.Visible=false;state={phase="closed"};clicked=false;lastCue=""
        if Gui.SelectedObject and Gui.SelectedObject:IsDescendantOf(panel) then Gui.SelectedObject=nil end
    end
    local api={}
    function api.hide() hide(true) end
    function api.queue(value) remote:FireServer("queue",value) end
    function api.autoJoin(value) remote:FireServer("autoJoin",value) end
    function api.open(handoff)
        if panel.Visible then api.hide();return end
        remote:FireServer("open","warmup",handoff==true)
    end
    function api.arena(active) if active and panel.Visible then api.hide() end end
    close.Activated:Connect(api.hide)
    retry.Activated:Connect(function() if state.phase=="complete" then remote:FireServer("open",state.game) end end)
    prizes.Activated:Connect(function() hide(true);openPrizes() end)
    remote.OnClientEvent:Connect(function(s)
        if type(s)~="table" then return end
        if s.phase=="notice" then notice(s.message);return end
        if s.phase=="prizes" then hide(true);openPrizes();return end
        if s.phase=="station" then hide(true);if onStation then onStation(s.station) end;return end
        if s.phase=="closed" then hide(false);notice(s.message);return end
        if s.phase~="question" and s.phase~="reveal" and s.phase~="complete" then return end
        if not panel.Visible then onOpen() end
        panel.Visible=true;state=s;clicked=false
        local cue=tostring(s.token or s.index or s.total)..":"..s.phase..":"..tostring(s.deadline or s.selected or s.correct)
        if cue~=lastCue then
            lastCue=cue
            if s.phase=="question" then Audio.event("question")
            elseif s.phase=="reveal" then Audio.result(s.selected,s.question.correct,0,false,false)
            elseif s.phase=="complete" then Audio.event(s.perfect and "victory" or "finish") end
        end
        local done=s.phase=="complete"
        retry.Visible=done;prizes.Visible=done
        local gameName=s.game=="lightning" and "LIGHTNING QUIZ" or s.game=="flags" and "FLAG QUEST" or "WARM-UP"
        local total=s.total or 3
        title.Text=done and gameName.." COMPLETE" or gameName.."  /  "..s.index.." OF "..total
        subtitle.Text=done and "No ranked points or XP. Play the main arena to progress." or s.question.category.."  •  PRACTICE"
        question.Text=done and (s.correct==total and "Perfect! Check your prize collection." or (s.correct.." / "..total.." correct — try again!")) or (s.phase=="reveal" and s.question.explanation or s.question.prompt)
        local art=not done and s.question.visual or nil
        local previous=visual:FindFirstChildOfClass("UIAspectRatioConstraint");if previous then previous:Destroy() end
        FlagView.draw(visual,art)
        for _,pixel in ipairs(visual:GetChildren()) do if pixel.Name=="FlagPixel" then pixel.ZIndex=83 end end
        if art then
            local ratio=art.w/art.h
            local fit=Instance.new("UIAspectRatioConstraint");fit.AspectRatio=ratio;fit.Parent=visual
            visual.Position=UDim2.fromScale(.06,.26);visual.Size=UDim2.fromScale(.25,.20)
            question.Position=UDim2.fromScale(.34,.26);question.Size=UDim2.fromScale(.62,.20)
        else question.Position=UDim2.fromScale(.035,.26);question.Size=UDim2.fromScale(.93,.20) end
        question.TextColor3=done and s.correct==total and mint or ice
        score.Text=done and "Explore the studio to discover more prizes." or s.phase=="reveal" and (s.selected==s.question.correct and "CORRECT!" or "ANSWER: "..s.question.answers[s.question.correct]) or ""
        for i,b in ipairs(buttons) do
            b.Visible=not done;b.Active=s.phase=="question";b.AutoButtonColor=b.Active;b.Selectable=b.Active
            if not done then
                b.Text=({"A","B","C","D"})[i].."  "..s.question.answers[i]
                b.BackgroundColor3=s.phase=="reveal" and i==s.question.correct and C(37,124,91) or blue
            end
        end
        if tostring(Input:GetLastInputType()):find("Gamepad") then Gui.SelectedObject=s.phase=="question" and buttons[1] or close end
    end)
    Run.RenderStepped:Connect(function()
        if panel.Visible and state.phase=="question" then score.Text=clicked and "ANSWER SENT" or math.ceil(math.max(0,state.deadline-workspace:GetServerTimeNow())).."s  •  Perfect score earns a prize" end
    end)
    return api
end
return M
