local Base=if script then require(script.Parent.ModeBase) else require("./ModeBase")
local M=Base.new({name="Vault Hunt",goal="Intercept the moving vault; bank before it returns to center",movingVault=true,chargeStations=true,relayVault=false})
function M.roundHint(s,now)
    if s.seconds<=10 then return "FINAL VAULT • center bank" end
    return s.vaultMoving and ("Follow moving vault • "..(s.vaultETA or 0).."s") or ("Bank here • moves in "..(s.vaultETA or 0).."s")
end
local baseHud=M.hud
function M.hud(s)
    if s.inMatch then return {stage="VAULT HUNT",rank="#"..s.rank.." / "..s.total} end
    return baseHud(s)
end
return M
