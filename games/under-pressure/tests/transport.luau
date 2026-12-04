local R=require("../src/shared/Rules")
local s=R.new(100,function()return .99 end)
for i=1,100 do assert(R.add(s,tostring(i),"Diver "..i,false))end
assert(R.start(s,"1",0))
assert(R.choose(s,"1",s.match,s.round,s.turn,"stay",1,1))
assert(R.choose(s,"2",s.match,s.round,s.turn,"escape",1,1))
local public=R.snapshot(s,nil)
assert(#public.players==100 and public.ownChoice==nil and public.choices==nil and public.fragility==nil)
for _,p in ipairs(public.players)do assert(p.choice==nil and p.ownChoice==nil and p.fragility==nil)end
assert(R.snapshot(s,"1").ownChoice.choice=="stay" and R.snapshot(s,"2").ownChoice.choice=="escape")
for i=1,100 do assert(R.react(s,tostring(i),"wave",2))end
assert(#s.messages==24 and s.messages[#s.messages].id==100)
assert(R.snapshot(s,nil).ownChoice==nil)
print("100-diver public snapshot privacy and bounded reaction history passed")
