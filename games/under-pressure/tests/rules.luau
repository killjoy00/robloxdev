local R=require("../src/shared/Rules")
local function setup(rng,n)
 local s=R.new(100,rng or function() return .99 end)
 for i=1,n or 3 do assert(R.add(s,tostring(i),"Diver "..i,false)) end
 assert(R.start(s,"1",0));return s
end
local function choose(s,id,c,seq)
 return R.choose(s,id,s.match,s.round,s.turn,c,seq or 1,s.started)
end
local s=setup()
assert(choose(s,"1","stay"));assert(R.snapshot(s,"2").ownChoice==nil);assert(R.snapshot(s,"2").failure==nil)
assert(R.advance(s,s.deadline));assert(s.phase=="dive" and s.players["2"].total==1 and s.players["1"].status=="aboard")
assert(choose(s,"1","escape"));R.advance(s,s.deadline);assert(s.players["1"].total==3)
s=setup()
for _=1,7 do assert(choose(s,"1","stay"));R.advance(s,s.deadline) end
assert(s.players["1"].total==0 and s.players["1"].status=="lost" and s.last.imploded)
s=setup(function()return .01 end)
assert(choose(s,"1","stay"));assert(choose(s,"2","stay"));R.advance(s,s.deadline)
assert(choose(s,"1","escape"));assert(choose(s,"2","stay"));R.advance(s,s.deadline)
assert(s.players["1"].total==3 and s.players["2"].total==0)
s=setup()
assert(choose(s,"1","stay",2));assert(not choose(s,"1","escape",1));assert(not R.choose(s,"2",s.match,s.round,s.turn,"stay",1,s.deadline))
s=setup(nil,100)
for round=1,6 do R.advance(s,s.deadline);if round<6 then R.advance(s,s.deadline) end end
assert(s.phase=="finished")
for _,p in pairs(s.players) do assert(p.total==6) end
print("Under Pressure: privacy, solo escape, solo implosion, deadlines, 100-player rules and six dives passed")
