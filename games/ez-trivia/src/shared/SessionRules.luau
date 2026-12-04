-- Pure, once-per-session metrics; elapsed seconds are measured on the server.
local S={}
function S.new(now,id)
    return {joined=now,id=id,starts=0,completed=0,seen={},cohort=nil,queue={},step=0}
end
function S.once(s,key,now)
    if s.seen[key] then return nil end
    s.seen[key]=true;return math.max(0,now-s.joined)
end
function S.start(s,match)
    if s.current==match then return false,false end
    s.current=match;s.starts+=1
    local rematch=s.completed>0 and not s.seen.rematch
    if rematch then s.seen.rematch=true end
    return s.starts==1,rematch
end
function S.complete(s,match)
    if s.current~=match or s.lastCompleted==match then return false end
    s.lastCompleted=match;s.completed+=1
    return s.completed==1
end
function S.classify(old,id)
    if old.analyticsFirstSession==id then return "new" end
    if old.analyticsFirstSession~=nil or (tonumber(old.games) or 0)>0 or type(old.club)=="table" and old.club.lastLogin~=nil then
        return "returning"
    end
    old.analyticsFirstSession=id;return "new"
end
return S
