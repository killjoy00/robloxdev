-- Common departure/rejoin accounting. Keep team banked points and shared
-- cooperative progress, forfeit only the carried load; consume receipts once.
local Rules=if script then require(script.Parent.Rules) else require("./Rules")
local R={}
function R.leave(scores,seats,teams,departed,receipts,id,round,phase,now,details)
    local s=scores[id]
    local team=teams[id]
    if s and phase=="PLAYING" and details then
        Rules.lose(s)
        receipts[id]={round=round,score=table.clone(s),seat=seats[id],team=team,spawn=details.spawn,nextDash=details.nextDash,autoJoin=details.autoJoin,expires=now+20}
    end
    if s and team then departed[team]=(departed[team] or 0)+s.bank end
    scores[id]=nil; seats[id]=nil; teams[id]=nil
end
function R.rejoin(scores,seats,teams,departed,receipts,id,round,phase,now,hasPlayers)
    local receipt=receipts[id]
    if not receipt then return nil end
    if receipt.round~=round or now>=receipt.expires or phase~="PLAYING" then receipts[id]=nil; return nil end
    if not hasPlayers or scores[id] then return nil end
    receipts[id]=nil
    scores[id]=receipt.score; seats[id]=receipt.seat; teams[id]=receipt.team
    if receipt.team then departed[receipt.team]=math.max(0,(departed[receipt.team] or 0)-receipt.score.bank) end
    return receipt
end
return R
