local C=require("../src/shared/Content")
local Poses=require("../src/shared/Poses")
local function count(t) local n=0 for _ in pairs(t) do n+=1 end return n end
for _,id in ipairs(C.poseOrder) do
	assert(Poses.has(id),id)
	local len=Poses.length(id)
	assert(len>1 and len<4,id)
	-- Starts at rest, moves, then holds the last key.
	assert(count(Poses.sample(id,0))==0,id)
	local mid=Poses.sample(id,len*.5)
	assert(count(mid)>=2,id)
	local last,later=Poses.sample(id,len),Poses.sample(id,len+30)
	for name,v in pairs(last) do
		for k=1,4 do
			assert(v[k]==v[k] and math.abs(v[k])<=180,id..name)
			assert(math.abs(v[k]-later[name][k])<1e-9,id..name)
		end
	end
	-- Weight scales toward rest.
	assert(count(Poses.sample(id,len*.5,0))==0,id)
	for name,v in pairs(Poses.sample(id,len*.5,.5)) do
		for k=1,4 do assert(math.abs(v[k]-mid[name][k]*.5)<1e-9,id..name) end
	end
end
-- The twirl turns a full circle and ends facing forward, so it fades without spinning back.
local half=Poses.sample("twirl",.95)
assert(math.abs(math.abs(half.Root[2])-180)<1e-6)
local done=Poses.sample("twirl",Poses.length("twirl"))
assert(math.abs(done.Root[2])<1e-6)
assert(count(Poses.sample("nope",1))==0 and Poses.length("nope")==0)
-- Only known R15 joint names.
local known={}
for _,n in ipairs(Poses.joints) do known[n]=true end
for _,id in ipairs(C.poseOrder) do
	for t=0,Poses.length(id),.1 do for name in pairs(Poses.sample(id,t)) do assert(known[name]) end end
end
print("PASS PTD poses: every victory pose starts at rest, holds its last key, scales with weight, and the twirl ends facing forward")
