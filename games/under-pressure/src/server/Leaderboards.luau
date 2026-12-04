-- Ordered stores are updated from saved records only, via idempotent max writes.
local DS=game:GetService("DataStoreService")
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local B={}
local queue,cache,names={},{},{};local busy=false
local function store(period,kind,key)return DS:GetOrderedDataStore("DeepTroubleBoard_v1_"..period.."_"..kind,tostring(key))end
local function push(id,period,kind,key,value)
 if type(value)~="number" or value<=0 then return end
 local k=period..":"..kind..":"..key..":"..id;local old=queue[k];if not old or value>old.value then queue[k]={id=id,period=period,kind=kind,key=key,value=value,attempt=0}end
end
function B.enqueue(id,v)
 if Run:IsStudio() or not v then return end
 push(id,"day","score",v.day,v.dayScore);push(id,"week","score",v.week,v.weekScore);push(id,"day","depth",v.day,v.dayDepth);push(id,"week","depth",v.week,v.weekDepth);for key,value in pairs(v.cup and v.cup.qualifiedScores or {})do push(id,"event","score",key,value)end
 if busy then return end;busy=true;task.spawn(function()
  while next(queue)do local k,x=next(queue);queue[k]=nil;local ok=pcall(function()store(x.period,x.kind,x.key):UpdateAsync(x.id,function(old)return math.max(tonumber(old) or 0,x.value)end)end)
   if not ok and x.attempt<3 then x.attempt+=1;if not queue[k] or queue[k].value<x.value then queue[k]=x end;task.wait(1+x.attempt)end;task.wait(.3)
  end;busy=false
 end)
end
function B.read(period,kind,key)
 if (period~="day" and period~="week" and period~="event") or (kind~="score" and kind~="depth") or Run:IsStudio()then return {available=false,rows={}}end
 local k=period..":"..kind..":"..key;local old=cache[k];if old and old.loading then return {available=false,rows={},loading=true}end;if old and os.clock()-old.at<45 then return old.data end
 cache[k]={loading=true,at=os.clock()};local ok,page=pcall(function()return store(period,kind,key):GetSortedAsync(false,10,1):GetCurrentPage()end);local rows={}
 if ok then for _,entry in ipairs(page)do local id=tonumber(entry.key);if id then local name=names[id];if not name then local found,v=pcall(function()return Players:GetNameFromUserIdAsync(id)end);name=found and v or ("Diver "..id);if found then names[id]=name end end;table.insert(rows,{name=name,value=entry.value})end end end
 local result={available=ok,rows=rows};cache[k]={at=os.clock(),data=result};return result
end
return B
