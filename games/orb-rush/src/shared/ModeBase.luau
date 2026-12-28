-- Pure mode interface. State belongs to callers; no Roblox services.
-- canDeposit receives remaining seconds (legacy rounded clock). onTick receives
-- elapsed and remaining seconds. Physical capture and deadline remain server-owned.
local Rules=if script then require(script.Parent.Rules) else require("./Rules")
local Base={}
function Base.new(spec)
    local M={
        name=spec.name,goal=spec.goal,teamPlay=spec.teamPlay==true,
        sharedGoal=spec.sharedGoal==true,movingVault=spec.movingVault==true,
        fullHaulOnly=spec.fullHaulOnly==true,chargeStations=spec.chargeStations==true,
        powerPickups=spec.powerPickups==true,runnerRelay=spec.runnerRelay==true,
        relayVault=spec.relayVault~=false,soloRanked=spec.soloRanked==true,
        bankCaption="BANKED",podiumSuffix="",scoreUnit=" points",noScore="No points banked",
        defaultHint=spec.defaultHint or "SOLO RUSH • collect and bank",
    }
    function M.canDeposit(state,id,bankTarget,t)
        return state.carry>0 and (bankTarget~="relay" or M.relayVault)
    end
    function M.bankAdvice(carry,remaining,capacity)
        return carry>0 and (carry>=7 or remaining<=10)
    end
    function M.bankTarget(carry,remaining,primaryDistance,height,relayDistance,relayOpen,capacity)
        if carry<=0 or height>=8 or height<=-1 then return nil end
        local state={carry=carry,capacity=capacity}
        if primaryDistance<=Rules.BankRadius and M.canDeposit(state,nil,"primary",remaining) then return "primary" end
        if relayOpen and relayDistance and relayDistance<=6 and M.canDeposit(state,nil,"relay",remaining) then return "relay" end
        return nil
    end
    function M.scoreDeposit(score,id,teamGoal,shared,goal,hot)
        return Rules.deposit(score,hot),shared,false,false
    end
    function M.objective(score) return score.bank end
    function M.rank(scores)
        local rows={}
        for id,s in pairs(scores) do
            table.insert(rows,{id=id,bank=s.bank,collected=s.collected,largest=s.largest,objective=M.objective(s),fullHauls=s.fullHauls or 0})
        end
        table.sort(rows,function(a,b) return a.objective==b.objective and a.id<b.id or a.objective>b.objective end)
        return rows
    end
    function M.individualWinners(scores)
        local rows=M.rank(scores)
        local best=rows[1] and rows[1].objective or 0
        local ids={}
        if best>0 then for _,row in ipairs(rows) do if row.objective==best then table.insert(ids,row.id) else break end end end
        return ids,best
    end
    M.winners=M.individualWinners
    function M.onTick(t,remaining)
        return {finalRush=remaining<=15,finalBank=remaining<=10,chargeStations=M.chargeStations,relayVault=M.relayVault}
    end
    function M.primaryBank(vault,center) return M.movingVault and vault or center end
    function M.sameSide(from,to) return M.runnerRelay and (M.sharedGoal or (from~=nil and from==to)) end
    function M.botBankAdvice(shouldBank,score,remaining,teamGoal) return shouldBank end
    function M.botFallback(remaining) return remaining<=10 or not M.fullHaulOnly end
    function M.roundGoal(count) return 0 end
    function M.guidanceVaultName(moving) return moving and "MOVING VAULT" or "ACTIVE VAULT" end
    function M.objectiveHint(s) return nil end
    function M.pickupHint(s) return nil end
    function M.roundHint(s,now)
        local relay=s.relayPos and now<(s.relayUntil or 0)
        local bank=relay and "Bank at either vault" or "Bank your carry"
        if s.seconds<=10 then
            return s.carry>0 and ("FINAL BANK • "..bank) or "FINAL BANK • collect and bank"
        elseif s.carry==s.capacity then
            return "FULL LOAD • "..bank
        end
        local objective=M.objectiveHint(s)
        if objective then return objective end
        if s.power and now<(s.powerUntil or 0) then
            local names={magnet="MAGNET • collect nearby",jump="DOUBLE JUMP • jump again",dash="QUICK DASH • faster recharge"}
            return (names[s.power] or "POWER").." • "..math.ceil(s.powerUntil-now).."s"
        elseif relay then return "RELAY OPEN • bank at either vault"
        elseif s.carry>=10 then return "Almost full • bank soon" end
        local pickup=M.pickupHint(s)
        if pickup then return pickup end
        if s.eventName and s.eventName~="" then return s.eventName.." • collect and bank"
        elseif s.eventPreview then return s.eventPreview.name.." • incoming "..math.max(0,math.ceil(s.eventPreview.untilAt-now)).."s"
        else return M.defaultHint end
    end
    function M.hud(s) return {rank=s.playing and ("#"..s.rank.." / "..s.total) or ""} end
    -- Score shared with other runners, shown in the header all round (nil: none).
    function M.liveScore() return nil end
    function M.finalStage(s) return s.seconds<=10 and "FINAL BANK" or "FINAL RUSH" end
    function M.hudBank(s) return s.bank end
    function M.personalResult(personal)
        return "YOU #"..personal.rank.."  •  "..personal.objective..(M.fullHaulOnly and " hauls" or " pts")
    end
    function M.liveSuffix(leader,teamScore,shared,goal)
        return leader and ("\n#1 "..leader.name.." • "..leader.points) or ""
    end
    function M.resultText(best,names,teamTotals,winningTeams,shared,goal)
        local unit=M.scoreUnit
        return best>0 and (#names>1 and "Shared victory • "..best..unit or (names[1].." wins • "..best..unit)) or M.noScore
    end
    function M.finishSuccess(winners,best) return best>0 end
    return M
end
return Base
