local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local GuiService=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local Flags=require(RS.Shared.FlagView)
local Audio=require(script.Parent.TriviaAudio)
local Players=game:GetService("Players")
local remote=RS:WaitForChild("EZTriviaDaily")
local D={}
local C=Color3.fromRGB
local navy=C(20,31,53)
local ink=C(37,51,77)
local ice=C(240,247,255)
local gold=C(255,220,118)
local colors={C(57,151,255),C(247,91,155),C(39,210,181),C(255,174,67)}
local function round(parent,r)
    local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,r);corner.Parent=parent
end
local function make(parent,class,name,x,y,w,h,text,color)
    local o=Instance.new(class);o.Name=name;o.Position=UDim2.fromScale(x,y);o.Size=UDim2.fromScale(w,h);o.BorderSizePixel=0
    o.BackgroundColor3=color or ink;o.ZIndex=41;o.Parent=parent
    if o:IsA("TextLabel") or o:IsA("TextButton") then
        o.Text=text or "";o.TextColor3=ice;o.TextScaled=true;o.TextWrapped=true;o.Font=Enum.Font.GothamBold
        local limit=Instance.new("UITextSizeConstraint");limit.MinTextSize=9;limit.MaxTextSize=20;limit.Parent=o
        if o:IsA("TextLabel") then o.BackgroundTransparency=1 else o.Selectable=true;round(o,7) end
    end
    return o
end
function D.mount(gui)
    local panel=make(gui,"Frame","DailyCompetition",.5,.5,.90,.77,nil,navy)
    panel.AnchorPoint=Vector2.new(.5,.5);panel.Visible=false;panel.ZIndex=40;round(panel,14)
    local limit=Instance.new("UISizeConstraint");limit.MaxSize=Vector2.new(760,540);limit.Parent=panel
    local header=make(panel,"TextLabel","Title",.035,.018,.71,.09,"DAILY SHOWDOWN");header.TextColor3=gold
    local close=make(panel,"TextButton","Close",.78,.025,.18,.075,"CLOSE")
    local desc=make(panel,"TextLabel","Description",.04,.12,.92,.13,"")
    local question=make(panel,"TextLabel","Question",.035,.26,.93,.18,"")
    local flag=make(panel,"Frame","Visual",.37,.26,.26,.21,nil,ice);flag.ClipsDescendants=true;flag.Visible=false
    local score=make(panel,"TextLabel","Score",.035,.88,.93,.10,"");score.TextColor3=gold
    local start=make(panel,"TextButton","Start",.16,.35,.68,.12,"START OFFICIAL ATTEMPT",C(70,104,145))
    local tabs={}
    for i,kind in ipairs({"day","week","season"}) do
        local b=make(panel,"TextButton","Board"..kind,.035+(i-1)*.31,.50,.30,.09,string.upper(kind).." RANKS")
        tabs[i]=b;b.Activated:Connect(function() remote:FireServer("board",kind) end)
    end
    local scroll=make(panel,"ScrollingFrame","RankScroll",.04,.61,.92,.25,nil,navy)
    scroll.BackgroundTransparency=1;scroll.ScrollBarThickness=5;scroll.CanvasSize=UDim2.fromOffset(0,0);scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
    local leaders=make(scroll,"TextLabel","Leaders",0,0,1,0,"")
    leaders.Font=Enum.Font.GothamMedium;leaders.TextScaled=false;leaders.TextSize=16;leaders.AutomaticSize=Enum.AutomaticSize.Y;leaders.TextYAlignment=Enum.TextYAlignment.Top
    local buttons={}
    local state={phase="home"}
    local sent=false;local lastCue="";local lastTick=-1
    local function locked() return state.phase=="question" or state.phase=="reveal" or state.phase=="saving" or state.phase=="starting" end
    for i=1,4 do
        local b=make(panel,"TextButton","Answer"..i,.035+((i-1)%2)*.47,.52+math.floor((i-1)/2)*.17,.455,.15,"",colors[i]:Lerp(navy,.55))
        buttons[i]=b
        b.Activated:Connect(function()
            if state.phase=="question" and not sent and workspace:GetServerTimeNow()<state.deadline then
                sent=true
                Audio.buzzer(Players.LocalPlayer:GetAttribute("TriviaBuzzer"))
                remote:FireServer("answer",state.token,state.index,i)
            end
        end)
    end
    local function render(s)
        local cue=tostring(s.token or s.index or s.day or "")..":"..s.phase..":"..tostring(s.deadline or s.score or "")
        if cue~=lastCue then
            lastCue=cue;sent=false;lastTick=-1
            if s.phase=="question" then Audio.event("question")
            elseif s.phase=="reveal" then Audio.result(s.selected,s.question.correct,0,false,false)
            elseif s.phase=="finished" then Audio.event(s.saved and "finish" or "notice") end
        end
        state=s
        local active=locked()
        close.Visible=not active;start.Visible=s.phase=="home" and s.used==false
        for _,tab in ipairs(tabs) do tab.Visible=not active end
        for i,b in ipairs(buttons) do
            b.Visible=s.phase=="question" or s.phase=="reveal";b.Active=s.phase=="question";b.AutoButtonColor=b.Active
            if b.Visible and s.question then
                b.Text=({"A","B","C","D"})[i].."  "..s.question.answers[i]
                b.BackgroundColor3=s.phase=="reveal" and i==s.question.correct and C(45,133,91) or colors[i]:Lerp(navy,.55)
            end
        end
        question.Visible=s.phase=="question" or s.phase=="reveal"
        flag.Visible=false;scroll.Visible=not active;leaders.Text=""
        score.Text=""
        if tostring(Input:GetLastInputType()):find("Gamepad") and panel.Visible then
            if s.phase=="question" then GuiService.SelectedObject=buttons[1]
            elseif not active then GuiService.SelectedObject=close end
        end
        if s.phase=="home" then
            header.Text="DAILY SHOWDOWN"
            desc.Text=(s.date or "UTC DAILY").."  •  One official 10-question attempt\nSame questions on every server. Leaving ends your attempt."
            if s.used then desc.Text=desc.Text.."\n"..(s.score~=nil and ("Today's score: "..s.score) or "Today's attempt already used.") end
            leaders.Text=s.message or ("Weekly: "..(s.week or 0).."  •  Season: "..(s.season or 0))
        elseif s.phase=="starting" then header.Text="RESERVING ATTEMPT";desc.Text="Checking your official entry…"
        elseif s.phase=="question" or s.phase=="reveal" then
            header.Text="DAILY  /  QUESTION "..s.index.." OF 10"
            desc.Text=s.phase=="reveal" and s.question.explanation or (string.upper(s.question.category).."  •  "..string.upper(s.question.tier).."  •  "..(s.spec and s.spec.multiplier or 1).."×")
            question.Text=s.phase=="reveal" and ("CORRECT: "..s.question.answers[s.question.correct]) or s.question.prompt
            question.TextColor3=s.phase=="reveal" and C(100,244,166) or ice
            if s.question.visual then
                local v=s.question.visual
                Flags.draw(flag,v)
                flag.Visible=true
                local width=math.max(1,panel.AbsoluteSize.X);local height=math.max(1,panel.AbsoluteSize.Y)
                local scale=math.min(width*.28/v.w,height*.22/v.h)
                flag.Size=UDim2.fromOffset(math.floor(v.w*scale),math.floor(v.h*scale))
                flag.Position=UDim2.fromScale(.05,.27)
                question.Position=UDim2.fromScale(.36,.25);question.Size=UDim2.fromScale(.60,.22)
            else
                Flags.draw(flag,nil);question.Position=UDim2.fromScale(.035,.26);question.Size=UDim2.fromScale(.93,.18)
            end
            score.Text=tostring(s.score or 0).." PTS"..(s.earned and ("  /  +"..s.earned) or "")
        elseif s.phase=="saving" then header.Text="SAVING OFFICIAL RESULT";desc.Text=(s.score or 0).." points"
        elseif s.phase=="finished" then header.Text="DAILY COMPLETE";desc.Text=(s.score or 0).." POINTS  •  "..(s.correct or 0).."/10 correct";leaders.Text=s.message or ""
        elseif s.phase=="notice" then header.Text="DAILY SHOWDOWN";desc.Text=s.message or ""
        end
    end
    local lastRequest=0
    local api={}
    function api.open()
        if locked() then panel.Visible=true;return end
        panel.Visible=true;render({phase="home",message="Loading daily status…"});remote:FireServer("open")
    end
    function api.hideIfIdle() if not locked() then panel.Visible=false end end
    function api.isLocked() return locked() end
    start.Activated:Connect(function()
        if state.phase~="home" or state.used~=false or os.clock()-lastRequest<1.2 then return end
        lastRequest=os.clock();render({phase="starting"});remote:FireServer("start")
    end)
    close.Activated:Connect(function() if not locked() then panel.Visible=false end end)
    remote.OnClientEvent:Connect(function(s)
        if type(s)~="table" or not s.phase then return end
        if s.phase=="board" then
            if locked() then return end
            scroll.CanvasPosition=Vector2.zero
            local rows={}
            for i,row in ipairs(s.rows or {}) do table.insert(rows,string.format("%d  %s  %d",i,row.name,row.score)) end
            leaders.Text=not s.available and "Rankings unavailable. Try again." or #rows==0 and "No official scores yet." or table.concat(rows,"\n")
            header.Text=string.upper(s.kind).." LEADERBOARD"
        else
            panel.Visible=true;render(s)
        end
    end)
    Run.RenderStepped:Connect(function()
        if state.phase=="question" and state.deadline then
            local seconds=math.ceil(math.max(0,state.deadline-workspace:GetServerTimeNow()))
            score.Text=sent and "ANSWER SENT" or tostring(state.score or 0).." PTS  •  "..seconds.."s"
            if seconds~=lastTick and seconds>=1 and seconds<=3 then lastTick=seconds;Audio.timer(seconds) end
        end
    end)
    return api
end
return D
