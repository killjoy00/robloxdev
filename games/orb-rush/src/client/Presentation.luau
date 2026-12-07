-- Short, skippable camera sequences; never take over a live match.
local Run=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local Scene={}
function Scene.create(player,gui)
    local self={enabled=true,shot=nil}
    local banner=Instance.new("Frame"); banner.Name="Arena reveal"; banner.AnchorPoint=Vector2.new(.5,.5)
    banner.Position=UDim2.fromScale(.5,.46); banner.Size=UDim2.new(.86,0,0,78); banner.BackgroundColor3=Color3.fromRGB(13,25,45); banner.BackgroundTransparency=.12; banner.BorderSizePixel=0; banner.Visible=false; banner.ZIndex=10; banner.Parent=gui
    local corner=Instance.new("UICorner"); corner.CornerRadius=UDim.new(0,12); corner.Parent=banner
    local limit=Instance.new("UISizeConstraint"); limit.MaxSize=Vector2.new(460,78); limit.Parent=banner
    local stroke=Instance.new("UIStroke"); stroke.Color=Color3.fromRGB(53,232,255); stroke.Transparency=.35; stroke.Parent=banner
    local title=Instance.new("TextLabel"); title.Name="Scene title"; title.Size=UDim2.new(1,-16,0,34); title.Position=UDim2.fromOffset(8,3); title.TextSize=22; title.Font=Enum.Font.GothamBlack; title.TextColor3=Color3.fromRGB(241,249,255); title.BackgroundTransparency=1; title.TextTruncate=Enum.TextTruncate.AtEnd; title.ZIndex=11; title.Parent=banner
    local subtitle=Instance.new("TextLabel"); subtitle.Name="Scene goal"; subtitle.Size=UDim2.new(1,-16,0,34); subtitle.Position=UDim2.fromOffset(8,37); subtitle.TextSize=13; subtitle.Font=Enum.Font.GothamBold; subtitle.TextColor3=Color3.fromRGB(173,194,219); subtitle.BackgroundTransparency=1; subtitle.TextWrapped=true; subtitle.ZIndex=11; subtitle.Parent=banner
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
    function self:play(kind,heading,goal)
        self:stop()
        if not self.enabled then return end
        local cam=workspace.CurrentCamera
        if not cam or cam.CameraType~=Enum.CameraType.Custom then return end
        local seconds=kind=="intro" and 1.6 or 2.4
        self.shot={camera=cam,subject=cam.CameraSubject,kind=kind,start=os.clock(),duration=seconds}
        cam.CameraType=Enum.CameraType.Scriptable
        title.Text=heading; subtitle.Text=goal; banner.Visible=kind=="intro"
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
            focus=Vector3.new(0,1,0); local a=math.rad(-55+55*f)
            position=Vector3.new(math.sin(a)*80,55-13*f,math.cos(a)*80)
        else
            focus=Vector3.new(0,4,183); local a=math.rad(-32+32*f)
            position=focus+Vector3.new(math.sin(a)*27,11-2*f,-math.cos(a)*27)
        end
        shot.camera.CFrame=CFrame.lookAt(position,focus); shot.camera.Focus=CFrame.new(focus)
    end)
    UIS.InputBegan:Connect(function(input,used)
        if not self.shot or used then return end
        if input.UserInputType==Enum.UserInputType.Touch or input.KeyCode==Enum.KeyCode.Space or input.KeyCode==Enum.KeyCode.ButtonB or input.UserInputType==Enum.UserInputType.MouseButton1 then self:stop() end
    end)
    player.CharacterAdded:Connect(function() self:stop() end)
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() self:stop() end)
    return self
end
return Scene
