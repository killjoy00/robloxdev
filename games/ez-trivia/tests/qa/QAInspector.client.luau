-- Separate unpublished QA place only. Captures diagnostics from the real GUI.
local Run=game:GetService("RunService")
assert(Run:IsStudio() and game.PlaceId==0 and game.GameId==0)
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local RS=game:GetService("ReplicatedStorage")
local Http=game:GetService("HttpService")
local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local remote=RS:WaitForChild("EZTriviaQA")
local root=pg:WaitForChild("TriviaShowdown")
local Audio=require(script.Parent.GameClient.TriviaAudio)
local function new(class,parent,props)
    local o=Instance.new(class);for k,v in pairs(props) do o[k]=v end;o.Parent=parent;return o
end
local gui=new("ScreenGui",pg,{Name="EZTriviaLocalInspector",ResetOnSpawn=false,DisplayOrder=100})
local toggle=new("TextButton",gui,{Position=UDim2.new(1,-110,0,4),Size=UDim2.fromOffset(104,44),Text="QA • F8",TextSize=17,Font=Enum.Font.GothamBold,TextColor3=Color3.new(1,1,1),BackgroundColor3=Color3.fromRGB(39,88,109)})
local panel=new("Frame",gui,{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-5,0,53),Size=UDim2.new(.72,0,1,-61),BackgroundColor3=Color3.fromRGB(15,23,41),Visible=false})
new("UISizeConstraint",panel,{MaxSize=Vector2.new(360,750)})
local scroll=new("ScrollingFrame",panel,{Size=UDim2.fromScale(1,1),AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ScrollBarThickness=6,BackgroundTransparency=1})
new("UIListLayout",scroll,{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder})
local order=0
local name="Lobby"
local function btn(label,fn)
    order+=1
    local b=new("TextButton",scroll,{LayoutOrder=order,Size=UDim2.new(1,-8,0,44),Text=label,TextSize=15,TextWrapped=true,Font=Enum.Font.GothamBold,TextColor3=Color3.new(1,1,1),BackgroundColor3=Color3.fromRGB(36,56,85),BorderSizePixel=0})
    b.Activated:Connect(fn)
end
local function visible(o)
    local n=o
    while n do
        if n:IsA("GuiObject") and not n.Visible then return false end
        if n:IsA("LayerCollector") and not n.Enabled then return false end
        n=n.Parent
    end
    return true
end
local function audit()
    local flags,labels,buttons={},0,0
    local extent=root.AbsoluteSize
    local origin=root.AbsolutePosition
    for _,o in ipairs(root:GetDescendants()) do
        if o:IsA("GuiObject") and visible(o) then
            local s=o.AbsoluteSize
            local pos=o.AbsolutePosition-origin
            local scrollAncestor=o:FindFirstAncestorWhichIsA("ScrollingFrame")
            if (o:IsA("TextButton") or o:IsA("ImageButton")) and o.Active and o.Selectable then
                buttons+=1
                if s.X<44 or s.Y<44 then table.insert(flags,{kind="small-target",path=o:GetFullName(),w=s.X,h=s.Y}) end
                if not scrollAncestor and (pos.X<0 or pos.Y<0 or pos.X+s.X>extent.X+2 or pos.Y+s.Y>extent.Y+2) then table.insert(flags,{kind="offscreen",path=o:GetFullName()}) end
            end
            if (o:IsA("TextButton") or o:IsA("TextLabel")) and o.Text~="" and o.TextTransparency<.99 then
                labels+=1
                if not o.TextFits then table.insert(flags,{kind="text-fit",path=o:GetFullName(),text=string.sub(o.Text,1,120)}) end
            end
        end
    end
    local camera=workspace.CurrentCamera
    local summary={fixture=name,width=extent.X,height=extent.Y,renderViewport={camera.ViewportSize.X,camera.ViewportSize.Y},visibleText=labels,activeButtons=buttons,flags=flags,scope="local Studio GUI; inspect screenshot separately"}
    print("EZ_QA_UI "..Http:JSONEncode(summary))
end
btn("Audit visible text and touch targets",audit)
btn("Measure frame times (5 seconds)",function()
    task.spawn(function()
        local samples={};local start=os.clock()
        while os.clock()-start<5 do table.insert(samples,Run.RenderStepped:Wait()*1000) end
        table.sort(samples)
        print("EZ_QA_FRAMES "..Http:JSONEncode({fixture=name,frames=#samples,medianMs=samples[math.max(1,math.floor(#samples*.5))],p95Ms=samples[math.max(1,math.floor(#samples*.95))],device="Studio host, not physical low-end phone"}))
    end)
end)
btn("Hide QA controls for screenshot (F8 restores)",function() panel.Visible=false;toggle.Visible=false end)
btn("Play sound cue sequence",function()
    task.spawn(function()
        for _,cue in ipairs({"vote","ready","question","tick3","tick2","tick1","lock","correct","wrong","streak","eliminated","victory"}) do
            Audio.event(cue);task.wait(cue=="victory" and 2.4 or 1.1)
        end
    end)
end)
for _,fixture in ipairs({"First welcome","First intro","First question","First correct","First missed","First no pick","Shared victory","No winner","Team draw","Survival results","Lobby","Vote","Classic intro","Long question","Flag question","Diagram question","Correct reveal","Wrong reveal","Classic results","Team question","Team results","Survival question","Eliminated","Rapid question","Rapid results","Daily home","Daily question","Daily reveal","Daily finished","Practice question","Lightning question","Flag Quest","Arcade complete","Career","Club","Gallery","Friends","Private practice"}) do
    btn(fixture,function() panel.Visible=false;remote:FireServer(fixture) end)
end
local function togglePanel()
    toggle.Visible=true;panel.Visible=not panel.Visible
end
toggle.Activated:Connect(togglePanel)
UIS.InputBegan:Connect(function(input,used) if not used and input.KeyCode==Enum.KeyCode.F8 then togglePanel() end end)
remote.OnClientEvent:Connect(function(kind,value,serial)
    if kind=="closeDialogs" then
        for _,n in ipairs({"CareerPanel","DailyCompetition","Clubhouse","FriendsRoom","LobbyWarmup","RoomInvitation"}) do local item=root:FindFirstChild(n);if item then item.Visible=false end end
    elseif kind=="fixture" then
        name=value
        task.delay(1.7,function() if name==value then audit() end end)
    end
end)
