-- The server's exact DataStore transform. Pure with supplied dependency modules/day.
-- A duplicate receipt has no new award. The caller must not expose a delta until
-- UpdateAsync succeeds, including when Roblox retries the transform.
local M={}
function M.apply(old,entry,deps,day)
    local Career,Show,Modes,Club,Prizes=deps.Career,deps.Show,deps.Modes,deps.Club,deps.Prizes
    local s,won,id,wasSolo,flags,categories,matchEvent,matchMode,learned=entry.score,entry.won,entry.id,entry.solo,entry.flags,entry.categories,entry.event,entry.mode,entry.learned
    old=Career.profile(old)
    local receipts=type(old.receipts)=="table" and old.receipts or {}
    for _,receipt in ipairs(receipts) do if receipt==id then return old,nil end end
    table.insert(receipts,id);while #receipts>24 do table.remove(receipts,1) end
    local before=Show.progressSnapshot(old)
    local graduated=Show.recordTutorial(old,learned)
    local function receipt(updated)
        local receiptProgress=Show.progressDelta(before,Show.progressSnapshot(updated))
        receiptProgress.matchId=id;receiptProgress.state="saved";receiptProgress.graduated=graduated
        receiptProgress.level=Career.level(updated.xp)
        receiptProgress.levelUp=receiptProgress.level>Career.level(before.xp)
        return updated,receiptProgress
    end
    if Modes.special(matchMode) then
        old.receipts=receipts
        return receipt(Modes.record(Club.login(old,day),matchMode,s,won))
    end
    if matchMode=="classic" then old.bestShowdown2=math.max(tonumber(old.bestShowdown2) or 0,s.points) end
    old.games=(tonumber(old.games) or 0)+1
    old.correct=(tonumber(old.correct) or 0)+s.correct
    old.wins=(tonumber(old.wins) or 0)+(won and not wasSolo and matchMode=="classic" and 1 or 0)
    old.bestStreak=math.max(tonumber(old.bestStreak) or 0,s.bestStreak)
    old.receipts=receipts
        local updated=Career.award(Club.login(old,day),s,won and matchMode=="classic",wasSolo,flags)
    if matchMode=="team" and won then updated.xp+=35 end
    Club.match(updated,day,{score=s,categories=categories,event=matchEvent.name,featured=matchEvent.categories,won=won,solo=wasSolo,mode=matchMode})
    return receipt(Prizes.match(updated,{score=s,won=won,mode=matchMode}))
end
return M
