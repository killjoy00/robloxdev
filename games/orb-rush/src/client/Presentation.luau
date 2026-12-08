-- Short, skippable camera sequences; never take over a live match.
local Run=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local P=require(game:GetService("ReplicatedStorage").Shared.PresentationRules)
local Clarity=require(game:GetService("ReplicatedStorage").Shared.ClarityPlan)
local Scene={}
local UI=require(script.Parent.UI)
function Scene.create(player,gui)
    local self={enabled=true,shot=nil}
    local banner=Instance.new("Frame"); banner.Name="Arena reveal"; banner.AnchorPoint=Vector2.new(.5,.5)
    banner.Position=UDim2.fromScale(.5,.81); banner.Size=UDim2.new(.86,0,0,114); banner.BackgroundColor3=UI.color.dark; banner.BackgroundTransparency=.045; banner.BorderSizePixel=0; banner.Visible=false; banner.ZIndex=10; banner.Parent=gui
    local corner=Instance.new("UICorner"); corner.CornerRadius=UDim.new(0,12); corner.Parent=banner
    local limit=Instance.new("UISizeConstraint"); limit.MaxSize=Vector2.new(460,114); limit.Parent=banner
    local stroke=UI.edge(banner,UI.color.cyan,.32); UI.finish(banner,true)
    local title=Instance.new("TextLabel"); title.Name="Scene title"; title.Size=UDim2.new(1,-16,0,34); title.Position=UDim2.fromOffset(8,3); title.TextSize=22; title.Font=UI.font.display; title.TextColor3=UI.color.white; title.BackgroundTransparency=1; title.TextTruncate=Enum.TextTruncate.AtEnd; title.ZIndex=11; title.Parent=banner
    local subtitle=Instance.new("TextLabel"); subtitle.Name="Scene goal"; subtitle.Size=UDim2.new(1,-16,0,28); subtitle.Position=UDim2.fromOffset(8,37); subtitle.TextSize=13; subtitle.Font=UI.font.body; subtitle.TextColor3=UI.color.muted; subtitle.BackgroundTransparency=1; subtitle.TextWrapped=true; subtitle.ZIndex=11; subtitle.Parent=banner
    local skip=Instance.new("TextButton"); skip.Name="Skip reveal"; skip.Text="SKIP  ›"; skip.TextColor3=UI.color.cyan; skip.Font=Enum.Font.GothamBold; skip.TextSize=12; skip.BackgroundTransparency=1; skip.Position=UDim2.new(1,-80,1,-44); skip.Size=UDim2.fromOffset(76,44); skip.ZIndex=12; skip.Parent=banner
    skip.Activated:Connect(function() self:stop() end)
    function self:stop()
        local shot=self.shot; self.shot=nil; banner.Visible=false
        if not shot then return end
        local cam=shot.camera
        if workspace.CurrentCamera==cam and cam.CameraType==Enum.CameraType.Scriptable then
            cam.CameraType=Enum.CameraType.Custom
            local char=player.Character; local hum=char and char:FindFirstChildOfClass("Humanoid")
            if hum then cam.CameraSubject=hum elseif shot.subject and shot.subject.Parent then cam.CameraSubject=shot.subject end
        end
    end
    function self:play(kind,heading,goal,remaining)
        self:stop()
        if not self.enabled then return end
        local cam=workspace.CurrentCamera
        if not cam or cam.CameraType~=Enum.CameraType.Custom then return end
        local seconds=P.shotDuration(kind,remaining or 3)
        if seconds<.35 or cam.ViewportSize.Y<390 then return end
        self.shot={camera=cam,subject=cam.CameraSubject,kind=kind,start=os.clock(),duration=seconds}
        cam.CameraType=Enum.CameraType.Scriptable
        title.Text=heading; subtitle.Text=goal; stroke.Color=kind=="intro" and UI.color.cyan or UI.color.gold; banner.Visible=kind=="intro"
    end
    function self:setEnabled(value)
        self.enabled=value; if not value then self:stop() end
    end
    Run.RenderStepped:Connect(function()
        local shot=self.shot
        if not shot then return end
        local t=(os.clock()-shot.start)/shot.duration
        if t>=1 or workspace.CurrentCamera~=shot.camera or shot.camera.CameraType~=Enum.CameraType.Scriptable then self:stop(); return end
        local f=t*t*(3-2*t)
        local focus,position
        if shot.kind=="intro" then
            focus=Vector3.new(0,2,0); local a=math.rad(-48+42*f)
            position=Vector3.new(math.sin(a)*76,47-10*f,math.cos(a)*76)
        else
            focus=Vector3.new(table.unpack(Clarity.podium))+Vector3.new(0,5.5,0); local a=math.rad(25+15*f)
            position=focus+Vector3.new(math.sin(a)*23,7-1.5*f,-math.cos(a)*23)
        end
        shot.camera.CFrame=CFrame.lookAt(position,focus); shot.camera.Focus=CFrame.new(focus)
    end)
    UIS.InputBegan:Connect(function(input,used)
        if not self.shot then return end
        if used and input.KeyCode~=Enum.KeyCode.ButtonB then return end
        if input.UserInputType==Enum.UserInputType.Touch or input.KeyCode==Enum.KeyCode.Space or input.KeyCode==Enum.KeyCode.ButtonB or input.UserInputType==Enum.UserInputType.MouseButton1 then self:stop() end
    end)
    player.CharacterAdded:Connect(function() self:stop() end)
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() self:stop() end)
    return self
end
return Scene
