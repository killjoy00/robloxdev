-- Real guided-practice replay, not a second game or modified hazard model.
-- Native CaptureService has a 30-second limit. Leave margin for encoder tail.
local P={intro=4,limit=28.5,hold=3}
function P.choice(turn,age)
 if age<.65 then return nil end
 if turn==1 or turn==2 then return "stay" end
 if turn==3 then return "escape" end
 return nil
end
function P.safeHarbor(state,id)
 if not state or state.harbor~=true or state.phase~="lobby" then return false end
 for _,b in ipairs(state.bays or {})do if table.find(b.members,id)then return false end end
 return true
end
return P
