--!nonstrict
local C = if script then require(script.Parent.Content) else require("./Content")
local P = {}
local function int(n, default, cap)
	if type(n) ~= "number" or n ~= n or n == math.huge or n == -math.huge then return default end
	return math.clamp(math.floor(n), 0, cap)
end
local function dict(value) return if type(value) == "table" then value else {} end
function P.owns(p, id)
	local item = C.gear[id]
	return item ~= nil and (item.unlock == nil or p.nodes[item.unlock] == true)
end
function P.normalize(raw)
	raw = dict(raw)
	-- A crown counts only once the best run has unlocked it.
	local bestRun = int(raw.best,0,#C.waves)
	local hero = if type(raw.hero) == "string" and C.heroes[raw.hero] and (C.heroes[raw.hero].best or 0) <= bestRun then raw.hero else "Briar"
	local p = {hero=hero, equip={}, looks={}, gear={}, nodes={}, stones=int(raw.stones,0,1000000), plans=int(raw.plans,0,1000000),
		runs=int(raw.runs,0,9007199254740991), settled=int(raw.settled,0,9007199254740991), best=int(raw.best,0,#C.waves),
		tint=if type(raw.tint)=="string" and C.palettes[raw.tint] then raw.tint else nil,
		rewards={}, lastEdit=if type(raw.lastEdit)=="string" and #raw.lastEdit<=64 then raw.lastEdit else nil,
		startToken=if type(raw.startToken) == "string" and #raw.startToken <= 64 then raw.startToken else nil}
	p.settled = math.min(p.settled,p.runs)
	p.pose = if type(raw.pose)=="string" and C.poses[raw.pose] and C.poses[raw.pose].best<=p.best then raw.pose else "curtsy"
	p.hair = if type(raw.hair)=="string" and C.hairstyles[raw.hair] and C.hairstyles[raw.hair].best<=p.best then raw.hair else "own"
	p.hairColor = if type(raw.hairColor)=="string" and C.hairColors[raw.hairColor] then raw.hairColor else "chestnut"
	local daily = dict(raw.daily)
	p.daily = {day=int(daily.day,0,10000000), streak=int(daily.streak,0,100000)}
	-- Pets: level per owned pet. Best-run pets follow the best run; streak pets stay once
	-- earned (saved with a level of at least 1).
	p.pets = {}
	local savedPets = dict(raw.pets)
	for _,id in ipairs(C.petOrder) do
		local def=C.pets[id]
		local level=int(savedPets[id],0,2)
		local earned=if def.best then p.best>=def.best elseif def.streak then level>0 else true
		if earned then p.pets[id]=math.max(1,level) end
	end
	p.pet = if type(raw.pet)=="string" and p.pets[raw.pet] then raw.pet else "bunny"
	for _,id in ipairs(C.nodeOrder) do
		local node=C.tree[id]
		if dict(raw.nodes)[id] == true and (not node.need or p.nodes[node.need]) then p.nodes[id]=true end
	end
	for _,id in ipairs(C.gearOrder) do
		if C.gear[id].power and P.owns(p,id) then
			local old = dict(dict(raw.gear)[id])
			local level = math.clamp(int(old.level,1,3),1,3)
			p.gear[id] = {level=level, style=if level==3 and (old.style=="reach" or old.style=="focus") then old.style else nil}
		end
	end
	for _,slot in ipairs(C.slots) do
		local item = dict(raw.equip)[slot]
		local look = dict(raw.looks)[slot]
		p.equip[slot] = if item == "none" or (type(item) == "string" and P.owns(p,item) and C.gear[item].slot == slot) then item else C.defaults[slot]
		if type(look) == "string" and P.owns(p,look) and C.gear[look].slot == slot then p.looks[slot]=look end
	end
	-- Tower loadout: up to C.loadoutSize owned towers; defaults to the first owned in order.
	local owned={}
	for _,id in ipairs(C.towerOrder) do
		local t=C.towers[id]
		if not t.unlock or p.nodes[t.unlock] then owned[id]=true end
	end
	p.loadout={}
	if type(raw.loadout)=="table" then
		for _,id in ipairs(raw.loadout) do
			if type(id)=="string" and owned[id] and not table.find(p.loadout,id) and #p.loadout<C.loadoutSize then table.insert(p.loadout,id) end
		end
	end
	if #p.loadout==0 then
		for _,id in ipairs(C.towerOrder) do
			if owned[id] and #p.loadout<C.loadoutSize then table.insert(p.loadout,id) end
		end
	end
	for _,id in ipairs({"clear", "perfect", "both"}) do
		if dict(raw.rewards)[id] == true then p.rewards[id]=true end
	end
	for _,id in ipairs(C.heroOrder) do
		if dict(raw.rewards)[id] == true then p.rewards[id]=true end
	end
	return p
end
function P.action(raw, action, id, arg, op)
	local p = P.normalize(raw)
	if op and p.lastEdit==op then return p end
	if type(id) ~= "string" or #id > 32 then return nil, "Choose an available item." end
	if action=="hero" and C.heroes[id] then
		local need=C.heroes[id].best or 0
		if need>p.best then return nil,"Clear "..need.." waves in one run to unlock the "..C.heroes[id].name.."." end
		p.hero=id
	elseif action=="buy" then
		local node=C.tree[id]
		if not node or p.nodes[id] or (node.need and not p.nodes[node.need]) or p.plans<node.cost then return nil,"You need more Blueprints, or the step before it first." end
		p.nodes[id]=true
		p.plans-=node.cost
		-- A newly unlocked tower joins the loadout while there is room.
		for _,tid in ipairs(C.towerOrder) do
			if C.towers[tid].unlock==id and #p.loadout<C.loadoutSize and not table.find(p.loadout,tid) then table.insert(p.loadout,tid) end
		end
	elseif action=="equip" or action=="look" then
		if not table.find(C.slots,arg) then return nil,"Pick a tiara, dress, shoes or charm slot." end
		if id ~= "none" and (not P.owns(p,id) or C.gear[id].slot~=arg) then return nil,"That item doesn't go there, or it's still locked." end
		if action=="equip" then p.equip[arg]=id else p.looks[arg]=if id=="none" then nil else id end
	elseif action=="level" then
		local g=p.gear[id]
		if not g or g.level>=3 then return nil,"That item is already at its top level." end
		local cost=if g.level==1 then 3 else 5
		if p.stones<cost then return nil,"You need more Stitchstones. You earn them by clearing waves." end
		if g.level==2 and arg~="focus" and arg~="reach" then return nil,"Pick one of the two level 3 upgrades." end
		p.stones-=cost
		g.level+=1
		if g.level==3 then g.style=arg end
	elseif action=="style" then
		if not p.gear[id] or p.gear[id].level~=3 or (arg~="reach" and arg~="focus") then return nil,"Reach level 3 first." end
		p.gear[id].style=arg
	elseif action=="loadout" then
		local t=C.towers[id]
		if not t or (t.unlock and not p.nodes[t.unlock]) then return nil,"Unlock that tower at the Royal Workshop first." end
		local at=table.find(p.loadout,id)
		if arg=="remove" then
			if not at then return nil,"You're not bringing that tower." end
			if #p.loadout<=1 then return nil,"Bring at least one tower." end
			table.remove(p.loadout,at)
		elseif arg=="add" then
			if at then return nil,"You're already bringing that tower." end
			if #p.loadout>=C.loadoutSize then return nil,"You can bring "..C.loadoutSize.." towers. Remove one first." end
			table.insert(p.loadout,id)
		else return nil,"Pick add or remove." end
	elseif action=="pose" then
		local pose=C.poses[id]
		if not pose then return nil,"Pick a victory pose." end
		if pose.best>p.best then return nil,"Clear "..pose.best.." waves in one run to unlock "..pose.name.."." end
		p.pose=id
	elseif action=="hair" then
		local style=C.hairstyles[id]
		if not style then return nil,"Pick a hairstyle." end
		if style.best>p.best then return nil,"Clear "..style.best.." waves in one run to unlock "..style.name.."." end
		p.hair=id
	elseif action=="hairColor" then
		if not C.hairColors[id] then return nil,"Pick a hair color." end
		p.hairColor=id
	elseif action=="pet" then
		if not C.pets[id] then return nil,"Pick a pet." end
		if not p.pets[id] then return nil,C.petUnlock(id).." to meet "..C.pets[id].name.."." end
		p.pet=id
	elseif action=="petLevel" then
		if not p.pets[id] then return nil,"Meet that pet first." end
		if p.pets[id]>=2 then return nil,C.pets[id].name.." is already at the top level." end
		if p.stones<C.petLevelCost then return nil,"You need more Stitchstones. You earn them by clearing waves." end
		p.stones-=C.petLevelCost
		p.pets[id]=2
	elseif action=="tint" then
		if id~="none" and not C.palettes[id] then return nil,"Pick a gown color." end
		p.tint=if id=="none" then nil else id
	else return nil,"That didn't work. Try again." end
	p.lastEdit=op
	return P.normalize(p)
end
-- The daily reward for UTC day `today` (whole days since 1970). Returns the new profile,
-- nil and {stones, plans, streak, day}; or nil and a reason when today is already claimed.
function P.claimDaily(raw, today)
	local p=P.normalize(raw)
	if type(today)~="number" or today~=today or math.floor(today)<=p.daily.day then return nil,"Today's reward is already claimed." end
	today=math.floor(today)
	local streak=if today==p.daily.day+1 then p.daily.streak+1 else 1
	local reward=C.daily[math.min(streak,#C.daily)]
	p.stones=math.min(1000000,p.stones+(reward.stones or 0))
	p.plans=math.min(1000000,p.plans+(reward.plans or 0))
	p.daily={day=today,streak=streak}
	-- Streak pets join on the day the streak reaches them.
	local newPet=nil
	for _,id in ipairs(C.petOrder) do
		local def=C.pets[id]
		if def.streak and streak>=def.streak and not p.pets[id] then p.pets[id]=1; newPet=id end
	end
	return P.normalize(p),nil,{stones=reward.stones or 0,plans=reward.plans or 0,streak=streak,day=today,pet=newPet}
end
function P.begin(raw, token)
	local p=P.normalize(raw)
	if type(token)~="string" or #token==0 or #token>64 then return nil end
	if p.startToken~=token then
		p.runs+=1
		p.startToken=token
	end
	return p
end
function P.reward(raw, sequence, cleared, goodGate, entryHero)
	local p=P.normalize(raw)
	if type(sequence)~="number" or sequence~=p.runs or sequence<=p.settled then return p,false,nil end
	p.settled=sequence
	cleared=int(cleared,0,#C.waves)
	p.best=math.max(p.best,cleared)
	local earnedStones=cleared+(if cleared==#C.waves then 2 else 0)
	local earnedPlans=0
	local milestones={}
	p.stones=math.min(1000000,p.stones+earnedStones)
	-- Steady Blueprints: one for every three waves cleared.
	local steady=math.floor(cleared/3)
	earnedPlans+=steady
	p.plans=math.min(1000000,p.plans+steady)
	local function first(key,n,label)
		if not p.rewards[key] then
			p.rewards[key]=true
			earnedPlans+=n
			p.plans=math.min(1000000,p.plans+n)
			table.insert(milestones,label)
		end
	end
	if cleared==#C.waves then
		earnedPlans+=1
		p.plans=math.min(1000000,p.plans+1)
		first("clear",2,"First Clear")
		if goodGate then first("perfect",1,"Untouched Gate") end
		if C.heroes[entryHero] then p.rewards[entryHero]=true end
		if p.rewards.Briar and p.rewards.Lumi then first("both",2,"Both Crowns") end
	end
	return p,true,{stones=earnedStones,plans=earnedPlans,milestones=milestones}
end
function P.view(p)
	p=P.normalize(p)
	p.runs=nil
	p.settled=nil
	p.startToken=nil
	p.lastEdit=nil
	return p
end
return P
