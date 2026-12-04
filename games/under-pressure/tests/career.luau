local C=require("../src/shared/Career")
local function diver(id,total) return {id=id,name=id,connected=true,total=total,status="escaped",dives={1,2,3,4,5,6}}end
local p={a=diver("a",9),b=diver("b",7),c=diver("c",9),d=diver("d",11)}
local o=C.opponents(p,"a");assert(#o==3 and o[1].result=="win" and o[2].result=="tie" and o[3].result=="loss")
p.d.connected=false;assert(#C.opponents(p,"a")==2);p.bot={bot=true};assert(#C.opponents(p,"a")==0)
local s=C.summary({{opponents=o},{opponents=o},{practice=true,opponents=o},{}});assert(s.online==3 and s.practice==1 and #s.rivals==3 and s.rivals[1].wins==2 and s.rivals[2].ties==2 and s.rivals[3].losses==2)
print("Career: human-only completed rivalries, ties, disconnects and practice isolation passed")
