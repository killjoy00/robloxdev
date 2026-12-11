-- Shared authoritative round mutations and mode-specific outcomes. This
-- contract is called by production and by the all-mode acceptance matrix.
local Rules=if script then require(script.Parent.Rules) else require("./Rules")
local Rush=if script then require(script.Parent.RushRules) else require("./RushRules")
local Arcade=if script then require(script.Parent.Arcade) else require("./Arcade")
local Modes=if script then require(script.Parent.Modes) else require("./Modes")
local S={}
function S.deposit(mode,score,id,teamGoal,shared,goal)
    local amount=Rules.deposit(score)
    local teamCompleted=false
    local coopCompleted=false
    if amount>0 then
        if mode=="coop" then
            local before=Rush.coopWon(shared,goal); shared+=amount
            coopCompleted=not before and Rush.coopWon(shared,goal)
        elseif mode=="teams" and teamGoal then teamCompleted=Rush.teamDeposit(teamGoal,id,amount,Rules.capacity(score)) end
    end
    return amount,shared,coopCompleted,teamCompleted
end
function S.winners(mode,scores,teams,departed,shared,goal)
    if mode=="teams" then return Modes.winners(scores,teams,departed) end
    if mode=="coop" then
        local winners={}
        if Rush.coopWon(shared,goal) then for id in pairs(scores) do table.insert(winners,id) end end
        table.sort(winners); return winners,shared
    end
    return Arcade.winners(mode,scores)
end
return S
