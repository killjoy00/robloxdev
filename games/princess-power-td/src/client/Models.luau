--!nonstrict
-- Tower, troop and enemy models for the 3D match, built from parts (no uploaded assets).
-- Every model is built around the origin, standing on y = 0 and facing -Z, with an
-- identity WorldPivot; callers place it with PivotTo (towers on top of a build plot).
-- `info` lists parts that move each frame (see Models.animate).
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("PrincessShared")
local C = require(Shared:WaitForChild("Content"))
local Theme = require(Shared:WaitForChild("Theme"))

local Models = {}
local function hex(s) return Color3.fromHex((s:gsub("#", ""))) end
Models.hex = hex
local ink = {stone = hex("E2D0CC"), stoneDark = hex("B29EAA"), gold = hex("E8BA6A"), dark = hex("25172D"), skin = hex("F2CDBF"),
	leaf = hex("609860"), leafDark = hex("46784A"), rose = hex("E0609A"), thorn = hex("6E4A5A"), wood = hex("80604A"),
	robe = hex("5E4A9A"), glass = hex("D4F0FA"), witch = hex("4A2E66"), white = Color3.new(1, 1, 1), eye = hex("FFF8FC"),
	steel = hex("C8CED8"), steelDark = hex("8A90A0"), plaster = hex("EFE4D4"), rock = hex("8E8494"), hay = hex("E4C46A")}
Models.ink = ink

-- Parts take a material from their palette colour unless they name one: brick stone,
-- marble trim, metal gold and steel, wood grain, leafy hedges.
local materialFor = {
	[ink.stone:ToHex()] = Enum.Material.Brick, [ink.stoneDark:ToHex()] = Enum.Material.Cobblestone,
	[ink.gold:ToHex()] = Enum.Material.Metal, [ink.wood:ToHex()] = Enum.Material.WoodPlanks,
	[ink.leaf:ToHex()] = Enum.Material.SmoothPlastic, [ink.leafDark:ToHex()] = Enum.Material.SmoothPlastic,
	[ink.thorn:ToHex()] = Enum.Material.Wood, [ink.steel:ToHex()] = Enum.Material.Metal, [ink.steelDark:ToHex()] = Enum.Material.Metal,
	[ink.plaster:ToHex()] = Enum.Material.Plaster, [ink.rock:ToHex()] = Enum.Material.Slate, [ink.hay:ToHex()] = Enum.Material.SmoothPlastic,
}
local function part(parent, props, class)
	local p = Instance.new(class or "Part")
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
	local size = if typeof(d) == "Vector3" then d else Vector3.one * d
	return part(m, merge({Shape = Enum.PartType.Ball, Size = size, CFrame = cf, Color = color}, extra))
end
local function block(m, cf, size, color, extra)
	return part(m, merge({Size = size, CFrame = cf, Color = color}, extra))
end
-- Wedge: its slope rises from -Z (low) to +Z (high).
local function wedge(m, cf, size, color, extra)
	return part(m, merge({Size = size, CFrame = cf, Color = color}, extra), "WedgePart")
end
-- Stepped cone: `steps` stacked discs from base centre cf, narrowing to the top.
local function cone(m, cf, h, d, steps, color, extra)
	local top
	for i = 0, steps - 1 do
		top = cyl(m, cf * CFrame.new(0, h * (i + .5) / steps, 0), h / steps + .03, d * (1 - i / (steps + .4)), color:Lerp(ink.white, i * .02), extra)
	end
	return top
end
-- A spike (thin cylinder) from point p pointing along dir.
local function spike(m, p, dir, len, d, color, extra)
	local cf = CFrame.lookAt(p + dir * len / 2, p + dir * len) * CFrame.Angles(0, math.rad(90), 0)
	return part(m, merge({Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, d, d), CFrame = cf, Color = color}, extra))
end
local function at(x, y, z) return CFrame.new(x, y, z) end
local slate = {Material = Enum.Material.Slate}
-- Cloth is smooth: Roblox's Fabric material renders pastel colours as dark knit.
local fabric = {Material = Enum.Material.SmoothPlastic}
local neon = {Material = Enum.Material.Neon}
local function deep(c) return c:Lerp(ink.dark, .28) end

-- A pointed slate roof with a gold finial.
local function roof(m, cf, d, h, color)
	cone(m, cf, h, d, 7, color, slate)
	return ball(m, cf * CFrame.new(0, h + .2, 0), .5, ink.gold)
end
-- A ring of merlons of radius r at height y.
local function crenels(m, y, r, n, size, color)
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		block(m, CFrame.Angles(0, a, 0) * CFrame.new(0, y, -r), size, color or ink.stone)
	end
end
-- A hanging banner on a gold rod; returns the cloth so it can sway.
local function banner(m, cf, w, h, tint)
	block(m, cf * CFrame.new(0, h / 2 + .1, 0), Vector3.new(w + .4, .14, .14), ink.gold)
	local cloth = block(m, cf, Vector3.new(w, h, .1), tint, fabric)
	wedge(m, cf * CFrame.new(-w / 4, -h / 2 - .3, 0) * CFrame.Angles(0, math.rad(90), math.rad(180)), Vector3.new(.1, .6, w / 2), tint, fabric)
	wedge(m, cf * CFrame.new(w / 4, -h / 2 - .3, 0) * CFrame.Angles(0, math.rad(-90), math.rad(180)), Vector3.new(.1, .6, w / 2), tint, fabric)
	ball(m, cf * CFrame.new(0, h * .12, -.07), Vector3.new(w * .5, w * .5, .08), ink.gold)
	return cloth
end
-- A gabled roof over a w (X) by d (Z) box whose top is at y; ridge along X.
local function gable(m, y, w, d, h, color)
	wedge(m, at(0, y + h / 2, -d / 4), Vector3.new(w, h, d / 2), color, slate)
	wedge(m, at(0, y + h / 2, d / 4) * CFrame.Angles(0, math.pi, 0), Vector3.new(w, h, d / 2), color, slate)
	block(m, at(0, y + h + .05, 0), Vector3.new(w + .2, .18, .3), ink.gold)
end
-- A glowing arched window facing -Z on a wall at cf.
local function window(m, cf, w, h, glow)
	block(m, cf, Vector3.new(w, h, .12), glow or hex("FFD9A0"), neon)
	ball(m, cf * CFrame.new(0, h / 2, 0), Vector3.new(w, w, .12), glow or hex("FFD9A0"), neon)
	block(m, cf * CFrame.new(0, -h / 2 - .08, -.05), Vector3.new(w + .3, .16, .25), ink.stoneDark)
end

-- A small figure (about 2.7 studs) standing at base, facing -Z. `kind` is "archer",
-- "mage" or "guard". Returns {part, offset} pairs so the figure can turn to aim.
local function figure(m, base, tint, kind)
	local list = {}
	local function put(rel, props)
		local p = part(m, merge(props, {CFrame = base * rel}))
		table.insert(list, {p, rel})
		return p
	end
	local glassy = if kind == "guard" then {Material = Enum.Material.Glass, Transparency = .1} else {}
	local cloth = if kind == "guard" then ink.glass else tint
	if kind == "mage" then
		for i = 0, 3 do
			put(CFrame.new(0, .25 + i * .45, 0) * CFrame.Angles(0, 0, math.rad(90)), {Shape = Enum.PartType.Cylinder, Size = Vector3.new(.47, 1.4 - i * .22, 1.4 - i * .22), Color = cloth:Lerp(ink.white, i * .05), Material = Enum.Material.SmoothPlastic})
		end
	else
		for side = -1, 1, 2 do put(CFrame.new(side * .22, .45, 0), merge({Size = Vector3.new(.34, .9, .4), Color = if kind == "guard" then ink.glass else ink.stoneDark}, glassy)) end
		put(CFrame.new(0, 1.35, 0), merge({Size = Vector3.new(1, 1.1, .6), Color = cloth, Material = Enum.Material.SmoothPlastic}, glassy))
		put(CFrame.new(0, .93, 0), {Size = Vector3.new(1.04, .16, .64), Color = ink.wood})
	end
	for side = -1, 1, 2 do
		put(CFrame.new(side * .6, 1.45, -.25) * CFrame.Angles(math.rad(55), 0, 0), merge({Size = Vector3.new(.28, .9, .3), Color = cloth, Material = Enum.Material.SmoothPlastic}, glassy))
	end
	put(CFrame.new(0, 2.25, 0), merge({Shape = Enum.PartType.Ball, Size = Vector3.one * .78, Color = if kind == "guard" then ink.glass else ink.skin}, glassy))
	if kind == "archer" then
		put(CFrame.new(0, 2.36, .08), {Shape = Enum.PartType.Ball, Size = Vector3.one * .88, Color = deep(tint), Material = Enum.Material.SmoothPlastic})
		put(CFrame.new(0, 1.55, -.95), {Size = Vector3.new(.12, 1.7, .14), Color = ink.wood})
		for side = -1, 1, 2 do put(CFrame.new(0, 1.55 + side * .95, -.8) * CFrame.Angles(math.rad(side * 30), 0, 0), {Size = Vector3.new(.12, .5, .12), Color = ink.wood}) end
		put(CFrame.new(0, 1.55, -.72), {Size = Vector3.new(.04, 2.2, .04), Color = ink.white})
		put(CFrame.new(.3, 1.6, .42) * CFrame.Angles(0, 0, math.rad(-18)), {Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, .34, .34), Color = ink.wood})
	elseif kind == "mage" then
		for i = 0, 2 do
			put(CFrame.new(0, 2.6 + i * .32, .04) * CFrame.Angles(0, 0, math.rad(90)), {Shape = Enum.PartType.Cylinder, Size = Vector3.new(.34, 1.25 - i * .4, 1.25 - i * .4), Color = deep(tint), Material = Enum.Material.SmoothPlastic})
		end
		put(CFrame.new(0, 2.52, 0) * CFrame.Angles(0, 0, math.rad(90)), {Shape = Enum.PartType.Cylinder, Size = Vector3.new(.1, 1.6, 1.6), Color = deep(tint), Material = Enum.Material.SmoothPlastic})
	elseif kind == "guard" then
		put(CFrame.new(0, 2.4, 0) * CFrame.Angles(0, 0, math.rad(90)), merge({Shape = Enum.PartType.Cylinder, Size = Vector3.new(.7, .9, .9), Color = ink.glass}, glassy))
		put(CFrame.new(0, 2.95, .1), {Size = Vector3.new(.14, .5, .8), Color = tint, Material = Enum.Material.Neon})
	end
	return list
end

-- Towers ---------------------------------------------------------------------------
-- Each builder fills model m, sets info.top (where shots start) and may add parts to
-- info.aim (turn toward the target), info.bob (sway or bob) and info.orbit (circle).

local builders = {}
function builders.archer(m, info, big, tint)
	local h = if big then 9 else 7.4
	cyl(m, at(0, .4, 0), .8, 5.6, ink.stoneDark)
	cyl(m, at(0, .8 + h / 2, 0), h, 4.6, ink.stone)
	cyl(m, at(0, .8 + h * .45, 0), .35, 4.85, ink.stoneDark)
	block(m, at(0, 2, -2.2), Vector3.new(1.3, 2.4, .3), ink.wood)
	ball(m, at(0, 3.2, -2.2), Vector3.new(1.3, 1.3, .3), ink.wood)
	for _, a in ipairs({-.9, .9}) do
		block(m, CFrame.Angles(0, a, 0) * CFrame.new(0, .8 + h * .68, -2.3), Vector3.new(.32, 1.3, .2), ink.dark)
	end
	local top = .8 + h
	cyl(m, at(0, top + .3, 0), .6, 6, ink.stoneDark)
	crenels(m, top + 1.05, 2.75, 10, Vector3.new(.95, .9, .7))
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		cyl(m, at(math.cos(a) * 2.35, top + 2.3, math.sin(a) * 2.35), 3.4, .3, ink.wood)
	end
	roof(m, at(0, top + 3.9, 0), 6.6, 3.6, deep(tint))
	local cloth = banner(m, at(0, top - 1.8, -2.42), 1.5, 2.6, tint)
	table.insert(info.bob, {part = cloth, cf = cloth.CFrame, amp = .05, speed = 2.4, roll = true})
	local spots = if big then {-1, 1} else {0}
	for i, x in ipairs(spots) do
		local base = at(x, top + .6, 0)
		local parts = figure(m, base, tint, "archer")
		table.insert(info.aim, {base = base.Position, parts = parts})
		if i == 1 then info.top = parts[9][1] end -- the bow
	end
	if big then cyl(m, at(0, top - .2, 0), .25, 4.9, ink.gold) end
end

function builders.mage(m, info, big, tint)
	local h = if big then 7.4 else 6
	cyl(m, at(0, .4, 0), .8, 5, ink.stoneDark)
	for i = 0, 2 do cyl(m, at(0, .8 + h * (i + .5) / 3, 0), h / 3 + .02, 4.2 - i * .35, ink.stone) end
	for _, a in ipairs({0, 2.1, -2.1}) do window(m, CFrame.Angles(0, a, 0) * CFrame.new(0, .8 + h * .45, -2.02), .6, 1, tint:Lerp(ink.white, .3)) end
	local top = .8 + h
	cyl(m, at(0, top + .25, 0), .5, 5, ink.stoneDark)
	cyl(m, at(0, top + .55, 0), .14, 5.1, ink.gold)
	-- The mage on her balcony, staff raised with a glowing lantern orb.
	local base = at(0, top + .5, 0)
	local parts = figure(m, base, ink.robe, "mage")
	local staff = part(m, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.2, .2, .2), CFrame = base * CFrame.new(.75, 1.7, -.35) * CFrame.Angles(0, 0, math.rad(90)), Color = ink.wood})
	table.insert(parts, {staff, CFrame.new(.75, 1.7, -.35) * CFrame.Angles(0, 0, math.rad(90))})
	table.insert(info.aim, {base = base.Position, parts = parts})
	local orb = ball(m, base * CFrame.new(.75, 3.7, -.35), if big then 1.3 else 1, tint, neon)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = tint, 14, 1.2
	light.Parent = orb
	table.insert(info.bob, {part = orb, cf = orb.CFrame, amp = .2, speed = 2.2})
	info.top = orb
	for i = 1, (if big then 6 else 4) do
		local rune = ball(m, at(2.6, top + 1.4, 0), .32, tint, neon)
		table.insert(info.orbit, {part = rune, center = Vector3.new(0, top + 1.4, 0), r = 2.6, speed = 1.4, phase = i * math.pi * 2 / (if big then 6 else 4)})
	end
end

function builders.ballista(m, info, big, tint)
	block(m, at(0, 1, 0), Vector3.new(5.4, 2, 5.4), ink.stone)
	block(m, at(0, 2.1, 0), Vector3.new(5.8, .3, 5.8), ink.stoneDark)
	for _, p in ipairs({{-2.5, -2.5}, {2.5, -2.5}, {-2.5, 2.5}, {2.5, 2.5}}) do block(m, at(p[1], 2.7, p[2]), Vector3.new(.9, .9, .9), ink.stone) end
	block(m, at(0, 2.3, 0), Vector3.new(4.6, .15, 4.6), ink.wood)
	cyl(m, at(0, 2.6, 0), .5, 1.6, ink.steelDark)
	local w = if big then 5 else 4.2
	local rel = {
		{CFrame.new(0, .6, -.3), Vector3.new(.7, .5, 4), ink.wood},
		{CFrame.new(-w / 4, .7, -1.5) * CFrame.Angles(0, math.rad(-18), 0), Vector3.new(w / 2, .28, .3), ink.wood},
		{CFrame.new(w / 4, .7, -1.5) * CFrame.Angles(0, math.rad(18), 0), Vector3.new(w / 2, .28, .3), ink.wood},
		{CFrame.new(-w / 2, .7, -1.15), Vector3.new(.3, .4, .3), ink.steel},
		{CFrame.new(w / 2, .7, -1.15), Vector3.new(.3, .4, .3), ink.steel},
		{CFrame.new(0, .72, -.5) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(.05, .05, w), ink.white},
		{CFrame.new(0, .95, -1.2), Vector3.new(.16, .16, 3), ink.steel},
		{CFrame.new(0, .95, .3), Vector3.new(.5, .06, .5), tint},
		{CFrame.new(0, .6, 1.5), Vector3.new(.9, .6, .6), ink.wood},
	}
	local parts = {}
	local base = Vector3.new(0, 2.6, 0)
	for _, r in ipairs(rel) do
		local p = block(m, CFrame.new(base) * r[1], r[2], r[3])
		table.insert(parts, {p, r[1]})
	end
	if big then
		local p = block(m, CFrame.new(base) * CFrame.new(0, 1, -.6), Vector3.new(1.6, 1.2, .15), ink.steel)
		table.insert(parts, {p, CFrame.new(0, 1, -.6)})
	end
	table.insert(info.aim, {base = base, parts = parts})
	info.top = parts[7][1]
	banner(m, at(0, 1.1, -2.75), 1.6, 1.6, tint)
end

function builders.starfall(m, info, big, tint)
	local h = if big then 7.6 else 6.4
	cyl(m, at(0, .4, 0), .8, 5.8, ink.stoneDark)
	cyl(m, at(0, .8 + h / 2, 0), h, 4.8, ink.stone)
	window(m, at(0, .8 + h * .55, -2.42), .7, 1.2, hex("C9D4FF"))
	local top = .8 + h
	cyl(m, at(0, top + .9, 0), 1.8, 5.4, ink.plaster)
	cyl(m, at(0, top + 1.85, 0), .2, 5.6, ink.gold)
	ball(m, at(0, top + 1.8, 0), 5.2, deep(tint), {Material = Enum.Material.Metal, Reflectance = .1})
	local scope = cyl(m, at(0, top + 3.4, -1.4) * CFrame.Angles(math.rad(-35), 0, 0), 3.4, .7, ink.gold)
	table.insert(info.aim, {base = Vector3.new(0, top + 3, 0), parts = {{scope, CFrame.new(0, .4, -1.4) * CFrame.Angles(math.rad(-35), 0, 0) * CFrame.Angles(0, 0, math.rad(90))}}})
	local star = ball(m, at(0, top + 6.4, 0), if big then 2 else 1.6, ink.gold, neon)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = ink.gold, 16, 1.2
	light.Parent = star
	table.insert(info.bob, {part = star, cf = star.CFrame, amp = .4, speed = 1.6})
	for i = 1, (if big then 3 else 2) do
		local mote = ball(m, at(2.2, top + 6, 0), .5, tint, neon)
		table.insert(info.orbit, {part = mote, center = Vector3.new(0, top + 6, 0), r = 2, speed = 2, phase = i * math.pi * 2 / 3})
	end
	info.top = star
end

function builders.hedge(m, info, big, tint)
	local s = if big then 1.2 else 1
	cyl(m, at(0, .45, 0), .9, 7 * s, ink.stoneDark)
	cyl(m, at(0, .95, 0), .15, 7.2 * s, ink.gold)
	local mounds = {{-1.7, 0, 3.6}, {1.7, .4, 3.4}, {0, -1.8, 3.2}, {.3, 1.8, 3.2}, {0, 0, 4.2}}
	for i, b in ipairs(mounds) do
		ball(m, at(b[1] * s, 1 + 1.5 * s + (if i == 5 then .6 else 0), b[2] * s), b[3] * s, if i % 2 == 0 then ink.leafDark else ink.leaf)
	end
	for i = 0, 11 do
		local a = i * math.pi / 6
		local dir = Vector3.new(math.cos(a), .4 + (i % 3) * .2, math.sin(a)).Unit
		spike(m, Vector3.new(math.cos(a) * 2.1 * s, 1.4 + 1.2 * s, math.sin(a) * 2.1 * s), dir, 1.4 * s, .22, ink.thorn)
	end
	local roses = if big then {{0, 4.1}, {-1.6, 3.2}, {1.7, 3.3}, {.4, 3}, {-.6, 3.4}} else {{0, 4}, {-1.5, 3.1}, {1.6, 3.2}}
	for i, r in ipairs(roses) do
		local rose = ball(m, at(r[1] * s, 1 + r[2] * s, (if i % 2 == 0 then .8 else -.9) * s), 1 * s, tint:Lerp(ink.rose, .5))
		ball(m, rose.CFrame * CFrame.new(0, .1, -.3 * s), .45 * s, deep(ink.rose))
		table.insert(info.bob, {part = rose, cf = rose.CFrame, amp = .08, speed = 2 + i * .3})
		if i == 1 then info.top = rose end
	end
end

function builders.guard(m, info, big, tint)
	block(m, at(0, .6, 0), Vector3.new(3.6, 1.2, 3.6), ink.stone)
	block(m, at(0, 1.3, 0), Vector3.new(3.9, .2, 3.9), ink.gold)
	local base = at(0, 1.4, 0)
	local s = if big then 1.35 else 1.15
	local parts = figure(m, base * CFrame.new(0, 0, 0), tint, "guard")
	for _, pr in ipairs(parts) do
		pr[1].Size *= s
		pr[2] = CFrame.new(pr[2].Position * s) * pr[2].Rotation
		pr[1].CFrame = base * pr[2]
	end
	local w = if big then 2.8 else 2.2
	local shield = block(m, base * CFrame.new(0, 1.7 * s, -1.2), Vector3.new(w, w * 1.3, .3), tint, {Material = Enum.Material.Glass, Transparency = .15})
	block(m, base * CFrame.new(0, 1.7 * s, -1.38), Vector3.new(w * .4, w * .4, .08), ink.white, neon)
	block(m, base * CFrame.new(0, 1.7 * s, -1.1), Vector3.new(w + .25, w * 1.3 + .25, .2), ink.gold)
	info.top = shield
end

function builders.bell(m, info, big, tint)
	local h = if big then 7 else 6
	block(m, at(0, .4, 0), Vector3.new(4.4, .8, 4.4), ink.stoneDark)
	block(m, at(0, .8 + h / 2, 0), Vector3.new(3.6, h, 3.6), ink.stone)
	window(m, at(0, .8 + h * .5, -1.82), .6, 1.1)
	local top = .8 + h
	block(m, at(0, top + .15, 0), Vector3.new(4.2, .3, 4.2), ink.stoneDark)
	for _, p in ipairs({{-1.7, -1.7}, {1.7, -1.7}, {-1.7, 1.7}, {1.7, 1.7}}) do block(m, at(p[1], top + 1.8, p[2]), Vector3.new(.6, 3.2, .6), ink.stone) end
	block(m, at(0, top + 3.5, 0), Vector3.new(4.2, .4, 4.2), ink.stoneDark)
	cone(m, at(0, top + 3.7, 0), 3.2, 5.4, 5, deep(tint), slate)
	ball(m, at(0, top + 7.1, 0), .5, ink.gold)
	local bell = cyl(m, at(0, top + 2.2, 0), 1.5, if big then 2.2 else 1.8, ink.gold)
	table.insert(info.bob, {part = bell, cf = bell.CFrame, amp = .22, speed = 3, roll = true})
	block(m, at(0, top + 3.1, 0), Vector3.new(.2, .6, .2), ink.wood)
	info.top = bell
end

function builders.fountain(m, info, big, tint)
	cyl(m, at(0, .5, 0), 1, 7.2, ink.stoneDark)
	cyl(m, at(0, 1.05, 0), .15, 7.4, ink.gold)
	cyl(m, at(0, .95, 0), .1, 6.4, tint:Lerp(ink.glass, .5), {Material = Enum.Material.Glass, Transparency = .25})
	cyl(m, at(0, 2.2, 0), 2.4, 1.1, ink.plaster, {Material = Enum.Material.Marble})
	cyl(m, at(0, 3.5, 0), .5, 3.4, ink.plaster, {Material = Enum.Material.Marble})
	cyl(m, at(0, 3.7, 0), .1, 3, tint:Lerp(ink.glass, .5), {Material = Enum.Material.Glass, Transparency = .25})
	cyl(m, at(0, 4.4, 0), 1.2, .5, ink.plaster, {Material = Enum.Material.Marble})
	local spout = ball(m, at(0, 5.2, 0), if big then 1.2 else .9, tint, {Material = Enum.Material.Neon, Transparency = .2})
	local spray = Instance.new("ParticleEmitter")
	spray.Color = ColorSequence.new(tint:Lerp(ink.white, .5))
	spray.LightEmission = .4
	spray.Transparency = NumberSequence.new(.2, 1)
	spray.Size = NumberSequence.new(.22, .08)
	spray.Lifetime = NumberRange.new(.7, 1)
	spray.Rate = 30
	spray.Speed = NumberRange.new(5, 7)
	spray.SpreadAngle = Vector2.new(18, 18)
	spray.Acceleration = Vector3.new(0, -16, 0)
	spray.EmissionDirection = Enum.NormalId.Top
	spray.Parent = spout
	table.insert(info.bob, {part = spout, cf = spout.CFrame, amp = .15, speed = 2.5})
	for i = 1, (if big then 3 else 2) do
		local fairy = ball(m, at(2.6, 4.2, 0), .4, ink.rose, neon)
		table.insert(info.orbit, {part = fairy, center = Vector3.new(0, 4.2, 0), r = 2.6, speed = 1.5, phase = i * 2.1})
	end
	info.top = spout
end

function builders.knight(m, info, big, tint)
	-- A timber-framed barracks hall with a slate roof, banners and a corner turret.
	block(m, at(0, .3, 0), Vector3.new(7.4, .6, 5.8), ink.stoneDark)
	block(m, at(0, 2.2, 0), Vector3.new(6.6, 3.2, 5), ink.stone)
	block(m, at(0, 4.6, 0), Vector3.new(6.8, 1.8, 5.2), ink.plaster)
	for _, x in ipairs({-3.3, -1.1, 1.1, 3.3}) do block(m, at(x, 4.6, -2.62), Vector3.new(.25, 1.8, .1), ink.wood) end
	block(m, at(0, 5.45, -2.62), Vector3.new(6.8, .22, .1), ink.wood)
	block(m, at(0, 3.75, -2.62), Vector3.new(6.8, .22, .1), ink.wood)
	for _, x in ipairs({-2.2, 2.2}) do window(m, at(x, 4.6, -2.68), .55, .8) end
	gable(m, 5.5, 7.4, 5.8, 2.4, deep(tint))
	block(m, at(0, 1.6, -2.55), Vector3.new(1.8, 2.6, .2), ink.dark)
	ball(m, at(0, 2.9, -2.55), Vector3.new(1.8, 1.8, .2), ink.dark)
	block(m, at(0, 1.6, -2.6), Vector3.new(1.5, 2.5, .15), ink.wood)
	ball(m, at(0, 3.55, -2.7), Vector3.new(1.1, 1.1, .15), tint)
	ball(m, at(0, 3.55, -2.75), Vector3.new(.5, .5, .1), ink.gold)
	for _, x in ipairs({-2.4, 2.4}) do
		local cloth = banner(m, at(x, 2.4, -2.62), 1, 2, tint)
		table.insert(info.bob, {part = cloth, cf = cloth.CFrame, amp = .04, speed = 2.6, roll = true})
	end
	cyl(m, at(3.2, 4, 2.2), 8, 2.2, ink.stone)
	roof(m, at(3.2, 8, 2.2), 2.8, 2.6, deep(tint))
	cyl(m, at(3.2, 12, 2.2), 2.4, .15, ink.gold)
	local flag = block(m, at(3.2, 12.7, 1.4), Vector3.new(.1, .9, 1.5), tint, fabric)
	table.insert(info.bob, {part = flag, cf = flag.CFrame, amp = .12, speed = 3, roll = true})
	if big then
		for _, x in ipairs({-3.3, 3.3}) do cyl(m, at(x, 7.3, -2.9), .5, .5, ink.gold) end
		block(m, at(0, 6.4, -2.65), Vector3.new(1.6, .4, .1), ink.gold)
	end
	info.top = flag
end

-- A horse head looking out over a stall door (white with a gold horn for unicorns).
local function horseHead(m, cf, coat, mane, horn)
	block(m, cf * CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(-25), 0, 0), Vector3.new(.7, 1.3, .8), coat)
	block(m, cf * CFrame.new(0, .45, -.55), Vector3.new(.62, .6, 1.1), coat)
	block(m, cf * CFrame.new(0, .32, -1.15), Vector3.new(.5, .45, .3), coat:Lerp(ink.dark, .25))
	for side = -1, 1, 2 do wedge(m, cf * CFrame.new(side * .2, .95, -.25), Vector3.new(.14, .35, .2), coat) end
	block(m, cf * CFrame.new(0, .4, .3), Vector3.new(.18, 1.4, .5), mane, fabric)
	for side = -1, 1, 2 do ball(m, cf * CFrame.new(side * .32, .55, -.75), .14, ink.dark) end
	if horn then spike(m, (cf * CFrame.new(0, .8, -.65)).Position, (cf.Rotation * Vector3.new(0, .7, -.7)).Unit, .9, .16, ink.gold, neon) end
end

function builders.stables(m, info, big, tint)
	block(m, at(0, .3, .4), Vector3.new(7.2, .6, 4.6), ink.stoneDark)
	block(m, at(0, 2.2, .6), Vector3.new(6.6, 3.2, 4), ink.wood)
	for _, x in ipairs({-3.2, -1.1, 1.1, 3.2}) do block(m, at(x, 2.2, -1.45), Vector3.new(.3, 3.2, .2), ink.wood:Lerp(ink.dark, .2)) end
	gable(m, 3.8, 7.4, 5, 2, deep(tint))
	for _, x in ipairs({-2.1, 0, 2.1}) do
		block(m, at(x, 2.6, -1.42), Vector3.new(1.6, 2, .1), ink.dark)
		block(m, at(x, 1.3, -1.5), Vector3.new(1.6, 1.4, .2), ink.wood)
		block(m, at(x, 1.3, -1.62), Vector3.new(1.5, .14, .05), ink.wood:Lerp(ink.dark, .3))
	end
	horseHead(m, at(0, 2.9, -1.8), if big then ink.white else hex("B8875E"), if big then tint else hex("5A3A2A"), big)
	horseHead(m, at(2.1, 2.9, -1.8), hex("8A5A3A"), hex("3A2418"), false)
	block(m, at(-3.4, .9, -2.2), Vector3.new(1.4, .9, .9), ink.hay)
	for _, x in ipairs({-3.6, 3.6}) do
		block(m, at(x, 1, -2.6), Vector3.new(.25, 1.4, .25), ink.wood)
	end
	block(m, at(0, 1.4, -2.6), Vector3.new(7.4, .18, .14), ink.wood)
	info.top = block(m, at(0, 6.1, 0), Vector3.new(.6, .6, .6), ink.gold)
	local cloth = banner(m, at(-2.1, 4.4, -1.62), .9, 1.2, tint)
	table.insert(info.bob, {part = cloth, cf = cloth.CFrame, amp = .05, speed = 2.6, roll = true})
end

-- A griffin (eagle front, lion back) built around cf, facing -Z, about 3 studs long.
local function griffinParts(m, cf, tint, path)
	local list = {}
	local function put(rel, props)
		local p = part(m, merge(props, {CFrame = cf * rel}))
		table.insert(list, {p, rel})
		return p
	end
	local fur, feather = hex("C99A5E"), hex("F4EEE4")
	put(CFrame.new(0, 0, .3), {Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.1, 2.2), Color = fur})
	put(CFrame.new(0, .4, -.8), {Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Color = feather})
	put(CFrame.new(0, .4, -1.35), {Size = Vector3.new(.3, .3, .5), Color = ink.gold})
	for side = -1, 1, 2 do
		put(CFrame.new(side * .15, .6, -1.15), {Shape = Enum.PartType.Ball, Size = Vector3.one * .16, Color = ink.dark})
		put(CFrame.new(side * 1.3, .45, 0) * CFrame.Angles(0, 0, math.rad(side * -15)), {Size = Vector3.new(2, .14, 1.2), Color = feather:Lerp(tint, .35), Material = Enum.Material.SmoothPlastic})
		put(CFrame.new(side * 2.2, .25, .15) * CFrame.Angles(0, 0, math.rad(side * -30)), {Size = Vector3.new(.9, .12, .9), Color = tint, Material = Enum.Material.SmoothPlastic})
		put(CFrame.new(side * .4, -.6, -.4), {Size = Vector3.new(.25, .6, .25), Color = ink.gold})
		put(CFrame.new(side * .4, -.6, .9), {Size = Vector3.new(.3, .6, .3), Color = fur})
	end
	put(CFrame.new(0, .2, 1.6) * CFrame.Angles(math.rad(30), 0, 0), {Size = Vector3.new(.2, .2, 1), Color = fur})
	put(CFrame.new(0, .45, 2.05), {Shape = Enum.PartType.Ball, Size = Vector3.one * .4, Color = hex("7A5432")})
	if path == "a" then
		-- Storm Griffins: glowing blue wingtips.
		for side = -1, 1, 2 do put(CFrame.new(side * 2.55, .2, .2) * CFrame.Angles(0, 0, math.rad(side * -30)), {Size = Vector3.new(.5, .14, .9), Color = hex("8FD8FF"), Material = Enum.Material.Neon}) end
	elseif path == "b" then
		-- Royal Griffins: a gold helmet and chest plate.
		put(CFrame.new(0, .75, -.8), {Shape = Enum.PartType.Ball, Size = Vector3.new(.9, .5, .9), Color = ink.gold, Material = Enum.Material.Metal})
		put(CFrame.new(0, -.05, -.45), {Size = Vector3.new(1, .8, .3), Color = ink.gold, Material = Enum.Material.Metal})
	end
	return list
end

function builders.griffin(m, info, big, tint, tier, path)
	cyl(m, at(0, 1.5, 0), 3, 5.4, ink.rock)
	cyl(m, at(.4, 4, .2), 2.8, 4.2, ink.rock)
	cyl(m, at(-.2, 6.1, 0), 1.8, 3.4, ink.rock)
	for _, p in ipairs({{2.4, 1.2, -1, 1.6}, {-2.3, 2.2, 1.1, 1.4}, {1.5, 4.6, 1.6, 1.2}}) do ball(m, at(p[1], p[2], p[3]), p[4], ink.rock, slate) end
	cyl(m, at(-.2, 7.2, 0), .6, 3.8, ink.wood, {Material = Enum.Material.Wood})
	for i = 0, 7 do
		local a = i * math.pi / 4
		spike(m, Vector3.new(math.cos(a) * 1.7 - .2, 7.3, math.sin(a) * 1.7), Vector3.new(-math.sin(a), .2, math.cos(a)).Unit, 1.6, .15, ink.wood)
	end
	local perch = griffinParts(m, at(-.2, 8.3, 0), tint, path)
	info.top = perch[2][1]
	for i = 1, (if big then 2 else 1) do
		local list = griffinParts(m, at(4, 11, 0), tint, path)
		table.insert(info.orbit, {group = list, center = Vector3.new(0, 11 + i, 0), r = 4.5, speed = 1.1, phase = i * math.pi})
	end
	banner(m, at(0, 3, -2.75), 1.2, 1.6, tint)
end

-- Returns model, info. info.top is where shots start; info.aim/bob/orbit animate.
function Models.tower(kind, tier, path)
	local def = C.towers[kind]
	local tint = hex(def.color)
	local m = Instance.new("Model")
	m.Name = "Tower_" .. kind
	local info = {aim = {}, bob = {}, orbit = {}}
	builders[kind](m, info, tier >= 2, tint, tier, path)
	if tier >= 3 then
		-- Tier 3: a golden crown floats over the tower, a glowing ring in the path's colour
		-- circles its base, pennants fly at the back, and sparkles drift up.
		local pathColor = if path == "b" then tint:Lerp(ink.white, .25) else ink.gold
		local y = info.top.Position.Y + 2.6
		local crest = cyl(m, at(0, y, 0), .5, 1.2, ink.gold, neon)
		table.insert(info.bob, {part = crest, cf = crest.CFrame, amp = .3, speed = 2})
		cyl(m, at(0, .08, 0), .12, 9.4, pathColor, {Material = Enum.Material.Neon, Transparency = .65})
		for side = -1, 1, 2 do
			cyl(m, at(side * 3.6, 3.2, 3.2), 6.4, .18, ink.gold)
			local flag = block(m, at(side * 3.6, 5.8, 2.5), Vector3.new(.08, 1, 1.4), pathColor, fabric)
			table.insert(info.bob, {part = flag, cf = flag.CFrame, amp = .12, speed = 3 + side * .3, roll = true})
		end
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Color = ColorSequence.new(pathColor)
		sparkle.LightEmission = .8
		sparkle.Size = NumberSequence.new(.3, 0)
		sparkle.Lifetime = NumberRange.new(1, 1.6)
		sparkle.Rate = 6
		sparkle.Speed = NumberRange.new(1, 2)
		sparkle.SpreadAngle = Vector2.new(40, 40)
		sparkle.Parent = crest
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
	label.FontFace = Theme.bold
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
		elseif d:IsA("BillboardGui") or d:IsA("PointLight") or d:IsA("ParticleEmitter") then
			d:Destroy()
		end
	end
	return m, info
end

-- Enemies --------------------------------------------------------------------------
-- Foes are cute storybook troublemakers: round, chibi bodies, big glossy eyes, rosy
-- cheeks and small smiles, in soft pastel colours. Each builder makes one foe around its
-- body at the origin, facing -Z. info.body is the part tinted for status and hit flashes;
-- info.ground is how far the feet are below the body's centre, info.lift how high a flier
-- floats, info.top where the health bar sits.

local blush, mouthColor = hex("FF9FC6"), hex("7A2E4A")
-- A point on a round head (centre c, radius r) in direction (x, y, -1), turned to face out.
local function onHead(c, r, x, y, inset)
	local dir = Vector3.new(x, y, -1).Unit
	local p = c + dir * r * (inset or .96)
	return CFrame.lookAt(p, p + dir)
end
-- A cute face: big glossy eyes with two sparkles each, rosy cheeks and a small smile.
-- opts: eye (eye height as a share of r), spread, eyeY, glow (eye colour, for neon eyes),
-- hidden (faded), lashes, mouth ("smile", "o" or "grin" with one tooth).
local function face(m, c, r, opts)
	opts = opts or {}
	local fade = if opts.hidden then .7 else 0
	local e = (opts.eye or .5) * r
	local spread, ey = opts.spread or .36, opts.eyeY or .08
	for side = -1, 1, 2 do
		local cf = onHead(c, r, side * spread, ey, if opts.glow then 1 else .93)
		if opts.glow then
			ball(m, cf, Vector3.new(e * .7, e * .8, e * .3), opts.glow, {Material = Enum.Material.Neon, Transparency = fade})
		else
			ball(m, cf, Vector3.new(e * .78, e, e * .34), hex("2B1E3C"), {Transparency = fade, Reflectance = .1})
			ball(m, cf * CFrame.new(-side * e * .14, e * .2, -e * .12), e * .32, ink.white, {Material = Enum.Material.Neon, Transparency = fade})
			ball(m, cf * CFrame.new(side * e * .16, -e * .22, -e * .12), e * .14, ink.white, {Material = Enum.Material.Neon, Transparency = fade})
		end
		if opts.lashes then
			block(m, cf * CFrame.new(side * e * .42, e * .42, -e * .05) * CFrame.Angles(0, 0, math.rad(side * -35)), Vector3.new(e * .34, e * .07, e * .07), hex("2B1E3C"), {Transparency = fade})
		end
		ball(m, onHead(c, r, side * (spread + .24), ey - .3, .95), Vector3.new(r * .3, r * .17, r * .08), blush, {Transparency = math.max(fade, .1)})
	end
	local mc = onHead(c, r, 0, ey - .36, .97)
	if opts.mouth == "o" then
		ball(m, mc, Vector3.new(r * .16, r * .19, r * .08), mouthColor, {Transparency = fade})
	else
		for side = -1, 1, 2 do
			block(m, mc * CFrame.new(side * r * .07, 0, 0) * CFrame.Angles(0, 0, math.rad(side * 28)), Vector3.new(r * .17, r * .045, r * .05), mouthColor, {Transparency = fade})
		end
		if opts.mouth == "grin" then
			block(m, mc * CFrame.new(r * .07, -r * .07, -r * .01), Vector3.new(r * .09, r * .1, r * .05), ink.white, {Transparency = fade})
		end
	end
end
-- Stubby legs that swing as the foe waddles: alternate sides swing in opposite phase.
local function legs(m, info, spread, top, length, width, color, extra, speed)
	for side = -1, 1, 2 do
		local leg = block(m, at(side * spread, top - length / 2, 0), Vector3.new(width, length, width), color, extra)
		local foot = ball(m, at(side * spread, top - length + .1, -.15), Vector3.new(width * 1.5, width * .9, width * 1.9), color:Lerp(ink.dark, .2), extra)
		local phase = if side > 0 then 0 else math.pi
		table.insert(info.bob, {part = leg, cf = leg.CFrame, amp = .4, speed = speed, roll = true, phase = phase})
		table.insert(info.bob, {part = foot, cf = foot.CFrame, amp = .4, speed = speed, roll = true, phase = phase})
	end
end
-- A soft pom-pom tuft: a cluster of little balls on top of a head.
local function tuft(m, p, n, size, color)
	ball(m, CFrame.new(p + Vector3.new(0, size * .6, 0)), size * 1.1, color)
	for i = 0, n - 1 do
		local a = i * math.pi * 2 / n
		ball(m, CFrame.new(p + Vector3.new(math.cos(a) * size * .55, size * .2, math.sin(a) * size * .55)), size * .85, color)
	end
end

local enemyBuilders = {}
function enemyBuilders.foot(m, info, base)
	-- Thistle Foe: a round lavender thistle puff in a cup of leaves, with a fluffy tuft.
	info.body = ball(m, CFrame.identity, Vector3.new(2.8, 2.6, 2.6), base)
	for i = 0, 5 do
		local a = i * math.pi / 3
		ball(m, CFrame.Angles(0, a, 0) * CFrame.new(0, -.75, -1.05) * CFrame.Angles(math.rad(30), 0, 0), Vector3.new(1.1, .3, 1.3), ink.leaf:Lerp(ink.white, .15))
	end
	tuft(m, Vector3.new(0, 1.05, 0), 6, .7, base:Lerp(ink.white, .5))
	face(m, Vector3.zero, 1.3, {mouth = "smile"})
	for side = -1, 1, 2 do
		ball(m, at(side * 1.45, -.15, -.15) * CFrame.Angles(0, 0, math.rad(side * 35)), Vector3.new(.45, .8, .5), ink.leafDark:Lerp(ink.white, .2))
	end
	legs(m, info, .55, -1.1, .6, .42, ink.leafDark:Lerp(ink.white, .2), nil, 10)
	info.ground, info.top = 1.8, 2.4
end
function enemyBuilders.runner(m, info, base)
	-- Briar Runner: a speedy little imp with a big head, nubby horns, leaf ears and a curly
	-- tail.
	info.body = ball(m, at(0, -.2, .1), Vector3.new(1.3, 1.4, 1.2), base)
	local headC = Vector3.new(0, 1.1, -.15)
	ball(m, CFrame.new(headC), 1.9, base:Lerp(ink.white, .15))
	for side = -1, 1, 2 do
		local tip = headC + Vector3.new(side * .5, .85, 0)
		spike(m, headC + Vector3.new(side * .4, .65, 0), Vector3.new(side * .3, 1, 0).Unit, .35, .28, ink.thorn:Lerp(ink.white, .35))
		ball(m, CFrame.new(tip), .34, ink.thorn:Lerp(ink.white, .35))
		ball(m, CFrame.new(headC + Vector3.new(side * 1.05, .15, .05)) * CFrame.Angles(0, 0, math.rad(side * -40)), Vector3.new(.25, .75, .5), ink.leaf:Lerp(ink.white, .2))
		ball(m, at(side * .7, -.15, -.1), Vector3.new(.35, .6, .35), base:Lerp(ink.dark, .1))
	end
	face(m, headC, .95, {eye = .55, mouth = "grin"})
	for i = 1, 3 do ball(m, at(0, -.45 + i * .12, .6 + i * .32), Vector3.one * (.42 - i * .06), base:Lerp(ink.dark, .1)) end
	ball(m, at(0, .1, 1.7), Vector3.new(.25, .5, .45), ink.leaf:Lerp(ink.white, .2))
	legs(m, info, .32, -.75, .8, .32, base:Lerp(ink.dark, .2), nil, 14)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, .5, .6), Vector3.new(0, -.5, .6)
	a0.Parent, a1.Parent = info.body, info.body
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(base)
	trail.Transparency = NumberSequence.new(.4, 1)
	trail.Lifetime = .3
	trail.LightEmission = .4
	trail.Parent = info.body
	info.lean = 12
	info.ground, info.top = 1.6, 2.6
end
function enemyBuilders.armor(m, info, base)
	-- Mirror Knight: a chibi knight in rounded armour, peeking through the visor with
	-- glowing eyes, behind a glass shield with a heart.
	local metal = {Material = Enum.Material.Metal}
	info.body = ball(m, CFrame.identity, Vector3.new(2.3, 2, 1.9), base, metal)
	local headC = Vector3.new(0, 1.9, 0)
	ball(m, CFrame.new(headC), 2.4, base:Lerp(ink.white, .3), metal)
	block(m, onHead(headC, 1.2, 0, 0, .86), Vector3.new(1.3, .6, .2), hex("2B1E3C"))
	face(m, headC, 1.2, {glow = hex("9FF4FF"), eye = .3, spread = .22, eyeY = 0, mouth = "smile"})
	tuft(m, headC + Vector3.new(0, 1.05, .1), 5, .5, hex("C69BEB"))
	for side = -1, 1, 2 do
		ball(m, at(side * 1.2, .55, 0), Vector3.new(.9, .7, .9), base:Lerp(ink.white, .2), metal)
	end
	local shieldCf = at(-1.25, .1, -.8) * CFrame.Angles(0, math.rad(-20), 0)
	cyl(m, shieldCf * CFrame.Angles(math.rad(90), 0, 0), .2, 2, hex("DDEFFF"), {Material = Enum.Material.Glass, Transparency = .15})
	ball(m, shieldCf * CFrame.new(0, 0, -.14), Vector3.new(.6, .55, .12), hex("FF8FC4"), {Material = Enum.Material.Neon})
	block(m, at(1.3, .35, -.6) * CFrame.Angles(math.rad(-15), 0, 0), Vector3.new(.18, 1.4, .35), hex("DDEFFF"), {Material = Enum.Material.Glass, Transparency = .1})
	legs(m, info, .5, -.9, .7, .55, base:Lerp(ink.dark, .1), metal, 6)
	info.ground, info.top = 1.75, 3.4
end
function enemyBuilders.shade(m, info, base)
	-- Mirror Shade: a soft, see-through little ghost with a wavy tail, tiny arms and a
	-- surprised face.
	local soft = {Material = Enum.Material.SmoothPlastic, Transparency = .3}
	local pale = base:Lerp(ink.white, .45)
	info.body = ball(m, CFrame.identity, Vector3.new(2.5, 2.6, 2.4), pale, soft)
	ball(m, at(0, -.3, .3), .7, base:Lerp(ink.white, .2), {Material = Enum.Material.Neon, Transparency = .7})
	for i = 1, 3 do
		ball(m, at(math.sin(i * 1.7) * .25, -1 - i * .4, .25 + i * .3), Vector3.one * (1.9 - i * .45), pale, soft)
	end
	for side = -1, 1, 2 do
		ball(m, at(side * 1.35, -.2, -.2) * CFrame.Angles(0, 0, math.rad(side * 30)), Vector3.new(.45, .8, .45), pale, soft)
	end
	face(m, Vector3.zero, 1.25, {mouth = "o", eye = .55})
	local wisps = Instance.new("ParticleEmitter")
	wisps.Color = ColorSequence.new(pale)
	wisps.LightEmission = .5
	wisps.Size = NumberSequence.new(.5, 0)
	wisps.Transparency = NumberSequence.new(.4, 1)
	wisps.Lifetime = NumberRange.new(.6, 1)
	wisps.Rate = 8
	wisps.Speed = NumberRange.new(.5, 1.2)
	wisps.SpreadAngle = Vector2.new(180, 180)
	wisps.Parent = info.body
	info.lift, info.ground, info.top = .8, 1.6, 2.2
end
local function witch(m, info, base, scale, ghost)
	-- Mirror Witch: a tall robe, a ruffled collar, a cape and a crooked hat with a star,
	-- with a mirror that circles her. Her Echo is a smaller see-through copy.
	local s = scale
	local fx = if ghost then {Material = Enum.Material.SmoothPlastic, Transparency = .35} else {Material = Enum.Material.SmoothPlastic}
	local robe = if ghost then ink.witch:Lerp(base, .5) else ink.witch:Lerp(base, .15)
	cone(m, at(0, -4 * s, 0), 4.2 * s, 5 * s, 6, robe, fx)
	info.body = cyl(m, at(0, .9 * s, 0), 1.9 * s, 1.9 * s, robe, fx)
	cyl(m, at(0, -.05 * s, 0), .3, 2.2 * s, base, {Material = Enum.Material.Neon})
	block(m, at(0, -1.2 * s, .95 * s), Vector3.new(3 * s, 4.6 * s, .15), deep(base), fx)
	for i = 0, 6 do
		local a = math.rad(-90 + i * 30)
		ball(m, at(math.cos(a) * .95 * s, 1.95 * s, math.sin(a) * .95 * s + .2 * s), Vector3.new(.8, .5, .8) * s, base:Lerp(ink.white, .3), fx)
	end
	local headC = Vector3.new(0, 2.75 * s, 0)
	ball(m, CFrame.new(headC), 2.3 * s, hex("EADCF4"), if ghost then fx else nil)
	face(m, headC, 1.15 * s, {lashes = true, mouth = "smile", hidden = ghost})
	for side = -1, 1, 2 do
		ball(m, CFrame.new(headC + Vector3.new(side * 1 * s, -.2 * s, .3 * s)), Vector3.new(.7, 1.4, .8) * s, hex("B48CE0"), fx)
	end
	cyl(m, at(0, 3.7 * s, 0), .25, 3.8 * s, robe, fx)
	for i = 0, 5 do
		local f = i / 6
		cyl(m, at(0, 3.9 * s + i * .55 * s, f * f * .9 * s), .58 * s, (2.1 - i * .32) * s, robe:Lerp(base, f * .3), fx)
	end
	ball(m, at(0, 7.3 * s, 1.1 * s), .7 * s, ink.gold, {Material = Enum.Material.Neon})
	local mirror = cyl(m, at(2.6 * s, 1 * s, 0) * CFrame.Angles(math.rad(90), 0, 0), .35, 2.3 * s, base, {Material = Enum.Material.Neon})
	table.insert(info.orbit, {part = mirror, center = Vector3.new(0, 1 * s, 0), r = 3 * s, speed = 1.6, face = true})
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = base, 18 * s, 2
	light.Parent = mirror
	info.lift, info.ground, info.top = 1.6 * s, 4 * s, 7.4 * s
end
function enemyBuilders.witch(m, info, base) witch(m, info, base, 1, false) end
function enemyBuilders.echo(m, info, base) witch(m, info, base, .65, true) end
function enemyBuilders.moth(m, info, base)
	-- Moth Swarm: two fluffy round moths with big eyes, feathery antennae and soft,
	-- flapping wings.
	for i, o in ipairs({{0, 0, 0}, {1.6, .8, 1.3}}) do
		local cf = at(o[1], o[2], o[3])
		local fluff = base:Lerp(ink.white, .45)
		local body = ball(m, cf * CFrame.new(0, 0, .35), Vector3.new(.9, .9, 1.3), fluff, {Material = Enum.Material.SmoothPlastic})
		if i == 1 then info.body = body end
		local headC = (cf * CFrame.new(0, .15, -.45)).Position
		ball(m, CFrame.new(headC), 1, fluff:Lerp(ink.white, .3), {Material = Enum.Material.SmoothPlastic})
		face(m, headC, .5, {eye = .6, spread = .4, mouth = "smile"})
		for side = -1, 1, 2 do
			spike(m, headC + Vector3.new(side * .15, .4, 0), Vector3.new(side * .5, 1, -.2).Unit, .55, .06, ink.dark)
			ball(m, CFrame.new(headC + Vector3.new(side * .44, .92, -.11)), .2, base:Lerp(ink.rose, .3))
			local upper = ball(m, cf * CFrame.new(side * 1.05, .25, -.05), Vector3.new(1.7, .1, 1.3), base, {Material = Enum.Material.SmoothPlastic})
			local lower = ball(m, cf * CFrame.new(side * .85, .2, .7), Vector3.new(1.2, .1, .9), base:Lerp(ink.rose, .25), {Material = Enum.Material.SmoothPlastic})
			local spot = ball(m, cf * CFrame.new(side * 1.2, .3, -.05), Vector3.new(.5, .05, .5), base:Lerp(ink.white, .6), {Material = Enum.Material.Neon})
			for _, w in ipairs({upper, lower, spot}) do
				table.insert(info.bob, {part = w, cf = w.CFrame, amp = .6 * side, speed = 14 + i, flap = true})
			end
		end
	end
	info.lift, info.ground, info.top = 4, 1, 1.8
end
function enemyBuilders.ogre(m, info, base)
	-- Thorn Ogre: a big, round, gentle-looking lug with tiny horns, leafy shoulder pads
	-- and a knobbly club.
	info.body = ball(m, CFrame.identity, Vector3.new(5, 4.4, 4), base)
	ball(m, at(0, -.5, -1.3), Vector3.new(3.2, 2.8, 1.6), base:Lerp(ink.white, .35))
	local headC = Vector3.new(0, 2.7, -.5)
	ball(m, CFrame.new(headC), 3, base:Lerp(ink.white, .1))
	face(m, headC, 1.5, {mouth = "grin", eye = .42})
	for side = -1, 1, 2 do
		ball(m, CFrame.new(headC + Vector3.new(side * 1.45, .3, .2)), Vector3.new(.4, .9, .7), base:Lerp(ink.rose, .25))
		spike(m, headC + Vector3.new(side * .55, 1.25, 0), Vector3.new(side * .3, 1, 0).Unit, .45, .36, ink.wood:Lerp(ink.white, .3))
		ball(m, CFrame.new(headC + Vector3.new(side * .7, 1.75, 0)), .42, ink.wood:Lerp(ink.white, .3))
		ball(m, at(side * 2.3, 1.4, 0), Vector3.new(1.9, 1.1, 1.9), ink.leaf:Lerp(ink.white, .15), {Material = Enum.Material.Grass})
		ball(m, at(side * 2.6, -.2, -.2), Vector3.new(1.1, 2.4, 1.1), base)
	end
	block(m, at(0, -1.7, -.5), Vector3.new(3, 1.1, 3), hex("B98A64"), {Material = Enum.Material.SmoothPlastic})
	cyl(m, at(2.9, -.4, -1.4) * CFrame.Angles(math.rad(-30), 0, 0), 3.4, .8, ink.wood, {Material = Enum.Material.Wood})
	local head = ball(m, at(2.9, 1.3, -2.4), 1.8, ink.wood:Lerp(ink.white, .1), {Material = Enum.Material.Wood})
	for k = 0, 4 do
		local a = k * math.pi * 2 / 5
		ball(m, CFrame.new(head.Position + Vector3.new(math.cos(a) * .8, .3, math.sin(a) * .8)), .55, ink.leaf)
	end
	legs(m, info, 1.1, -1.9, 1.1, 1, base:Lerp(ink.dark, .15), nil, 5)
	info.ground, info.top = 3.35, 4.8
end
function enemyBuilders.healer(m, info, base)
	-- Mirror Healer: a little cleric in a soft hood, with a halo and a glowing heart staff.
	info.body = cyl(m, CFrame.identity, 1.6, 1.8, base, {Material = Enum.Material.SmoothPlastic})
	cone(m, at(0, -2.6, 0), 1.9, 2.8, 4, base:Lerp(ink.white, .1), {Material = Enum.Material.SmoothPlastic})
	local headC = Vector3.new(0, 1.45, -.05)
	ball(m, CFrame.new(headC + Vector3.new(0, .05, .2)), 2.1, deep(base):Lerp(ink.white, .2), {Material = Enum.Material.SmoothPlastic})
	ball(m, CFrame.new(headC), 1.7, hex("F8E2EC"))
	face(m, headC, .85, {eye = .5, mouth = "smile"})
	local halo = cyl(m, at(1, 2.75, 0), .15, 1.4, ink.gold, {Material = Enum.Material.Neon})
	table.insert(info.orbit, {part = halo, center = Vector3.new(0, 2.75, 0), r = .01, speed = 2})
	cyl(m, at(1.05, -.2, -.45), 3.6, .2, ink.wood)
	local heart = ball(m, at(1.05, 1.8, -.45), .75, hex("FF8FC4"), {Material = Enum.Material.Neon})
	table.insert(info.bob, {part = heart, cf = heart.CFrame, amp = .15, speed = 3})
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = base, 10, 1.4
	light.Parent = heart
	info.lift, info.ground, info.top = .4, 2.6, 2.8
end
function enemyBuilders.hidden(m, info, base)
	-- A disguised foe: a misty bubble with faint eyes peeking out.
	info.body = ball(m, CFrame.identity, 3, base, {Material = Enum.Material.Glass, Transparency = .55})
	ball(m, CFrame.identity, 1.4, base:Lerp(ink.white, .3), {Material = Enum.Material.Neon, Transparency = .75})
	face(m, Vector3.zero, 1.5, {hidden = true, mouth = "o"})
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
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.CanQuery = false; d.CastShadow = false end end
	m.WorldPivot = CFrame.identity
	return m, info
end

-- Troops ---------------------------------------------------------------------------
-- Troops change with their hall's upgrades: tier 2 adds gold trim and a cape; at tier 3
-- the path shows (Paladins in white and gold with a halo, Lancers in blued steel with a
-- lance; Knights Errant in gold-trimmed barding, Unicorn Lancers on unicorns).

-- Bright armour (Paladins, Knights Errant) is enamelled, since metal renders white as grey.
local function armorLook(c)
	return {Material = if c.R + c.G + c.B > 2.7 then Enum.Material.SmoothPlastic else Enum.Material.Metal}
end

-- An armoured knight's upper body (torso, tabard, arms, helmet and plume) on top of the
-- point cf; returns the torso.
local function knightTop(m, cf, tint, armor, tier, path)
	local mat = armorLook(armor)
	local torso = block(m, cf * CFrame.new(0, .7, 0), Vector3.new(1.3, 1.4, .8), armor, mat)
	block(m, cf * CFrame.new(0, .55, -.05), Vector3.new(1.1, 1.5, .86), tint, fabric)
	block(m, cf * CFrame.new(0, .05, 0), Vector3.new(1.36, .2, .9), if tier >= 2 then ink.gold else ink.wood)
	ball(m, cf * CFrame.new(0, .75, -.5), Vector3.new(.45, .45, .08), ink.gold)
	for side = -1, 1, 2 do ball(m, cf * CFrame.new(side * .78, 1.3, 0), .7, if tier >= 2 then ink.gold else armor, mat) end
	cyl(m, cf * CFrame.new(0, 1.95, 0), 1, .95, armor, mat)
	ball(m, cf * CFrame.new(0, 2.45, 0), .95, armor, mat)
	block(m, cf * CFrame.new(0, 1.95, -.47), Vector3.new(.7, .12, .05), ink.dark)
	if tier >= 2 then cyl(m, cf * CFrame.new(0, 2.2, 0), .14, 1, ink.gold) end
	local plume = if path == "b" then 1.6 else 1.1
	block(m, cf * CFrame.new(0, 2.95 + (plume - 1.1) / 2, .1) * CFrame.Angles(math.rad(-15), 0, 0), Vector3.new(.18, .7 + (plume - 1.1), plume), if path == "a" then ink.gold else tint, fabric)
	if tier >= 2 then
		block(m, cf * CFrame.new(0, .2, .55) * CFrame.Angles(math.rad(8), 0, 0), Vector3.new(1.3, 2.2, .1), deep(tint), fabric)
	end
	if path == "a" then
		local halo = cyl(m, cf * CFrame.new(0, 3.8, 0), .1, 1.5, ink.gold, neon)
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness = ink.gold, 6, .6
		glow.Parent = halo
	end
	return torso
end

-- A Rose Knight (about 5 studs) standing on the ground at the origin, facing -Z, with a
-- kite shield and a raised sword (or a lance, for Lancers).
function Models.knightUnit(tint, tier, path)
	tier = tier or 1
	local m = Instance.new("Model")
	m.Name = "RoseKnight"
	local armor = if path == "a" then hex("F2EEF8") elseif path == "b" then hex("8A9BC8") else ink.steel
	for side = -1, 1, 2 do
		block(m, at(side * .32, .75, 0), Vector3.new(.5, 1.4, .6), armor:Lerp(ink.dark, if path == "a" then .1 else .25), armorLook(armor))
		block(m, at(side * .32, .15, -.1), Vector3.new(.55, .3, .8), ink.dark)
	end
	local torso = knightTop(m, at(0, 1.45, 0), tint, armor, tier, path)
	-- Shield on the left arm.
	block(m, at(-.95, 1.9, -.45), Vector3.new(.25, 1.6, 1.15), ink.gold)
	block(m, at(-1.02, 1.9, -.45), Vector3.new(.2, 1.45, 1), if path == "a" then hex("FFFFFF") else tint)
	wedge(m, at(-.99, .9, -.45) * CFrame.Angles(math.rad(180), 0, 0), Vector3.new(.22, .5, 1), if path == "a" then hex("FFFFFF") else tint)
	ball(m, at(-1.12, 1.95, -.45), Vector3.new(.1, .5, .5), if path == "a" then ink.rose else ink.gold, if path == "a" then neon else nil)
	block(m, at(.85, 2.1, -.3) * CFrame.Angles(math.rad(40), 0, 0), Vector3.new(.38, 1.1, .42), armor, armorLook(armor))
	if path == "b" then
		-- Lancers carry a long lance with a pennant.
		cyl(m, at(.85, 2.6, -1.6) * CFrame.Angles(math.rad(75), 0, 0), 4.4, .2, ink.wood)
		cyl(m, at(.85, 3.15, -3.7) * CFrame.Angles(math.rad(75), 0, 0), .8, .26, ink.steel, {Material = Enum.Material.Metal})
		block(m, at(.85, 3.05, -2.9), Vector3.new(.06, .45, .8), tint, fabric)
	else
		block(m, at(.85, 2.55, -.75), Vector3.new(.7, .14, .16), ink.gold)
		block(m, at(.85, 3.5, -.95) * CFrame.Angles(math.rad(-12), 0, 0), Vector3.new(.14, 1.9, .3), if path == "a" then hex("FFF4C8") else ink.white,
			if path == "a" then neon else {Material = Enum.Material.Metal, Reflectance = .2})
	end
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.CanQuery = false end end
	m.WorldPivot = CFrame.identity
	return m, torso
end

-- A mounted cavalry knight with a lance (on a unicorn when `horn`) at the origin, facing -Z.
function Models.rider(tint, horn, tier, path)
	tier = tier or 1
	local m = Instance.new("Model")
	m.Name = "Cavalry"
	local coat = if horn then ink.white else hex("A87450")
	local mane = if horn then tint else hex("4A2E20")
	local body = cyl(m, at(0, 2.3, .1) * CFrame.Angles(math.rad(90), 0, 0), 3, 1.6, coat)
	ball(m, at(0, 2.35, -1.3), 1.65, coat)
	ball(m, at(0, 2.4, 1.5), 1.6, coat)
	for _, p in ipairs({{-.45, -1.2}, {.45, -1.2}, {-.45, 1.4}, {.45, 1.4}}) do
		block(m, at(p[1], 1, p[2]), Vector3.new(.38, 1.7, .42), coat)
		block(m, at(p[1], .15, p[2]), Vector3.new(.42, .3, .46), if horn then ink.gold else ink.dark)
	end
	horseHead(m, at(0, 3.3, -2), coat, mane, horn)
	block(m, at(0, 2.5, 2.3) * CFrame.Angles(math.rad(-35), 0, 0), Vector3.new(.3, 1.4, .3), mane, if horn then neon else fabric)
	-- Saddle cloth with gold trim; from tier 2, full barding and a head plate.
	if tier >= 2 then
		block(m, at(0, 2.2, .1), Vector3.new(1.75, 1.3, 3.6), tint, fabric)
		block(m, at(0, 1.55, .1), Vector3.new(1.8, .14, 3.65), ink.gold)
		block(m, at(0, 3.75, -2.55), Vector3.new(.66, .5, .9), if path == "a" then ink.gold else ink.steel, {Material = Enum.Material.Metal})
	else
		block(m, at(0, 2.75, .2), Vector3.new(1.75, 1.1, 1.8), tint, fabric)
		block(m, at(0, 2.2, .2), Vector3.new(1.8, .14, 1.85), ink.gold)
	end
	knightTop(m, at(0, 3.2, .3), tint, if path == "a" then hex("F2EEF8") else ink.steel, tier, nil)
	-- Lance couched forward with a pennant.
	cyl(m, at(.75, 4, -1.2) * CFrame.Angles(math.rad(80), 0, 0), 5, .2, ink.wood)
	cyl(m, at(.75, 4.4, -3.6) * CFrame.Angles(math.rad(80), 0, 0), .9, .26, ink.steel)
	block(m, at(.75, 4.2, -2.6), Vector3.new(.06, if path == "a" then .8 else .5, if path == "a" then 1.3 else .9), tint, fabric)
	cyl(m, at(.75, 3.8, .2) * CFrame.Angles(math.rad(80), 0, 0), .3, .5, ink.gold)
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
		if o.group then
			-- A multi-part flyer: face along its path and bank a little.
			local ahead = Vector3.new(-math.sin(a), 0, math.cos(a)) * (if o.speed >= 0 then 1 else -1)
			local cf = root * CFrame.lookAt(p + Vector3.new(0, math.sin(t * 2 + a) * .4, 0), p + ahead) * CFrame.Angles(0, 0, math.rad(-18))
			for _, pr in ipairs(o.group) do pr[1].CFrame = cf * pr[2] end
		else
			o.part.CFrame = root * (if o.face then CFrame.lookAt(p, o.center) else CFrame.new(p))
		end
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
