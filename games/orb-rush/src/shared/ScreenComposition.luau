-- Presentation-only summaries derived from the existing authoritative snapshot.
local C=if script then require(script.Parent.Career) else require("./Career")
local S={}
S.Slots={"trail","title","aura","celebration","deposit"}
S.SlotNames={trail="Trails",title="Titles",aura="Auras",celebration="Victory",deposit="Bank FX"}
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
                nextItem={name=item.name,level=item.level,slot=slot}
            end
        end
    end
    return nextItem
end
function S.lobby(queued,tutorial,phase)
    if queued then
        return phase=="INTERMISSION" and "QUEUED • choose your next arena and mode" or "QUEUED • automatically join the next round","Leave queue"
    end
    if tutorial<3 then return "TRAINING BAY • collect, bank, dash","Skip & join" end
    return "PRACTICE • join whenever you are ready","Join next"
end
function S.result(personal,reward)
    if not personal then return nil end
    return {banked=personal.points or 0,orbs=personal.collected or 0,largest=personal.largest or 0,xp=reward and reward.xp or nil}
end
return S
