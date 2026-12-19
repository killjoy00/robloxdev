local C=require("../src/shared/Content")
local P=require("../src/shared/Profile")
local M=require("../src/shared/Match")
local function first(hero)
	local p=assert(P.action(nil,"hero",hero))
	return M.new(p,140)
end
local a,b=first("Briar"),first("Lumi")
assert(a.phase=="first" and a.wave==0 and a.crowns==112)
for _,s in ipairs({a,b}) do
	assert(not M.place(s,math.huge,"archer"))
	assert(not M.place(s,0/0,"archer"))
	assert(not M.place(s,2.5,"archer"))
	assert(not M.place(s,2,"fake"))
	assert(not M.place(s,2,"guard"))
	assert(not M.cast(s,2))
	assert(M.move(s,1))
	assert(not M.move(s,5))
	assert(M.place(s,2,"archer") and s.phase=="wave" and s.wave==1 and s.crowns==78)
	assert(not M.place(s,2,"archer"))
	assert(s.crowns==78 and #s.queue==C.waves[1].n)
	M.tick(s,.1)
	assert(s.enemies[1].lane==1)
	assert(not M.cast(s,5))
	assert(M.cast(s,1))
	assert(not M.cast(s,1))
end
assert(math.abs(a.enemies[1].root-b.enemies[1].root-1)<.001)
assert(a.moveReady>b.moveReady and a.castReady>b.castReady)
for i,x in ipairs(a.queue) do
	local y=b.queue[i]
	assert(x.kind==y.kind and x.lane==y.lane and x.time==y.time)
end
local neutral=assert(P.action(nil,"equip","petal","tiara"))
local c=M.new(neutral,140)
assert(M.place(c,2,"archer") and M.move(c,1))
M.tick(c,.1)
assert(not M.cast(c,1) and c.enemies[1].root==0)
local noSpend=first("Lumi")
assert(M.place(noSpend,2,"mage") and M.place(noSpend,6,"mage"))
assert(not M.place(noSpend,3,"hedge") and noSpend.crowns==16)
local glass=M.new(P.normalize({nodes={guard=true,bastion=true}}),140)
assert(glass.gate==15 and M.place(glass,7,"guard"))

-- Same commands as the UI; full deterministic solo runs using starter gear.
local function full(hero)
	local s=first(hero)
	assert(M.place(s,2,"archer"))
	assert(M.place(s,6,"archer"))
	local shopping={{3,"mage"},{7,"mage"},{1,"hedge"},{5,"hedge"},{4,"archer"},{8,"archer"}}
	local at=1
	for _=1,6200 do
		if s.phase=="won" or s.phase=="lost" then break end
		if shopping[at] and s.crowns>=C.towers[shopping[at][2]].cost then
			assert(M.place(s,shopping[at][1],shopping[at][2]))
			at+=1
		end
		if s.phase=="wave" then
			local active=false
			for _,e in ipairs(s.enemies) do if e.lane==C.pad(s.post) then active=true end end
			if not active then M.move(s,if s.post==2 then 6 else 2) end
			M.cast(s,s.post)
		end
		M.tick(s,.1)
	end
	return s
end
for _,hero in ipairs(C.heroOrder) do
	local s=full(hero)
	print(string.format("PTD_FULL_RUN hero=%s result=%s waves=%d hearts=%d elapsed=%.1f",hero,s.phase,s.cleared,s.gate,s.now))
	assert(s.phase=="won" and s.cleared==6 and s.gate>0)
	assert(s.now>300 and s.now<540 and s.prettyHits>0)
end

-- Isolated fixture: Witch wind-up, copy, and warning exposed to the client.
local function witchScenario(watch)
	local p=P.normalize({nodes={frost=watch,watch=watch}})
	local s=M.new(p,140)
	s.phase="wave"; s.wave=6; s.queue={{kind="witch",lane=1,time=0}}; s.spawnIndex=1; s.waveStart=0
	for _=1,220 do M.tick(s,.1) end
	return s
end
local regular=witchScenario(false)
local scouted=witchScenario(true)
assert(regular.clones==1 and scouted.clones==0 and #regular.enemies==2)
assert(M.view(scouted).alarm.lane==2 and M.view(scouted).alarm.seconds>0)
for _=1,100 do M.tick(scouted,.1) end
assert(scouted.clones==1 and #scouted.enemies==2)
for _=1,200 do M.tick(scouted,.1) end
assert(scouted.clones==1)
local failed=first("Briar")
assert(M.place(failed,1,"archer"))
for _=1,5100 do M.tick(failed,.1) end
assert(failed.phase=="lost" and failed.gate==0 and failed.cleared<6)
print("PASS PTD full starter runs, loss, determinism, tower and cast validation, and alternate-lane copy")
