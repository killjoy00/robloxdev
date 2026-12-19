local Base=if script then require(script.Parent.ModeBase) else require("./ModeBase")
local Rules=if script then require(script.Parent.Rules) else require("./Rules")
local M=Base.new({name="Full Haul",goal="Bank full carry loads",fullHaulOnly=true,chargeStations=true})
M.bankCaption="FULL HAULS"; M.podiumSuffix=" H"; M.scoreUnit=" full hauls"; M.noScore="No full hauls completed"
local baseCanDeposit=M.canDeposit
function M.canDeposit(state,id,bankTarget,t)
    return baseCanDeposit(state,id,bankTarget,t) and (state.carry==(state.capacity or Rules.Capacity) or t<=10)
end
function M.bankAdvice(carry,remaining,capacity) return M.canDeposit({carry=carry,capacity=capacity},nil,nil,remaining) end
function M.objective(s) return s.fullHauls or 0 end
function M.hudBank(s) return s.fullHauls end
function M.botBankAdvice(shouldBank,score,remaining,teamGoal)
    if remaining>10 then return score.carry==Rules.capacity(score) end
    return shouldBank
end
function M.roundHint(s,now)
    local relay=s.relayPos and now<(s.relayUntil or 0)
    local bank=relay and "Bank at either vault" or "Bank your carry"
    if s.seconds<=10 then return "FINAL BANK • partial scores, full loads win" end
    return s.carry==s.capacity and ("FULL LOAD • "..bank) or ("Fill to "..s.capacity.." • full loads win")
end
local baseHud=M.hud
function M.hud(s)
    if s.inMatch then return {stage="FULL HAUL",rank="#"..s.rank.." • "..s.fullHauls.." hauls"} end
    return baseHud(s)
end
return M
