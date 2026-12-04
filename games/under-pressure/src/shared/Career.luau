-- Only authoritative completed, bot-free matches contribute rivalry records.
local C={}
function C.opponents(players,id)
 local me=players[id];local out={}
 if not me or me.bot or not me.connected or #(me.dives or {})~=6 then return out end
 for _,q in pairs(players)do if q.bot then return {} end end
 for key,q in pairs(players)do
  if key~=id and q.connected and q.status~="spectator" and #(q.dives or {})==6 then
   table.insert(out,{id=key,name=q.name,result=me.total>q.total and "win" or me.total<q.total and "loss" or "tie"})
  end
 end
 table.sort(out,function(a,b)return a.id<b.id end);return out
end
function C.summary(records)
 local byId={};local online,practice=0,0
 for _,r in ipairs(records or {})do
  if r.practice then practice+=1 else online+=1
   for _,q in ipairs(r.opponents or {})do
    local v=byId[q.id];if not v then v={id=q.id,name=q.name,wins=0,losses=0,ties=0,matches=0};byId[q.id]=v end
    v.matches+=1;if q.result=="win" then v.wins+=1 elseif q.result=="loss" then v.losses+=1 else v.ties+=1 end
   end
  end
 end
 local rivals={};for _,v in pairs(byId)do table.insert(rivals,v)end
 table.sort(rivals,function(a,b)return a.matches==b.matches and a.id<b.id or a.matches>b.matches end)
 while #rivals>20 do table.remove(rivals)end
 return {online=online,practice=practice,rivals=rivals}
end
return C
