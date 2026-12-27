--!nonstrict
-- Tower, troop and enemy models for the 3D match: buildings made from parts, with plush
-- meshes (C.plush, loaded by PetMeshes) for the animals, foes and troops who live in them.
-- Every plush figure has a stand-in built from parts, drawn until its mesh has loaded.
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
	-- Outside a character, a Ball part always draws as a round sphere, so ovals (eyes,
	-- cheeks, ears, wings, petals) are a plain part with a sphere mesh instead.
	if shape == Enum.PartType.Ball and math.max(math.abs(p.Size.X - p.Size.Y), math.abs(p.Size.X - p.Size.Z)) > .02 then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	elseif shape then
		p.Shape = shape
	end
	if props.Material == nil then p.Material = materialFor[p.Color:ToHex()] or Enum.Material.SmoothPlastic end
	-- Small details (eyes, cheeks, whiskers, trim) cast no shadow: about 70% of all parts,
	-- their shadows are barely visible, and shadows are costly on phones.
	if props.CastShadow == nil then p.CastShadow = math.max(p.Size.X, p.Size.Y, p.Size.Z) >= 1.2 end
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

-- A pointed roof with a gold finial.
local function roof(m, cf, d, h, color)
	cone(m, cf, h, d, 7, color)
	return ball(m, cf * CFrame.new(0, h + .2, 0), .5, ink.gold)
end
-- A ring of merlons of radius r at height y.
local function crenels(m, y, r, n, size, color)
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		block(m, CFrame.Angles(0, a, 0) * CFrame.new(0, y, -r), size, color or ink.stone)
	end
end
-- A hanging banner on a gold rod (with a gold medallion unless plain); returns the cloth
-- so it can sway.
local function banner(m, cf, w, h, tint, plain)
	block(m, cf * CFrame.new(0, h / 2 + .1, 0), Vector3.new(w + .4, .14, .14), ink.gold)
	local cloth = block(m, cf, Vector3.new(w, h, .1), tint, fabric)
	wedge(m, cf * CFrame.new(-w / 4, -h / 2 - .3, 0) * CFrame.Angles(0, math.rad(90), math.rad(180)), Vector3.new(.1, .6, w / 2), tint, fabric)
	wedge(m, cf * CFrame.new(w / 4, -h / 2 - .3, 0) * CFrame.Angles(0, math.rad(-90), math.rad(180)), Vector3.new(.1, .6, w / 2), tint, fabric)
	if not plain then ball(m, cf * CFrame.new(0, h * .12, -.07), Vector3.new(w * .5, w * .5, .08), ink.gold) end
	return cloth
end
-- A gabled roof over a w (X) by d (Z) box whose top is at y; ridge along X.
local function gable(m, y, w, d, h, color)
	wedge(m, at(0, y + h / 2, -d / 4), Vector3.new(w, h, d / 2), color)
	wedge(m, at(0, y + h / 2, d / 4) * CFrame.Angles(0, math.pi, 0), Vector3.new(w, h, d / 2), color)
	block(m, at(0, y + h + .05, 0), Vector3.new(w + .2, .18, .3), ink.gold)
end
-- A glowing arched window facing -Z on a wall at cf.
local function window(m, cf, w, h, glow)
	block(m, cf, Vector3.new(w, h, .12), glow or hex("FFD9A0"), neon)
	ball(m, cf * CFrame.new(0, h / 2, 0), Vector3.new(w, w, .12), glow or hex("FFD9A0"), neon)
	block(m, cf * CFrame.new(0, -h / 2 - .08, -.05), Vector3.new(w + .3, .16, .25), hex("FFF4EA"))
end

-- Faces and critters ----------------------------------------------------------------
-- Everything on the field is storybook-cute: chibi animals with big round heads, big
-- glossy eyes and rosy cheeks, in soft pastels.
local blush, mouthColor, pupil = hex("FF9FC6"), hex("7A2E4A"), hex("2B1E3C")
local pink, cream = hex("FFB6CF"), hex("FFF4EA")
local rainbowColors = {hex("FFA8C8"), hex("FFCB98"), hex("FFEE9C"), hex("AEE8BE"), hex("A2CEFF"), hex("CDB0FF")}
-- Tower walls are a pale wash of the tower's colour.
local function pastel(c) return c:Lerp(ink.white, .55) end

-- A point on a round head (centre c, radius r) in direction (x, y, -1), turned to face out.
local function onHead(c, r, x, y, inset)
	local dir = Vector3.new(x, y, -1).Unit
	local p = c + dir * r * (inset or .96)
	return CFrame.lookAt(p, p + dir)
end
-- A cute face on a round head facing -Z: big glossy eyes with two sparkles each, rosy
-- cheeks and a small smile. opts: eye (eye height as a share of r), spread, eyeY, glow
-- (eye colour, for neon eyes), hidden (faded), lashes, nose (colour), mouth ("smile",
-- "o", "grin" with one tooth, or "none").
local function face(m, c, r, opts)
	opts = opts or {}
	local fade = if opts.hidden then .7 else 0
	local e = (opts.eye or .58) * r
	local spread, ey = opts.spread or .36, opts.eyeY or .08
	for side = -1, 1, 2 do
		local cf = onHead(c, r, side * spread, ey, if opts.glow then 1 else .93)
		if opts.glow then
			ball(m, cf, Vector3.new(e * .7, e * .8, e * .3), opts.glow, {Material = Enum.Material.Neon, Transparency = fade})
		else
			ball(m, cf, Vector3.new(e * .78, e, e * .34), pupil, {Transparency = fade, Reflectance = .1})
			ball(m, cf * CFrame.new(-side * e * .14, e * .2, -e * .12), e * .32, ink.white, {Material = Enum.Material.Neon, Transparency = fade})
			ball(m, cf * CFrame.new(side * e * .16, -e * .22, -e * .12), e * .14, ink.white, {Material = Enum.Material.Neon, Transparency = fade})
		end
		if opts.lashes then
			block(m, cf * CFrame.new(side * e * .42, e * .42, -e * .05) * CFrame.Angles(0, 0, math.rad(side * -35)), Vector3.new(e * .34, e * .07, e * .07), pupil, {Transparency = fade})
		end
		ball(m, onHead(c, r, side * (spread + .24), ey - .3, .95), Vector3.new(r * .32, r * .18, r * .08), blush, {Transparency = math.max(fade, .1)})
	end
	if opts.nose then
		ball(m, onHead(c, r, 0, ey - .2, .99), Vector3.new(r * .17, r * .12, r * .1), opts.nose, {Transparency = fade})
	end
	if opts.mouth == "none" then return end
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

-- Runs build() and returns the parts it added to m as {part, offset from cf} pairs, so a
-- figure can turn to aim or fly as one piece. Also returns what build() returns.
local function track(m, cf, build)
	local before = {}
	for _, c in ipairs(m:GetChildren()) do before[c] = true end
	local extra = build()
	local list = {}
	for _, c in ipairs(m:GetChildren()) do
		if not before[c] and c:IsA("BasePart") then table.insert(list, {c, cf:ToObjectSpace(c.CFrame)}) end
	end
	return list, extra
end

-- Adds the plush figure `id` (C.plush) to m, height studs tall (its own height by default),
-- standing with its bottom centre on cf and facing -Z. Returns its parts, main body first,
-- or nil while its mesh has not loaded. With `tint`, each part draws through a file mesh
-- whose VertexColor can change (a MeshPart's texture ignores its colour); those meshes are
-- added to the `tint` list.
local function plush(m, id, cf, height, tint)
	local meshes = RS:FindFirstChild("PlushMeshes")
	local mesh = meshes and meshes:FindFirstChild(id)
	if not mesh then return nil end
	local k = if height then height / C.plush[id].height else 1
	local parts = {}
	local pivot = mesh:GetPivot()
	for _, d in ipairs(mesh:GetChildren()) do
		local p
		if tint then
			p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			local file = Instance.new("SpecialMesh")
			file.MeshType = Enum.MeshType.FileMesh
			file.MeshId, file.TextureId = d.MeshId, d.TextureID
			file.Scale = d.Size * k / d.MeshSize
			file.Parent = p
			table.insert(tint, file)
		else
			p = d:Clone()
		end
		local off = pivot:ToObjectSpace(d.CFrame)
		p.Name = d.Name
		p.Size = d.Size * k
		p.CFrame = cf * CFrame.new(off.Position * k) * off.Rotation
		p.Parent = m
		table.insert(parts, p)
	end
	table.sort(parts, function(a, b) return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z end)
	return parts
end
-- Fetches the plush figures' shapes and textures early, so foes don't pop in half-drawn.
function Models.preload()
	local folder = RS:WaitForChild("PlushMeshes", 30)
	if not folder then return end
	local function fetch(mesh) pcall(function() game:GetService("ContentProvider"):PreloadAsync({mesh}) end) end
	folder.ChildAdded:Connect(fetch)
	for _, mesh in ipairs(folder:GetChildren()) do task.spawn(fetch, mesh) end
end
-- A plush figure that sits still on its tower, gently breathing.
local function sitting(m, info, id, cf, height)
	local parts = plush(m, id, cf, height)
	for _, p in ipairs(parts or {}) do table.insert(info.bob, {part = p, cf = p.CFrame, amp = .06, speed = 1.8}) end
	return parts
end

-- A heart facing -Z at cf, about s across.
local function heart(m, cf, s, color, extra)
	for side = -1, 1, 2 do ball(m, cf * CFrame.new(side * s * .24, s * .12, 0), Vector3.new(s * .55, s * .55, .08), color, extra) end
	block(m, cf * CFrame.new(0, -s * .12, 0) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(s * .5, s * .5, .08), color, extra)
end
-- A paw print (a pad and three toe beans) facing -Z at cf.
local function paw(m, cf, s, color)
	ball(m, cf, Vector3.new(.55 * s, .45 * s, .06), color)
	for i = -1, 1 do ball(m, cf * CFrame.new(i * .28 * s, .38 * s - math.abs(i) * .06 * s, 0), Vector3.new(.22 * s, .24 * s, .06), color) end
end
-- A little flower (five petals round a gold centre) facing -Z at cf.
local function flower(m, cf, s, color)
	for i = 0, 4 do
		local a = i * math.pi * 2 / 5
		ball(m, cf * CFrame.new(math.cos(a) * .22 * s, math.sin(a) * .22 * s, 0), Vector3.new(.3, .3, .1) * s, color)
	end
	ball(m, cf * CFrame.new(0, 0, -.04 * s), Vector3.new(.2, .2, .12) * s, ink.gold)
end

-- Ears for a round head (centre c, radius r); side is -1 (left) or 1 (right).
local function catEar(m, c, r, side, coat)
	local cf = CFrame.new(c + Vector3.new(side * .52 * r, .6 * r, .05 * r)) * CFrame.Angles(0, 0, math.rad(-side * 20))
	cone(m, cf, .8 * r, .75 * r, 4, coat)
	cone(m, cf * CFrame.new(0, .05 * r, -.16 * r), .55 * r, .42 * r, 3, pink)
end
local function bunnyEar(m, c, r, side, coat, tilt)
	local cf = CFrame.new(c + Vector3.new(side * .32 * r, 1.25 * r, .05 * r)) * CFrame.Angles(0, 0, math.rad(-side * (tilt or 10)))
	ball(m, cf, Vector3.new(.44 * r, 1.5 * r, .32 * r), coat)
	ball(m, cf * CFrame.new(0, -.02 * r, -.1 * r), Vector3.new(.24 * r, 1.1 * r, .16 * r), pink)
end
local function roundEar(m, c, r, side, coat)
	local p = c + Vector3.new(side * .66 * r, .68 * r, .05 * r)
	ball(m, CFrame.new(p), Vector3.new(.55 * r, .55 * r, .3 * r), coat)
	ball(m, CFrame.new(p + Vector3.new(0, -.02 * r, -.1 * r)), Vector3.new(.3 * r, .3 * r, .14 * r), pink)
end
-- A soft muzzle with a button nose (puppies and bears).
local function muzzle(m, c, r, coat)
	local cf = onHead(c, r, 0, -.38, .78)
	ball(m, cf, Vector3.new(.7 * r, .48 * r, .5 * r), coat:Lerp(ink.white, .6))
	ball(m, cf * CFrame.new(0, .08 * r, -.24 * r), Vector3.new(.24 * r, .17 * r, .14 * r), pupil)
end

-- A chibi animal (about 3 studs to the ear tips) standing at base, facing -Z. kind is
-- "kitty", "bunny", "puppy" or "bear". opts: scale, scarf (colour), lashes, mouth.
-- Returns the head's centre and radius so callers can add hats and helmets.
local function critter(m, base, kind, coat, opts)
	opts = opts or {}
	local s = opts.scale or 1
	local light = coat:Lerp(ink.white, .55)
	local function p(x, y, z) return base * CFrame.new(x * s, y * s, z * s) end
	ball(m, p(0, .82, 0), Vector3.new(1.25, 1.3, 1.1) * s, coat)
	ball(m, p(0, .74, -.32), Vector3.new(.82, .86, .55) * s, light)
	for side = -1, 1, 2 do
		ball(m, p(side * .33, .16, -.14), Vector3.new(.48, .32, .66) * s, coat:Lerp(ink.dark, .08))
		ball(m, p(side * .62, .92, -.18) * CFrame.Angles(0, 0, math.rad(side * 25)), Vector3.new(.36, .62, .36) * s, coat)
	end
	if opts.scarf then cyl(m, p(0, 1.33, 0), .2 * s, 1.02 * s, opts.scarf) end
	local r = .78 * s
	local c = p(0, 1.95, 0).Position
	ball(m, CFrame.new(c), 2 * r, coat)
	if kind == "kitty" then
		for side = -1, 1, 2 do
			catEar(m, c, r, side, coat)
			for k = -1, 1, 2 do
				block(m, onHead(c, r, side * .5, -.24 + k * .05, 1) * CFrame.new(side * .28 * r, 0, 0) * CFrame.Angles(0, 0, math.rad(side * k * 12)), Vector3.new(.55 * r, .035, .035), pupil)
			end
		end
		for i = 1, 5 do
			ball(m, p(0, .45 + i * .26, .55 + i * .12 - i * i * .025), Vector3.one * .3 * s, if i == 5 then light else coat)
		end
		face(m, c, r, {nose = pink, mouth = opts.mouth or "smile", lashes = opts.lashes})
	elseif kind == "bunny" then
		for side = -1, 1, 2 do bunnyEar(m, c, r, side, coat) end
		ball(m, p(0, .55, .6), .5 * s, light)
		face(m, c, r, {nose = pink, mouth = opts.mouth or "smile", lashes = opts.lashes})
	elseif kind == "puppy" then
		for side = -1, 1, 2 do
			ball(m, CFrame.new(c + Vector3.new(side * .9 * r, -.05 * r, .1 * r)) * CFrame.Angles(0, 0, math.rad(side * 18)), Vector3.new(.38 * r, 1.05 * r, .65 * r), coat:Lerp(ink.dark, .25))
		end
		muzzle(m, c, r, coat)
		ball(m, onHead(c, r, 0, -.66, .8), Vector3.new(.2 * r, .14 * r, .1 * r), hex("FF7FA8"))
		ball(m, p(0, 1.0, .6) * CFrame.Angles(math.rad(-40), 0, 0), Vector3.new(.25, .6, .25) * s, coat)
		face(m, c, r, {eyeY = .16, mouth = "none", lashes = opts.lashes})
	elseif kind == "bear" then
		for side = -1, 1, 2 do roundEar(m, c, r, side, coat) end
		muzzle(m, c, r, coat)
		face(m, c, r, {eyeY = .16, mouth = "none", lashes = opts.lashes})
	end
	return c, r
end

-- A round owl wizard (about 3.3 studs with its hat) standing at base, facing -Z: a
-- heart-shaped face disc, big amber eyes, ear tufts poking out under a small wizard hat,
-- a gold beak, a speckled cream belly and gold toes.
local function owl(m, base, coat, hat)
	local light, dark = coat:Lerp(ink.white, .62), deep(coat)
	ball(m, base * CFrame.new(0, 1.1, 0), Vector3.new(1.75, 2.1, 1.6), coat)
	ball(m, base * CFrame.new(0, .72, -.42), Vector3.new(1.15, 1.05, .75), light)
	-- Belly speckles: little chevrons in two rows.
	for _, s in ipairs({{-.28, .92}, {0, .95}, {.28, .92}, {-.14, .66}, {.14, .66}}) do
		local dy = s[2] - .72
		local z = -.42 - .375 * math.sqrt(math.max(0, 1 - (s[1] / .575) ^ 2 - (dy / .525) ^ 2)) + .03
		for k = -1, 1, 2 do
			block(m, base * CFrame.new(s[1] + k * .045, s[2], z) * CFrame.Angles(0, 0, math.rad(k * -35)), Vector3.new(.12, .04, .04), coat:Lerp(ink.white, .2))
		end
	end
	-- The heart-shaped face disc every owl has.
	heart(m, base * CFrame.new(0, 1.5, -.78), 1.35, cream)
	for side = -1, 1, 2 do
		-- Big amber eyes with glossy pupils.
		local e = base * CFrame.new(side * .33, 1.55, -.84)
		ball(m, e, Vector3.new(.62, .62, .1), hex("FFC857"))
		ball(m, e * CFrame.new(0, 0, -.04), Vector3.new(.44, .48, .1), pupil, {Reflectance = .1})
		ball(m, e * CFrame.new(-side * .07, .1, -.09), .15, ink.white, neon)
		ball(m, e * CFrame.new(side * .08, -.1, -.09), .07, ink.white, neon)
		ball(m, base * CFrame.new(side * .6, 1.18, -.7), Vector3.new(.3, .17, .06), blush)
		-- Pointy ear tufts.
		cone(m, base * CFrame.new(side * .6, 1.95, -.1) * CFrame.Angles(0, 0, math.rad(-side * 32)), .75, .42, 4, dark)
		-- Folded wings and gold toes.
		ball(m, base * CFrame.new(side * .88, 1.0, .1) * CFrame.Angles(0, 0, math.rad(side * 12)), Vector3.new(.35, 1.25, .95), dark)
		for k = -1, 1 do ball(m, base * CFrame.new(side * .32 + k * .12, .08, -.48), Vector3.new(.12, .12, .26), ink.gold) end
	end
	-- A little beak pointing down between the eyes.
	cone(m, base * CFrame.new(0, 1.4, -.86) * CFrame.Angles(math.rad(165), 0, 0), .32, .24, 3, hex("F0A04B"))
	-- A small wizard hat set back so the tufts show.
	cyl(m, base * CFrame.new(0, 2.12, .1), .1, 1.35, hat)
	for i = 0, 2 do cyl(m, base * CFrame.new(0, 2.3 + i * .3, .12 + i * .08), .32, .85 - i * .26, hat) end
	ball(m, base * CFrame.new(0, 2.32, -.34), .22, ink.gold, neon)
end

-- A hedgehog (about 1.6 studs) at base, facing -Z, with soft spines down its back.
local function hedgehog(m, base, s)
	local coat, fur = hex("BE937A"), hex("F6DEC8")
	local body = base * CFrame.new(0, .62 * s, .15 * s)
	ball(m, body, Vector3.new(1.5, 1.2, 1.6) * s, coat)
	for row = 0, 2 do
		local el = .3 + row * .45
		for k = 0, 5 do
			local th = (k / 5 - .5) * 2.4
			local dir = Vector3.new(math.sin(th) * math.cos(el), math.sin(el), math.cos(th) * math.cos(el))
			spike(m, body.Position + dir * .55 * s, dir, .5 * s, .16 * s, deep(coat))
		end
	end
	local c, r = (base * CFrame.new(0, .6 * s, -.55 * s)).Position, .48 * s
	ball(m, CFrame.new(c), 2 * r, fur)
	for side = -1, 1, 2 do
		roundEar(m, c, r, side, fur)
		ball(m, base * CFrame.new(side * .4 * s, .1 * s, -.4 * s), Vector3.new(.3, .2, .4) * s, coat)
	end
	face(m, c, r, {eye = .62, nose = pupil})
end

-- A fluffy yellow chick (about 1.3 studs) at base, facing -Z.
local function chick(m, base, s)
	local yellow = hex("FFE38A")
	local c, r = (base * CFrame.new(0, .55 * s, 0)).Position, .5 * s
	ball(m, CFrame.new(c), Vector3.new(1.05, 1, 1) * s, yellow)
	face(m, c, r, {eye = .55, mouth = "none"})
	ball(m, onHead(c, r, 0, -.14, 1), Vector3.new(.22, .14, .2) * s, hex("F49A4A"))
	for side = -1, 1, 2 do
		ball(m, CFrame.new(c + Vector3.new(side * .5 * s, -.05 * s, .05 * s)) * CFrame.Angles(0, 0, math.rad(side * 30)), Vector3.new(.18, .45, .4) * s, yellow:Lerp(ink.gold, .3))
		ball(m, base * CFrame.new(side * .16 * s, .04 * s, -.1 * s), Vector3.new(.16, .08, .3) * s, hex("F49A4A"))
	end
	for i = -1, 1 do ball(m, CFrame.new(c + Vector3.new(i * .1 * s, .5 * s, 0)) * CFrame.Angles(0, 0, math.rad(-i * 30)), Vector3.new(.1, .3, .1) * s, yellow) end
end

-- A frog prince (about 1.4 studs) with a tiny gold crown, sitting at base, facing -Z.
local function frog(m, base)
	local green = hex("A2DC8C")
	ball(m, base * CFrame.new(0, .5, 0), Vector3.new(1.6, 1, 1.4), green)
	ball(m, base * CFrame.new(0, .36, -.42), Vector3.new(1.1, .6, .5), hex("F6F4CE"))
	for side = -1, 1, 2 do
		local ec = (base * CFrame.new(side * .42, 1, -.25)).Position
		ball(m, CFrame.new(ec), .62, green)
		local cf = onHead(ec, .31, 0, .05, .9)
		ball(m, cf, Vector3.new(.3, .36, .12), pupil, {Reflectance = .1})
		ball(m, cf * CFrame.new(-side * .04, .07, -.05), .11, ink.white, neon)
		ball(m, base * CFrame.new(side * .5, .62, -.64), Vector3.new(.28, .15, .06), blush)
		block(m, base * CFrame.new(side * .14, .64, -.69) * CFrame.Angles(0, 0, math.rad(side * 15)), Vector3.new(.3, .05, .05), mouthColor)
		ball(m, base * CFrame.new(side * .75, .3, .2), Vector3.new(.5, .45, .9), green:Lerp(ink.dark, .1))
		ball(m, base * CFrame.new(side * .5, .08, -.6), Vector3.new(.5, .15, .4), green)
	end
	cyl(m, base * CFrame.new(0, 1.12, -.05), .26, .5, ink.gold)
	for k = 0, 4 do
		local a = k * math.pi * 2 / 5
		ball(m, base * CFrame.new(math.cos(a) * .22, 1.3, -.05 + math.sin(a) * .22), .12, ink.gold)
	end
end

-- A carrot with leafy greens, hanging point-down from cf.
local function carrot(m, cf, s)
	for i = 0, 3 do cyl(m, cf * CFrame.new(0, -i * .3 * s, 0), .32 * s, (.5 - i * .11) * s, hex("FFA14A")) end
	for k = -1, 1 do ball(m, cf * CFrame.new(k * .14 * s, .3 * s, 0) * CFrame.Angles(0, 0, math.rad(-k * 25)), Vector3.new(.16, .45, .1) * s, hex("7CCB6A")) end
end

-- A small rainbow arch (outer radius r) standing on cf, facing -Z, with a cloud at each end.
local function rainbow(m, cf, r)
	for b, col in ipairs(rainbowColors) do
		local rr = r - (b - 1) * .22
		for k = 0, 14 do
			local a = math.pi * k / 14
			ball(m, cf * CFrame.new(math.cos(a) * rr, math.sin(a) * rr, 0), .34, col)
		end
	end
	for side = -1, 1, 2 do
		for k = -1, 1 do ball(m, cf * CFrame.new(side * (r - .55) + k * .4, .1 + (1 - math.abs(k)) * .2, 0), .7, ink.white) end
	end
end

-- A chibi unicorn head (centre c) facing -Z: round head and snout, big lashy eyes, a
-- glowing horn and a rainbow mane down the back.
local function unicornHead(m, c, coat, s, horn)
	local r = .62 * (s or 1)
	ball(m, CFrame.new(c), Vector3.new(2.1, 2, 2.05) * r, coat)
	ball(m, CFrame.new(c + Vector3.new(0, -.42 * r, -.75 * r)), Vector3.new(1.35, 1, 1.1) * r, coat:Lerp(pink, .2))
	for side = -1, 1, 2 do
		cone(m, CFrame.new(c + Vector3.new(side * .55 * r, .75 * r, .1 * r)) * CFrame.Angles(0, 0, math.rad(-side * 15)), .6 * r, .45 * r, 3, coat)
	end
	face(m, c, r, {eye = .6, spread = .42, eyeY = .18, lashes = true, mouth = "none"})
	cone(m, CFrame.new(c + Vector3.new(0, .85 * r, -.35 * r)) * CFrame.Angles(math.rad(-25), 0, 0), 1.2 * r, .42 * r, 5, horn or hex("FFE9A8"), neon)
	for i, col in ipairs(rainbowColors) do
		ball(m, CFrame.new(c + Vector3.new(0, (.85 - i * .2) * r, (.1 + i * .3) * r)), Vector3.new(.55, .6, .6) * r, col)
	end
	ball(m, CFrame.new(c + Vector3.new(.22 * r, .78 * r, -.62 * r)), .42 * r, rainbowColors[1])
end

-- Towers ---------------------------------------------------------------------------
-- Each builder fills model m, sets info.top (where shots start) and may add parts to
-- info.aim (turn toward the target), info.bob (sway or bob) and info.orbit (circle).

local builders = {}
-- A kitty archer at base holding a bow at its side. Returns its parts (to turn and aim)
-- and the bow.
local function kittyArcher(m, base, tint, coat)
	local bow
	local list = track(m, base, function()
		local figure = plush(m, "kitty", base)
		if figure then bow = figure[1]; return end
		critter(m, base, "kitty", coat, {scarf = tint})
		bow = block(m, base * CFrame.new(.8, .95, -.5), Vector3.new(.13, 1.5, .14), deep(tint))
		for side = -1, 1, 2 do
			block(m, base * CFrame.new(.8, .95 + side * .85, -.35) * CFrame.Angles(math.rad(side * 30), 0, 0), Vector3.new(.13, .45, .13), deep(tint))
			ball(m, base * CFrame.new(.8, .95 + side * 1.05, -.23), .2, ink.gold)
		end
		block(m, base * CFrame.new(.8, .95, -.21), Vector3.new(.03, 2.1, .03), ink.white)
		block(m, base * CFrame.new(.75, .95, -.8), Vector3.new(.06, .06, 1.2), ink.wood)
		heart(m, base * CFrame.new(.75, .95, -1.42) * CFrame.Angles(0, math.rad(90), 0), .3, pink)
	end)
	return list, bow
end

function builders.archer(m, info, big, tint)
	-- A candy-pink turret whose roof has cat ears, with kitty archers on top.
	local h = if big then 9 else 7.4
	local wall = pastel(tint)
	cyl(m, at(0, .4, 0), .8, 5.6, cream)
	cyl(m, at(0, .8 + h / 2, 0), h, 4.6, wall)
	cyl(m, at(0, .8 + h * .45, 0), .35, 4.85, cream)
	block(m, at(0, 2, -2.2), Vector3.new(1.3, 2.4, .3), ink.wood)
	ball(m, at(0, 3.2, -2.2), Vector3.new(1.3, 1.3, .3), ink.wood)
	for _, a in ipairs({-.9, .9}) do
		ball(m, CFrame.Angles(0, a, 0) * CFrame.new(0, .8 + h * .68, -2.3), Vector3.new(.8, .8, .2), hex("FFE7A8"), neon)
	end
	local top = .8 + h
	cyl(m, at(0, top + .3, 0), .6, 6, cream)
	crenels(m, top + 1.05, 2.75, 10, Vector3.new(.95, .9, .7), wall)
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		cyl(m, at(math.cos(a) * 2.35, top + 2.6, math.sin(a) * 2.35), 4, .3, cream)
	end
	local roofY = top + 4.5
	cone(m, at(0, roofY, 0), 3.4, 6.6, 7, tint)
	ball(m, at(0, roofY + 3.6, 0), .6, ink.gold)
	for side = -1, 1, 2 do
		local cf = at(side * 2.1, roofY + .5, 0) * CFrame.Angles(0, 0, math.rad(-side * 26))
		cone(m, cf, 2.2, 1.9, 5, tint)
		cone(m, cf * CFrame.new(0, .1, -.45), 1.5, 1.1, 4, pink)
	end
	local cloth = banner(m, at(0, top - 1.8, -2.42), 1.5, 2.6, tint, true)
	paw(m, cloth.CFrame * CFrame.new(0, -.1, -.08), .9, ink.white)
	table.insert(info.bob, {part = cloth, cf = cloth.CFrame, amp = .05, speed = 2.4, roll = true})
	local spots = if big then {-1, 1} else {0}
	local coats = {hex("F6C08A"), hex("D9D2E8")}
	for i, x in ipairs(spots) do
		local base = at(x, top + .6, 0)
		local parts, bow = kittyArcher(m, base, tint, coats[i])
		table.insert(info.aim, {base = base.Position, parts = parts})
		if i == 1 then info.top = bow end
	end
	if big then cyl(m, at(0, top - .2, 0), .25, 4.9, ink.gold) end
end

function builders.mage(m, info, big, tint)
	-- A pastel tower with an owl wizard on the balcony, staff raised with a lantern orb.
	local h = if big then 7.4 else 6
	local wall = pastel(tint)
	cyl(m, at(0, .4, 0), .8, 5, cream)
	for i = 0, 2 do cyl(m, at(0, .8 + h * (i + .5) / 3, 0), h / 3 + .02, 4.2 - i * .35, wall:Lerp(ink.white, i * .1)) end
	for _, a in ipairs({0, 2.1, -2.1}) do window(m, CFrame.Angles(0, a, 0) * CFrame.new(0, .8 + h * .45, -2.02), .6, 1, tint:Lerp(ink.white, .3)) end
	local top = .8 + h
	cyl(m, at(0, top + .25, 0), .5, 5, cream)
	cyl(m, at(0, top + .55, 0), .14, 5.1, ink.gold)
	local base = at(0, top + .5, 0)
	local staffRel = CFrame.new(1.05, 1.7, -.45) * CFrame.Angles(0, 0, math.rad(90))
	local parts = track(m, base, function()
		if not plush(m, "owl", base) then owl(m, base, hex("C2A08E"), ink.robe) end
		part(m, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.2, .2, .2), CFrame = base * staffRel, Color = ink.wood})
	end)
	table.insert(info.aim, {base = base.Position, parts = parts})
	local orb = ball(m, base * CFrame.new(1.05, 3.7, -.45), if big then 1.3 else 1, tint, neon)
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
	-- A pastel platform with a crossbow, aimed by a puppy in a bandana.
	local wall = pastel(tint)
	block(m, at(0, 1, 0), Vector3.new(5.4, 2, 5.4), wall)
	block(m, at(0, 2.1, 0), Vector3.new(5.8, .3, 5.8), cream)
	for _, p in ipairs({{-2.5, -2.5}, {2.5, -2.5}, {-2.5, 2.5}, {2.5, 2.5}}) do
		block(m, at(p[1], 2.7, p[2]), Vector3.new(.9, .9, .9), wall)
		ball(m, at(p[1], 3.3, p[2]), .45, ink.gold)
	end
	block(m, at(0, 2.3, 0), Vector3.new(4.6, .15, 4.6), ink.wood)
	cyl(m, at(0, 2.6, 0), .5, 1.6, ink.steelDark)
	local w = if big then 5 else 4.2
	local rel = {
		{CFrame.new(0, .6, -.3), Vector3.new(.7, .5, 4), ink.wood},
		{CFrame.new(-w / 4, .7, -1.5) * CFrame.Angles(0, math.rad(-18), 0), Vector3.new(w / 2, .28, .3), ink.wood},
		{CFrame.new(w / 4, .7, -1.5) * CFrame.Angles(0, math.rad(18), 0), Vector3.new(w / 2, .28, .3), ink.wood},
		{CFrame.new(-w / 2, .7, -1.15), Vector3.new(.3, .4, .3), ink.gold},
		{CFrame.new(w / 2, .7, -1.15), Vector3.new(.3, .4, .3), ink.gold},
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
	info.top = parts[7][1]
	local pivot = CFrame.new(base)
	local extra = track(m, pivot, function()
		heart(m, pivot * CFrame.new(0, .95, -2.75), .45, pink)
		if big then block(m, pivot * CFrame.new(0, 1, -.6), Vector3.new(1.6, 1.2, .15), ink.gold) end
		if not plush(m, "corgi", pivot * CFrame.new(0, -.25, 2.25)) then
			critter(m, pivot * CFrame.new(0, -.25, 2.05), "puppy", hex("EBC79E"), {scarf = tint, scale = .9})
		end
	end)
	for _, pr in ipairs(extra) do table.insert(parts, pr) end
	table.insert(info.aim, {base = base, parts = parts})
	local cloth = banner(m, at(0, 1.1, -2.75), 1.6, 1.6, tint, true)
	paw(m, cloth.CFrame * CFrame.new(0, -.05, -.08), .8, ink.white)
end

function builders.starfall(m, info, big, tint)
	-- A pastel observatory with a starry dome; a smiling star bobs over it.
	local h = if big then 7.6 else 6.4
	cyl(m, at(0, .4, 0), .8, 5.8, cream)
	cyl(m, at(0, .8 + h / 2, 0), h, 4.8, pastel(tint))
	window(m, at(0, .8 + h * .55, -2.42), .7, 1.2, hex("C9D4FF"))
	local top = .8 + h
	cyl(m, at(0, top + .9, 0), 1.8, 5.4, cream)
	cyl(m, at(0, top + 1.85, 0), .2, 5.6, ink.gold)
	local domeC = Vector3.new(0, top + 1.8, 0)
	ball(m, CFrame.new(domeC), 5.2, tint)
	for i = 0, 6 do
		local a = i * 2.4
		local dir = Vector3.new(math.cos(a) * .7, .5 + (i % 3) * .2, math.sin(a) * .7).Unit
		ball(m, CFrame.new(domeC + dir * 2.58), .35, hex("FFF3B0"), neon)
	end
	local scope = cyl(m, at(0, top + 3.4, -1.4) * CFrame.Angles(math.rad(-35), 0, 0), 3.4, .7, ink.gold)
	table.insert(info.aim, {base = Vector3.new(0, top + 3, 0), parts = {{scope, CFrame.new(0, .4, -1.4) * CFrame.Angles(math.rad(-35), 0, 0) * CFrame.Angles(0, 0, math.rad(90))}}})
	local sz = if big then 1.25 else 1
	local starC = Vector3.new(0, top + 6.4, 0)
	local starColor = hex("FFE27A")
	local core
	local star = track(m, CFrame.new(starC), function()
		core = ball(m, CFrame.new(starC), 1.5 * sz, starColor)
		for i = 0, 4 do
			ball(m, CFrame.new(starC) * CFrame.Angles(0, 0, math.rad(i * 72)) * CFrame.new(0, sz, 0), Vector3.new(.7, 1.3, .55) * sz, starColor)
		end
		face(m, starC, .75 * sz, {eye = .55})
	end)
	for _, pr in ipairs(star) do table.insert(info.bob, {part = pr[1], cf = pr[1].CFrame, amp = .4, speed = 1.6}) end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = ink.gold, 16, 1.2
	light.Parent = core
	for i = 1, (if big then 3 else 2) do
		local mote = ball(m, at(2.2, top + 6, 0), .5, tint, neon)
		table.insert(info.orbit, {part = mote, center = Vector3.new(0, top + 6, 0), r = 2, speed = 2, phase = i * math.pi * 2 / 3})
	end
	info.top = core
end

function builders.hedge(m, info, big, tint)
	-- A round hedge with thorns and roses, and a hedgehog peeking out the front.
	local s = if big then 1.2 else 1
	cyl(m, at(0, .45, 0), .9, 7 * s, cream)
	cyl(m, at(0, .95, 0), .15, 7.2 * s, ink.gold)
	local mounds = {{-1.7, 0, 3.6}, {1.7, .4, 3.4}, {0, -1.1, 3.1}, {.3, 1.8, 3.2}, {0, 0, 4.2}}
	for i, b in ipairs(mounds) do
		ball(m, at(b[1] * s, 1 + 1.5 * s + (if i == 5 then .6 else 0), b[2] * s), b[3] * s, if i % 2 == 0 then ink.leafDark else ink.leaf)
	end
	-- Daisies all over it.
	for i, b in ipairs(mounds) do
		local c, r = Vector3.new(b[1] * s, 1 + 1.5 * s + (if i == 5 then .6 else 0), b[2] * s), b[3] * s / 2
		for k = 0, (if i == 5 then 3 else 2) do
			local out = math.atan2(b[2], b[1]) + (if i == 5 then k * math.pi / 2 else (k - 1) * .75)
			local dir = Vector3.new(math.cos(out), if i == 5 then 1.1 else -.1 + k * .35, math.sin(out)).Unit
			flower(m, CFrame.lookAt(c + dir * (r + .02), c + dir * (r + 1)), 1.1, if (i + k) % 3 == 0 then pink elseif (i + k) % 3 == 1 then ink.white else hex("FFE7A0"))
		end
	end
	-- Soft little thorns between the daisies.
	for i = 1, 4 do
		local b = mounds[i]
		local c, r = Vector3.new(b[1] * s, 1 + 1.5 * s, b[2] * s), b[3] * s / 2
		for k = -1, 1 do
			local out = math.atan2(b[2], b[1]) + k * .6 + .3
			local dir = Vector3.new(math.cos(out), .75 - math.abs(k) * .3, math.sin(out)).Unit
			cone(m, CFrame.lookAt(c + dir * r * .96, c + dir * r * 2) * CFrame.Angles(math.rad(-90), 0, 0), .7 * s, .5 * s, 3, ink.leaf:Lerp(ink.white, .45))
		end
	end
	local roses = if big then {{0, 4.1}, {-1.6, 3.2}, {1.7, 3.3}, {.4, 3}, {-.6, 3.4}} else {{0, 4}, {-1.5, 3.1}, {1.6, 3.2}}
	for i, r in ipairs(roses) do
		local rose = ball(m, at(r[1] * s, 1 + r[2] * s, (if i % 2 == 0 then .8 else -.9) * s), 1 * s, tint:Lerp(ink.rose, .5))
		ball(m, rose.CFrame * CFrame.new(0, .1, -.3 * s), .45 * s, deep(ink.rose))
		table.insert(info.bob, {part = rose, cf = rose.CFrame, amp = .08, speed = 2 + i * .3})
		if i == 1 then info.top = rose end
	end
	if not sitting(m, info, "hedgehog", at(0, .95, -2.75 * s), 2.2 * s) then hedgehog(m, at(0, .95, -2.95 * s), s) end
end

function builders.guard(m, info, big, tint)
	-- A teddy bear knight in a glass helmet, holding a glass shield with a heart.
	block(m, at(0, .6, 0), Vector3.new(3.6, 1.2, 3.6), pastel(tint))
	block(m, at(0, 1.3, 0), Vector3.new(3.9, .2, 3.9), ink.gold)
	local base = at(0, 1.4, 0)
	local s = if big then 1.35 else 1.15
	local figure = sitting(m, info, "bear", base, 3.5 * s)
	if figure then info.top = figure[1]; return end
	local c, r = critter(m, base, "bear", hex("D3E8F6"), {scale = s, scarf = tint})
	ball(m, CFrame.new(c + Vector3.new(0, .68 * r, .05 * r)), Vector3.new(2.12 * r, 1.05 * r, 2.12 * r), hex("E6F7FF"), {Material = Enum.Material.Glass, Transparency = .45})
	block(m, CFrame.new(c + Vector3.new(0, 1.25 * r, .1 * r)), Vector3.new(.14, .45, .8) * s, tint, neon)
	local w = (if big then 2.8 else 2.2) * .75
	local scf = base * CFrame.new(-1.05 * s, .9 * s, -.55 * s) * CFrame.Angles(0, math.rad(25), 0)
	block(m, scf * CFrame.new(0, 0, .06), Vector3.new(w + .25, w * 1.25 + .25, .2), ink.gold)
	local shield = block(m, scf, Vector3.new(w, w * 1.25, .3), tint, {Material = Enum.Material.Glass, Transparency = .15})
	heart(m, scf * CFrame.new(0, .05, -.18), w * .5, ink.white, neon)
	info.top = shield
end

function builders.bell(m, info, big, tint)
	-- A pastel bell tower with a fluffy chick perched on the tip of its roof.
	local h = if big then 7 else 6
	block(m, at(0, .4, 0), Vector3.new(4.4, .8, 4.4), cream)
	block(m, at(0, .8 + h / 2, 0), Vector3.new(3.6, h, 3.6), pastel(tint))
	window(m, at(0, .8 + h * .5, -1.82), .6, 1.1)
	heart(m, at(0, .8 + h * .82, -1.84), .9, tint)
	local top = .8 + h
	block(m, at(0, top + .15, 0), Vector3.new(4.2, .3, 4.2), cream)
	for _, p in ipairs({{-1.7, -1.7}, {1.7, -1.7}, {-1.7, 1.7}, {1.7, 1.7}}) do cyl(m, at(p[1], top + 1.8, p[2]), 3.2, .6, cream) end
	block(m, at(0, top + 3.5, 0), Vector3.new(4.2, .4, 4.2), cream)
	cone(m, at(0, top + 3.7, 0), 3.2, 5.4, 5, tint)
	if not sitting(m, info, "chick", at(0, top + 6.8, 0)) then chick(m, at(0, top + 6.85, 0), 1.3) end
	local bell = cyl(m, at(0, top + 2.2, 0), 1.5, if big then 2.2 else 1.8, ink.gold)
	table.insert(info.bob, {part = bell, cf = bell.CFrame, amp = .22, speed = 3, roll = true})
	block(m, at(0, top + 3.1, 0), Vector3.new(.2, .6, .2), ink.wood)
	info.top = bell
end

function builders.fountain(m, info, big, tint)
	-- A marble fountain with fairy lights, and a frog prince on the rim.
	cyl(m, at(0, .5, 0), 1, 7.2, cream)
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
	if not sitting(m, info, "frog", at(0, 1.05, -2.9), 2.3) then frog(m, at(0, 1.1, -3.3)) end
	info.top = spout
end

function builders.knight(m, info, big, tint)
	-- The bunny knights' hall: a pastel timber house with a carrot sign over the door
	-- and bunny ears on its turret.
	local wall = pastel(tint)
	block(m, at(0, .3, 0), Vector3.new(7.4, .6, 5.8), cream)
	block(m, at(0, 2.2, 0), Vector3.new(6.6, 3.2, 5), wall)
	block(m, at(0, 4.6, 0), Vector3.new(6.8, 1.8, 5.2), ink.plaster)
	for _, x in ipairs({-3.3, -1.1, 1.1, 3.3}) do block(m, at(x, 4.6, -2.62), Vector3.new(.25, 1.8, .1), ink.wood) end
	block(m, at(0, 5.45, -2.62), Vector3.new(6.8, .22, .1), ink.wood)
	block(m, at(0, 3.75, -2.62), Vector3.new(6.8, .22, .1), ink.wood)
	for _, x in ipairs({-2.2, 2.2}) do window(m, at(x, 4.6, -2.68), .55, .8) end
	gable(m, 5.5, 7.4, 5.8, 2.4, tint)
	block(m, at(0, 1.6, -2.55), Vector3.new(1.8, 2.6, .2), ink.dark)
	ball(m, at(0, 2.9, -2.55), Vector3.new(1.8, 1.8, .2), ink.dark)
	block(m, at(0, 1.6, -2.6), Vector3.new(1.5, 2.5, .15), ink.wood)
	heart(m, at(0, 2.2, -2.7), .6, pink)
	carrot(m, at(0, 5, -2.85), .85)
	for _, x in ipairs({-2.4, 2.4}) do
		local cloth = banner(m, at(x, 2.4, -2.62), 1, 2, tint)
		table.insert(info.bob, {part = cloth, cf = cloth.CFrame, amp = .04, speed = 2.6, roll = true})
	end
	cyl(m, at(3.2, 4, 2.2), 8, 2.2, wall)
	roof(m, at(3.2, 8, 2.2), 2.8, 2.6, tint)
	for side = -1, 1, 2 do
		local cf = at(3.2 + side * .5, 9.6, 2.2) * CFrame.Angles(0, 0, math.rad(-side * 12))
		ball(m, cf, Vector3.new(.5, 1.6, .35), ink.white)
		ball(m, cf * CFrame.new(0, 0, -.12), Vector3.new(.28, 1.2, .16), pink)
	end
	cyl(m, at(3.2, 12, 2.2), 2.4, .15, ink.gold)
	local flag = block(m, at(3.2, 12.7, 1.4), Vector3.new(.1, .9, 1.5), tint, fabric)
	table.insert(info.bob, {part = flag, cf = flag.CFrame, amp = .12, speed = 3, roll = true})
	if big then
		for _, x in ipairs({-3.3, 3.3}) do cyl(m, at(x, 7.3, -2.9), .5, .5, ink.gold) end
		block(m, at(0, 6.4, -2.65), Vector3.new(1.6, .4, .1), ink.gold)
	end
	info.top = flag
end

function builders.stables(m, info, big, tint)
	-- Unicorn stables: two unicorns look out over their stall doors, under a rainbow.
	block(m, at(0, .3, .4), Vector3.new(7.2, .6, 4.6), cream)
	block(m, at(0, 2.2, .6), Vector3.new(6.6, 3.2, 4), pastel(tint))
	for _, x in ipairs({-3.2, -1.1, 1.1, 3.2}) do block(m, at(x, 2.2, -1.45), Vector3.new(.3, 3.2, .2), cream) end
	gable(m, 3.8, 7.4, 5, 2, tint)
	for _, x in ipairs({-2.1, 0, 2.1}) do
		block(m, at(x, 2.6, -1.42), Vector3.new(1.6, 2, .1), ink.dark)
		block(m, at(x, 1.3, -1.5), Vector3.new(1.6, 1.4, .2), ink.wood)
		heart(m, at(x, 1.35, -1.62), .5, pink)
	end
	if not sitting(m, info, "unicorn", at(0, .1, -.55), 4) then
		unicornHead(m, Vector3.new(0, 2.95, -1.85), hex("FFF8FC"), 1, if big then hex("FFFFFF") else nil)
	end
	if not sitting(m, info, "unicorn", at(2.1, .1, -.55), 3.8) then
		unicornHead(m, Vector3.new(2.1, 2.95, -1.85), hex("EEDFFF"), 1, nil)
	end
	block(m, at(-3.4, .9, -2.2), Vector3.new(1.4, .9, .9), ink.hay)
	for _, x in ipairs({-3.6, 3.6}) do
		block(m, at(x, 1, -2.6), Vector3.new(.25, 1.4, .25), cream)
	end
	block(m, at(0, 1.4, -2.6), Vector3.new(7.4, .18, .14), cream)
	rainbow(m, at(0, 5.85, 0), 1.7)
	info.top = ball(m, at(0, 7.9, 0), .55, ink.gold, neon)
	local cloth = banner(m, at(-2.1, 4.4, -1.62), .9, 1.2, tint)
	table.insert(info.bob, {part = cloth, cf = cloth.CFrame, amp = .05, speed = 2.6, roll = true})
end

-- A chibi griffin (eagle front, lion back) built around cf, facing -Z, about 3 studs
-- long. Returns its parts (so it can fly as one piece) and its head.
local function griffinParts(m, cf, tint, path)
	local fur, feather = hex("ECC896"), hex("FFF8EE")
	local head
	local list = track(m, cf, function()
		local figure = plush(m, "griffin", cf * CFrame.new(0, -1.1, 0))
		if figure then
			head = figure[1]
			if path == "b" then
				-- Royal Griffins: a little gold crown.
				cyl(m, cf * CFrame.new(0, 1.5, -.1), .3, .8, ink.gold)
				for k = 0, 4 do
					local a = k * math.pi * 2 / 5
					ball(m, cf * CFrame.new(math.cos(a) * .35, 1.75, -.1 + math.sin(a) * .35), .18, ink.gold)
				end
			elseif path == "a" then
				for k = -1, 1 do ball(m, cf * CFrame.new(k * .26, 1.6, 0) * CFrame.Angles(0, 0, math.rad(-k * 25)), Vector3.new(.24, .7, .24), hex("8FD8FF")) end
			end
			return
		end
		ball(m, cf * CFrame.new(0, 0, .35), Vector3.new(1.25, 1.1, 1.9), fur)
		local c, r = (cf * CFrame.new(0, .55, -.65)).Position, .68
		head = ball(m, CFrame.new(c), 2 * r, feather)
		face(m, c, r, {eye = .6, spread = .38, eyeY = .12, mouth = "none"})
		ball(m, onHead(c, r, 0, -.18, 1), Vector3.new(.32, .24, .34), ink.gold)
		for side = -1, 1, 2 do
			ball(m, cf * CFrame.new(side * 1.2, .4, .15) * CFrame.Angles(0, 0, math.rad(side * -15)), Vector3.new(1.9, .2, 1.2), feather:Lerp(tint, .3))
			ball(m, cf * CFrame.new(side * 2, .2, .3) * CFrame.Angles(0, 0, math.rad(side * -28)), Vector3.new(1, .18, .9), if path == "a" then hex("8FD8FF") else tint, if path == "a" then neon else nil)
			ball(m, cf * CFrame.new(side * .35, -.55, -.35), Vector3.new(.3, .35, .35), ink.gold)
			ball(m, cf * CFrame.new(side * .35, -.5, 1), Vector3.new(.35, .4, .4), fur)
		end
		ball(m, cf * CFrame.new(0, .25, 1.45) * CFrame.Angles(math.rad(30), 0, 0), Vector3.new(.2, .2, .8), fur)
		ball(m, cf * CFrame.new(0, .5, 1.8), .45, hex("C29A6A"))
		if path == "b" then
			-- Royal Griffins: a little gold crown and a chest plate.
			cyl(m, CFrame.new(c + Vector3.new(0, .7, .05)), .3, .6, ink.gold)
			for k = 0, 4 do
				local a = k * math.pi * 2 / 5
				ball(m, CFrame.new(c + Vector3.new(math.cos(a) * .26, .9, .05 + math.sin(a) * .26)), .14, ink.gold)
			end
			ball(m, cf * CFrame.new(0, -.05, -.4), Vector3.new(1, .8, .3), ink.gold, {Material = Enum.Material.Metal})
		else
			for k = -1, 1 do ball(m, CFrame.new(c + Vector3.new(k * .18, .7, .1)) * CFrame.Angles(0, 0, math.rad(-k * 25)), Vector3.new(.18, .5, .18), tint) end
		end
	end)
	return list, head
end

function builders.griffin(m, info, big, tint, tier, path)
	local rock = hex("C6BBD2")
	cyl(m, at(0, 1.5, 0), 3, 5.4, rock, slate)
	cyl(m, at(.4, 4, .2), 2.8, 4.2, rock, slate)
	cyl(m, at(-.2, 6.1, 0), 1.8, 3.4, rock, slate)
	for _, p in ipairs({{2.4, 1.2, -1, 1.6}, {-2.3, 2.2, 1.1, 1.4}, {1.5, 4.6, 1.6, 1.2}}) do ball(m, at(p[1], p[2], p[3]), p[4], rock, slate) end
	for _, p in ipairs({{-1.9, 3.3, -1.4}, {2, 5.3, -.6}, {-1.3, 6.4, -1.2}}) do flower(m, at(p[1], p[2], p[3]), 1.2, pink) end
	cyl(m, at(-.2, 7.2, 0), .6, 3.8, ink.wood, {Material = Enum.Material.Wood})
	for i = 0, 7 do
		local a = i * math.pi / 4
		spike(m, Vector3.new(math.cos(a) * 1.7 - .2, 7.3, math.sin(a) * 1.7), Vector3.new(-math.sin(a), .2, math.cos(a)).Unit, 1.6, .15, ink.wood)
	end
	local _, head = griffinParts(m, at(-.2, 8.3, 0), tint, path)
	info.top = head
	for i = 1, (if big then 2 else 1) do
		local list = griffinParts(m, at(4, 11, 0), tint, path)
		table.insert(info.orbit, {group = list, center = Vector3.new(0, 11 + i, 0), r = 4.5, speed = 1.1, phase = i * math.pi})
	end
	banner(m, at(0, 3, -2.75), 1.2, 1.6, tint)
end

-- Sleepy eyes: two closed, smiling arcs on a round head facing -Z.
local function sleepyEyes(m, c, r, spread, y, color, inset)
	for side = -1, 1, 2 do
		local cf = onHead(c, r, side * (spread or .34), y or .05, inset or 1.01)
		for k = -1, 1, 2 do
			block(m, cf * CFrame.new(k * r * .1, -math.abs(k) * r * .025, 0) * CFrame.Angles(0, 0, math.rad(k * 24)), Vector3.new(r * .22, r * .07, r * .06), color or pupil)
		end
	end
end
-- A chibi sloth's head at c (radius r), facing -Z: a pale face mask with dark stripes
-- running down from the eyes (a sloth's "smile mask"), sleepy cream eyes on the stripes,
-- rosy cheeks, a button nose and a happy smile.
local function slothHead(m, c, r, coat)
	ball(m, CFrame.new(c), 2 * r, coat)
	-- The face plate sits on the front of the head (its rim stays in front of the head's
	-- curve), and the stripes, eyes, nose and mouth sit on the plate.
	ball(m, onHead(c, r, 0, -.08, .96), Vector3.new(1.56 * r, 1.24 * r, .3 * r), cream)
	for side = -1, 1, 2 do
		ball(m, onHead(c, r, side * .3, -.02, 1.15) * CFrame.Angles(0, 0, math.rad(side * -28)), Vector3.new(.66 * r, .34 * r, .08 * r), hex("4E3A2E"))
		ball(m, onHead(c, r, side * .6, -.34, 1.16), Vector3.new(.28 * r, .16 * r, .06 * r), blush)
	end
	sleepyEyes(m, c, r, .3, 0, cream, 1.2)
	ball(m, onHead(c, r, 0, -.18, 1.16), Vector3.new(.24 * r, .17 * r, .1 * r), pupil)
	local mc = onHead(c, r, 0, -.4, 1.2)
	for side = -1, 1, 2 do
		block(m, mc * CFrame.new(side * r * .08, 0, 0) * CFrame.Angles(0, 0, math.rad(side * 25)), Vector3.new(r * .18, r * .045, r * .05), mouthColor)
	end
end

-- A copy of a pet's plush mesh (once the server has loaded it), height studs tall, its
-- parts moved into m with its bottom centre at cf; nil until then. Each part gently
-- breathes (info.bob).
local function plushPet(m, info, id, cf, height)
	local meshes = RS:FindFirstChild("PetMeshes")
	local mesh = meshes and meshes:FindFirstChild(id)
	if not mesh then return nil end
	local copy = mesh:Clone()
	copy:ScaleTo(copy:GetScale() * height / copy:GetExtentsSize().Y)
	copy:PivotTo(cf)
	for _, d in ipairs(copy:GetChildren()) do
		if d:IsA("BasePart") then
			d.Parent = m
			table.insert(info.bob, {part = d, cf = d.CFrame, amp = .08, speed = 1.3})
		end
	end
	copy:Destroy()
	return true
end

function builders.sloth(m, info, big, tint, tier, path)
	-- A flowering tree with a sleepy sloth on its branch, humming a lullaby: Snooze's plush
	-- napping on her cloud once it has loaded, else a sloth hanging by her arms. Tier 2: a
	-- bigger sloth (and on the stand-in, a nightcap). Dream Weaver: dream stars and a
	-- crescent moon. Hammock Sloth: she naps in a striped hammock instead.
	local coat = hex("8E7A6B")
	cyl(m, at(0, .45, 0), .9, 7, cream)
	cyl(m, at(0, .95, 0), .15, 7.2, ink.gold)
	for i = 0, 5 do flower(m, at(math.cos(i) * 2.9, 1.08, math.sin(i) * 2.9) * CFrame.Angles(math.rad(-90), 0, 0), .9, if i % 2 == 0 then pink else hex("FFE7A0")) end
	local trunk = Vector3.new(2, 1, 1.4)
	cyl(m, CFrame.new(trunk + Vector3.new(0, 3.4, 0)), 6.8, 1.2, ink.wood)
	for _, b in ipairs({{0, 7.4, 0, 3.6}, {-1.3, 6.7, -.4, 2.6}, {1.2, 6.9, .4, 2.6}, {0, 8.4, .2, 2.4}}) do
		ball(m, CFrame.new(trunk + Vector3.new(b[1], b[2], b[3])), b[4], if b[4] > 3 then ink.leaf else ink.leafDark)
	end
	for _, p in ipairs({{-1.2, 7.6, -1.2}, {1.1, 7.9, -1}, {.2, 8.9, -.8}, {-.4, 6.6, -1.6}}) do
		ball(m, CFrame.new(trunk + Vector3.new(p[1], p[2], p[3])), .55, pink)
	end
	local s = if big then 1.15 else 1
	local headC, plush
	if path == "b" then
		-- The hammock, slung from the trunk to a little post, and her in it.
		local post = Vector3.new(-2.6, 1, -.6)
		cyl(m, CFrame.new(post + Vector3.new(0, 2, 0)), 4, .45, ink.wood)
		local a, b = trunk + Vector3.new(0, 3.4, 0), post + Vector3.new(0, 3.4, 0)
		local mid = (a + b) / 2 - Vector3.new(0, 1.1, 0)
		local look = CFrame.lookAt(mid, b)
		for k = -1, 1 do
			ball(m, look * CFrame.new(k * .5, 0, k * .2), Vector3.new(.9, .35, 3.4), if k == 0 then hex("FFF4EA") else tint:Lerp(pink, .3))
		end
		spike(m, a, ((mid + Vector3.new(0, .3, 0)) - a).Unit, ((mid - a).Magnitude), .1, hex("FFF4EA"))
		spike(m, b, ((mid + Vector3.new(0, .3, 0)) - b).Unit, ((mid - b).Magnitude), .1, hex("FFF4EA"))
		plush = plushPet(m, info, "sloth", CFrame.new(mid), 2.6 * s)
		headC = mid + Vector3.new(0, 2.1 * s, 0)
	end
	if path == "b" and not plush then
		local post = Vector3.new(-2.6, 1, -.6)
		local a, b = trunk + Vector3.new(0, 3.4, 0), post + Vector3.new(0, 3.4, 0)
		local mid = (a + b) / 2 - Vector3.new(0, 1.1, 0)
		ball(m, CFrame.new(mid + Vector3.new(0, .55, 0)), Vector3.new(1.5, 1.1, 2) * s, coat)
		headC = mid + Vector3.new(0, 1.2 * s, -.9 * s)
		slothHead(m, headC, .72 * s, coat)
		for side = -1, 1, 2 do
			ball(m, CFrame.new(mid + Vector3.new(side * .75, .7, -.4)) * CFrame.Angles(math.rad(60), 0, 0), Vector3.new(.35, .9, .35) * s, coat)
		end
	end
	if path ~= "b" then
		-- The branch, and her napping on it.
		local branchFrom = trunk + Vector3.new(0, 5.6, 0)
		local dir = Vector3.new(-1, .06, -.3).Unit
		spike(m, branchFrom, dir, 3.6, .55, ink.wood)
		local seat = branchFrom + dir * 3.3 - Vector3.new(0, .8, 0)
		plush = plushPet(m, info, "sloth", CFrame.new(seat), 3 * s)
		headC = seat + Vector3.new(0, 2.4 * s, 0)
	end
	if path ~= "b" and not plush then
		-- Hanging from the branch by both arms.
		local branchFrom = trunk + Vector3.new(0, 5.6, 0)
		local dir = Vector3.new(-1, .06, -.3).Unit
		local grip = branchFrom + dir * 2.6
		local body = grip + Vector3.new(0, -2.1 * s, 0)
		ball(m, CFrame.new(body), Vector3.new(1.6, 2, 1.4) * s, coat)
		ball(m, CFrame.new(body + Vector3.new(0, -.1, -.5 * s)), Vector3.new(1, 1.3, .6) * s, coat:Lerp(cream, .45))
		for side = -1, 1, 2 do
			spike(m, body + Vector3.new(side * .55 * s, .7 * s, 0), ((grip + Vector3.new(side * .35, 0, 0)) - (body + Vector3.new(side * .55 * s, .7 * s, 0))).Unit, 1.7 * s, .38 * s, coat)
			for k = -1, 1 do ball(m, CFrame.new(grip + Vector3.new(side * .35 + k * .1, .15, -.12)), .14, cream) end
			ball(m, CFrame.new(body + Vector3.new(side * .5 * s, -1 * s, -.1)), Vector3.new(.45, .7, .45) * s, coat)
		end
		headC = body + Vector3.new(0, .3 * s, -1 * s)
		slothHead(m, headC, .72 * s, coat)
	end
	if tier and tier >= 2 and not plush then
		-- A nightcap with a pom-pom.
		local capBase = CFrame.new(headC + Vector3.new(0, .55 * s, .1)) * CFrame.Angles(0, 0, math.rad(-20))
		cone(m, capBase, 1.2 * s, 1.35 * s, 4, tint:Lerp(hex("A7C7FF"), .5))
		ball(m, capBase * CFrame.new(0, 1.25 * s, 0), .4 * s, ink.white)
	end
	-- Zz bubbles drifting up from her.
	for i = 1, 3 do
		local z = ball(m, CFrame.new(headC + Vector3.new(.6 + i * .35, .6 + i * .55, -.2)), .22 + i * .1, hex("D9CCFF"), {Material = Enum.Material.Neon, Transparency = .2})
		table.insert(info.bob, {part = z, cf = z.CFrame, amp = .25, speed = 1.6, phase = i})
	end
	if path == "a" then
		for i = 1, (if big then 3 else 2) do
			local star = ball(m, at(2.2, 6, 0), .45, hex("C9B8FF"), neon)
			table.insert(info.orbit, {part = star, center = Vector3.new(0, 6.2, 0), r = 2.8, speed = .8, phase = i * 2.1})
		end
		local moonC = trunk + Vector3.new(0, 9.6, 0)
		ball(m, CFrame.new(moonC), Vector3.new(1.3, 1.3, .35), hex("FFF1B8"), neon)
		ball(m, CFrame.new(moonC + Vector3.new(.38, .2, -.05)), Vector3.new(1.05, 1.05, .45), ink.leaf)
	end
	info.top = ball(m, CFrame.new(trunk + Vector3.new(0, 9, 0)), .4, hex("FFD9EC"), {Transparency = .2})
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

-- Draws the foe as its plush figure, centred on the origin and `scale` times its usual
-- size; false while it has not loaded. The whole figure hops, with a little squash and
-- stretch (info.squash).
local function plushFoe(m, info, id, scale, look)
	info.tint = {}
	local h = C.plush[id].height * (scale or 1)
	local parts = plush(m, id, at(0, -h / 2, 0), h, info.tint)
	if not parts then info.tint = nil; return false end
	info.body, info.ground, info.top = parts[1], h / 2, h / 2 - .2
	if #parts == 1 then info.squash = {mesh = info.tint[1], scale = info.tint[1].Scale} end
	if look then for _, p in ipairs(parts) do for k, v in pairs(look) do p[k] = v end end end
	return parts
end

local enemyBuilders = {}
function enemyBuilders.foot(m, info, base)
	-- Thistle Foe: a round lavender thistle puff in a cup of leaves, with a fluffy tuft.
	if plushFoe(m, info, "foot") then return end
	info.body = ball(m, CFrame.identity, Vector3.new(2.8, 2.6, 2.6), base)
	for i = 0, 5 do
		local a = i * math.pi / 3
		ball(m, CFrame.Angles(0, a, 0) * CFrame.new(0, -.75, -1.05) * CFrame.Angles(math.rad(30), 0, 0), Vector3.new(1.1, .3, 1.3), ink.leaf:Lerp(ink.white, .15))
	end
	tuft(m, Vector3.new(0, 1.05, 0), 6, .7, base:Lerp(ink.white, .5))
	flower(m, at(.62, .95, -.85) * CFrame.Angles(0, math.rad(-25), math.rad(15)), 1.3, hex("FF9FC6"))
	face(m, Vector3.zero, 1.3, {mouth = "smile"})
	for side = -1, 1, 2 do
		ball(m, at(side * 1.45, -.15, -.15) * CFrame.Angles(0, 0, math.rad(side * 35)), Vector3.new(.45, .8, .5), ink.leafDark:Lerp(ink.white, .2))
	end
	legs(m, info, .55, -1.1, .6, .42, ink.leafDark:Lerp(ink.white, .2), nil, 10)
	info.ground, info.top = 1.8, 2.4
end
local function runnerTrail(info, base)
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
end
function enemyBuilders.runner(m, info, base)
	-- Briar Runner: a speedy little imp with a big head, nubby horns, leaf ears and a curly
	-- tail.
	info.lean = 12
	if plushFoe(m, info, "runner") then runnerTrail(info, base); return end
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
	runnerTrail(info, base)
	info.ground, info.top = 1.6, 2.6
end
function enemyBuilders.armor(m, info, base)
	-- Mirror Knight: a chibi knight in rounded armour, peeking through the visor with
	-- glowing eyes, behind a glass shield with a heart.
	if plushFoe(m, info, "armor") then return end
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
local function shadeWisps(info, pale)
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
end
function enemyBuilders.shade(m, info, base)
	-- Mirror Shade: a soft, see-through little ghost with a wavy tail, tiny arms and a
	-- surprised face.
	local soft = {Material = Enum.Material.SmoothPlastic, Transparency = .3}
	local pale = base:Lerp(ink.white, .45)
	info.lift = .8
	if plushFoe(m, info, "shade", 1, {Transparency = .15}) then shadeWisps(info, pale); return end
	info.body = ball(m, CFrame.identity, Vector3.new(2.5, 2.6, 2.4), pale, soft)
	ball(m, at(0, -.3, .3), .7, base:Lerp(ink.white, .2), {Material = Enum.Material.Neon, Transparency = .7})
	for i = 1, 3 do
		ball(m, at(math.sin(i * 1.7) * .25, -1 - i * .4, .25 + i * .3), Vector3.one * (1.9 - i * .45), pale, soft)
	end
	for side = -1, 1, 2 do
		ball(m, at(side * 1.35, -.2, -.2) * CFrame.Angles(0, 0, math.rad(side * 30)), Vector3.new(.45, .8, .45), pale, soft)
	end
	face(m, Vector3.zero, 1.25, {mouth = "o", eye = .55})
	shadeWisps(info, pale)
	info.ground, info.top = 1.6, 2.2
end
local function witch(m, info, base, scale, ghost)
	-- Mirror Witch: a tall robe, a ruffled collar, a cape and a crooked hat with a star,
	-- with a mirror that circles her. Her Echo is a smaller see-through copy.
	local s = scale
	if plushFoe(m, info, "witch", s, if ghost then {Transparency = .35} else nil) then
		local shard = cyl(m, at(3.6 * s, 0, 0) * CFrame.Angles(math.rad(90), 0, 0), .3, 1.5 * s, base, {Material = Enum.Material.Neon})
		table.insert(info.orbit, {part = shard, center = Vector3.new(0, -.5 * s, 0), r = 4.4 * s, speed = 1.6, face = true})
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = base, 18 * s, 1.4
		light.Parent = shard
		info.lift = 1.2 * s
		return
	end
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
	info.lift = 4
	if plushFoe(m, info, "moth") then
		local second = plush(m, "moth", at(1.9, -.4, 1.6), 1.9, info.tint)
		for _, p in ipairs(m:GetChildren()) do
			local x = p.Position.X - (if table.find(second, p) then 1.9 else 0)
			if math.abs(x) > .4 then
				-- Wings flap from the edge that joins the body.
				local side = if x > 0 then 1 else -1
				table.insert(info.bob, {part = p, cf = p.CFrame, amp = .65 * side, speed = 14, hinge = CFrame.new(-side * p.Size.X / 2, 0, 0)})
			end
		end
		return
	end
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
	info.ground, info.top = 1, 1.8
end
function enemyBuilders.ogre(m, info, base)
	-- Thorn Ogre: a big, round, gentle lug with tiny horns, a flower crown, leafy shoulder
	-- pads and a giant swirly lollipop.
	if plushFoe(m, info, "ogre") then return end
	info.body = ball(m, CFrame.identity, Vector3.new(5, 4.4, 4), base)
	ball(m, at(0, -.5, -1.3), Vector3.new(3.2, 2.8, 1.6), base:Lerp(ink.white, .35))
	local headC = Vector3.new(0, 2.7, -.5)
	ball(m, CFrame.new(headC), 3, base:Lerp(ink.white, .1))
	face(m, headC, 1.5, {mouth = "grin", eye = .5})
	for k = 0, 9 do
		local a = k * math.pi * 2 / 10
		ball(m, CFrame.new(headC + Vector3.new(math.cos(a) * 1.05, 1.05, math.sin(a) * 1.05)), .5, if k % 2 == 0 then hex("FF9FC6") else hex("FFF0A0"))
	end
	for side = -1, 1, 2 do
		ball(m, CFrame.new(headC + Vector3.new(side * 1.45, .3, .2)), Vector3.new(.4, .9, .7), base:Lerp(ink.rose, .25))
		spike(m, headC + Vector3.new(side * .55, 1.25, 0), Vector3.new(side * .3, 1, 0).Unit, .45, .36, ink.wood:Lerp(ink.white, .3))
		ball(m, CFrame.new(headC + Vector3.new(side * .7, 1.75, 0)), .42, ink.wood:Lerp(ink.white, .3))
		ball(m, at(side * 2.3, 1.4, 0), Vector3.new(1.9, 1.1, 1.9), ink.leaf:Lerp(ink.white, .15), {Material = Enum.Material.Grass})
		ball(m, at(side * 2.6, -.2, -.2), Vector3.new(1.1, 2.4, 1.1), base)
	end
	block(m, at(0, -1.7, -.5), Vector3.new(3, 1.1, 3), hex("B98A64"), {Material = Enum.Material.SmoothPlastic})
	cyl(m, at(2.9, -.4, -1.4) * CFrame.Angles(math.rad(-30), 0, 0), 3.4, .35, ink.white)
	local pop = at(2.9, 1.5, -2.45) * CFrame.Angles(math.rad(90), 0, 0)
	for k, d in ipairs({2.2, 1.6, 1.05, .5}) do
		cyl(m, pop, .45 + k * .04, d, if k % 2 == 1 then hex("FF8FB8") else ink.white)
	end
	legs(m, info, 1.1, -1.9, 1.1, 1, base:Lerp(ink.dark, .15), nil, 5)
	info.ground, info.top = 3.35, 4.8
end
function enemyBuilders.healer(m, info, base)
	-- Mirror Healer: a little cleric in a soft hood, with a halo and a glowing heart staff.
	if plushFoe(m, info, "healer") then
		info.lift = .4
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = base, 10, 1
		light.Parent = info.body
		return
	end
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
-- Gumdrops: wobbly, sugar-dusted jelly drops with big eyes, a bow and little feet. The
-- Mama carries a baby on her head and pops into three Gumdrop Babies.
local function gumdrop(m, info, base, s, mama)
	if plushFoe(m, info, if mama then "gumdrop" else "gumbaby") then
		if mama then
			local top = info.ground
			for _, p in ipairs(plush(m, "gumbaby", at(-.25, top - .2, .1), 1.4, info.tint) or {}) do
				table.insert(info.bob, {part = p, cf = p.CFrame, amp = .14, speed = 6})
			end
			info.top += 1
		end
		return
	end
	local jelly = {Material = Enum.Material.SmoothPlastic, Reflectance = .12}
	info.body = ball(m, CFrame.identity, Vector3.new(2.8, 2.4, 2.8) * s, base, jelly)
	ball(m, at(0, .85 * s, 0), Vector3.new(1.9, 1.5, 1.9) * s, base:Lerp(ink.white, .12), jelly)
	ball(m, at(-.45 * s, .75 * s, -.85 * s), Vector3.new(.55, .35, .2) * s, ink.white, {Material = Enum.Material.Neon, Transparency = .35})
	for i = 0, 13 do
		local a, h = i * 2.39996, ((i * 37) % 10) / 10
		local dir = Vector3.new(math.cos(a), .2 + h * .9, math.sin(a)).Unit
		ball(m, CFrame.new(dir * Vector3.new(1.35, 1.15, 1.35) * s), .16 * s, if i % 3 == 0 then hex("FFF6B0") else ink.white, neon)
	end
	face(m, Vector3.new(0, .05 * s, 0), 1.25 * s, {mouth = if mama then "smile" else "o", lashes = mama})
	local bowC = at(.75 * s, 1.15 * s, -.2 * s)
	for side = -1, 1, 2 do
		ball(m, bowC * CFrame.new(side * .3 * s, 0, 0) * CFrame.Angles(0, 0, math.rad(side * 25)), Vector3.new(.55, .38, .2) * s, if mama then hex("FFF1A8") else hex("A8E6FF"))
	end
	ball(m, bowC, .2 * s, ink.white)
	for side = -1, 1, 2 do
		local foot = ball(m, at(side * .6 * s, -1.05 * s, -.2 * s), Vector3.new(.6, .35, .75) * s, base:Lerp(ink.dark, .12), jelly)
		table.insert(info.bob, {part = foot, cf = foot.CFrame, amp = .25, speed = (if mama then 7 else 12), phase = if side > 0 then 0 else math.pi})
	end
	if mama then
		-- A baby riding on top.
		local babyC = Vector3.new(-.2, 1.9 * s, .2)
		local baby = ball(m, CFrame.new(babyC), Vector3.new(1, .85, 1), hex("FFC9E2"), jelly)
		face(m, babyC + Vector3.new(0, 0, 0), .46, {mouth = "o", eye = .6})
		table.insert(info.bob, {part = baby, cf = baby.CFrame, amp = .12, speed = 6})
	end
	info.ground, info.top = 1.25 * s, (if mama then 2.9 else 1.6) * s
end
function enemyBuilders.gumdrop(m, info, base) gumdrop(m, info, base, 1, true) end
function enemyBuilders.gumbaby(m, info, base) gumdrop(m, info, base, .55, false) end
function enemyBuilders.hidden(m, info, base)
	-- A disguised foe: a misty bubble with faint eyes peeking out.
	info.body = ball(m, CFrame.identity, 3, base, {Material = Enum.Material.Glass, Transparency = .55})
	ball(m, CFrame.identity, 1.4, base:Lerp(ink.white, .3), {Material = Enum.Material.Neon, Transparency = .75})
	face(m, Vector3.zero, 1.5, {hidden = true, mouth = "o"})
	info.ground, info.top = 1.7, 2.6
end

-- Colours a foe for its status (`tint`, mixed in by `amount`) or white for a hit flash.
local plain = Vector3.one
function Models.tintFoe(info, flash, tint, amount)
	if not info.tint then
		info.body.Color = if flash then ink.white elseif tint then info.base:Lerp(tint, amount) else info.base
		return
	end
	local v = if flash then plain * 1.9 elseif tint then plain:Lerp(Vector3.new(tint.R, tint.G, tint.B) * 1.25, amount) else plain
	if info.tinted == v then return end
	info.tinted = v
	for _, mesh in ipairs(info.tint) do mesh.VertexColor = v end
end

-- Returns model, info. info.body carries the health bar; ground/lift/top place it.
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
-- Troops are bunny knights. They change with their hall's upgrades: tier 2 adds gold trim
-- and a cape; at tier 3 the path shows (Paladins in white and gold with a halo, Lancers in
-- blued steel with a lance). Cavalry ride chibi unicorns with rainbow manes: Winged
-- Unicorns grow wings, and Rainbow Lancers leave a trail of rainbow sparkles.

-- Bright armour (Paladins, Knights Errant) is enamelled, since metal renders white as grey.
local function armorLook(c)
	return {Material = if c.R + c.G + c.B > 2.7 then Enum.Material.SmoothPlastic else Enum.Material.Metal}
end

-- A bunny knight's upper body on top of the point cf: a round armoured tummy with a heart
-- tabard, a helmet cap with the ears poking through, and a plume. Returns the torso.
local function bunnyTop(m, cf, tint, armor, tier, path)
	local mat = armorLook(armor)
	local torso = ball(m, cf * CFrame.new(0, .62, 0), Vector3.new(1.4, 1.3, 1.1), armor, mat)
	block(m, cf * CFrame.new(0, .55, -.5), Vector3.new(.85, .9, .1), tint)
	heart(m, cf * CFrame.new(0, .62, -.57), .45, if tier >= 2 then ink.gold else ink.white)
	cyl(m, cf * CFrame.new(0, .12, 0), .2, 1.3, if tier >= 2 then ink.gold else ink.wood)
	for side = -1, 1, 2 do ball(m, cf * CFrame.new(side * .72, 1.05, 0), .55, if tier >= 2 then ink.gold else armor, mat) end
	local c, r = (cf * CFrame.new(0, 1.85, 0)).Position, .72
	local fur = if path == "a" then hex("FFFDF8") else hex("F3E9EC")
	ball(m, CFrame.new(c), 2 * r, fur)
	for side = -1, 1, 2 do bunnyEar(m, c, r, side, fur, 14) end
	ball(m, CFrame.new(c + Vector3.new(0, .68 * r, .05 * r)), Vector3.new(2.12 * r, r, 2.12 * r), armor, mat)
	face(m, c, r, {nose = pink, mouth = "smile"})
	local plume = if path == "b" then 1.3 else .9
	ball(m, CFrame.new(c + Vector3.new(0, r, .7 * r)) * CFrame.Angles(math.rad(-30), 0, 0), Vector3.new(.28, .55 * plume, plume), if path == "a" then ink.gold else tint)
	if tier >= 2 then
		block(m, cf * CFrame.new(0, .3, .58) * CFrame.Angles(math.rad(8), 0, 0), Vector3.new(1.2, 1.7, .1), deep(tint), fabric)
	end
	if path == "a" then
		local halo = cyl(m, CFrame.new(c + Vector3.new(0, 2.3 * r, 0)), .1, 1.3, ink.gold, neon)
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness = ink.gold, 6, .6
		glow.Parent = halo
	end
	return torso
end

-- A troop's plush figure: Paladins and Winged Unicorns glow warm white, Lancers a cool blue.
local function troopPlush(m, id, cf, height, path)
	local tint = {}
	local parts = plush(m, id, cf, height, tint)
	local look = if path == "a" then Vector3.new(1.2, 1.14, 1) elseif path == "b" then Vector3.new(.86, .93, 1.2) else Vector3.one
	for _, mesh in ipairs(tint) do mesh.VertexColor = look end
	return parts
end

-- The bunny knight's plush figure standing on cf; from tier 2 her helmet gets a gold band
-- with a glowing star.
local function plushKnight(m, cf, height, tier, path)
	local parts = troopPlush(m, "knight", cf, height, path)
	if parts and tier >= 2 then
		local k = height / 4.4
		cyl(m, cf * CFrame.new(0, 2.42 * k, 0), .2 * k, 1.98 * k, ink.gold)
		ball(m, cf * CFrame.new(0, 2.6 * k, -.98 * k), Vector3.new(.44, .44, .22) * k, hex("FFE9A8"), neon)
	end
	return parts
end

-- A bunny knight (about 4.5 studs to the ear tips) standing on the ground at the origin,
-- facing -Z, with a heart shield and a raised sword (or a lance, for Lancers). Returns
-- the model, the part its health bar hangs on, and how far above that part the bar sits.
function Models.knightUnit(tint, tier, path)
	tier = tier or 1
	local m = Instance.new("Model")
	m.Name = "BunnyKnight"
	local figure = plushKnight(m, CFrame.identity, 4.4, tier, path)
	if figure then
		if path == "a" then
			local halo = cyl(m, at(0, 4.75, .1), .1, 1.5, ink.gold, neon)
			local glow = Instance.new("PointLight")
			glow.Color, glow.Range, glow.Brightness = ink.gold, 6, .6
			glow.Parent = halo
		elseif path == "b" then
			cyl(m, at(1.35, 1.9, -1.4) * CFrame.Angles(math.rad(-75), 0, 0), 4.2, .2, ink.white)
			cone(m, at(1.35, 2.45, -3.45) * CFrame.Angles(math.rad(-75), 0, 0), .9, .36, 4, ink.gold)
			block(m, at(1.35, 2.35, -2.6), Vector3.new(.06, .45, .8), tint, fabric)
		end
		for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.CanQuery = false end end
		m.WorldPivot = CFrame.identity
		return m, figure[1], 2.2
	end
	local armor = if path == "a" then hex("F2EEF8") elseif path == "b" then hex("8A9BC8") else ink.steel
	for side = -1, 1, 2 do
		ball(m, at(side * .34, .55, 0), Vector3.new(.55, .9, .6), armor:Lerp(ink.dark, if path == "a" then .05 else .2), armorLook(armor))
		ball(m, at(side * .34, .16, -.12), Vector3.new(.6, .32, .8), deep(tint))
	end
	local torso = bunnyTop(m, at(0, .95, 0), tint, armor, tier, path)
	-- Heart shield on the left arm.
	local scf = at(-.95, 1.45, -.4) * CFrame.Angles(0, math.rad(20), 0)
	block(m, scf * CFrame.new(0, 0, .05), Vector3.new(1.05, 1.25, .18), ink.gold)
	block(m, scf, Vector3.new(.9, 1.1, .2), if path == "a" then ink.white else tint)
	heart(m, scf * CFrame.new(0, .02, -.12), .55, if path == "a" then ink.rose else ink.white, if path == "a" then neon else nil)
	ball(m, at(.8, 1.7, -.3), Vector3.new(.4, .6, .4), armor, armorLook(armor))
	if path == "b" then
		-- Lancers carry a long lance with a pennant.
		cyl(m, at(.85, 2.2, -1.5) * CFrame.Angles(math.rad(-75), 0, 0), 4.2, .2, ink.white)
		cone(m, at(.85, 2.75, -3.55) * CFrame.Angles(math.rad(-75), 0, 0), .9, .36, 4, ink.gold)
		block(m, at(.85, 2.65, -2.7), Vector3.new(.06, .45, .8), tint, fabric)
	else
		block(m, at(.85, 2.05, -.6), Vector3.new(.6, .12, .14), ink.gold)
		block(m, at(.85, 2.85, -.72) * CFrame.Angles(math.rad(-12), 0, 0), Vector3.new(.14, 1.5, .28), if path == "a" then hex("FFF4C8") else ink.white,
			if path == "a" then neon else {Material = Enum.Material.Metal, Reflectance = .2})
	end
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.CanQuery = false end end
	m.WorldPivot = CFrame.identity
	return m, torso, 3.4
end

-- A bunny knight riding a chibi unicorn, lance couched, at the origin facing -Z. (`horn` is
-- kept for callers; every steed is a unicorn now.)
function Models.rider(tint, horn, tier, path)
	tier = tier or 1
	local m = Instance.new("Model")
	m.Name = "UnicornRider"
	local figure = troopPlush(m, "unicorn", CFrame.identity, nil, path)
	local body = figure and figure[1]
	if figure then
		plushKnight(m, at(0, 2.45, .45), 3.4, tier, if path == "a" then "a" else nil)
		if tier >= 2 then for side = -1, 1, 2 do heart(m, at(side * .92, 2.1, .6) * CFrame.Angles(0, math.rad(-side * 90), 0), .6, ink.gold) end end
	else
		local coat = if path == "b" then hex("F1E4FF") else hex("FFF8FC")
		body = ball(m, at(0, 2.1, .25), Vector3.new(1.9, 1.75, 3.1), coat)
		ball(m, at(0, 2.5, -1), Vector3.new(1.6, 1.6, 1.4), coat)
		ball(m, at(0, 3.1, -1.4), Vector3.new(1, 1.4, 1), coat)
		for _, p in ipairs({{-.5, -.85}, {.5, -.85}, {-.5, 1.25}, {.5, 1.25}}) do
			cyl(m, at(p[1], .95, p[2]), 1.4, .52, coat)
			ball(m, at(p[1], .2, p[2] - .05), Vector3.new(.62, .36, .7), if path == "a" then ink.gold else pink:Lerp(ink.gold, .3))
		end
		unicornHead(m, Vector3.new(0, 3.85, -1.95), coat, 1.05, if path == "b" then ink.white else nil)
		for i, col in ipairs(rainbowColors) do ball(m, at(0, 2.5 - i * .22, 1.8 + i * .12), .55, col) end
		-- A saddle; from tier 2, a full blanket with gold hearts.
		if tier >= 2 then
			ball(m, at(0, 2.3, .25), Vector3.new(2, 1.6, 2), tint)
			for side = -1, 1, 2 do heart(m, at(side * 1.02, 2.2, .25) * CFrame.Angles(0, math.rad(-side * 90), 0), .55, ink.gold) end
		else
			ball(m, at(0, 2.95, .3), Vector3.new(1.4, .5, 1.3), tint)
		end
		bunnyTop(m, at(0, 2.95, .35), tint, if path == "a" then hex("F2EEF8") else ink.steel, tier, nil)
	end
	if path == "a" then
		-- Winged Unicorns: three soft feathers fan out on each side.
		for side = -1, 1, 2 do
			for k = 0, 2 do
				ball(m, at(side * (1.05 + k * .2), 3 + k * .3, .1 + k * .3) * CFrame.Angles(0, 0, math.rad(side * (-55 + k * 15))), Vector3.new(.25, 1.7 - k * .3, .8), ink.white)
			end
		end
	end
	-- Lance couched forward with a pennant.
	cyl(m, at(.8, 3.9, -1.2) * CFrame.Angles(math.rad(-80), 0, 0), 4.8, .2, ink.white)
	cone(m, at(.8, 4.31, -3.56) * CFrame.Angles(math.rad(-80), 0, 0), .9, .4, 4, ink.gold)
	cyl(m, at(.8, 3.75, -.1) * CFrame.Angles(math.rad(-80), 0, 0), .3, .55, ink.gold)
	block(m, at(.8, 4.05, -2.4), Vector3.new(.06, if path == "a" then .8 else .5, if path == "a" then 1.3 else .9), tint, fabric)
	if path == "b" then
		local sparkle = Instance.new("ParticleEmitter")
		local keys = {}
		for i, col in ipairs(rainbowColors) do table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#rainbowColors - 1), col)) end
		sparkle.Color = ColorSequence.new(keys)
		sparkle.LightEmission = .6
		sparkle.Size = NumberSequence.new(.45, 0)
		sparkle.Lifetime = NumberRange.new(.5, .8)
		sparkle.Rate = 30
		sparkle.Speed = NumberRange.new(.5, 1)
		sparkle.SpreadAngle = Vector2.new(30, 30)
		sparkle.Parent = body
	end
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.CanQuery = false end end
	m.WorldPivot = CFrame.identity
	return m, body
end

-- Moves animated parts of a placed model. `root` is the model's world CFrame.
function Models.animate(info, root, t, aimAt)
	if info.squash then
		-- In step with the hop in Match3D: squat as it lands, stretch at the top.
		local f = if info.lift > 0 then math.sin(t * 2 + (info.seed or 0)) * .025 else (math.abs(math.sin(t * 8 + (info.seed or 0))) - .5) * .16
		local s = info.squash.scale
		info.squash.mesh.Scale = Vector3.new(s.X * (1 - f * .5), s.Y * (1 + f), s.Z * (1 - f * .5))
	end
	for _, b in ipairs(info.bob) do
		local off = math.sin(t * b.speed + (b.phase or 0)) * b.amp
		b.part.CFrame = root * (if b.hinge then b.cf * b.hinge * CFrame.Angles(0, off, 0) * b.hinge:Inverse() elseif b.roll then b.cf * CFrame.Angles(off, 0, 0) elseif b.flap then b.cf * CFrame.Angles(0, 0, off) else b.cf + Vector3.new(0, off, 0))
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

-- Pets ------------------------------------------------------------------------------
-- Each pet sits about 2.2 studs tall at the origin, facing -Z, in a chibi sitting pose: a
-- big head with glossy sparkly eyes, a round body, paws with toe pads, a tail or wings that
-- move, and its own accessory. info.fly: it hovers beside her shoulder instead of trotting
-- at her heels.
local function bow(m, cf, s, color)
	for side = -1, 1, 2 do
		ball(m, cf * CFrame.new(side * .16 * s, 0, 0) * CFrame.Angles(0, 0, math.rad(side * 28)), Vector3.new(.3, .2, .12) * s, color)
		ball(m, cf * CFrame.new(side * .1 * s, -.14 * s, 0) * CFrame.Angles(0, 0, math.rad(side * -20)), Vector3.new(.08, .2, .06) * s, color)
	end
	ball(m, cf, .11 * s, color:Lerp(ink.white, .35))
end
local function toeBeans(m, cf, s)
	ball(m, cf, Vector3.new(.13, .09, .04) * s, pink)
	for k = -1, 1 do ball(m, cf * CFrame.new(k * .07 * s, .07 * s, 0), Vector3.new(.05, .05, .03) * s, pink) end
end
local function collar(m, y, z, d, color, charm)
	cyl(m, at(0, y, z), .13, d, color)
	if charm == "bell" then
		ball(m, at(0, y - .1, z - d * .48), .17, ink.gold, {Material = Enum.Material.Metal})
	elseif charm == "heart" then
		heart(m, at(0, y - .1, z - d * .5), .22, ink.gold, {Material = Enum.Material.Metal})
	end
end

local petBuilders = {}
function petBuilders.bunny(m, info, coat)
	local light, inner = coat:Lerp(ink.white, .6), pink
	ball(m, at(0, .6, .12), Vector3.new(1.15, 1.08, 1.25), coat)
	ball(m, at(0, .55, -.3), Vector3.new(.68, .72, .42), light)
	for side = -1, 1, 2 do
		ball(m, at(side * .42, .14, -.2), Vector3.new(.42, .26, .8), coat)
		toeBeans(m, at(side * .42, .14, -.61) * CFrame.Angles(math.rad(-80), 0, 0), 1)
		ball(m, at(side * .22, .38, -.47), Vector3.new(.24, .32, .24), coat)
	end
	local tail = ball(m, at(0, .5, .78), .48, ink.white)
	table.insert(info.bob, {part = tail, cf = tail.CFrame, amp = .05, speed = 7})
	local c, r = Vector3.new(0, 1.42, -.12), .62
	ball(m, CFrame.new(c), 2 * r, coat)
	for side = -1, 1, 2 do ball(m, CFrame.new(c + Vector3.new(side * .33, -.24, -.3)), Vector3.new(.5, .38, .4), coat) end
	-- One ear up, one flopped over.
	local up = CFrame.new(c + Vector3.new(-.24, .78, .04)) * CFrame.Angles(math.rad(-6), 0, math.rad(8))
	local flop = CFrame.new(c + Vector3.new(.3, .52, .06)) * CFrame.Angles(0, 0, math.rad(-62)) * CFrame.new(0, .42, 0)
	for i, cf in ipairs({up, flop}) do
		local ear = ball(m, cf, Vector3.new(.34, 1.1, .22), coat)
		ball(m, cf * CFrame.new(0, -.02, -.07), Vector3.new(.17, .8, .1), inner)
		if i == 1 then table.insert(info.bob, {part = ear, cf = ear.CFrame, amp = .05, speed = 2.2, roll = true}) end
	end
	bow(m, CFrame.new(c + Vector3.new(-.26, .58, -.2)), 1.1, hex("FF8FB8"))
	face(m, c, r, {eye = .62, spread = .36, eyeY = .1, nose = pink, mouth = "smile", lashes = true})
	for side = -1, 1, 2 do block(m, onHead(c, r, side * .045, -.5, .96), Vector3.new(.08, .1, .04), ink.white) end
end
function petBuilders.puppy(m, info, coat)
	local light, dark = coat:Lerp(ink.white, .6), coat:Lerp(ink.dark, .3)
	ball(m, at(0, .6, .14), Vector3.new(1.15, 1.05, 1.15), coat)
	ball(m, at(0, .62, -.28), Vector3.new(.72, .8, .42), light)
	for side = -1, 1, 2 do
		ball(m, at(side * .42, .2, .06), Vector3.new(.45, .36, .62), coat)
		ball(m, at(side * .23, .3, -.38), Vector3.new(.26, .55, .26), coat)
		ball(m, at(side * .23, .07, -.46), Vector3.new(.3, .17, .36), light)
		toeBeans(m, at(side * .23, .1, -.64) * CFrame.Angles(math.rad(-60), 0, 0), .9)
	end
	local tail = ball(m, at(0, .95, .72) * CFrame.Angles(math.rad(35), 0, 0), Vector3.new(.2, .62, .2), coat)
	table.insert(info.bob, {part = tail, cf = tail.CFrame, amp = .45, speed = 10, flap = true})
	collar(m, 1.02, -.02, .98, hex("E9576F"), "heart")
	local c, r = Vector3.new(0, 1.5, -.18), .64
	ball(m, CFrame.new(c), 2 * r, coat)
	ball(m, onHead(c, r, .36, .12, .9), Vector3.new(.5 * r, .48 * r, .25 * r), dark)
	for side = -1, 1, 2 do
		local ear = ball(m, CFrame.new(c + Vector3.new(side * .64, -.08, .08)) * CFrame.Angles(0, 0, math.rad(side * 22)), Vector3.new(.3, .82, .55), dark)
		table.insert(info.bob, {part = ear, cf = ear.CFrame, amp = .08, speed = 3, flap = true, phase = side})
	end
	muzzle(m, c, r, coat)
	ball(m, onHead(c, r, 0, -.62, .78), Vector3.new(.2 * r, .2 * r, .1 * r), hex("FF7FA8"))
	face(m, c, r, {eye = .6, eyeY = .16, mouth = "none"})
end
function petBuilders.kitten(m, info, coat)
	local white, stripe = hex("FFF8F2"), coat:Lerp(hex("A8562E"), .5)
	ball(m, at(0, .58, .1), Vector3.new(1.05, 1, 1.05), coat)
	ball(m, at(0, .6, -.26), Vector3.new(.62, .76, .4), white)
	for side = -1, 1, 2 do
		ball(m, at(side * .4, .22, .08), Vector3.new(.45, .4, .55), coat)
		ball(m, at(side * .21, .3, -.36), Vector3.new(.24, .52, .24), coat)
		ball(m, at(side * .21, .07, -.43), Vector3.new(.29, .16, .34), white)
		for k = 0, 1 do block(m, at(side * .21, .32 + k * .14, -.47), Vector3.new(.22, .04, .04), stripe) end
	end
	-- A tail curling up behind her, with a white tip.
	local tail = {}
	for i = 0, 5 do
		local a = i / 5
		table.insert(tail, ball(m, at(math.sin(a * 2.4) * .3, .25 + a * 1.05, .62 + math.sin(a * 3) * .2), .26 - a * .02, if i == 5 then white else (if i % 2 == 0 then coat else stripe)))
	end
	for i, p in ipairs(tail) do table.insert(info.bob, {part = p, cf = p.CFrame, amp = .03 * i, speed = 3, phase = -i * .6}) end
	collar(m, .98, -.02, .9, hex("7FB8FF"), "bell")
	local c, r = Vector3.new(0, 1.44, -.15), .64
	ball(m, CFrame.new(c), 2 * r, coat)
	for side = -1, 1, 2 do catEar(m, c, r, side, coat) end
	for k = -1, 1 do block(m, onHead(c, r, k * .14, .55, 1) * CFrame.Angles(0, 0, math.rad(k * 12)), Vector3.new(.06, .26, .06), stripe) end
	ball(m, onHead(c, r, 0, -.34, .84), Vector3.new(.7 * r, .42 * r, .4 * r), white)
	for side = -1, 1, 2 do
		for k = -1, 1, 2 do
			block(m, onHead(c, r, side * .5, -.26 + k * .05, 1) * CFrame.new(side * .26 * r, 0, 0) * CFrame.Angles(0, 0, math.rad(side * k * 12)), Vector3.new(.5 * r, .03, .03), pupil)
		end
	end
	face(m, c, r, {eye = .64, spread = .37, eyeY = .1, nose = pink, mouth = "smile", lashes = true})
end
function petBuilders.fox(m, info, coat)
	local white, sock = hex("FFF8F2"), hex("5A3B34")
	ball(m, at(0, .6, .14), Vector3.new(1.05, .98, 1.2), coat)
	ball(m, at(0, .62, -.28), Vector3.new(.62, .72, .4), white)
	for side = -1, 1, 2 do
		ball(m, at(side * .4, .22, .12), Vector3.new(.42, .38, .58), coat)
		ball(m, at(side * .4, .06, -.08), Vector3.new(.26, .14, .32), sock)
		ball(m, at(side * .21, .28, -.36), Vector3.new(.22, .5, .22), sock)
		ball(m, at(side * .21, .06, -.43), Vector3.new(.26, .14, .3), sock)
	end
	-- A huge fluffy tail with a white tip.
	local parts = {}
	for i, t in ipairs({{0, .45, .72, .62}, {.12, .78, .98, .78}, {.18, 1.12, 1.08, .74}}) do
		table.insert(parts, ball(m, at(t[1], t[2], t[3]), Vector3.new(t[4] * .9, t[4], t[4] * 1.1), coat))
	end
	table.insert(parts, ball(m, at(.2, 1.42, 1.05), .58, white))
	for i, p in ipairs(parts) do table.insert(info.bob, {part = p, cf = p.CFrame, amp = .04 * i, speed = 2.4, phase = -i * .7}) end
	-- A green bandana.
	cyl(m, at(0, .98, -.04), .14, .92, hex("7FCB8E"))
	wedge(m, at(0, .82, -.46) * CFrame.Angles(math.rad(180), 0, 0), Vector3.new(.42, .3, .1), hex("7FCB8E"))
	local c, r = Vector3.new(0, 1.4, -.2), .6
	ball(m, CFrame.new(c), 2 * r, coat)
	for side = -1, 1, 2 do
		local ear = CFrame.new(c + Vector3.new(side * .36, .48, .05)) * CFrame.Angles(0, 0, math.rad(-side * 14))
		cone(m, ear, .8, .5, 5, coat)
		cone(m, ear * CFrame.new(0, .05, -.1), .5, .28, 3, white)
		ball(m, ear * CFrame.new(0, .72, 0), .16, sock)
		ball(m, CFrame.new(c + Vector3.new(side * .44, -.3, -.12)), Vector3.new(.46, .36, .36), white)
	end
	local snout = onHead(c, r, 0, -.32, .82)
	ball(m, snout, Vector3.new(.5, .36, .62), white)
	ball(m, snout * CFrame.new(0, .04, -.3), Vector3.new(.16, .12, .12), pupil)
	face(m, c, r, {eye = .6, spread = .36, eyeY = .12, mouth = "none", lashes = true})
end
function petBuilders.sloth(m, info, coat)
	-- Snooze hugs a star pillow on a little pastel cloud, in her nightcap.
	for i, p in ipairs({{0, 0, 0, 1.7}, {-.75, -.05, .1, 1.15}, {.75, -.05, .1, 1.15}, {0, -.1, .62, 1.05}, {0, -.1, -.55, 1.05}, {-.5, .05, -.4, .8}, {.5, .05, .45, .8}}) do
		local puff = ball(m, at(p[1], p[2], p[3]), Vector3.new(p[4], p[4] * .58, p[4]), if i % 3 == 0 then hex("F1E6FF") else ink.white)
		if i == 1 then table.insert(info.bob, {part = puff, cf = puff.CFrame, amp = .04, speed = 2}) end
	end
	local belly = coat:Lerp(cream, .5)
	ball(m, at(0, .58, .15), Vector3.new(1.05, .85, 1.1), coat)
	ball(m, at(0, .56, -.2), Vector3.new(.62, .6, .4), belly)
	-- The star pillow, hugged by long arms with cream claws.
	local star = at(0, .62, -.5)
	ball(m, star, Vector3.new(.5, .5, .26), hex("FFE27A"))
	for k = 0, 4 do ball(m, star * CFrame.Angles(0, 0, math.rad(k * 72)) * CFrame.new(0, .3, 0), Vector3.new(.22, .3, .2), hex("FFE27A")) end
	for side = -1, 1, 2 do
		ball(m, at(side * .38, .74, -.32) * CFrame.Angles(0, math.rad(-side * 35), 0), Vector3.new(.26, .26, .7), coat)
		for k = -1, 1 do ball(m, at(side * .16 + k * .05, .78, -.62), Vector3.new(.05, .05, .14), cream) end
		ball(m, at(side * .36, .22, -.3), Vector3.new(.26, .22, .4), coat)
	end
	local c, r = Vector3.new(0, 1.22, -.22), .52
	slothHead(m, c, r, coat)
	-- Nightcap with a pom-pom.
	local cap = CFrame.new(c + Vector3.new(.05, .4, .05)) * CFrame.Angles(0, 0, math.rad(-24))
	cyl(m, cap, .14, 1.02 * r * 2 * .9, hex("FFF4EA"))
	cone(m, cap, .95, .92, 5, hex("A7C7FF"))
	local pom = ball(m, cap * CFrame.new(0, 1, 0), .26, ink.white)
	table.insert(info.bob, {part = pom, cf = pom.CFrame, amp = .05, speed = 2})
	for i = 1, 2 do
		local z = ball(m, CFrame.new(c + Vector3.new(.5 + i * .25, .35 + i * .3, -.1)), .14 + i * .05, hex("D9CCFF"), {Material = Enum.Material.Neon, Transparency = .2})
		table.insert(info.bob, {part = z, cf = z.CFrame, amp = .15, speed = 1.4, phase = i})
	end
	info.fly = 1.4
end
function petBuilders.dragon(m, info, coat)
	local belly, frill = cream:Lerp(coat, .2), hex("FFB6CF")
	ball(m, at(0, .45, .1), Vector3.new(1, .95, 1.1), coat)
	for k = 0, 2 do ball(m, at(0, .25 + k * .18, -.42 + k * .02), Vector3.new(.55 - k * .06, .17, .14), belly) end
	for side = -1, 1, 2 do
		ball(m, at(side * .34, .08, .04), Vector3.new(.32, .3, .42), coat)
		ball(m, at(side * .3, .45, -.36), Vector3.new(.2, .3, .2), coat)
		-- Bat-like wings: three little bones and a soft membrane.
		local root = at(side * .45, .72, .2)
		local wing = track(m, root, function()
			ball(m, root * CFrame.new(side * .45, .12, .05) * CFrame.Angles(0, 0, math.rad(side * -20)), Vector3.new(.95, .06, .62), frill)
			for k = -1, 1 do spike(m, root.Position, Vector3.new(side, .5 - k * .35, .15 + k * .2).Unit, .7, .07, coat) end
		end)
		for _, pr in ipairs(wing) do table.insert(info.bob, {part = pr[1], cf = pr[1].CFrame, amp = .45 * side, speed = 9, flap = true}) end
	end
	for k = 1, 4 do cone(m, at(0, .85 - k * .14, .12 + k * .14), .22, .16, 3, frill) end
	for k = 1, 3 do ball(m, at(0, .2 - k * .03, .55 + k * .22), Vector3.one * (.32 - k * .06), coat) end
	heart(m, at(0, .14, 1.32) * CFrame.Angles(0, math.rad(90), 0), .3, frill)
	local c, r = Vector3.new(0, 1.08, -.26), .52
	ball(m, CFrame.new(c), 2 * r, coat)
	local snout = onHead(c, r, 0, -.28, .78)
	ball(m, snout, Vector3.new(.6, .42, .55), coat:Lerp(ink.white, .25))
	for side = -1, 1, 2 do
		ball(m, snout * CFrame.new(side * .1, .08, -.27), .06, pupil)
		local horn = CFrame.new(c + Vector3.new(side * .24, .42, .12)) * CFrame.Angles(math.rad(-25), 0, math.rad(-side * 18))
		cone(m, horn, .42, .2, 4, hex("FFF1C4"))
		ball(m, CFrame.new(c + Vector3.new(side * .52, .05, .1)) * CFrame.Angles(0, 0, math.rad(side * 30)), Vector3.new(.12, .34, .24), frill)
	end
	face(m, c, r, {eye = .66, spread = .38, eyeY = .14, mouth = "none"})
	for side = -1, 1, 2 do
		block(m, snout * CFrame.new(side * .07, -.1, -.27) * CFrame.Angles(0, 0, math.rad(side * 28)), Vector3.new(.13, .035, .04), mouthColor)
	end
	local spark = ball(m, snout * CFrame.new(0, .25, -.4), .12, hex("FFB067"), neon)
	table.insert(info.bob, {part = spark, cf = spark.CFrame, amp = .08, speed = 6})
	info.fly = 2
end

-- Prefers the pet's plush mesh (loaded by the server into ReplicatedStorage.PetMeshes,
-- pivot at its bottom centre, facing -Z); until it arrives, the primitive pet above.
-- info.mesh says which one you got.
function Models.pet(id)
	local def = C.pets[id] or C.pets.bunny
	local meshes = RS:FindFirstChild("PetMeshes")
	local mesh = meshes and meshes:FindFirstChild(id)
	if mesh then
		local m = mesh:Clone()
		m.Name = "Pet_" .. id
		return m, {bob = {}, orbit = {}, aim = {}, mesh = true, fly = def.fly}
	end
	local m = Instance.new("Model")
	m.Name = "Pet_" .. id
	local info = {bob = {}, orbit = {}, aim = {}}
	;(petBuilders[id] or petBuilders.bunny)(m, info, hex(def.color))
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.CanQuery = false; d.CastShadow = false end end
	m.WorldPivot = CFrame.identity
	return m, info
end

-- Pet outfits (C.petOutfits), fitted to each pet: where the top of the head is (y up, z back,
-- in studs from the pet's feet), how far a side bow sits out, where wings join the back,
-- and how big to make things.
local petFit = {
	bunny = {y = 2.02, z = 0, side = .42, back = .5, wingY = .95, k = 1.05},
	puppy = {y = 1.9, z = 0, side = .42, back = .6, wingY = .9, k = 1},
	kitten = {y = 1.82, z = 0, side = .4, back = .6, wingY = .9, k = 1},
	fox = {y = 1.8, z = 0, side = .36, back = .5, wingY = .9, k = .95},
	sloth = {y = 1.8, z = .2, side = .4, back = .65, wingY = 1.1, k = .95},
	dragon = {y = 1.95, z = .1, side = .42, back = .5, wingY = 1, k = 1},
}
Models.petFit = petFit
function Models.petOutfit(m, id, outfit)
	local def, fit = C.petOutfits[outfit or "none"], petFit[id]
	if not def or outfit == "none" or not fit then return end
	local k = fit.k
	local pivot = m:GetPivot()
	local function add(props, at)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Material = props.Material or Enum.Material.SmoothPlastic
		p.Name = "PetOutfit"
		-- Ball parts always draw as round spheres here, so flat ovals use a sphere mesh.
		if props.Shape == Enum.PartType.Ball then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		elseif props.Shape then p.Shape = props.Shape end
		p.Size, p.Color, p.Transparency = props.Size * k, props.Color, props.Transparency or 0
		p.CFrame = pivot * at
		p.Parent = m
		return p
	end
	local ball, tube = Enum.PartType.Ball, Enum.PartType.Cylinder
	local stand = CFrame.Angles(0, 0, math.rad(90))
	local tint, gold = hex(def.color), hex("F3CC89")
	local head = CFrame.new(0, fit.y, fit.z)
	if outfit == "bow" then
		local at = head * CFrame.new(fit.side, -.02 * k, -.42 * k) * CFrame.Angles(math.rad(18), 0, math.rad(-22))
		for side = -1, 1, 2 do
			add({Shape = ball, Size = Vector3.new(.46, .36, .2), Color = tint}, at * CFrame.new(side * .24 * k, 0, 0) * CFrame.Angles(0, 0, math.rad(side * 20)))
			add({Shape = ball, Size = Vector3.new(.26, .18, .08), Color = tint:Lerp(Color3.new(0, 0, 0), .15)}, at * CFrame.new(side * .24 * k, 0, -.08 * k) * CFrame.Angles(0, 0, math.rad(side * 20)))
		end
		add({Shape = ball, Size = Vector3.new(.2, .2, .22), Color = tint:Lerp(Color3.new(1, 1, 1), .35)}, at * CFrame.new(0, 0, -.04 * k))
	elseif outfit == "crown" then
		add({Shape = tube, Size = Vector3.new(.2, .72, .72), Color = gold}, head * CFrame.new(0, .06 * k, 0) * stand)
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			local at = head * CFrame.Angles(0, a, 0) * CFrame.new(0, .24 * k, -.31 * k)
			add({Size = Vector3.new(.13, .26, .08), Color = gold}, at)
			add({Shape = ball, Size = Vector3.one * .13, Color = if i % 2 == 0 then hex("FF8DB5") else hex("9FD8F0")}, at * CFrame.new(0, .17 * k, 0))
		end
	elseif outfit == "wizard" then
		add({Shape = tube, Size = Vector3.new(.08, 1.25, 1.25), Color = tint:Lerp(Color3.new(0, 0, 0), .15)}, head * stand)
		for i = 0, 7 do -- the cone leans back a little toward its tip
			add({Shape = tube, Size = Vector3.new(.17, .78 * (1 - i / 8.6), .78 * (1 - i / 8.6)), Color = tint}, head * CFrame.new(0, (.1 + i * .15) * k, i * i * .006 * k) * stand)
		end
		add({Shape = tube, Size = Vector3.new(.14, .84, .84), Color = gold}, head * CFrame.new(0, .11 * k, 0) * stand)
		add({Shape = ball, Size = Vector3.one * .2, Color = hex("FFF0B8"), Material = Enum.Material.Neon}, head * CFrame.new(0, 1.28 * k, .3 * k))
		for i, s in ipairs({{-.16, .42}, {.14, .62}, {-.02, .88}}) do
			add({Shape = ball, Size = Vector3.one * .1, Color = hex("FFF0B8"), Material = Enum.Material.Neon}, head * CFrame.new(s[1] * k, s[2] * k, (-.4 + s[2] * .32) * k))
		end
	elseif outfit == "wings" then
		for side = -1, 1, 2 do
			for i, w in ipairs({{1.05, 1.5, 58, .12}, {.8, 1.05, 112, -.05}}) do
				local at = CFrame.new(side * .12 * k, fit.wingY + w[4] * k, fit.back) * CFrame.Angles(0, math.rad(side * 24), math.rad(-side * w[3])) * CFrame.new(0, w[2] * .5 * k, 0)
				add({Shape = ball, Size = Vector3.new(w[1] * .62, w[2], .07), Color = tint, Transparency = .12}, at)
				add({Shape = ball, Size = Vector3.new(w[1] * .34, w[2] * .62, .09), Color = if i == 1 then hex("F9C6E8") else hex("D9C8FF")}, at)
			end
		end
	end
end

return Models
