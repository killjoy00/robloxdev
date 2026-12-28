local Base=if script then require(script.Parent.ModeBase) else require("./ModeBase")
local Rules=if script then require(script.Parent.Rules) else require("./Rules")
local M=Base.new({name="Co-op Rush",goal="Fill the shared vault together before time expires",sharedGoal=true,runnerRelay=true,powerPickups=true})
function M.roundGoal(seats) return 30*math.max(1,seats) end
function M.coopWon(total,goal) return goal>0 and total>=goal end
function M.scoreDeposit(score,id,teamGoal,shared,goal,hot)
    local amount=Rules.deposit(score,hot)
    local coopCompleted=false
    if amount>0 then
        local before=M.coopWon(shared,goal); shared+=amount
        coopCompleted=not before and M.coopWon(shared,goal)
    end
    return amount,shared,coopCompleted,false
end
function M.winners(scores,teams,departed,shared,goal)
    local winners={}
    if M.coopWon(shared,goal) then for id in pairs(scores) do table.insert(winners,id) end end
    table.sort(winners); return winners,shared
end
function M.objectiveHint(s) return "SHARED VAULT • "..s.coopBank.."/"..s.coopGoal..(s.coopBank>=s.coopGoal and " filled" or "") end
local baseHud=M.hud
function M.hud(s)
    if s.inMatch then return {stage="SHARED VAULT",rank=tostring(s.coopBank or 0).."/"..tostring(s.coopGoal or 0),color="coop"} end
    return baseHud(s)
end
function M.liveScore(s)
    if not s.playing or not s.inMatch then return nil end
    return "VAULT "..(s.coopBank or 0).."/"..(s.coopGoal or 0),"coop"
end
function M.personalResult(personal) return "YOU CONTRIBUTED "..personal.points.." pts" end
function M.liveSuffix(leader,teamScore,shared,goal) return "\nShared vault "..shared.." / "..goal end
function M.resultText(best,names,teamTotals,winningTeams,shared,goal) return (M.coopWon(shared,goal) and "VAULT FILLED!" or "VAULT NOT FILLED").." • "..shared.." / "..goal end
function M.finishSuccess(winners,best) return #winners>0 end
return M
