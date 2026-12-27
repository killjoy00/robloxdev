local C=require("../src/shared/Content")
local Cuddle=require("../src/shared/Cuddle")
local Poses=require("../src/shared/Poses")
-- The phases follow one another with no gap and end.
assert(0<Cuddle.leap and Cuddle.leap<Cuddle.hug and Cuddle.hug<Cuddle.down and Cuddle.down<Cuddle.trick and Cuddle.trick<Cuddle.length)
local order,seen={"open","leap","hug","down","trick"},{}
for t=0,Cuddle.length-.001,.01 do
	local name,f=Cuddle.phase(t)
	assert(f>=0 and f<=1,name)
	if seen[#seen]~=name then table.insert(seen,name) end
end
assert(table.concat(seen,",")==table.concat(order,","))
assert(Cuddle.phase(-.1)=="none" and Cuddle.phase(Cuddle.length)=="none")
-- Her pose covers the whole hug and lets go before the trick is over.
assert(Poses.has("cuddle") and not C.poses.cuddle)
assert(Poses.length("cuddle")>=Cuddle.down and Poses.length("cuddle")<Cuddle.length)
-- Every pet has its own trick: at rest at both ends, smooth, never through the floor, near her.
local shapes={}
for _,id in ipairs(C.petOrder) do
	assert(Cuddle.moment[id] and Cuddle.moment[id]>0 and Cuddle.moment[id]<1,id)
	for _,f in ipairs({0,1}) do
		local o=Cuddle.pose(id,f)
		for k,v in pairs(o) do
			if k=="pitch" or k=="yaw" or k=="roll" then v=(v+180)%360-180 end
			assert(math.abs(v)<1e-6,id.." "..k.." at "..f)
		end
	end
	local last,sum=nil,0
	for f=0,1,1/102 do -- one frame at 60 fps
		local o=Cuddle.pose(id,f)
		if last then
			assert(math.abs(o.x-last.x)<.35 and math.abs(o.y-last.y)<.35 and math.abs(o.z-last.z)<.35,id.." jumps")
			for _,k in ipairs({"pitch","yaw","roll"}) do assert(math.abs(o[k]-last[k])<30,id.." snaps "..k) end
		end
		if not C.pets[id].fly then assert(o.y>=-1e-6,id.." sinks") end
		assert(math.abs(o.x)<3 and o.y<3.2 and math.abs(o.z)<3,id.." strays")
		sum+=math.abs(o.x)+o.y*2+o.z*3+math.abs(o.pitch)*.01+math.abs(o.yaw)*.02+math.abs(o.roll)*.03
		last=o
	end
	for other,v in pairs(shapes) do assert(math.abs(v-sum)>.5,id.." is like "..other) end
	shapes[id]=sum
end
-- One cuddle at a time for her and for the pet, and only close by.
assert(Cuddle.can(100,nil,nil,4))
assert(not Cuddle.can(100,97,nil,4) and Cuddle.can(100+Cuddle.length,100,nil,4))
assert(not Cuddle.can(100,nil,101,4) and Cuddle.can(101,nil,101,4))
assert(not Cuddle.can(100,nil,nil,Cuddle.serverReach+1) and Cuddle.reach<Cuddle.serverReach)
print("PASS PTD cuddles: phases, her pose, six tricks that start and end at rest, one at a time, close by")
