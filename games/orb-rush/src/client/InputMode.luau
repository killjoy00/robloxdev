-- The input the player is using right now (Roblox PreferredInput), not what
-- the device could accept: a touchscreen laptop on keyboard gets desktop UI,
-- and the HUD switches when the player picks up a controller or taps.
local UIS=game:GetService("UserInputService")
local I={}
function I.kind()
    local preferred=UIS.PreferredInput
    if preferred==Enum.PreferredInput.Touch then return "touch" end
    if preferred==Enum.PreferredInput.Gamepad then return "gamepad" end
    return "keyboard"
end
function I.touch() return I.kind()=="touch" end
function I.changed(fn) return UIS:GetPropertyChangedSignal("PreferredInput"):Connect(fn) end
return I
