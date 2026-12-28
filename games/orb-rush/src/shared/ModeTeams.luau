local Base=if script then require(script.Parent.ModeBase) else require("./ModeBase")
local Rules=if script then require(script.Parent.Rules) else require("./Rules")
local M=Base.new({name="Team Rush",goal="Bank together; 3 full loads by 2 teammates unlock a team magnet",teamPlay=true,runnerRelay=true,defaultHint="TEAM RUSH • bank together"})
M.TeamHauls=3
M.TeamContributors=2
function M.team(slot)
    return slot%2==1 and "cyan" or "gold"
end
function M.totals(scores,teams,departed)
    local totals={cyan=departed and departed.cyan or 0,gold=departed and departed.gold or 0}
    for id,s in pairs(scores) do
        local team=teams[id]
        if team and totals[team]~=nil then totals[team]+=s.bank end
    end
    return totals
end
function M.winners(scores,teams,departed)
    local totals=M.totals(scores,teams,departed)
    local best=math.max(totals.cyan,totals.gold)
    local winning={}
    if best>0 then
        if totals.cyan==best then winning.cyan=true end
        if totals.gold==best then winning.gold=true end
    end
    local ids={}
    for id,team in pairs(teams) do
        if scores[id] and winning[team] then table.insert(ids,id) end
    end
    table.sort(ids)
    return ids,best,totals,winning
end
function M.newTeam() return {hauls=0,contributors={},count=0,complete=false} end
function M.teamDeposit(team,id,amount,capacity)
    if team.complete or amount~=(capacity or 12) then return false end
    team.hauls+=1
    if not team.contributors[id] then team.contributors[id]=true; team.count+=1 end
    if team.hauls>=M.TeamHauls and team.count>=M.TeamContributors then team.complete=true; return true end
    return false
end
function M.scoreDeposit(score,id,teamGoal,shared,goal,hot)
    local raw=score.carry
    local amount=Rules.deposit(score,hot)
    local teamCompleted=false
    if amount>0 and teamGoal then teamCompleted=M.teamDeposit(teamGoal,id,raw,Rules.capacity(score)) end
    return amount,shared,false,teamCompleted
end
function M.botBankAdvice(shouldBank,score,remaining,teamGoal)
    if teamGoal and not teamGoal.complete and remaining>15 then return score.carry==Rules.capacity(score) end
    return shouldBank
end
function M.objectiveHint(s)
    if s.teamGoal and not s.teamGoal.complete then
        return "TEAM • "..math.min(3,s.teamGoal.hauls).."/3 loads • "..math.min(2,s.teamGoal.count).."/2 runners"
    end
    return nil
end
function M.hud(s)
    local rank=s.playing and ("C "..s.teamScores.cyan.." | G "..s.teamScores.gold) or ""
    if s.inMatch then return {rank=rank,stage=(s.team=="cyan" and "CYAN" or "GOLD").." • "..(s.playing and (s.seconds<=10 and "BANK" or "TEAM") or "READY"),color=s.team=="cyan" and "cyan" or "gold"} end
    return {rank=rank}
end
-- The runner's own team comes first and names their side.
function M.liveScore(s)
    if not s.playing or not s.inMatch or not s.teamScores then return nil end
    local mine=s.team=="cyan" and "cyan" or "gold"
    return string.upper(mine).." "..s.teamScores[mine].." : "..s.teamScores[mine=="cyan" and "gold" or "cyan"],mine
end
function M.finalStage(s) return (s.team=="cyan" and "CYAN" or "GOLD").." RUSH" end
function M.liveSuffix(leader,teamScore,shared,goal) return "\nCyan "..teamScore.cyan.." : "..teamScore.gold.." Gold" end
local baseResult=M.resultText
function M.resultText(best,names,teamTotals,winningTeams,shared,goal)
    if best>0 then return (winningTeams.cyan and winningTeams.gold and "Team tie" or (winningTeams.cyan and "Cyan wins" or "Gold wins")).." • "..teamTotals.cyan.." : "..teamTotals.gold end
    return baseResult(best,names,teamTotals,winningTeams,shared,goal)
end
return M
