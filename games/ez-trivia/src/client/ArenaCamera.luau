-- Stable elevated arena view; on touch displays fit the complete answer area
-- into the part of the screen left clear by the question HUD.
local Players=game:GetService("Players")
local GuiService=game:GetService("GuiService")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Fit=require(RS.Shared.ArenaFraming)
local Show=require(RS.Shared.ShowFlow)
local player=Players.LocalPlayer
local C={}
local enabled=true
local phase="waiting"
local active=false
local originalFov=70
local originalMode=Enum.FieldOfViewMode.Vertical
local region=nil
local regionKey=""
local cachedKey=nil
local fitted=nil
local podiumRegion=nil
local podiumKey=""
local podiumFrom,podiumTo,podiumStart=nil,nil,0
local back=Vector3.new(0,math.sin(Fit.pitch),math.cos(Fit.pitch))
local right=Vector3.xAxis
local up=Vector3.new(0,math.cos(Fit.pitch),-math.sin(Fit.pitch))
local function isLive() return phase=="intro" or phase=="question" or phase=="reveal" end
function C.enabled() return enabled end
function C.setEnabled(value) enabled=value==true end
function C.phase(value) if phase~=value then phase=value;cachedKey=nil;podiumFrom=nil;podiumTo=nil end end
function C.toggle() enabled=not enabled;return enabled end
function C.setRegion(value)
    local key=value and table.concat({value.left,value.top,value.right,value.bottom},":") or ""
    if key~=regionKey then region=value;regionKey=key;cachedKey=nil end
end
function C.setPodiumRegion(value)
    local key=value and table.concat({value.left,value.top,value.right,value.bottom},":") or ""
    if key~=podiumKey then podiumRegion=value;podiumKey=key;cachedKey=nil;podiumFrom=nil;podiumTo=nil end
end
player.CameraMinZoomDistance=7
player.CameraMaxZoomDistance=55
local function fit(camera)
    -- Calibrate using Roblox's own projection, including the current GUI inset
    -- and actual render resolution (safe viewport size can differ on notched phones).
    camera.CFrame=CFrame.lookAt(back*100,Vector3.zero)
    local center=camera:WorldToScreenPoint(Vector3.zero)
    local px=camera:WorldToScreenPoint(right)
    local py=camera:WorldToScreenPoint(up)
    local fx=(px.X-center.X)*100
    local fy=(center.Y-py.Y)*100
    if fx<=1 or fy<=1 then return nil end
    local r=region
    local distance,sx,sy=Fit.fit((r.left-center.X)/fx,(r.right-center.X)/fx,(center.Y-r.bottom)/fy,(center.Y-r.top)/fy)
    local shift=right*sx+up*sy
    return CFrame.lookAt(back*distance+shift,shift)
end
local podiumOrigin=Vector3.new(0,4,33)
local podiumBack=Vector3.new(0,math.sin(Show.pitch),-math.cos(Show.pitch))
local podiumRight=-Vector3.xAxis
local podiumUp=Vector3.new(0,math.cos(Show.pitch),math.sin(Show.pitch))
local function fitPodium(camera)
    camera.CFrame=CFrame.lookAt(podiumOrigin+podiumBack*100,podiumOrigin)
    local center=camera:WorldToScreenPoint(podiumOrigin)
    local px=camera:WorldToScreenPoint(podiumOrigin+podiumRight)
    local py=camera:WorldToScreenPoint(podiumOrigin+podiumUp)
    local fx=(px.X-center.X)*100;local fy=(center.Y-py.Y)*100
    if fx<=1 or fy<=1 then return nil,nil end
    local r=podiumRegion
    local function pose(extra)
        local d,sx,sy=Show.fitPodium((r.left-center.X)/fx,(r.right-center.X)/fx,(center.Y-r.bottom)/fy,(center.Y-r.top)/fy,extra)
        local target=podiumOrigin+podiumRight*sx+podiumUp*sy
        return CFrame.lookAt(target+podiumBack*d,target)
    end
    return pose(.12),pose(0)
end
Run:BindToRenderStep("EZTriviaArenaCamera",Enum.RenderPriority.Camera.Value+1,function()
    local camera=workspace.CurrentCamera
    if not camera then return end
    if enabled and (isLive() or phase=="results" and podiumRegion) then
        if not active then
            originalFov=camera.FieldOfView;originalMode=camera.FieldOfViewMode
            active=true;cachedKey=nil
        end
        camera.CameraType=Enum.CameraType.Scriptable
        camera.FieldOfViewMode=Enum.FieldOfViewMode.Vertical
        if phase=="results" and podiumRegion then
            camera.FieldOfView=54
            local viewport=camera.ViewportSize
            local key="podium:"..podiumKey..":"..viewport.X..":"..viewport.Y
            if cachedKey~=key or not podiumTo then
                podiumFrom,podiumTo=fitPodium(camera)
                if podiumTo then cachedKey=key;podiumStart=os.clock() end
            end
            local ok,reduced=pcall(function() return GuiService.ReducedMotionEnabled end)
            local t=ok and reduced and 1 or math.clamp((os.clock()-podiumStart)/1.6,0,1);t=t*t*(3-2*t)
            camera.CFrame=podiumTo and podiumFrom:Lerp(podiumTo,t) or CFrame.lookAt(Vector3.new(0,15,5),podiumOrigin)
        elseif region then
            camera.FieldOfView=64
            local viewport=camera.ViewportSize
            local key=regionKey..":"..viewport.X..":"..viewport.Y
            if key~=cachedKey then
                fitted=fit(camera)
                if fitted then cachedKey=key end
            end
            camera.CFrame=fitted or CFrame.lookAt(back*140,Vector3.zero)
        else
            camera.FieldOfView=60
            camera.CFrame=CFrame.lookAt(Vector3.new(0,68,49),Vector3.zero)
        end
        camera.Focus=CFrame.new(phase=="results" and podiumOrigin or Vector3.zero)
    elseif active then
        active=false;cachedKey=nil
        camera.FieldOfViewMode=originalMode
        camera.FieldOfView=originalFov
        local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if hum then camera.CameraSubject=hum end
        camera.CameraType=Enum.CameraType.Custom
    end
end)
return C
