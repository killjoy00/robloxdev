-- Public-only server selection, no Roblox dependency.
local R={}
function R.code(raw)
 if type(raw)~="string" then return nil end
 local s=string.upper(raw):gsub("%s+",""):gsub("%-","")
 return #s==12 and s:match("^[A-F0-9]+$") and s or nil
end
function R.eligible(v,ownJob,place,now)
 return type(v)=="table" and type(v.job)=="string" and v.job~="" and v.job~=ownJob and v.place==place and v.public==true and v.phase=="lobby" and type(v.count)=="number" and v.count>=1 and type(v.capacity)=="number" and v.count<v.capacity and type(v.at)=="number" and now-v.at<=20 and v.at<=now+5 and (not v.depart or type(v.depart)=="number" and v.depart-now>=8)
end
function R.best(rows,ownJob,place,now)
 local best=nil
 for _,row in ipairs(rows or {})do local v=row.value;if R.eligible(v,ownJob,place,now) and (not best or v.count>best.count or v.count==best.count and v.job<best.job)then best=v end end
 return best
end
return R
