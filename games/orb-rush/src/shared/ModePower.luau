local Base=if script then require(script.Parent.ModeBase) else require("./ModeBase")
local M=Base.new({name="Power Rush",goal="Bank the most points using temporary power-ups",powerPickups=true,defaultHint="POWER RUSH • bank points"})
function M.pickupHint(s) if #(s.powerTargets or {})>0 then return "POWER RUSH • pick up a power" end return nil end
local baseHud=M.hud
function M.hud(s)
    local hud=baseHud(s)
    if s.inMatch then hud.stage="POWER RUSH"; hud.color="power" end
    return hud
end
return M
