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
	local hero = if type(raw.hero) == "string" and C.heroes[raw.hero] then raw.hero else "Briar"
	local p = {hero=hero, equip={}, looks={}, gear={}, nodes={}, stones=int(raw.stones,0,1000000), plans=int(raw.plans,0,1000000),
		runs=int(raw.runs,0,9007199254740991), settled=int(raw.settled,0,9007199254740991), best=int(raw.best,0,#C.waves),
		tint=if type(raw.tint)=="string" and C.palettes[raw.tint] then raw.tint else nil,
		rewards={}, lastEdit=if type(raw.lastEdit)=="string" and #raw.lastEdit<=64 then raw.lastEdit else nil,
		startToken=if type(raw.startToken) == "string" and #raw.startToken <= 64 then raw.startToken else nil}
	p.settled = math.min(p.settled,p.runs)
	p.pose = if type(raw.pose)=="string" and C.poses[raw.pose] and C.poses[raw.pose].best<=p.best then raw.pose else "curtsy"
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
	if action=="hero" and C.heroes[id] then p.hero=id
	elseif action=="buy" then
		local node=C.tree[id]
		if not node or p.nodes[id] or (node.need and not p.nodes[node.need]) or p.plans<node.cost then return nil,"Workshop choice is locked or unaffordable." end
		p.nodes[id]=true
		p.plans-=node.cost
		-- A newly unlocked tower joins the loadout while there is room.
		for _,tid in ipairs(C.towerOrder) do
			if C.towers[tid].unlock==id and #p.loadout<C.loadoutSize and not table.find(p.loadout,tid) then table.insert(p.loadout,tid) end
		end
	elseif action=="equip" or action=="look" then
		if not table.find(C.slots,arg) then return nil,"Choose an outfit slot." end
		if id ~= "none" and (not P.owns(p,id) or C.gear[id].slot~=arg) then return nil,"That item does not fit this slot or is locked." end
		if action=="equip" then p.equip[arg]=id else p.looks[arg]=if id=="none" then nil else id end
	elseif action=="level" then
		local g=p.gear[id]
		if not g or g.level>=3 then return nil,"That item cannot gain a level." end
		local cost=if g.level==1 then 3 else 5
		if p.stones<cost then return nil,"Not enough Stitchstones." end
		if g.level==2 and arg~="focus" and arg~="reach" then return nil,"Choose your level-3 specialization first." end
		p.stones-=cost
		g.level+=1
		if g.level==3 then g.style=arg end
	elseif action=="style" then
		if not p.gear[id] or p.gear[id].level~=3 or (arg~="reach" and arg~="focus") then return nil,"That specialization is locked." end
		p.gear[id].style=arg
	elseif action=="loadout" then
		local t=C.towers[id]
		if not t or (t.unlock and not p.nodes[t.unlock]) then return nil,"That tower is locked." end
		local at=table.find(p.loadout,id)
		if arg=="remove" then
			if not at then return nil,"That tower is not in your loadout." end
			if #p.loadout<=1 then return nil,"Keep at least one tower in your loadout." end
			table.remove(p.loadout,at)
		elseif arg=="add" then
			if at then return nil,"That tower is already in your loadout." end
			if #p.loadout>=C.loadoutSize then return nil,"Your loadout holds "..C.loadoutSize.." towers. Remove one first." end
			table.insert(p.loadout,id)
		else return nil,"Choose add or remove." end
	elseif action=="pose" then
		local pose=C.poses[id]
		if not pose then return nil,"Choose a victory pose." end
		if pose.best>p.best then return nil,"Clear "..pose.best.." waves in one run to unlock "..pose.name.."." end
		p.pose=id
	elseif action=="tint" then
		if id~="none" and not C.palettes[id] then return nil,"Choose a gown colour." end
		p.tint=if id=="none" then nil else id
	else return nil,"Unknown wardrobe action." end
	p.lastEdit=op
	return P.normalize(p)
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
