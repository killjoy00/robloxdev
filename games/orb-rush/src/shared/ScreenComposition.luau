-- Presentation-only summaries derived from the existing authoritative snapshot.
local C=if script then require(script.Parent.Career) else require("./Career")
local S={}
S.Slots=C.Slots
S.SlotNames={outfit="Outfits",trail="Trails",title="Titles",aura="Auras",celebration="Victory",deposit="Bank FX"}
function S.collection(profile,slot)
    local count,total=0,0
    for _,item in ipairs(C.catalog(slot) or {}) do
        total+=1
        if C.canEquip(profile,slot,item.id) then count+=1 end
    end
    return count,total
end
function S.nextUnlock(profile)
    local nextItem=nil
    for _,slot in ipairs(S.Slots) do
        for _,item in ipairs(C.catalog(slot) or {}) do
            if item.level and not C.canEquip(profile,slot,item.id) and (not nextItem or item.level<nextItem.level) then
                nextItem={id=item.id,name=item.name,level=item.level,slot=slot}
            end
        end
    end
    return nextItem
end
function S.lobby(queued,tutorial,phase)
    if queued then
        return phase=="INTERMISSION" and "QUEUED • choose your next arena and mode" or "QUEUED • join the next round","Sit out"
    end
    if tutorial<3 then return "TRAINING BAY • collect, bank, dash","Skip & join" end
    return "PRACTICE • join whenever you are ready","Join next"
end
-- Keep all-time personal best and current round objective explicitly separate.
-- Pure presentation policy: no score, profile or network mutation.
function S.matchHeader(s,modePolicy,baseCapacity)
    local inResults=s.phase=="RESULTS" and s.wasParticipant
    return {
        bankCaption=s.inMatch and modePolicy.bankCaption or "PERSONAL BEST",
        bank=tostring(s.inMatch and modePolicy.hudBank(s) or s.profile.best),
        carryCaption=s.inMatch and (s.capacity>baseCapacity and ("CARRY +"..(s.capacity-baseCapacity)) or "CARRY") or (inResults and "ROUND SCORE" or "CAREER LEVEL"),
        carry=s.inMatch and (s.carry.." / "..s.capacity) or tostring(inResults and s.objective or (s.profile.progress and s.profile.progress.level or 1)),
    }
end
function S.result(personal,reward)
    if not personal then return nil end
    return {banked=personal.points or 0,orbs=personal.collected or 0,largest=personal.largest or 0,xp=reward and reward.xp or nil}
end
-- The results invite names the reward until the player has it.
function S.inviteLabel(inside,owned)
    return inside and "Invite" or owned and "Invite friends" or "Invite • Get Duo Comet"
end
-- One line under the results: score, whether the player joined mid-round (no win or match credit), then XP.
function S.personalLine(score,reward)
    if not reward then return score end
    local parts={}
    if score~="" then table.insert(parts,score) end
    if reward.late then table.insert(parts,"JOINED LATE") elseif score=="" then table.insert(parts,reward.won and "VICTORY" or "COMPLETED") end
    table.insert(parts,"+"..reward.xp.." XP")
    return table.concat(parts,"  •  ")
end
return S
