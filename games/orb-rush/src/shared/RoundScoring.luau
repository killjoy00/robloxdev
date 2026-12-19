-- Shared authoritative round mutations and mode-specific outcomes. This
local ModeRegistry=if script then require(script.Parent.ModeRegistry) else require("./ModeRegistry")
-- contract is called by production and by the all-mode acceptance matrix.
local HotBank=if script then require(script.Parent.HotBank) else require("./HotBank")
local S={}
function S.deposit(mode,score,id,teamGoal,shared,goal)
    return ModeRegistry.get(mode).scoreDeposit(score,id,teamGoal,shared,goal)
end
-- Physical capture target is decided by the authoritative match loop.
-- Recheck the deadline and objective gate at the same server timestamp used
-- to determine the multiplier. No client or bot-supplied time/bonus.
function S.depositAt(mode,score,id,teamGoal,shared,goal,phase,t,endsAt,target)
    local policy=ModeRegistry.get(mode)
    if phase~="PLAYING" or t>=endsAt or (target~="primary" and target~="relay")
        or not policy.canDeposit(score,id,target,math.max(0,math.ceil(endsAt-t))) then
        return 0,shared,false,false,false,0
    end
    local raw=score.carry
    local hot=HotBank.active(phase,t,endsAt,target)
    local amount,nextShared,coopDone,teamDone=policy.scoreDeposit(score,id,teamGoal,shared,goal,hot)
    return amount,nextShared,coopDone,teamDone,hot,raw
end
function S.winners(mode,scores,teams,departed,shared,goal)
    return ModeRegistry.get(mode).winners(scores,teams,departed,shared,goal)
end
return S
