--!nonstrict
-- Tower and enemy models for the 3D match, built from parts (no uploaded assets).
-- Every model is built around the origin, standing on y = 0 and facing -Z, with an
-- identity WorldPivot; callers place it with PivotTo. `anim` lists parts that move
-- relative to the model each frame (see Models.animate).
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("PrincessShared")
local C = require(Shared:WaitForChild("Content"))

local Models = {}
local function hex(s) return Color3.fromHex((s:gsub("#", ""))) end
Models.hex = hex
local ink = {stone = hex("F2E9F3"), stoneDark = hex("D9C8DF"), gold = hex("F3CC89"), dark = hex("25172D"), skin = hex("F8D9CF"),
	leaf = hex("6FB07E"), leafDark = hex("4C8A60"), rose = hex("EC78A8"), thorn = hex("6E4A5A"), wood = hex("8A6450"),
	robe = hex("6E58A8"), glass = hex("D4F0FA"), witch = hex("4A2E66"), white = Color3.new(1, 1, 1), eye = hex("FFF8FC")}
Models.ink = ink

-- Parts take a material from their palette colour unless they name one: marble stone,
-- metal gold, wood grain and leafy hedges.
local materialFor = {
	[ink.stone:ToHex()] = Enum.Material.Marble, [ink.stoneDark:ToHex()] = Enum.Material.Marble,
	[ink.gold:ToHex()] = Enum.Material.Metal, [ink.wood:ToHex()] = Enum.Material.Wood,
	[ink.leaf:ToHex()] = Enum.Material.LeafyGrass, [ink.leafDark:ToHex()] = Enum.Material.LeafyGrass,
	[ink.thorn:ToHex()] = Enum.Material.Wood,
}
local function part(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	local shape = props.Shape
	for k, v in pairs(props) do if k ~= "Shape" then p[k] = v end end
	if shape then p.Shape = shape end
	if props.Material == nil then p.Material = materialFor[p.Color:ToHex()] or Enum.Material.SmoothPlastic end
	p.Parent = parent
	return p
end
Models.part = part
local function merge(a, b) if b then for k, v in pairs(b) do a[k] = v end end return a end
-- Cylinder standing upright, centred at cf.
local function cyl(m, cf, h, d, color, extra)
	return part(m, merge({Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, d, d), CFrame = cf * CFrame.Angles(0, 0, math.rad(90)), Color = color}, extra))
end
local function ball(m, cf, d, color, extra)
	return part(m, merge({Shape = Enum.PartType.Ball, Size = Vector3.one * d, CFrame = cf, Color = color}, extra))
end
local function block(m, cf, size, color, extra)
	return part(m, merge({Size = size, CFrame = cf, Color = color}, extra))
end
-- Stepped cone: `steps` stacked discs from base centre cf, narrowing to the top.
local function cone(m, cf, h, d, steps, color, extra)
	local top
	for i = 0, steps - 1 do
		top = cyl(m, cf * CFrame.new(0, h * (i + .5) / steps, 0), h / steps + .03, d * (1 - i / (steps + .4)), color, extra)
	end
	return top
end
-- A spike (thin cylinder) from point p pointing along dir.
local function spike(m, p, dir, len, d, color)
	local cf = CFrame.lookAt(p + dir * len / 2, p + dir * len) * CFrame.Angles(0, math.rad(90), 0)
	return part(m, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, d, d), CFrame = cf, Color = color})
end
local function at(x, y, z) return CFrame.new(x, y, z) end

-- Towers ---------------------------------------------------------------------------

local function archerFigure(m, info, x, y, tint)
	local base = Vector3.new(x, y, 0)
	local parts = {
		{cyl(m, at(x, y + .9, 0), 1.8, 1.4, tint), CFrame.new(0, .9, 0) * CFrame.Angles(0, 0, math.rad(90))},
		{ball(m, at(x, y + 2.2, 0), 1.1, ink.skin), CFrame.new(0, 2.2, 0)},
		{ball(m, at(x, y + 2.35, .12), 1.25, tint), CFrame.new(0, 2.35, .12)},
		{block(m, at(x, y + 1.5, -.75), Vector3.new(.18, 2, .18), ink.wood), CFrame.new(0, 1.5, -.75)},
	}
	table.insert(info.aim, {base = base, parts = parts})
	return parts[2][1]
end

local builders = {}
function builders.archer(m, info, big, tint)
	local h = if big then 9 else 7
	cyl(m, at(0, 1 + h / 2, 0), h, 5, ink.stone)
	cyl(m, at(0, 1 + h * .35, 0), .5, 5.4, ink.stoneDark)
	cyl(m, at(0, 1 + h + .2, 0), .4, 5.6, ink.stoneDark)
	for i = 0, 5 do
		local a = i * math.pi / 3
		block(m, at(math.cos(a) * 2.45, 1 + h + .9, math.sin(a) * 2.45) * CFrame.Angles(0, -a, 0), Vector3.new(1, 1, 1.1), ink.stone)
	end
	block(m, at(0, 1 + h * .6, -2.45), Vector3.new(.9, 1.4, .2), ink.dark) -- window
	if big then
		cyl(m, at(0, 1 + h * .82, 0), .35, 5.2, ink.gold, {Material = Enum.Material.Neon})
		cyl(m, at(2.2, 1 + h + 2.5, 1.6), 5, .25, ink.wood)
		local flag = block(m, at(2.2, 1 + h + 4, 2.6), Vector3.new(.15, 1.5, 2), tint)
		table.insert(info.bob, {part = flag, cf = flag.CFrame, amp = .12, speed = 3, roll = true})
		info.top = archerFigure(m, info, -.9, 1 + h + .4, tint)
		archerFigure(m, info, .9, 1 + h + .4, tint)
	else
		info.top = archerFigure(m, info, 0, 1 + h + .4, tint)
	end
end
function builders.hedge(m, info, big, tint)
	local s = if big then 1.25 else 1
	local mounds = {{-1.8, 0, 3.8}, {1.8, .5, 3.6}, {0, -1.9, 3.4}, {.3, 1.9, 3.4}, {0, 0, 4.4}}
	for i, b in ipairs(mounds) do
		ball(m, at(b[1] * s, 1 + 1.5 * s + (if i == 5 then .6 else 0), b[2] * s), b[3] * s, if i % 2 == 0 then ink.leafDark else tint:Lerp(ink.leaf, .5))
	end
	for i = 0, 9 do
		local a = i * math.pi / 5
		local dir = Vector3.new(math.cos(a), .35 + (i % 3) * .2, math.sin(a)).Unit
		spike(m, Vector3.new(math.cos(a) * 2.2 * s, 1 + 1.6 * s, math.sin(a) * 2.2 * s), dir, 1.5 * s, .28, ink.thorn)
	end
	local roses = if big then {{0, 4.1}, {-1.6, 3.2}, {1.7, 3.3}, {.4, 3}, {-.6, 3.4}} else {{0, 4}, {-1.5, 3.1}, {1.6, 3.2}}
	for i, r in ipairs(roses) do
		local rose = ball(m, at(r[1] * s, 1 + r[2] * s, (if i % 2 == 0 then .8 else -.6) * s), 1.2 * s, ink.rose)
		table.insert(info.bob, {part = rose, cf = rose.CFrame, amp = .12, speed = 2 + i * .3})
		if i == 1 then info.top = rose end
	end
	if big then cyl(m, at(0, 1.1, 0), .3, 7.4, ink.gold, {Material = Enum.Material.Neon}) end
end
function builders.mage(m, info, big, tint)
	cyl(m, at(0, 1.6, 0), 1.2, 3.6, ink.stone)
	cone(m, at(0, 2.2, 0), 3.3, 2.8, 4, ink.robe)
	if big then cyl(m, at(0, 2.35, 0), .3, 2.9, ink.gold, {Material = Enum.Material.Neon}) end
	ball(m, at(0, 6, 0), 1.3, ink.skin)
	cyl(m, at(0, 6.65, 0), .2, 2.3, ink.robe)
	cone(m, at(0, 6.7, 0), 1.9, 1.3, 3, ink.robe)
	cyl(m, at(1.3, 4.4, 0), 4.6, .25, ink.wood)
	local orb = ball(m, at(1.3, 7.3, 0), if big then 2 else 1.6, tint, {Material = Enum.Material.Neon})
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = tint, 16, 1.6
	light.Parent = orb
	table.insert(info.bob, {part = orb, cf = orb.CFrame, amp = .35, speed = 2.2})
	info.top = orb
	if big then
		local spark = ball(m, at(1.8, 6.2, 0), .7, tint, {Material = Enum.Material.Neon})
		table.insert(info.orbit, {part = spark, center = Vector3.new(0, 6.2, 0), r = 1.9, speed = 2.6})
	end
end
function builders.guard(m, info, big, tint)
	local glass = {Material = Enum.Material.Glass, Transparency = .08}
	for side = -1, 1, 2 do block(m, at(side * .55, 1.8, 0), Vector3.new(.8, 1.6, .8), ink.glass, glass) end
	block(m, at(0, 3.7, 0), Vector3.new(2.4, 2.6, 1.6), ink.glass, glass)
	ball(m, at(0, 5.7, 0), 1.5, ink.glass, glass)
	block(m, at(0, 6.4, 0), Vector3.new(.3, .7, 1.4), tint, {Material = Enum.Material.Neon})
	local w = if big then 4.6 else 3.4
	info.top = block(m, at(0, 3.8, -1.3), Vector3.new(w, 4, .45), tint, {Material = Enum.Material.Glass, Transparency = .2})
	block(m, at(0, 3.8, -1.55), Vector3.new(w * .35, w * .35, .1), ink.white, {Material = Enum.Material.Neon})
	if big then cyl(m, at(0, 1.1, 0), .3, 7.4, ink.gold, {Material = Enum.Material.Neon}) end
end

function builders.ballista(m, info, big, tint)
	block(m, at(0, 1.6, 0), Vector3.new(4.6, 1.2, 4.6), ink.wood, {Material = Enum.Material.WoodPlanks})
	cyl(m, at(0, 2.7, 0), 1.2, 1.4, ink.stoneDark)
	local w = if big then 6.6 else 5.6
	local parts = {
		{block(m, at(0, 3.6, -.4), Vector3.new(w, .35, .5), ink.wood), CFrame.new(0, 0, -.4)},
		{block(m, at(0, 3.6, -.6), Vector3.new(.5, .5, 4.2), ink.wood), CFrame.new(0, 0, -.6)},
		{block(m, at(0, 3.95, -1.4), Vector3.new(.25, .25, 3.4), tint, {Material = Enum.Material.Neon}), CFrame.new(0, .35, -1.4)},
	}
	table.insert(info.aim, {base = Vector3.new(0, 3.6, 0), parts = parts})
	info.top = parts[3][1]
end
function builders.starfall(m, info, big, tint)
	cyl(m, at(0, 4, 0), 6, 3.6, ink.stone)
	cone(m, at(0, 7, 0), 3, 3.6, 4, tint)
	local star = ball(m, at(0, 11, 0), if big then 2.3 else 1.8, ink.gold, {Material = Enum.Material.Neon})
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = ink.gold, 18, 1.5
	light.Parent = star
	table.insert(info.bob, {part = star, cf = star.CFrame, amp = .4, speed = 1.6})
	for i = 1, 2 do
		local mote = ball(m, at(2.2, 9, 0), .6, tint, {Material = Enum.Material.Neon})
		table.insert(info.orbit, {part = mote, center = Vector3.new(0, 9, 0), r = 2.2, speed = 2, phase = i * math.pi})
	end
	info.top = star
end
function builders.bell(m, info, big, tint)
	for _, p in ipairs({{-1.6, -1.6}, {1.6, -1.6}, {-1.6, 1.6}, {1.6, 1.6}}) do block(m, at(p[1], 4, p[2]), Vector3.new(.6, 6, .6), ink.stone) end
	cone(m, at(0, 7, 0), 2.5, 5, 3, tint)
	local bell = cyl(m, at(0, 5.3, 0), 1.6, if big then 2.4 else 2, ink.gold)
	table.insert(info.bob, {part = bell, cf = bell.CFrame, amp = .25, speed = 3, roll = true})
	info.top = bell
end
function builders.fountain(m, info, big, tint)
	cyl(m, at(0, 1.6, 0), 1.2, 7, ink.stone)
	cyl(m, at(0, 2.25, 0), .2, 6.2, tint, {Material = Enum.Material.Glass, Transparency = .2})
	cyl(m, at(0, 3.2, 0), 2.2, 1.2, ink.stone)
	cyl(m, at(0, 4.4, 0), .5, 3, ink.stone)
	local spray = ball(m, at(0, 5.2, 0), if big then 1.7 else 1.3, tint, {Material = Enum.Material.Neon, Transparency = .2})
	table.insert(info.bob, {part = spray, cf = spray.CFrame, amp = .3, speed = 2.5})
	for i = 1, (if big then 3 else 2) do
		local fairy = ball(m, at(2.5, 4.5, 0), .45, ink.rose, {Material = Enum.Material.Neon})
		table.insert(info.orbit, {part = fairy, center = Vector3.new(0, 4.5, 0), r = 2.5, speed = 1.5, phase = i * 2.1})
	end
	info.top = spray
end
function builders.knight(m, info, big, tint)
	block(m, at(0, 3, 0), Vector3.new(6, 4, 5), ink.stone)
	block(m, at(0, 5.8, -1.1) * CFrame.Angles(math.rad(35), 0, 0), Vector3.new(6.6, .5, 3.4), tint)
	block(m, at(0, 5.8, 1.1) * CFrame.Angles(math.rad(-35), 0, 0), Vector3.new(6.6, .5, 3.4), tint)
	block(m, at(0, 2.2, -2.55), Vector3.new(1.6, 2.4, .2), ink.dark)
	cyl(m, at(0, 4.1, -2.6) * CFrame.Angles(0, math.rad(90), 0), .2, 1.3, ink.gold)
	cyl(m, at(2.6, 7.5, 0), 4, .25, ink.wood)
	local flag = block(m, at(2.6, 8.6, .9), Vector3.new(.15, 1.3, 1.8), tint)
	table.insert(info.bob, {part = flag, cf = flag.CFrame, amp = .12, speed = 3, roll = true})
	if big then block(m, at(0, 1.2, -2.6), Vector3.new(6, .3, .2), ink.gold, {Material = Enum.Material.Neon}) end
	info.top = flag
end
function builders.stables(m, info, big, tint)
	block(m, at(0, 2.6, .6), Vector3.new(7, 3.2, 3.8), ink.wood, {Material = Enum.Material.WoodPlanks})
	info.top = block(m, at(0, 4.5, .6) * CFrame.Angles(math.rad(-10), 0, 0), Vector3.new(7.6, .5, 4.6), tint)
	for _, y in ipairs({1.2, 1.8}) do block(m, at(0, y, -2.2), Vector3.new(7, .3, .3), ink.wood) end
	ball(m, at(1.5, 3.2, -1.4), 1.2, if big then ink.white else hex("C9A27E"))
	block(m, at(1.5, 3, -2.1), Vector3.new(.6, .6, .9), if big then ink.white else hex("C9A27E"))
	if big then cyl(m, at(1.5, 4, -1.9) * CFrame.Angles(math.rad(-60), 0, 0), .9, .18, ink.gold, {Material = Enum.Material.Neon}) end
end
function builders.griffin(m, info, big, tint)
	cyl(m, at(0, 3, 0), 4, 3, ink.stone)
	cyl(m, at(0, 5.3, 0), .8, 4, ink.wood)
	for i = 1, (if big then 3 else 2) do
		local g = ball(m, at(4, 8, 0), 1.6, tint)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(-.8, 0, 0), Vector3.new(.8, 0, 0)
		a0.Parent, a1.Parent = g, g
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Color = ColorSequence.new(tint)
		trail.Transparency = NumberSequence.new(.3, 1)
		trail.Lifetime = .4
		trail.Parent = g
		table.insert(info.orbit, {part = g, center = Vector3.new(0, 8, 0), r = 4, speed = 1.2, phase = i * 2.1, face = true})
		if i == 1 then info.top = g end
	end
end

-- Returns model, info. info.top is where shots start; info.aim/bob/orbit animate.
function Models.tower(kind, tier)
	local def = C.towers[kind]
	local tint = hex(def.color)
	local m = Instance.new("Model")
	m.Name = "Tower_" .. kind
	local info = {aim = {}, bob = {}, orbit = {}}
	cyl(m, at(0, .5, 0), 1, 9, ink.stone)
	cyl(m, at(0, .15, 0), .3, 9.8, tint)
	builders[kind](m, info, tier >= 2, tint)
	if tier >= 3 then
		-- Tier 3 crest: a golden gem floating over the tower.
		local crest = ball(m, at(0, info.top.Position.Y + 2.8, 0), 1, ink.gold, {Material = Enum.Material.Neon})
		table.insert(info.bob, {part = crest, cf = crest.CFrame, amp = .3, speed = 2})
	end
	m.WorldPivot = CFrame.identity
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(130, 20)
	bb.StudsOffset = Vector3.new(0, 2.4, 0)
	bb.MaxDistance = 120
	bb.Parent = info.top
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.TextColor3 = ink.eye
	label.TextStrokeTransparency = .4
	label.Text = def.name .. (if tier >= 3 then "  ★★" elseif tier >= 2 then "  ★" else "")
	label.Parent = bb
	return m, info
end

-- See-through tower for placement preview.
function Models.ghost(kind)
	local m, info = Models.tower(kind, 1)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Transparency = .55
			d.Material = Enum.Material.ForceField
			d.CanQuery = false
			d.CastShadow = false
		elseif d:IsA("BillboardGui") or d:IsA("PointLight") then
			d:Destroy()
		end
	end
	return m, info
end

-- Enemies --------------------------------------------------------------------------

local function eyes(m, z, y, spread, d, hidden)
	for side = -1, 1, 2 do
		ball(m, at(side * spread, y, z), d, ink.eye, {Transparency = if hidden then .7 else 0})
		ball(m, at(side * spread, y, z - d * .3), d * .5, ink.dark, {Transparency = if hidden then .7 else 0})
	end
end

local enemyBuilders = {}
function enemyBuilders.foot(m, info, base)
	info.body = ball(m, CFrame.identity, 3.4, base)
	local spikeColor = base:Lerp(ink.dark, .35)
	for i = 0, 7 do
		local a = i * math.pi / 4
		local dir = Vector3.new(math.cos(a), .5 + (i % 2) * .4, math.sin(a)).Unit
		spike(m, dir * 1.5, dir, 1.2, .3, spikeColor)
	end
	spike(m, Vector3.new(0, 1.6, 0), Vector3.yAxis, 1.3, .3, spikeColor)
	eyes(m, -1.45, .35, .6, .75)
	for side = -1, 1, 2 do ball(m, at(side * .8, -1.65, -.2), .95, spikeColor) end
	info.ground, info.top = 2.1, 3.2
end
function enemyBuilders.runner(m, info, base)
	info.body = ball(m, CFrame.identity, 2.6, base)
	for side = -1, 1, 2 do
		block(m, at(side * .7, 1.5, .2) * CFrame.Angles(0, 0, side * -.4), Vector3.new(.3, 1.3, .7), ink.leaf)
	end
	eyes(m, -1.1, .3, .5, .6)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, .6, .8), Vector3.new(0, -.6, .8)
	a0.Parent, a1.Parent = info.body, info.body
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(base)
	trail.Transparency = NumberSequence.new(.35, 1)
	trail.Lifetime = .35
	trail.LightEmission = .4
	trail.Parent = info.body
	info.lean = 14
	info.ground, info.top = 1.4, 2.4
end
function enemyBuilders.armor(m, info, base)
	local metal = {Material = Enum.Material.Metal}
	info.body = block(m, CFrame.identity, Vector3.new(3.4, 3.6, 2.8), base, metal)
	cyl(m, at(0, 2.5, 0), 1.5, 3, base:Lerp(ink.white, .2), metal)
	block(m, at(0, 2.5, -1.45), Vector3.new(2, .28, .12), ink.dark)
	block(m, at(0, 3.6, .2), Vector3.new(.4, 1, 1.8), ink.rose)
	block(m, at(0, -.2, -1.7), Vector3.new(2.6, 3, .4), hex("E6F0FF"), {Material = Enum.Material.Glass, Transparency = .15})
	for side = -1, 1, 2 do block(m, at(side * .8, -2.3, 0), Vector3.new(1, 1, 1.2), base:Lerp(ink.dark, .3), metal) end
	info.ground, info.top = 2.8, 4.2
end
function enemyBuilders.shade(m, info, base)
	info.body = ball(m, CFrame.identity, 3.2, base, {Material = Enum.Material.ForceField})
	for side = -1, 1, 2 do ball(m, at(side * .55, .35, -1.35), .55, ink.white, {Material = Enum.Material.Neon}) end
	local wisps = Instance.new("ParticleEmitter")
	wisps.Color = ColorSequence.new(base)
	wisps.LightEmission = .5
	wisps.Size = NumberSequence.new(.6, 0)
	wisps.Transparency = NumberSequence.new(.3, 1)
	wisps.Lifetime = NumberRange.new(.6, 1)
	wisps.Rate = 10
	wisps.Speed = NumberRange.new(.5, 1.2)
	wisps.SpreadAngle = Vector2.new(180, 180)
	wisps.Parent = info.body
	info.lift, info.ground, info.top = .8, 1.6, 2.4
end
local function witch(m, info, base, scale, ghost)
	local fx = if ghost then {Material = Enum.Material.ForceField} else nil
	info.body = cone(m, at(0, -4 * scale, 0), 6 * scale, 5 * scale, 5, ink.witch, fx)
	cyl(m, at(0, -3.85 * scale, 0), .3, 5.1 * scale, base, {Material = Enum.Material.Neon})
	ball(m, at(0, 2.6 * scale, 0), 2.2 * scale, hex("E6D7F2"), fx)
	eyes(m, -.95 * scale, 2.7 * scale, .45 * scale, .5 * scale)
	cyl(m, at(0, 3.55 * scale, 0), .25, 3.8 * scale, ink.witch, fx)
	cone(m, at(0, 3.65 * scale, 0), 3.2 * scale, 2.1 * scale, 4, ink.witch, fx)
	local mirror = cyl(m, at(2.6 * scale, 1 * scale, 0) * CFrame.Angles(math.rad(90), 0, 0), .35, 2.3 * scale, base, {Material = Enum.Material.Neon})
	table.insert(info.orbit, {part = mirror, center = Vector3.new(0, 1 * scale, 0), r = 3 * scale, speed = 1.6, face = true})
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = base, 18 * scale, 2
	light.Parent = mirror
	info.lift, info.ground, info.top = 1.6 * scale, 4 * scale, 7.5 * scale
end
function enemyBuilders.witch(m, info, base) witch(m, info, base, 1, false) end
function enemyBuilders.echo(m, info, base) witch(m, info, base, .65, true) end
function enemyBuilders.moth(m, info, base)
	for i, o in ipairs({{0, 0, 0}, {-1.4, .5, 1}, {1.3, -.3, 1.2}}) do
		local body = ball(m, at(o[1], o[2], o[3]), 1.2, base)
		if i == 1 then info.body = body end
		for side = -1, 1, 2 do
			local wing = block(m, at(o[1] + side * 1, o[2] + .2, o[3]), Vector3.new(1.6, .1, 1.2), base:Lerp(ink.white, .4), {Transparency = .2})
			table.insert(info.bob, {part = wing, cf = wing.CFrame, amp = .6 * side, speed = 16 + i, flap = true})
		end
	end
	info.lift, info.ground, info.top = 4, 1, 1.6
end
function enemyBuilders.ogre(m, info, base)
	info.body = ball(m, CFrame.identity, 5, base)
	ball(m, at(0, -.6, -1.6), 3, base:Lerp(ink.white, .2))
	ball(m, at(0, 3, -.4), 2.6, base:Lerp(ink.dark, .15))
	eyes(m, -1.6, 3.2, .5, .6)
	for side = -1, 1, 2 do
		spike(m, Vector3.new(side * .8, 4, -.3), Vector3.new(side * .5, 1, 0).Unit, 1.2, .35, ink.white)
		ball(m, at(side * 1.1, -2.4, 0), 1.6, base:Lerp(ink.dark, .3))
	end
	cyl(m, at(2.8, .4, -1) * CFrame.Angles(math.rad(-30), 0, 0), 3.6, .9, ink.wood)
	ball(m, at(2.8, 2.2, -2), 1.6, ink.wood)
	info.ground, info.top = 3.2, 4.8
end
function enemyBuilders.healer(m, info, base)
	info.body = cone(m, at(0, -2, 0), 3, 2.6, 4, base)
	ball(m, at(0, 1.6, 0), 1.4, hex("F6DDE8"))
	eyes(m, -.62, 1.7, .3, .4)
	local halo = cyl(m, at(1, 2.8, 0), .2, 1.4, ink.gold, {Material = Enum.Material.Neon})
	table.insert(info.orbit, {part = halo, center = Vector3.new(0, 2.8, 0), r = .01, speed = 2})
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = base, 10, 1.4
	light.Parent = halo
	info.lift, info.ground, info.top = .4, 2, 3.4
end
function enemyBuilders.hidden(m, info, base)
	info.body = ball(m, CFrame.identity, 3.2, base, {Material = Enum.Material.Glass, Transparency = .6})
	info.ground, info.top = 1.7, 2.6
end

-- Returns model, info. info.body tints with status; ground/lift/top place it.
function Models.enemy(kind, hidden)
	local key = if hidden then "hidden" else kind
	local base = if hidden then hex("8C7FA8") else hex(C.enemy[kind].color)
	local m = Instance.new("Model")
	m.Name = "Enemy_" .. key
	local info = {bob = {}, orbit = {}, aim = {}, base = base, lift = 0, lean = 0}
	;(enemyBuilders[key] or enemyBuilders.foot)(m, info, base)
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.CanQuery = false end end
	m.WorldPivot = CFrame.identity
	return m, info
end

-- Troops ---------------------------------------------------------------------------

-- A Rose Knight standing on the ground at the origin, facing -Z.
function Models.knightUnit(tint)
	local m = Instance.new("Model")
	m.Name = "RoseKnight"
	local metal = {Material = Enum.Material.Metal}
	for side = -1, 1, 2 do block(m, at(side * .3, .55, 0), Vector3.new(.45, 1.1, .5), ink.stoneDark, metal) end
	local body = block(m, at(0, 1.8, 0), Vector3.new(1.2, 1.5, .8), hex("D9DEEA"), metal)
	ball(m, at(0, 2.95, 0), .85, ink.skin)
	cyl(m, at(0, 3.2, 0), .6, 1, hex("D9DEEA"), metal)
	block(m, at(0, 3.7, .1), Vector3.new(.2, .5, .7), tint)
	block(m, at(-.75, 1.9, -.2), Vector3.new(.2, 1.3, 1), tint)
	block(m, at(.75, 2.2, -.6), Vector3.new(.15, .15, 1.6), ink.white, metal)
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.CanQuery = false end end
	m.WorldPivot = CFrame.identity
	return m, body
end

-- A mounted cavalry rider (unicorn when `horn`) at the origin, facing -Z.
function Models.rider(tint, horn)
	local m = Instance.new("Model")
	m.Name = "Cavalry"
	local coat = if horn then ink.white else hex("C9A27E")
	local body = block(m, at(0, 2, 0), Vector3.new(1.4, 1.4, 3), coat)
	for _, p in ipairs({{-.45, -1}, {.45, -1}, {-.45, 1}, {.45, 1}}) do block(m, at(p[1], .7, p[2]), Vector3.new(.35, 1.4, .35), coat:Lerp(ink.dark, .2)) end
	block(m, at(0, 2.9, -1.7) * CFrame.Angles(math.rad(35), 0, 0), Vector3.new(.7, 1.4, .8), coat)
	if horn then spike(m, Vector3.new(0, 3.6, -2.1), Vector3.new(0, .6, -1).Unit, .9, .18, ink.gold) end
	block(m, at(0, 3.3, .2), Vector3.new(.9, 1.2, .7), tint)
	ball(m, at(0, 4.2, .2), .7, hex("D9DEEA"), {Material = Enum.Material.Metal})
	cyl(m, at(.6, 3.4, -1.4) * CFrame.Angles(math.rad(90), 0, 0), 3.4, .18, ink.gold)
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.CanQuery = false end end
	m.WorldPivot = CFrame.identity
	return m, body
end

-- Moves animated parts of a placed model. `root` is the model's world CFrame.
function Models.animate(info, root, t, aimAt)
	for _, b in ipairs(info.bob) do
		local off = math.sin(t * b.speed + (b.phase or 0)) * b.amp
		b.part.CFrame = root * (if b.roll then b.cf * CFrame.Angles(off, 0, 0) elseif b.flap then b.cf * CFrame.Angles(0, 0, off) else b.cf + Vector3.new(0, off, 0))
	end
	for _, o in ipairs(info.orbit) do
		local a = t * o.speed + (o.phase or 0)
		local p = o.center + Vector3.new(math.cos(a) * o.r, 0, math.sin(a) * o.r)
		o.part.CFrame = root * (if o.face then CFrame.lookAt(p, o.center) else CFrame.new(p))
	end
	if aimAt then
		for _, f in ipairs(info.aim) do
			local base = root * f.base
			local flat = Vector3.new(aimAt.X, base.Y, aimAt.Z)
			local cf = if (flat - base).Magnitude > .1 then CFrame.lookAt(base, flat) else root.Rotation + base
			for _, pr in ipairs(f.parts) do pr[1].CFrame = cf * pr[2] end
		end
	end
end

return Models
