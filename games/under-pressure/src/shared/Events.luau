-- Weekend Cup: all standard human-only expeditions are eligible; no buy-in.
local E={};local DAY=86400000;local WEEK=7*DAY
function E.view(at)
 local monday=(math.floor((math.floor(at/DAY)+3)/7)*7-3)*DAY
 local start=monday+5*DAY+18*3600000;local finish=monday+7*DAY
 local active=at>=start and at<finish
 -- Retain last completed scoreboard until the next cup begins.
 local board=at>=start and start or start-WEEK
 return {key=tostring(board),active=active,start=start,finish=finish,nextStart=active and start+WEEK or start,title="Weekend Dive Cup"}
end
function E.admit(started,finished,eligible)
 if not eligible or type(started)~="number" or type(finished)~="number" or finished<started then return nil end
 local e=E.view(started);if not e.active or finished>e.finish+1800000 then return nil end
 return e.key
end
return E
