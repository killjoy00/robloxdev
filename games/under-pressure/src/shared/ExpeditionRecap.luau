-- Personal recap derived only from resolved dive records. No hidden choices.
local R={}
function R.build(p)
 if type(p)~="table" or type(p.dives)~="table" or #p.dives==0 then return nil end
 local out={id=p.id,total=p.total or 0,rank=p.rank or 0,practice=p.practice==true,dives={},banked=0,lost=0,closeCalls=0,soloLaunches=0,lastAboard=0,deepest=0,best=0,biggestLoss=0,base=0,bonuses=0}
 local total=0
 local byRound={}
 for _,d in ipairs(p.dives)do if type(d.round)=="number" and d.round>=1 and d.round<=6 and not byRound[d.round]then byRound[d.round]=d end end
 for i=1,6 do
  local d=byRound[i]
  if d then
   local points=d.points or 0;total+=points
   local row={round=i,outcome=d.outcome,depth=d.depth or 0,points=points,total=total,base=d.basePoints or points,close=d.closeCallBonus or 0,solo=d.soloLaunchBonus or 0,lastAboard=d.solo==true}
   table.insert(out.dives,row)
   if d.outcome=="escaped"then
    out.banked+=1;out.deepest=math.max(out.deepest,row.depth);out.best=math.max(out.best,points);out.base+=row.base;out.bonuses+=row.close+row.solo
    if row.close>0 then out.closeCalls+=1 end;if row.solo>0 then out.soloLaunches+=1 end;if row.lastAboard then out.lastAboard+=1 end
   elseif d.outcome=="lost" then
    out.lost+=1;local turn=math.max(0,math.floor(row.depth/100)-1);out.biggestLoss=math.max(out.biggestLoss,turn*(turn+1)/2)
   end
  else table.insert(out.dives,{round=i,outcome="not played",depth=0,points=0,total=total,base=0,close=0,solo=0,lastAboard=false})end
 end
 out.complete=out.banked+out.lost==6
 return out
end
return R
