-- Lobby-only policy. The dive rules, scoring, and private choices are unchanged.
local L={}
function L.count(s)
 local humans,bots=0,0
 for _,p in pairs(s.players)do if p.connected~=false then if p.bot then bots+=1 else humans+=1 end end end
 return humans,bots
end
function L.release(s)
 if not s.holdUntil then return false end;s.holdUntil=nil;s.revision+=1;return true
end
function L.hold(s,id,now,public)
 if not public or s.phase~="lobby" or s.host~=id then return false end
 local _,bots=L.count(s);if bots>0 then return false end
 if s.holdUntil and now<s.holdUntil then return L.release(s) end
 if s.holdUsed then return false end
 s.holdUntil=now+90;s.holdUsed=true;s.autoStartAt=nil;s.revision+=1;return true
end
function L.tick(s,now,public)
 if s.phase~="lobby" then return false,false end
 local changed=false
 if s.holdUntil and (now>=s.holdUntil or not public) then changed=L.release(s) end
 local humans,bots=L.count(s)
 if s.holdUntil and bots>0 then changed=L.release(s) or changed end
 local eligible=public and humans>=3 and bots==0 and not s.holdUntil and s.host~=nil
 if not eligible then
  if s.autoStartAt then s.autoStartAt=nil;s.revision+=1;changed=true end
  return changed,false
 end
 if not s.autoStartAt then s.autoStartAt=now+12;s.revision+=1;changed=true end
 return changed,now>=s.autoStartAt
end
return L
