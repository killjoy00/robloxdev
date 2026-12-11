-- Studio inspection panel for the production GUI and station geometry.
-- Never required in a published client. No remotes, purchases or saves.
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local RS=game:GetService("ReplicatedStorage")
local Layout=require(RS:WaitForChild("Shared"):WaitForChild("StarportLayout"))
local F=require(RS:WaitForChild("Shared"):WaitForChild("VisualFixtures"))
local Q={}
local function visible(o)
    local node=o
    while node do
        if node:IsA("GuiObject") and not node.Visible then return false end
        if node:IsA("LayerCollector") and not node.Enabled then return false end
        node=node.Parent
    end
    return true
end
local function rect(o)
    return {x=o.AbsolutePosition.X,y=o.AbsolutePosition.Y,w=o.AbsoluteSize.X,h=o.AbsoluteSize.Y}
end
local function overlap(a,b)
    return a.x<b.x+b.w and b.x<a.x+a.w and a.y<b.y+b.h and b.y<a.y+a.h
end
local function textObject(o) return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") end
local function report(root,gui)
    local errors,notes={},{}
    local count=0
    for _,parent in ipairs({root,gui}) do
        for _,o in ipairs(parent:GetDescendants()) do
            if textObject(o) and visible(o) and o.Text~="" and o.TextTransparency<.99 then
                count+=1
                local label=o:GetFullName().." ["..string.sub(o.Text,1,70).."]"
                if o.TextScaled then table.insert(errors,"Scaled text: "..label) end
                for _,child in ipairs(o:GetChildren()) do
                    if child:IsA("UIStroke") and child.Enabled and child.Transparency<.99 and child.ApplyStrokeMode~=Enum.ApplyStrokeMode.Border then
                        table.insert(errors,"Glyph stroke: "..label)
                    end
                end
                if o.AbsoluteSize.X<1 or o.AbsoluteSize.Y<1 then table.insert(errors,"Zero-size text: "..label)
                elseif not o.TextFits then
                    local target=o.TextTruncate~=Enum.TextTruncate.None and notes or errors
                    table.insert(target,"Text does not fully fit: "..label)
                end
                if o.TextSize<12 then table.insert(notes,"Small text ("..o.TextSize.."): "..label) end
            end
        end
    end
    local names={"ExperienceText","WorldProgress","ExperienceBar","LoadoutSummary","PauseButton","AbilitySlot1","AbilitySlot2","AbilitySlot3","AbilitySlot4"}
    for i,name in ipairs(names) do
        local a=root:FindFirstChild(name)
        if a and visible(a) then
            for j=i+1,#names do
                local b=root:FindFirstChild(names[j])
                if b and visible(b) and overlap(rect(a),rect(b)) then table.insert(errors,name.." overlaps "..names[j]) end
            end
        end
    end
    print(string.format("[Star/Run QA] %dx%d · %d visible text objects · %d errors · %d review notes",root.AbsoluteSize.X,root.AbsoluteSize.Y,count,#errors,#notes))
    for _,line in ipairs(errors) do warn("[Star/Run QA] "..line) end
    for _,line in ipairs(notes) do print("[Star/Run QA review] "..line) end
    return string.format("%d text objects • %d errors • %d review notes (Output)",count,#errors,#notes)
end
local function courseAudit()
    local port=workspace:FindFirstChild("StarportOne")
    if not port then return "Station not loaded" end
    local failures=0
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={port};params.RespectCanCollide=true
    local function issue(s) failures+=1;warn("[Star/Run QA course] "..s) end
    for i,p in ipairs(Layout.Course) do
        local pad=port:FindFirstChild("Gravity pad "..i)
        if not pad or not pad.CanCollide then issue("Missing solid pad "..i) end
        for _,dx in ipairs({-1.6,0,1.6}) do for _,dz in ipairs({-1.4,0,1.4}) do
            local hit=workspace:Raycast(Vector3.new(p.x+dx,p.top+.12,p.z+dz),Vector3.new(0,8,0),params)
            if hit then issue("Overhead obstruction on pad "..i..": "..hit.Instance.Name) end
        end end
        if i>1 then
            local gap,reach,ok=Layout.courseJump(Layout.Course[i-1],p)
            print(string.format("[Star/Run QA course] %d→%d edge gap %.2f / estimated reach %.2f",i-1,i,gap,reach))
            if not ok then issue("Jump envelope exceeded at "..i) end
        end
    end
    return "Course geometry: "..failures.." flags (Output; actual jumps still need playtest)"
end
function Q.attach(playerGui,root,station,callbacks)
    assert(RunService:IsStudio(),"Visual QA requires Studio")
    local function make(class,parent,props)
        local o=Instance.new(class);for k,v in pairs(props) do o[k]=v end;o.Parent=parent;return o
    end
    local gui=make("ScreenGui",playerGui,{Name="StarRunStudioQA",ResetOnSpawn=false,DisplayOrder=99})
    local toggle=make("TextButton",gui,{Position=UDim2.new(0,8,1,-40),Size=UDim2.fromOffset(86,32),Text="QA • F8",TextSize=16,Font=Enum.Font.SourceSansBold,TextColor3=Color3.new(1,1,1),BackgroundColor3=Color3.fromRGB(34,69,90),BorderSizePixel=0})
    local panel=make("Frame",gui,{Position=UDim2.new(1,-280,0,44),Size=UDim2.new(0,274,1,-52),BackgroundColor3=Color3.fromRGB(13,24,40),BorderSizePixel=0,Visible=false})
    make("TextLabel",panel,{Position=UDim2.fromOffset(10,3),Size=UDim2.new(1,-20,0,26),Text="STUDIO • VISUAL QA",Font=Enum.Font.SourceSansBold,TextSize=20,TextColor3=Color3.new(1,1,1),BackgroundTransparency=1})
    local status=make("TextLabel",panel,{Position=UDim2.fromOffset(10,30),Size=UDim2.new(1,-20,0,52),Text="Open from the idle lobby. Fixtures never save.",TextWrapped=true,TextSize=15,Font=Enum.Font.SourceSans,TextColor3=Color3.fromRGB(205,229,245),BackgroundTransparency=1})
    local scroll=make("ScrollingFrame",panel,{Position=UDim2.fromOffset(8,86),Size=UDim2.new(1,-16,1,-94),AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ScrollBarThickness=5,BackgroundTransparency=1,BorderSizePixel=0})
    make("UIListLayout",scroll,{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder})
    local order=0
    local function btn(label,fn)
        order+=1
        local b=make("TextButton",scroll,{LayoutOrder=order,Size=UDim2.new(1,-8,0,36),Text=label,TextSize=16,Font=Enum.Font.SourceSansBold,TextColor3=Color3.new(1,1,1),BackgroundColor3=Color3.fromRGB(33,57,80),BorderSizePixel=0})
        b.Activated:Connect(function()
            local ok,result=pcall(fn)
            if not ok then warn("[Star/Run QA] "..tostring(result));status.Text="Failed; see Studio Output" elseif result then status.Text=result end
        end)
    end
    for _,name in ipairs(F.Screens) do btn(name,function() return callbacks.show(name) end) end
    btn("Audit current rendered text",function() task.wait(.3);return report(root,station.gui) end)
    btn("Audit course geometry",courseAudit)
    btn("Phone portrait (360 × 740)",function() return callbacks.size(360,740) end)
    btn("Phone landscape (740 × 320)",function() return callbacks.size(740,320) end)
    btn("Tablet (768 × 900)",function() return callbacks.size(768,900) end)
    btn("Desktop (1280 × 720)",function() return callbacks.size(1280,720) end)
    btn("Actual device size",function() return callbacks.size() end)
    btn("Exit preview / restore lobby",callbacks.exit)
    btn("Hide QA for screenshot (F8 restores)",function() gui.Enabled=false;return "Hidden" end)
    -- QA never covers actual flight controls unless the inspector is
    -- explicitly open. F8 is still available in every fixture.
    local function showToggle() toggle.Visible=not root.Visible end
    root:GetPropertyChangedSignal("Visible"):Connect(showToggle);showToggle()
    local function flip() if not gui.Enabled then gui.Enabled=true;panel.Visible=true else panel.Visible=not panel.Visible end end
    toggle.Activated:Connect(flip)
    UIS.InputBegan:Connect(function(input,processed) if not processed and input.KeyCode==Enum.KeyCode.F8 then flip() end end)
end
return Q
