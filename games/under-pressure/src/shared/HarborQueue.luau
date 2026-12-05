-- Server-authoritative independent submarine boarding queues.
local Q={}
Q.order={"kelp","coral","practice","mega"}
Q.specs={kelp={name="Kelp Cruiser",min=3,wait=12,mode="public"},coral={name="Coral Comet",min=3,wait=12,mode="public"},practice={name="Little Dipper",min=1,wait=5,mode="practice"},mega={name="Mega Mariner",min=12,wait=20,mode="mega"}}
function Q.new(capacity)
 local s={capacity=math.clamp(capacity or 100,1,100),bays={},byPlayer={},megaOpen=false}
 for _,key in ipairs(Q.order)do s.bays[key]={members={},due=nil,launching=false}end
 return s
end
function Q.count(b)local n=0;for _ in pairs(b.members)do n+=1 end;return n end
function Q.limit(s,key)return key=="practice" and 1 or s.capacity end
local function refresh(s,key,now)
 local b=s.bays[key];if not b.launching then if Q.count(b)>=Q.specs[key].min then b.due=b.due or now+Q.specs[key].wait else b.due=nil end end
end
function Q.remove(s,id,now)
 local key=s.byPlayer[id];if not key then return false end
 s.bays[key].members[id]=nil;s.byPlayer[id]=nil;refresh(s,key,now);return true
end
function Q.leave(s,id,now)
 local key=s.byPlayer[id];if not key or s.bays[key].launching then return false end;return Q.remove(s,id,now)
end
function Q.setMega(s,active,now)
 local open=active==true and s.capacity>=Q.specs.mega.min;if s.megaOpen==open then return {},false end;s.megaOpen=open;local removed={}
 if not open and not s.bays.mega.launching then for id in pairs(s.bays.mega.members)do table.insert(removed,id)end;for _,id in ipairs(removed)do Q.remove(s,id,now)end end
 return removed,true
end
function Q.board(s,id,key,now,joinOnly)
 local b=s.bays[key];if not b then return false,"Unknown submarine."end
 if key=="mega" and not s.megaOpen then return false,s.capacity<12 and "Mega Dive needs a 12+ player server." or "Mega Dive opens Saturday 18:00 UTC." end
 local previous=s.byPlayer[id]
 if previous and s.bays[previous].launching then return false,"Your submarine is departing."end
 if previous==key then if joinOnly then return true,"Already boarded "..Q.specs[key].name.."."end;Q.leave(s,id,now);return true,"Disembarked."end
 if b.launching then return false,"That submarine is departing."end
 if Q.count(b)>=Q.limit(s,key)then return false,"That submarine is full."end
 Q.leave(s,id,now);b.members[id]=true;s.byPlayer[id]=key;refresh(s,key,now);return true,"Boarded "..Q.specs[key].name.."."
end
function Q.begin(s,key,now,canJoin)
 local b=s.bays[key];if key=="mega" and not s.megaOpen then return nil,false end;if not b or b.launching or not b.due or now<b.due then return nil,false end
 local ids,removed={},{};for id in pairs(b.members)do if canJoin(id)then table.insert(ids,id)else table.insert(removed,id)end end
 for _,id in ipairs(removed)do Q.remove(s,id,now)end
 if #ids<Q.specs[key].min then refresh(s,key,now);return nil,#removed>0 end
 table.sort(ids);b.launching=true;b.due=nil;return ids,true
end
function Q.finish(s,key)
 local b=s.bays[key];for id in pairs(b.members)do s.byPlayer[id]=nil end;b.members={};b.launching=false;b.due=nil
end
function Q.snapshot(s)
 local bays={};for _,key in ipairs(Q.order)do local b=s.bays[key];local ids={};for id in pairs(b.members)do table.insert(ids,id)end;table.sort(ids);table.insert(bays,{id=key,name=Q.specs[key].name,min=Q.specs[key].min,capacity=Q.limit(s,key),count=#ids,members=ids,due=b.due,launching=b.launching,mode=Q.specs[key].mode,open=key~="mega" or s.megaOpen})end;return bays
end
return Q
