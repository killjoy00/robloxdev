-- Exact server-time windows, shared with presentation and bot prediction.
-- Start inclusive, end exclusive: e.g. 75 >= remaining > 71.
local H={}
H.starts={75,60,45,30,15}
H.duration=4
function H.status(remaining)
    if remaining<=0 then return false,nil,nil end
    for _,start in ipairs(H.starts) do
        if remaining>start then return false,remaining-start,start end
        if remaining>start-H.duration then return true,remaining-(start-H.duration),start end
    end
    return false,nil,nil
end
function H.active(phase,t,endsAt,target)
    if phase~="PLAYING" or t>=endsAt or target~="primary" then return false end
    return H.status(endsAt-t)
end
function H.payout(carry,hot)
    return hot and math.floor(carry*1.5) or carry
end
-- score: the live team or shared-vault score, for modes that have one. It shares
-- this line, and keeps it once the last hot-bank window has passed.
function H.hudText(remaining,score)
    local active,seconds=H.status(remaining)
    if score then
        if not seconds then return score,false end
        return score.." • HOT "..(active and "x1.5" or math.ceil(seconds).."s"),active
    end
    if active then return "HOT x1.5 • "..math.ceil(seconds).."s",true end
    if seconds then return "HOT IN "..math.ceil(seconds).."s",false end
    return "",false
end
return H
