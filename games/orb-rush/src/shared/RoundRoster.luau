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
-- Jump in: may a lobby player take a robot's seat right now?
function R.canTakeOver(phase,left,seated,bots)
    return phase=="PLAYING" and left>=Rules.JumpInSeconds and not seated and next(bots)~=nil
end
-- Swap one robot for a late arrival, in one step with no yield, so two players
-- can never get the same robot. Rules: docs/late-join.md. Returns the robot's
-- id for the caller to clean up, or nil when there is no seat to give.
-- objective(score): the mode's own standing, so the leading robot goes last.
function R.takeOver(scores,seats,teams,departed,bots,id,phase,left,objective)
    if not R.canTakeOver(phase,left,scores[id]~=nil,bots) then return nil end
    local humans={}
    for other in pairs(scores) do
        local team=teams[other]
        if team and not bots[other] then humans[team]=(humans[team] or 0)+1 end
    end
    local pick,best=nil,nil
    for robot in pairs(bots) do
        local s=scores[robot]
        if s then
            local key={humans[teams[robot]] or 0,objective(s),s.bank,seats[robot] or 0}
            local better=best==nil
            if best then
                for i=1,#key do if key[i]~=best[i] then better=key[i]<best[i]; break end end
            end
            if better then pick,best=robot,key end
        end
    end
    if not pick then return nil end
    local team=teams[pick]
    if team then departed[team]=(departed[team] or 0)+scores[pick].bank end
    -- late travels with the score, so it survives a drop-out and rejoin.
    local fresh=Rules.new(); fresh.late=true
    scores[id]=fresh; seats[id]=seats[pick]; teams[id]=team
    scores[pick]=nil; seats[pick]=nil; teams[pick]=nil; bots[pick]=nil
    return pick
end
return R
