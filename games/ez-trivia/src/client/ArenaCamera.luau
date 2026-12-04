-- Stable elevated arena view with a native follow-camera opt-out.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local C={}
local enabled=true
local phase="waiting"
local active=false
local originalFov=70
local UserInput=game:GetService("UserInputService")
local smoothTarget=nil
local function isLive() return phase=="intro" or phase=="question" or phase=="reveal" end
function C.enabled() return enabled end
function C.setEnabled(value) enabled=value==true end
function C.phase(value) phase=value end
function C.toggle() enabled=not enabled;return enabled end
player.CameraMinZoomDistance=7
player.CameraMaxZoomDistance=55
Run:BindToRenderStep("EZTriviaArenaCamera",Enum.RenderPriority.Camera.Value+1,function()
    local camera=workspace.CurrentCamera
    if not camera then return end
    if enabled and isLive() then
        if not active then originalFov=camera.FieldOfView;active=true;smoothTarget=nil end
        camera.CameraType=Enum.CameraType.Scriptable
        local viewport=camera.ViewportSize
        local aspect=viewport.X/math.max(1,viewport.Y)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        local target=Vector3.new(0,0,0)
        local narrow=aspect<1.1
        if narrow and root and math.abs(root.Position.X)<45 and math.abs(root.Position.Z)<45 then target=Vector3.new(root.Position.X*.22,0,root.Position.Z*.22) end
        smoothTarget=smoothTarget and smoothTarget:Lerp(target,.13) or target
        target=smoothTarget
        local factor=narrow and math.clamp(1.1/math.max(.45,aspect),1,1.7) or 1
        camera.FieldOfView=narrow and 64 or 60
        camera.CFrame=CFrame.lookAt(target+Vector3.new(0,68,49)*factor,target)
        camera.Focus=CFrame.new(target)
    elseif active then
        active=false
        camera.FieldOfView=originalFov
        local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if hum then camera.CameraSubject=hum end
        camera.CameraType=Enum.CameraType.Custom
    end
end)
return C
