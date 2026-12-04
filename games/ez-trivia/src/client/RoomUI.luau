local RS=game:GetService("ReplicatedStorage")
local Input=game:GetService("UserInputService")
local GuiService=game:GetService("GuiService")
local Season=require(RS.Shared.Season)
local remote=RS:WaitForChild("EZTriviaRooms")
local M={}
local C=Color3.fromRGB
local dark=C(17,27,48);local slate=C(37,54,83);local gold=C(255,220,119);local ice=C(236,245,255)
local function shape(p)
    local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,8);c.Parent=p
end
local function control(parent,class,name,content,x,y,w,h)
    local p=Instance.new(class);p.Name=name;p.Position=UDim2.fromScale(x,y);p.Size=UDim2.fromScale(w,h);p.BorderSizePixel=0;p.BackgroundColor3=slate;p.ZIndex=61;p.Parent=parent
    if p:IsA("TextLabel") or p:IsA("TextButton") then
        p.Text=content;p.TextColor3=ice;p.TextScaled=true;p.TextWrapped=true;p.Font=Enum.Font.GothamBold
        local t=Instance.new("UITextSizeConstraint");t.MinTextSize=10;t.MaxTextSize=17;t.Parent=p
        if p:IsA("TextLabel") then p.BackgroundTransparency=1 else p.Selectable=true;shape(p) end
    end
    return p
end
function M.mount(gui)
    local panel=control(gui,"Frame","FriendsRoom","",.5,.48,.90,.72);panel.AnchorPoint=Vector2.new(.5,.5);panel.BackgroundColor3=dark;panel.Visible=false;panel.ZIndex=60;shape(panel)
    local cap=Instance.new("UISizeConstraint");cap.MaxSize=Vector2.new(690,530);cap.Parent=panel
    local title=control(panel,"TextLabel","Title","FRIENDS-ONLY ROOM",.04,.02,.73,.085);title.TextColor3=gold
    local close=control(panel,"TextButton","Close","CLOSE",.80,.02,.16,.08)
    local status=control(panel,"TextLabel","Status","Invite Roblox friends in this server. Private matches do not earn competitive rewards.",.04,.12,.92,.13)
    local event,pace,bots=1,"normal",true
    local eventBtn=control(panel,"TextButton","Category","",.04,.27,.54,.09)
    local paceBtn=control(panel,"TextButton","Pace","",.60,.27,.36,.09)
    local botBtn=control(panel,"TextButton","Bots","",.04,.38,.44,.09)
    local save=control(panel,"TextButton","Save","SET ROOM OPTIONS",.50,.38,.46,.09)
    local list=Instance.new("ScrollingFrame");list.Name="Friends";list.Position=UDim2.fromScale(.04,.50);list.Size=UDim2.fromScale(.92,.31);list.BackgroundTransparency=1;list.BorderSizePixel=0;list.AutomaticCanvasSize=Enum.AutomaticSize.Y;list.CanvasSize=UDim2.fromOffset(0,0);list.ScrollBarThickness=6;list.ZIndex=61;list.Parent=panel
    local layout=Instance.new("UIListLayout");layout.Padding=UDim.new(0,5);layout.SortOrder=Enum.SortOrder.LayoutOrder;layout.Parent=list
    local launch=control(panel,"TextButton","Launch","START PRIVATE MATCH",.04,.84,.92,.12)
    local private=false
    local inviteId=nil
    local accepted={}
    local toast=control(gui,"Frame","RoomInvitation","",.5,.19,.85,.17);toast.AnchorPoint=Vector2.new(.5,0);toast.BackgroundColor3=dark;toast.Visible=false;toast.ZIndex=70;shape(toast)
    local toastCap=Instance.new("UISizeConstraint");toastCap.MaxSize=Vector2.new(440,122);toastCap.Parent=toast
    local inviteText=control(toast,"TextLabel","Message","",.04,.06,.92,.42);inviteText.ZIndex=71
    local accept=control(toast,"TextButton","Accept","ACCEPT",.04,.55,.44,.37);accept.ZIndex=72
    local decline=control(toast,"TextButton","Decline","DECLINE",.52,.55,.44,.37);decline.ZIndex=72
    local function labels()
        eventBtn.Text=Season.Events[event].name
        paceBtn.Text="PACE: "..string.upper(pace)
        botBtn.Text="SOLO AI: "..(bots and "ON" or "OFF")
    end
    eventBtn.Activated:Connect(function() event=event%#Season.Events+1;labels() end)
    paceBtn.Activated:Connect(function() pace=pace=="normal" and "quick" or pace=="quick" and "relaxed" or "normal";labels() end)
    botBtn.Activated:Connect(function() bots=not bots;labels() end)
    save.Activated:Connect(function() remote:FireServer("configure",event,pace,bots) end)
    launch.Activated:Connect(function() remote:FireServer(private and "leave" or "start") end)
    accept.Activated:Connect(function() if inviteId then remote:FireServer("accept",inviteId) end;toast.Visible=false;inviteId=nil end)
    decline.Activated:Connect(function() remote:FireServer("decline");toast.Visible=false;inviteId=nil end)
    local api={}
    function api.hide()
        if panel.Visible then remote:FireServer("close") end
        panel.Visible=false
        if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then GuiService.SelectedObject=nil end
    end
    function api.open()
        if panel.Visible then api.hide();return end
        panel.Visible=true;remote:FireServer("open");labels()
        if tostring(Input:GetLastInputType()):find("Gamepad") then GuiService.SelectedObject=close end
    end
    function api.phase(active)
        if active then api.hide();toast.Visible=false end
    end
    close.Activated:Connect(api.hide)
    remote.OnClientEvent:Connect(function(s)
        if type(s)~="table" then return end
        if s.kind=="notice" then status.Text=s.message or "";return end
        if s.kind=="invite" then
            inviteId=s.id;inviteText.Text=(s.host or "A friend").." invited you to a friends-only room.";toast.Visible=true
            local id=inviteId;task.delay(45,function() if inviteId==id then toast.Visible=false;inviteId=nil end end)
            return
        end
        if s.kind~="room" then return end
        private=s.private==true
        if s.settings then event=s.settings.event;pace=s.settings.pace;bots=s.settings.bots end
        labels()
        for _,child in ipairs(list:GetChildren()) do if child~=layout then child:Destroy() end end
        for _,b in ipairs({eventBtn,paceBtn,botBtn,save,list}) do b.Visible=not private end
        launch.Text=private and "RETURN TO PUBLIC MATCHES" or "START PRIVATE MATCH"
        accepted=s.accepted or {}
        status.Text=private and ("Private practice: "..Season.Events[event].name.." / "..pace..". No XP or leaderboard rewards.") or ("Set room options, then invite friends in this server. Accepted: "..(#accepted>0 and table.concat(accepted,", ") or "none"))
        if not private then
            for i,entry in ipairs(s.players or {}) do
                local b=control(list,"TextButton","Invite"..i,"INVITE  •  "..entry.name,0,0,1,1);b.Size=UDim2.new(1,-8,0,38);b.LayoutOrder=i
                b.Activated:Connect(function() remote:FireServer("invite",entry.id) end)
            end
        end
    end)
    return api
end
return M
