-- Shared authoritative round mutations and mode-specific outcomes. This
local ModeRegistry=if script then require(script.Parent.ModeRegistry) else require("./ModeRegistry")
-- contract is called by production and by the all-mode acceptance matrix.
local S={}
function S.deposit(mode,score,id,teamGoal,shared,goal)
    return ModeRegistry.get(mode).scoreDeposit(score,id,teamGoal,shared,goal)
end
function S.winners(mode,scores,teams,departed,shared,goal)
    return ModeRegistry.get(mode).winners(scores,teams,departed,shared,goal)
end
return S
