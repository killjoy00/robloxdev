--!strict
-- Builds Moonrose Castle from Layout, so the world lives in source control rather than
-- in a saved place. Rebuilt fresh each server start: terrain meadow, cobbled roads and
-- a moon lake; the castle with towers, roofs and banners; the rose pads; and the Royal
-- Dressing Room hall in the courtyard.
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local S = RS:WaitForChild("PrincessShared")
local C = require(S:WaitForChild("Content"))
local Theme = require(S:WaitForChild("Theme"))
local L = require(S:WaitForChild("Layout"))
local Show = require(S:WaitForChild("Show"))
local Princess = require(script.Parent:WaitForChild("Princess"))

local W = {}
local Y = L.groundY
local terrain = workspace.Terrain

local function rgb(r: number, g: number, b: number): Color3 return Color3.fromRGB(r, g, b) end
local palette = {
	grass = rgb(118, 176, 100),
	road = rgb(196, 172, 166),
	stone = rgb(222, 204, 200),
	stoneShade = rgb(184, 164, 178),
	roof = rgb(196, 88, 146),
	roofDeep = rgb(186, 92, 146),
	door = rgb(150, 92, 120),
	pad = rgb(244, 196, 220),
	padRim = rgb(236, 220, 226),
	water = rgb(132, 178, 230),
	trunk = rgb(122, 88, 96),
	leaf = rgb(108, 168, 112),
	foliage = rgb(122, 186, 112), -- hedges and climbing roses
	blossom = rgb(246, 186, 214),
	rose = rgb(236, 110, 160),
	enemyGate = rgb(74, 56, 98),
	dais = rgb(184, 156, 214),
	gold = rgb(232, 186, 100),
	bell = rgb(236, 184, 104),
	marble = rgb(238, 226, 224),
	marblePink = rgb(206, 140, 170),
	velvet = rgb(118, 58, 124),
	drape = rgb(150, 82, 160),
	silk = rgb(226, 98, 166),
	carpet = rgb(232, 84, 150),
	glow = rgb(255, 222, 172), -- light cast by lamps
	lamp = rgb(158, 130, 98), -- the lamps themselves: Neon nearly doubles a colour, so this shows as warm candlelight
	iron = rgb(70, 56, 78),
}
local flowerColors = {rgb(246, 140, 186), rgb(255, 236, 150), rgb(196, 170, 246), rgb(255, 255, 255), rgb(255, 176, 140)}

local function part(parent: Instance, props: {[string]: any}): BasePart
	local shape = props.Shape
	local p: BasePart = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in pairs(props) do
		if k ~= "Shape" then (p :: any)[k] = v end
	end
	if shape then (p :: any).Shape = shape end
	p.Parent = parent
	return p
end
-- Outside a character, a Ball part always draws as a round sphere, so the flat ovals in
-- gowns and tiaras (petals, feathers, wings, puff sleeves) get a sphere mesh instead.
local function oval(p: BasePart): BasePart
	local q = p :: any
	if q.Shape == Enum.PartType.Ball and math.max(math.abs(p.Size.X - p.Size.Y), math.abs(p.Size.X - p.Size.Z)) > .02 then
		q.Shape = Enum.PartType.Block
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	return p
end
local function light(parent: Instance, class: string, color: Color3, range: number, brightness: number): Instance
	local l = Instance.new(class);
	(l :: any).Color, (l :: any).Range, (l :: any).Brightness = color, range, brightness
	l.Parent = parent
	return l
end
local upright = CFrame.Angles(0, 0, math.rad(90))

-- A flat slab from (ax, az) to (bx, bz) at height y.
local function slab(parent: Instance, ax: number, az: number, bx: number, bz: number, width: number, thick: number, y: number, color: Color3, name: string?): BasePart
	local a, b = Vector3.new(ax, y, az), Vector3.new(bx, y, bz)
	local len = (b - a).Magnitude
	return part(parent, {Name = name or "Slab", Size = Vector3.new(width, thick, len), CFrame = CFrame.lookAt((a + b) / 2, b), Color = color})
end
-- A flat disc (cylinder lying on the ground) centred at (x, z).
local function disc(parent: Instance, x: number, z: number, diameter: number, thick: number, y: number, color: Color3, name: string?): BasePart
	return part(parent, {Name = name or "Disc", Shape = Enum.PartType.Cylinder, Size = Vector3.new(thick, diameter, diameter),
		CFrame = CFrame.new(x, y, z) * upright, Color = color})
end
-- An upright cylinder of height h and diameter d whose centre is at cf.
local function standing(parent: Instance, cf: CFrame, h: number, d: number, color: Color3, name: string?): BasePart
	return part(parent, {Name = name or "Column", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, d, d), CFrame = cf * upright, Color = color})
end
-- A round tower wall made of flat sides, so its bricks lie level (a cylinder lies on its
-- side, which turns brickwork on end). Each block spans two opposite sides.
local function prism(parent: Instance, x: number, y: number, z: number, d: number, h: number, sides: number, color: Color3, material: Enum.Material, name: string)
	local width = d * math.tan(math.pi / sides)
	for i = 0, sides / 2 - 1 do
		part(parent, {Name = name, Size = Vector3.new(width, h, d), CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, i * 2 * math.pi / sides, 0), Color = color, Material = material})
	end
end
-- A thin right triangle with its square corner at `corner` and edges `up` and `along`.
local function tri(parent: Instance, corner: Vector3, up: Vector3, along: Vector3, thick: number, props: {[string]: any}): BasePart
	local vy, vz = up.Unit, -along.Unit
	props.Shape = Enum.PartType.Wedge
	props.Size = Vector3.new(thick, up.Magnitude, along.Magnitude)
	props.CFrame = CFrame.fromMatrix(corner + up / 2 + along / 2, vy:Cross(vz), vy, vz)
	return part(parent, props)
end
-- A smooth pointed roof with flat, tiled sides.
local function spire(parent: Instance, x: number, y: number, z: number, d: number, h: number, sides: number, color: Color3)
	local base, r = Vector3.new(x, y, z), d / 2
	local half = r * math.tan(math.pi / sides)
	for i = 0, sides - 1 do
		local a = i * 2 * math.pi / sides
		local out, side = Vector3.new(math.cos(a), 0, math.sin(a)), Vector3.new(-math.sin(a), 0, math.cos(a))
		local foot = base + out * r
		for k = -1, 1, 2 do
			tri(parent, foot, base + Vector3.new(0, h, 0) - foot, side * k * half, .3, {Name = "Roof", Color = color, Material = Enum.Material.ClayRoofTiles})
		end
	end
end
-- An arched window at cf (facing -Z), w wide and h tall to the spring of its arch, with
-- panes from the sill up and an arched top in the last colour.
local function window(parent: Instance, cf: CFrame, w: number, h: number, panes: {Color3}, frame: Color3)
	local function add(props: {[string]: any})
		props.CastShadow, props.CanCollide = false, false
		return part(parent, props)
	end
	local flat = CFrame.Angles(0, math.rad(90), 0)
	add({Name = "WindowFrame", Size = Vector3.new(w + .8, h + .4, .4), CFrame = cf * CFrame.new(0, 0, 0), Color = frame, Material = Enum.Material.Marble})
	add({Name = "WindowFrameTop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.4, w + .8, w + .8), CFrame = cf * CFrame.new(0, h / 2, 0) * flat, Color = frame, Material = Enum.Material.Marble})
	add({Name = "WindowSill", Size = Vector3.new(w + 1.4, .4, 1), CFrame = cf * CFrame.new(0, -h / 2 - .3, -.2), Color = frame, Material = Enum.Material.Marble})
	add({Name = "Window", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.46, w, w), CFrame = cf * CFrame.new(0, h / 2, 0) * flat, Color = panes[#panes], Material = Enum.Material.Neon})
	local n = math.max(1, #panes - 1)
	for i = 1, n do
		add({Name = "Window", Size = Vector3.new(w, h / n, .5), CFrame = cf * CFrame.new(0, -h / 2 + h * (i - .5) / n, 0), Color = panes[i], Material = Enum.Material.Neon})
		add({Name = "WindowBar", Size = Vector3.new(w, .16, .6), CFrame = cf * CFrame.new(0, -h / 2 + h * i / n, 0), Color = palette.iron, Material = Enum.Material.Metal})
	end
	add({Name = "WindowBar", Size = Vector3.new(.16, h + w / 2, .6), CFrame = cf * CFrame.new(0, w / 4, 0), Color = palette.iron, Material = Enum.Material.Metal})
end
-- The royal crest: a rose heart on a gold disc, facing -Z.
local function crest(parent: Instance, cf: CFrame, size: number)
	local s = size / 2.8
	part(parent, {Name = "Crest", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.2, size, size), CFrame = cf * CFrame.Angles(0, math.rad(90), 0), Color = palette.gold, Material = Enum.Material.Metal})
	part(parent, {Name = "CrestHeart", Size = Vector3.new(.95 * s, .95 * s, .2), CFrame = cf * CFrame.new(0, -.1 * s, -.08) * CFrame.Angles(0, 0, math.rad(45)), Color = palette.rose})
	for side = -1, 1, 2 do
		part(parent, {Name = "CrestHeart", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.2, .95 * s, .95 * s), CFrame = cf * CFrame.new(side * .336 * s, .236 * s, -.08) * CFrame.Angles(0, math.rad(90), 0), Color = palette.rose})
	end
end
-- A hanging banner with a swallowtail hem, facing -Z; cf is the middle of its top edge.
local function banner(parent: Instance, cf: CFrame, w: number, h: number, color: Color3)
	part(parent, {Name = "Banner", Size = Vector3.new(w, h, .2), CFrame = cf * CFrame.new(0, -h / 2, 0), Color = color, Material = Enum.Material.Carpet})
	part(parent, {Name = "BannerRod", Shape = Enum.PartType.Cylinder, Size = Vector3.new(w + 1.4, .4, .4), CFrame = cf, Color = palette.gold, Material = Enum.Material.Metal})
	for side = -1, 1, 2 do
		part(parent, {Name = "BannerTrim", Size = Vector3.new(.3, h, .26), CFrame = cf * CFrame.new(side * (w / 2 - .45), -h / 2, 0), Color = palette.gold, Material = Enum.Material.Metal})
		part(parent, {Name = "BannerRodEnd", Shape = Enum.PartType.Ball, Size = Vector3.one * .8, CFrame = cf * CFrame.new(side * (w / 2 + .7), 0, 0), Color = palette.gold, Material = Enum.Material.Metal})
		tri(parent, (cf * CFrame.new(side * w / 2, -h, 0)).Position, -cf.UpVector * w * .4, -cf.RightVector * side * w / 2, .2, {Name = "BannerTail", Color = color, Material = Enum.Material.Carpet})
	end
	crest(parent, cf * CFrame.new(0, -h * .42, -.2), w * .5)
end
-- Climbing roses on a wall: leafy mounds half sunk into it. cf is at the foot, facing -Z.
local function ivy(parent: Instance, cf: CFrame, w: number, h: number, seed: number)
	for i = 1, 15 do
		local f = i / 15
		local across = math.sin(i * 1.7 + seed) * w / 2 * (1 - f * .5)
		local size = 3.2 - f * 1.5
		part(parent, {Name = "Ivy", Shape = Enum.PartType.Ball, Size = Vector3.one * size, CFrame = cf * CFrame.new(across, f * h, size * .3),
			Color = palette.foliage:Lerp(rgb(92, 158, 100), (i % 3) * .4), Material = Enum.Material.Grass, CanCollide = false, CastShadow = false})
		if i % 2 == 0 then
			part(parent, {Name = "IvyRose", Shape = Enum.PartType.Ball, Size = Vector3.one * .7, CFrame = cf * CFrame.new(across + .3, f * h + .2, -size * .16),
				Color = if i % 4 == 0 then palette.blossom else palette.rose, CanCollide = false, CastShadow = false})
		end
	end
end
-- Castle grounds -------------------------------------------------------------------------

local function castleTower(parent: Instance, x: number, z: number, d: number, h: number)
	prism(parent, x, Y + h / 2, z, d, h, 16, palette.stone, Enum.Material.Brick, "Tower")
	standing(parent, CFrame.new(x, Y + 1, z), 2, d + 1.2, palette.stoneShade, "TowerFoot").Material = Enum.Material.Cobblestone
	standing(parent, CFrame.new(x, Y + h + .6, z), 1.2, d + 2, palette.stoneShade, "TowerBand").Material = Enum.Material.Marble
	standing(parent, CFrame.new(x, Y + h - 5, z), .7, d + .7, palette.stoneShade, "TowerBand").Material = Enum.Material.Marble
	-- Merlons around the top.
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		part(parent, {Name = "Merlon", Size = Vector3.new(2, 2.2, 1.4), CFrame = CFrame.new(x, Y + h + 2.3, z) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, d / 2 + .3),
			Color = palette.stone, Material = Enum.Material.Brick})
	end
	-- A pointed roof with a gold finial and a pennant.
	spire(parent, x, Y + h + 1.2, z, d * .92, d * 1.4, 12, palette.roof)
	local top = Y + h + 1.2 + d * 1.4
	local finial = part(parent, {Name = "Finial", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.4, CFrame = CFrame.new(x, top + .3, z), Color = palette.gold, Material = Enum.Material.Metal})
	light(finial, "PointLight", rgb(255, 196, 222), 26, .7)
	standing(parent, CFrame.new(x, top + 3, z), 5, .25, palette.gold, "FlagPole").Material = Enum.Material.Metal
	part(parent, {Name = "Pennant", Size = Vector3.new(.1, 1.6, 3.4), CFrame = CFrame.new(x, top + 4.6, z + 1.7), Color = palette.rose, Material = Enum.Material.SmoothPlastic})
	-- Glowing windows facing the meadow.
	for _, a in ipairs({-45, 0, 45}) do
		window(parent, CFrame.new(x, Y + h * .6, z) * CFrame.Angles(0, math.rad(90 + a), 0) * CFrame.new(0, 0, -d / 2), 1.6, 3, {palette.lamp, palette.lamp}, palette.stoneShade)
	end
end

local function tree(parent: Instance, x: number, z: number, s: number, blossom: boolean?)
	local trunk = standing(parent, CFrame.new(x, Y + 3 * s, z), 6 * s, 1.5 * s, palette.trunk, "Trunk")
	trunk.Material = Enum.Material.Wood
	local leaf = if blossom then palette.blossom else palette.leaf
	for i, o in ipairs({{0, 8, 0, 7}, {2, 7, 1.5, 5}, {-2, 7.2, -1, 5.4}, {.5, 9.6, -.6, 4.6}}) do
		part(parent, {Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.one * o[4] * s, CFrame = CFrame.new(x + o[1] * s, Y + o[2] * s, z + o[3] * s),
			Color = leaf:Lerp(Color3.new(1, 1, 1), (i - 1) * .04)}) -- smooth: LeafyGrass renders blossom pink as brown
	end
	for i = 1, 3 do
		local a = i * 2.1
		part(parent, {Name = "Rose", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.1 * s, CFrame = CFrame.new(x + math.cos(a) * 3.3 * s, Y + (7.5 + i * .6) * s, z + math.sin(a) * 3.3 * s),
			Color = if blossom then rgb(255, 240, 246) else palette.rose})
	end
end

local function flowers(parent: Instance, x: number, z: number, n: number, seed: number)
	for i = 1, n do
		local a = seed + i * 2.39996
		local r = 1 + (i % 4) * .9
		local fx, fz = x + math.cos(a) * r, z + math.sin(a) * r
		part(parent, {Name = "Leaf", Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, .5, 1.1), CFrame = CFrame.new(fx, Y + .2, fz), Color = palette.leaf, Material = Enum.Material.SmoothPlastic, CanCollide = false})
		part(parent, {Name = "Flower", Shape = Enum.PartType.Ball, Size = Vector3.one * .65, CFrame = CFrame.new(fx, Y + .7, fz), Color = flowerColors[(i + seed) % #flowerColors + 1], CanCollide = false})
	end
end

local function sign(parent: Instance, x: number, z: number, text: string)
	local post = part(parent, {Name = "Sign", Size = Vector3.new(1, 6, 1), CFrame = CFrame.new(x, Y + 3, z), Color = palette.trunk, Material = Enum.Material.Wood})
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(180, 34)
	bb.StudsOffset = Vector3.new(0, 5, 0)
	bb.MaxDistance = 260
	bb.Parent = post
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = rgb(48, 36, 64)
	label.BackgroundTransparency = .2
	label.TextColor3 = rgb(255, 237, 248)
	label.FontFace = Theme.bold
	label.TextSize = 15
	label.Text = text
	label.Parent = bb
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
end

-- Ground: the play area is one flat grass part, so roads, build plots and floors sit
-- exactly on it. (Terrain renders its surface on a 4-stud grid and grows tall grass
-- blades, which buried the roads and plots.) Terrain is kept only for soft hills past
-- the edges, with grass blades off, and for the clouds. The moon lake is a sheet of
-- water on a sandy shore.
local function buildTerrain(world: Instance)
	terrain:Clear()
	pcall(function() (terrain :: any).Decoration = false end)
	part(world, {Name = "Ground", Size = Vector3.new(560, 4, 360), CFrame = CFrame.new(-40, Y - 2, 0), Color = palette.grass, Material = Enum.Material.Grass})
	for _, h in ipairs({{-300, 0, 60}, {-260, -170, 56}, {-250, 170, 56}, {-120, -200, 54}, {-110, 210, 50}, {60, -200, 50}, {70, 200, 50}, {200, -110, 46}, {210, 120, 46}}) do
		terrain:FillBall(Vector3.new(h[1], Y - h[3] * .62, h[2]), h[3], Enum.Material.Grass)
	end
	terrain:SetMaterialColor(Enum.Material.Grass, palette.grass)
	-- Moonlake: a natural pond outside the lower road. Overlapping round pools make an
	-- uneven shoreline, ringed with moss, reeds and stones, with lily pads on the water.
	local pond = Instance.new("Model")
	pond.Name = "Moonlake"
	pond.Parent = world
	local centre = Vector3.new(-92, Y, 96)
	local pools = {{0, 0, 30}, {-17, 7, 22}, {15, -5, 22}, {-6, -11, 17}, {26, 7, 15}, {-29, -2, 14}}
	local water, moss = rgb(84, 158, 210), rgb(112, 142, 84)
	for i, p in ipairs(pools) do
		local at = centre + Vector3.new(p[1], 0, p[2])
		part(pond, {Name = "Moss", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.14, p[3] + 5, p[3] + 5), CFrame = CFrame.new(at + Vector3.new(0, .07, 0)) * upright,
			Color = moss, Material = Enum.Material.Grass})
		part(pond, {Name = "Water", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.2, p[3], p[3]), CFrame = CFrame.new(at + Vector3.new(0, .1 + i * .002, 0)) * upright,
			Color = water, Material = Enum.Material.Glass, Transparency = .05, Reflectance = .06})
	end
	-- Lily pads with pink blossoms.
	for _, l in ipairs({{-4, 3}, {6, -2}, {-15, 9}, {18, -7}, {24, 5}, {-24, -1}, {2, -9}, {12, 4}}) do
		local at = centre + Vector3.new(l[1], .26, l[2])
		part(pond, {Name = "LilyPad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.06, 2.6, 2.6), CFrame = CFrame.new(at) * upright, Color = rgb(110, 176, 96)})
		if (l[1] + l[2]) % 2 == 0 then
			part(pond, {Name = "Lily", Shape = Enum.PartType.Ball, Size = Vector3.one * .7, CFrame = CFrame.new(at + Vector3.new(.3, .2, .2)), Color = rgb(255, 170, 205)})
		end
	end
	-- Reeds and stones around the shore.
	for k = 0, 21 do
		local ang = k / 22 * math.pi * 2
		local at = centre + Vector3.new(math.cos(ang) * 40, 0, math.sin(ang) * 17)
		if k % 3 == 0 then
			part(pond, {Name = "Stone", Shape = Enum.PartType.Ball, Size = Vector3.one * 2.2, CFrame = CFrame.new(at + Vector3.new(0, -.3, 0)), Color = rgb(176, 168, 182), Material = Enum.Material.Slate})
		else
			for r = 0, 2 do
				local h = 2.2 + (k + r) % 3 * .6
				part(pond, {Name = "Reed", Size = Vector3.new(.18, h, .18), CFrame = CFrame.new(at + Vector3.new(r * .5 - .5, h / 2, (r % 2) * .4)) * CFrame.Angles(0, 0, math.rad((r - 1) * 8)),
					Color = rgb(96, 140, 72)})
				if r == 1 then
					part(pond, {Name = "Cattail", Size = Vector3.new(.32, .8, .32), CFrame = CFrame.new(at + Vector3.new(0, h + .2, .4)), Color = rgb(140, 96, 70)})
				end
			end
		end
	end
	local clouds = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = .42
	clouds.Density = .45
	clouds.Color = rgb(255, 226, 240)
	clouds.Parent = terrain
end

local function buildRoads(world: Instance)
	local roads = Instance.new("Folder")
	roads.Name = "Roads"
	roads.Parent = world
	for lane, l in ipairs(L.lanes) do
		-- A flat paved road, with round joints at the bends and low stone curbs.
		local pts = l.points
		for i = 2, #pts do
			slab(roads, pts[i - 1][1], pts[i - 1][2], pts[i][1], pts[i][2], L.roadWidth, .5, Y, palette.road, "Road" .. lane).Material = Enum.Material.Cobblestone
		end
		for i = 1, #pts do
			disc(roads, pts[i][1], pts[i][2], L.roadWidth, .5, Y, palette.road, "RoadJoint").Material = Enum.Material.Cobblestone
		end
		for i = 2, #pts do
			local ax, az, bx, bz = pts[i - 1][1], pts[i - 1][2], pts[i][1], pts[i][2]
			local dx, dz = bx - ax, bz - az
			local len = math.sqrt(dx * dx + dz * dz)
			local nx, nz = -dz / len, dx / len
			for side = -1, 1, 2 do
				local o = side * (L.roadWidth / 2 + .4)
				slab(roads, ax + nx * o, az + nz * o, bx + nx * o, bz + nz * o, .8, .5, Y + .1, palette.stoneShade, "Curb").Material = Enum.Material.Cobblestone
			end
		end
		-- Enemy gate where the lane starts: a dark thorny arch with a violet glow.
		local x, z, dx, dz = L.point(lane, 0)
		local nx, nz = -dz, dx
		for side = -1, 1, 2 do
			local px, pz = x + nx * side * 9, z + nz * side * 9
			part(roads, {Name = "EnemyGatePillar", Size = Vector3.new(3.4, 18, 3.4), CFrame = CFrame.new(px, Y + 9, pz), Color = palette.enemyGate, Material = Enum.Material.Slate})
			for k = 1, 4 do
				part(roads, {Name = "Thorn", Size = Vector3.new(.5, .5, 2.6), CFrame = CFrame.new(px, Y + 3 + k * 3.4, pz) * CFrame.Angles(math.rad(25), k * 1.7, 0), Color = rgb(52, 38, 70), Material = Enum.Material.Slate})
			end
		end
		local beam = part(roads, {Name = "EnemyGateBeam", Size = Vector3.new(3.4, 3, 22),
			CFrame = CFrame.lookAt(Vector3.new(x, Y + 18, z), Vector3.new(x + nx, Y + 18, z + nz)), Color = palette.enemyGate, Material = Enum.Material.Slate})
		local veil = part(roads, {Name = "EnemyVeil", Size = Vector3.new(.3, 15, 15), CFrame = CFrame.lookAt(Vector3.new(x, Y + 8.5, z), Vector3.new(x + dx, Y + 8.5, z + dz)) * CFrame.Angles(0, math.rad(90), 0),
			Color = rgb(150, 100, 210), Material = Enum.Material.Neon, Transparency = .78, CanCollide = false, CanQuery = false})
		light(beam, "PointLight", rgb(170, 110, 230), 24, 1.2)
		local mist = Instance.new("ParticleEmitter")
		mist.Color = ColorSequence.new(rgb(140, 100, 190))
		mist.LightEmission = .3
		mist.Size = NumberSequence.new(3, 6)
		mist.Transparency = NumberSequence.new(.7, 1)
		mist.Lifetime = NumberRange.new(2, 3.5)
		mist.Rate = 6
		mist.Speed = NumberRange.new(.5, 1.5)
		mist.SpreadAngle = Vector2.new(40, 40)
		mist.Parent = veil
		sign(roads, x + dx * 10 - nx * 10, z + dz * 10 - nz * 10, L.names[lane])
	end
end

-- Build plots: a raised stone platform with a step, a marble top (the Pad part the client
-- highlights), a glowing inlay ring, and rose shrubs on the step.
local function buildPads(world: Instance)
	local pads = Instance.new("Folder")
	pads.Name = "Pads"
	pads.Parent = world
	local top = L.padTop
	for i = 1, C.padCount do
		local x, z = L.pad(i)
		disc(pads, x, z, L.padRadius * 2 + 4, top * .5, Y + top * .25, palette.stoneShade, "Step" .. i).Material = Enum.Material.Cobblestone
		disc(pads, x, z, L.padRadius * 2 + 1.6, top - .2, Y + (top - .2) / 2, palette.stone, "Plinth" .. i).Material = Enum.Material.Brick
		disc(pads, x, z, L.padRadius * 2 + 2, .25, Y + top - .2, palette.gold, "PlinthTrim" .. i).Material = Enum.Material.Metal
		-- Plots that cover both roads (by the castle) get a gold ring.
		local glow = disc(pads, x, z, L.padRadius * 2 + .8, .14, Y + top - .09, if C.coversBoth(i) then palette.lamp else palette.rose, "Inlay" .. i)
		glow.Material = Enum.Material.Neon
		glow.CanQuery = false
		local p = disc(pads, x, z, L.padRadius * 2, .2, Y + top - .05, palette.pad, "Pad" .. i)
		p.Material = Enum.Material.Marble
		p:SetAttribute("Pad", i)
		-- Rose shrubs on the step, away from the road side.
		for k = 0, 3 do
			local a = k * math.pi / 2 + math.pi / 4
			local rx, rz = x + math.cos(a) * (L.padRadius + 1.5), z + math.sin(a) * (L.padRadius + 1.5)
			part(pads, {Name = "Shrub", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.2, 1.6), CFrame = CFrame.new(rx, Y + top * .5 + .45, rz), Color = palette.leaf, Material = Enum.Material.SmoothPlastic, CanCollide = false, CanQuery = false})
			part(pads, {Name = "ShrubRose", Shape = Enum.PartType.Ball, Size = Vector3.one * .55, CFrame = CFrame.new(rx, Y + top * .5 + 1, rz), Color = palette.rose, CanCollide = false, CanQuery = false})
		end
	end
end

local function buildCastle(world: Instance)
	local castle = Instance.new("Model")
	castle.Name = "Castle"
	castle.Parent = world
	local gx = L.gate.x
	local front, back, half, h, t = gx + 4, gx + 84, 56, 24, 6
	local function wall(name: string, size: Vector3, cf: CFrame)
		part(castle, {Name = name, Size = size, CFrame = cf, Color = palette.stone, Material = Enum.Material.Brick})
	end
	-- Front wall with the gate opening (z -10..10).
	wall("WallFrontN", Vector3.new(t, h, half - 10), CFrame.new(front, Y + h / 2, -(half + 10) / 2))
	wall("WallFrontS", Vector3.new(t, h, half - 10), CFrame.new(front, Y + h / 2, (half + 10) / 2))
	part(castle, {Name = "GateLintel", Size = Vector3.new(t + 2, 6, 24), CFrame = CFrame.new(front, Y + h - 3, 0), Color = palette.stoneShade, Material = Enum.Material.Marble})
	wall("WallBack", Vector3.new(t, h, half * 2), CFrame.new(back, Y + h / 2, 0))
	wall("WallN", Vector3.new(back - front, h, t), CFrame.new((front + back) / 2, Y + h / 2, -half))
	wall("WallS", Vector3.new(back - front, h, t), CFrame.new((front + back) / 2, Y + h / 2, half))
	part(castle, {Name = "Courtyard", Size = Vector3.new(back - front, .4, half * 2), CFrame = CFrame.new((front + back) / 2, Y + .1, 0), Color = palette.stoneShade, Material = Enum.Material.Pavement})
	-- Marble coping and merlons along every wall.
	local function battlements(ax: number, az: number, bx: number, bz: number, skip: ((number, number) -> boolean)?)
		local len = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
		slab(castle, ax, az, bx, bz, t + 1, 1, Y + h + .5, palette.stoneShade, "Coping").Material = Enum.Material.Marble
		local n = math.floor(len / 8)
		for i = 0, n do
			local f = (i + .5) / (n + 1)
			local x, z = ax + (bx - ax) * f, az + (bz - az) * f
			if not (skip and skip(x, z)) then
				part(castle, {Name = "Merlon", Size = Vector3.new(4, 3, 4), CFrame = CFrame.lookAt(Vector3.new(x, Y + h + 2.5, z), Vector3.new(bx, Y + h + 2.5, bz)) * CFrame.new(0, 0, 0),
					Color = palette.stone, Material = Enum.Material.Brick})
			end
		end
	end
	battlements(front, -half, front, half, function(_, z) return math.abs(z) < 14 end)
	battlements(back, -half, back, half)
	battlements(front, -half, back, -half)
	battlements(front, half, back, half)
	for _, p in ipairs({{front, -half}, {front, half}, {back, -half}, {back, half}}) do castleTower(castle, p[1], p[2], 16, 34) end
	castleTower(castle, back, 0, 20, 50) -- the keep, set into the back wall
	-- Front wall dressing: a plinth, a string course, buttresses, lit windows and roses.
	for side = -1, 1, 2 do
		local mid = side * (half + 10) / 2
		part(castle, {Name = "Plinth", Size = Vector3.new(t + 1.2, 2, half - 10), CFrame = CFrame.new(front, Y + 1, mid), Color = palette.stoneShade, Material = Enum.Material.Cobblestone})
		part(castle, {Name = "Course", Size = Vector3.new(t + .7, .8, half - 10), CFrame = CFrame.new(front, Y + h - 4, mid), Color = palette.stoneShade, Material = Enum.Material.Marble})
		for _, z in ipairs({30, 44}) do
			part(castle, {Name = "Buttress", Size = Vector3.new(2.4, h - 8, 3), CFrame = CFrame.new(front - 4, Y + (h - 8) / 2, side * z), Color = palette.stone, Material = Enum.Material.Brick})
			part(castle, {Name = "ButtressCap", Shape = Enum.PartType.Wedge, Size = Vector3.new(3.2, 2, 2.6), CFrame = CFrame.new(front - 4.1, Y + h - 7, side * z) * CFrame.Angles(0, math.rad(90), 0), Color = palette.stoneShade, Material = Enum.Material.Marble})
		end
		window(castle, CFrame.new(front - 3, Y + 12, side * 37) * CFrame.Angles(0, math.rad(90), 0), 2.4, 4.4, {palette.lamp, palette.lamp, palette.lamp}, palette.stoneShade)
		ivy(castle, CFrame.new(front - 3, Y + 1, side * 16.4) * CFrame.Angles(0, math.rad(90), 0), 3.4, 16, side + 2)
		ivy(castle, CFrame.new(front - 3, Y + 1, side * 47.6) * CFrame.Angles(0, math.rad(90), 0), 3, 11, side + 5)
	end
	-- Gate: pillars, a stone arch and the door; the client recolours the door as the gate loses hearts.
	for side = -1, 1, 2 do
		part(castle, {Name = "GatePillar", Size = Vector3.new(t + 3, h + 4, 4.6), CFrame = CFrame.new(front, Y + (h + 4) / 2, side * 12.2), Color = palette.stoneShade, Material = Enum.Material.Marble})
		part(castle, {Name = "GatePillarCap", Size = Vector3.new(t + 4, .8, 5.6), CFrame = CFrame.new(front, Y + h + 4.4, side * 12.2), Color = palette.stone, Material = Enum.Material.Marble})
		part(castle, {Name = "GateFinial", Shape = Enum.PartType.Ball, Size = Vector3.one * 2.6, CFrame = CFrame.new(front - 2, Y + h + 5.9, side * 12.2), Color = palette.gold, Material = Enum.Material.Metal})
		-- A lantern on each pillar.
		local lamp = CFrame.new(front - 5.3, Y + 11.5, side * 12.2)
		part(castle, {Name = "GateLamp", Size = Vector3.new(1.1, 1.7, 1.1), CFrame = lamp, Color = palette.lamp, Material = Enum.Material.Neon})
		for _, y in ipairs({-1, 1}) do part(castle, {Name = "GateLampCap", Size = Vector3.new(1.5, .3, 1.5), CFrame = lamp * CFrame.new(0, y, 0), Color = palette.iron, Material = Enum.Material.Metal}) end
		part(castle, {Name = "GateLampArm", Size = Vector3.new(1.4, .25, .25), CFrame = lamp * CFrame.new(.6, 1.2, 0), Color = palette.iron, Material = Enum.Material.Metal})
		-- Tall banners either side of the gate.
		banner(castle, CFrame.new(front - 3.3, Y + h - 4.6, side * 23.4) * CFrame.Angles(0, math.rad(90), 0), 6, 11, palette.silk)
	end
	-- The arch: wedge stones around a half circle, hiding the door's square corners.
	for i = 0, 12 do
		part(castle, {Name = "GateArch", Size = Vector3.new(if i % 2 == 0 then 2.9 else 2.6, 4.55, 3.8), Color = if i % 2 == 0 then palette.stone else palette.stoneShade, Material = Enum.Material.Marble,
			CFrame = CFrame.new(front - 2.85, Y + 8, 0) * CFrame.Angles(math.rad(i * 15 - 90), 0, 0) * CFrame.new(0, 11.9, 0)})
	end
	crest(castle, CFrame.new(front - 4.5, Y + 21, 0) * CFrame.Angles(0, math.rad(90), 0), 4)
	local door = part(castle, {Name = "GateDoor", Size = Vector3.new(2, h - 6, 20), CFrame = CFrame.new(front - 1, Y + (h - 6) / 2, 0), Color = palette.door})
	door.Material = Enum.Material.WoodPlanks
	for _, y in ipairs({4, 10, 15}) do
		part(castle, {Name = "DoorBand", Size = Vector3.new(2.2, .5, 20), CFrame = CFrame.new(front - 1.1, Y + y, 0), Color = palette.iron, Material = Enum.Material.Metal})
	end
	part(castle, {Name = "DoorSeam", Size = Vector3.new(2.1, h - 6, .18), CFrame = CFrame.new(front - 1.05, Y + (h - 6) / 2, 0), Color = palette.iron})
	for side = -1, 1, 2 do
		part(castle, {Name = "DoorHandle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.3, 1.6, 1.6), CFrame = CFrame.new(front - 2.3, Y + 7.4, side * 1.8), Color = palette.gold, Material = Enum.Material.Metal})
	end
	-- Hedges and flower beds before the wall.
	for side = -1, 1, 2 do
		for k = 0, 3 do
			local z = side * (18 + k * 9)
			part(castle, {Name = "Hedge", Size = Vector3.new(3, 2, 8), CFrame = CFrame.new(front - 7, Y + 1, z), Color = palette.foliage, Material = Enum.Material.Grass})
			part(castle, {Name = "HedgeTop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(8, 3, 3), CFrame = CFrame.new(front - 7, Y + 2, z) * CFrame.Angles(0, math.rad(90), 0), Color = palette.foliage, Material = Enum.Material.Grass})
			for r = -1, 1 do
				part(castle, {Name = "HedgeRose", Shape = Enum.PartType.Ball, Size = Vector3.one * .9, CFrame = CFrame.new(front - 8.2, Y + 2.5 + (r % 2) * .4, z + r * 2.4), Color = if r == 0 then palette.blossom else palette.rose, CastShadow = false})
			end
		end
	end
end

local function buildScenery(world: Instance)
	local scenery = Instance.new("Folder")
	scenery.Name = "Scenery"
	scenery.Parent = world
	-- Royal dais where the princess arrives.
	disc(scenery, L.spawn.x, L.spawn.z, 18, .5, Y + .25, palette.dais, "Dais").Material = Enum.Material.Marble
	disc(scenery, L.spawn.x, L.spawn.z, 12, .7, Y + .35, palette.padRim, "DaisTop").Material = Enum.Material.Marble
	disc(scenery, L.spawn.x, L.spawn.z, 18.6, .3, Y + .15, palette.gold, "DaisRim").Material = Enum.Material.Metal
	-- Trees, flowers and bushes never crowd a rose pad or a road.
	local function clear(x: number, z: number, r: number): boolean
		for i = 1, C.padCount do
			local px, pz = L.pad(i)
			if (px - x) ^ 2 + (pz - z) ^ 2 < (L.padRadius + r) ^ 2 then return false end
		end
		for lane = 1, 2 do
			for k = 0, 60 do
				local lx, lz = L.point(lane, k / 60)
				if (lx - x) ^ 2 + (lz - z) ^ 2 < (L.roadWidth / 2 + r) ^ 2 then return false end
			end
		end
		return (x - L.spawn.x) ^ 2 + (z - L.spawn.z) ^ 2 > (10 + r) ^ 2
	end
	-- Thornwood: trees outside the upper road; blossoms by the lake.
	local trees = {{-185, -66}, {-160, -74}, {-128, -56}, {-96, -50}, {-70, -54}, {-40, -68}, {-12, -64}, {18, -70}, {-150, -91}, {-100, -84}, {-55, -96}, {-5, -96},
		{-210, -40}, {-230, -90}, {30, -96}, {-176, -120}, {-120, -122}, {-70, -124}, {-20, -126}}
	for i, p in ipairs(trees) do if clear(p[1], p[2], 6) then tree(scenery, p[1], p[2], 1 + (i % 3) * .2, i % 4 == 0) end end
	for i, p in ipairs({{-185, 60}, {-160, 62}, {-30, 62}, {-8, 70}, {12, 64}, {-200, 110}, {20, 112}, {-120, 130}, {-60, 132}}) do
		if clear(p[1], p[2], 6) then tree(scenery, p[1], p[2], .9 + (i % 2) * .2, true) end
	end
	-- A few trees and flower beds on the meadow between the roads.
	for _, p in ipairs({{-150, -12}, {-128, 20}, {-12, -18}, {-4, 24}}) do if clear(p[1], p[2], 5) then tree(scenery, p[1], p[2], .8) end end
	local beds = {{-170, 0}, {-90, -6}, {-75, 12}, {-25, 2}, {20, -6}, {25, 10}, {45, -30}, {45, 30}, {-120, -36}, {-120, 36}, {-60, -58}, {-60, 58}, {-190, 30}, {-190, -30}}
	for i, p in ipairs(beds) do if clear(p[1], p[2], 4) then flowers(scenery, p[1], p[2], 9, i) end end
	-- Fireflies drift over the meadow; they show best once night falls.
	local field = part(scenery, {Name = "Fireflies", Size = Vector3.new(260, 6, 160), CFrame = CFrame.new(-80, Y + 5, 0), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false})
	local flies = Instance.new("ParticleEmitter")
	flies.Shape = Enum.ParticleEmitterShape.Box
	flies.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	flies.Color = ColorSequence.new(rgb(255, 238, 160))
	flies.LightEmission = 1
	flies.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(.5, .3), NumberSequenceKeypoint.new(1, 0)})
	flies.Lifetime = NumberRange.new(4, 7)
	flies.Rate = 26
	flies.Speed = NumberRange.new(.3, 1)
	flies.SpreadAngle = Vector2.new(180, 180)
	flies.Parent = field
end

-- Lamp posts along the roads, on the side away from the pads; they glow as night falls.
local function buildRoadLamps(world: Instance)
	local lamps = Instance.new("Folder")
	lamps.Name = "RoadLamps"
	lamps.Parent = world
	for lane = 1, 2 do
		for _, pos in ipairs({.08, .29, .52, .74, .93}) do
			local x, z, dx, dz = L.point(lane, pos)
			local nx, nz = -dz, dx
			if (nz > 0) == (z < 0) then nx, nz = -nx, -nz end
			local lx, lz = x + nx * 9, z + nz * 9
			standing(lamps, CFrame.new(lx, Y + .5, lz), 1, 1.4, palette.stoneShade, "LampBase").Material = Enum.Material.Marble
			standing(lamps, CFrame.new(lx, Y + 4, lz), 7, .45, rgb(70, 56, 78), "LampPost").Material = Enum.Material.Metal
			part(lamps, {Name = "LampCap", Size = Vector3.new(1.6, .35, 1.6), CFrame = CFrame.new(lx, Y + 8.6, lz), Color = rgb(70, 56, 78), Material = Enum.Material.Metal})
			local lamp = part(lamps, {Name = "Lamp", Size = Vector3.new(1, 1.2, 1), CFrame = CFrame.new(lx, Y + 7.9, lz), Color = palette.lamp, Material = Enum.Material.Neon})
			light(lamp, "PointLight", rgb(255, 214, 170), 20, 1)
		end
	end
end

-- Royal Dressing Room ----------------------------------------------------------------------
-- A marble hall in the castle courtyard: colonnades with garlands, chandeliers, a runway
-- to the mirror stage, and a station for each part of the wardrobe. Each station has a
-- ProximityPrompt whose "Station" attribute tells the client which panel to open, and a
-- glowing floor ring where to stand. Display models with a "Spin" attribute turn slowly
-- on each client.
local function face(x: number, z: number, fx: number, fz: number): CFrame
	local p = Vector3.new(x, Y, z)
	return CFrame.lookAt(p, p + Vector3.new(fx, 0, fz))
end
local floorY = Y + .6 -- top of the hall's marble floor

local function station(parent: Instance, cf: CFrame, key: string, label: string, action: string, accent: Color3, raise: number?)
	local anchor = part(parent, {Name = "Station_" .. key, Size = Vector3.new(2, 2, 2), CFrame = cf * CFrame.new(0, 3, -3), Transparency = 1, CanCollide = false})
	anchor:SetAttribute("Station", key)
	local spot = cf * CFrame.new(0, 0, -5)
	local ring = part(parent, {Name = "StationRing", Size = Vector3.new(5.8, .06, 5.8), CFrame = CFrame.new(spot.Position.X, floorY + .05, spot.Position.Z),
		Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false})
	ring:SetAttribute("Pulse", true)
	local glow = Instance.new("SurfaceGui")
	glow.Name = "Glow"
	glow.Face = Enum.NormalId.Top
	glow.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	glow.PixelsPerStud = 40
	glow.LightInfluence = 0
	glow.Brightness = 1.6
	glow.Parent = ring
	for i, r in ipairs({{.88, 14, .6}, {.66, 5, 1}}) do
		local circle = Instance.new("Frame")
		circle.AnchorPoint, circle.Position = Vector2.new(.5, .5), UDim2.fromScale(.5, .5)
		circle.Size = UDim2.fromScale(r[1], r[1])
		circle.BackgroundColor3, circle.BackgroundTransparency = accent, r[3]
		circle.Parent = glow
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(.5, 0)
		round.Parent = circle
		local edge = Instance.new("UIStroke")
		edge.Color, edge.Thickness = accent, r[2]
		edge.Parent = circle
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = label
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Station", key)
	prompt.Parent = anchor
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(180, 32)
	bb.StudsOffset = Vector3.new(0, raise or 7.5, 0)
	bb.MaxDistance = 80
	bb.Parent = anchor
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundColor3 = rgb(48, 36, 64)
	text.BackgroundTransparency = .2
	text.TextColor3 = rgb(255, 237, 248)
	text.FontFace = Theme.bold
	text.TextSize = 15
	text.Text = label
	text.Parent = bb
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = text
	local line = Instance.new("UIStroke")
	line.Color = accent
	line.Thickness = 1.5
	line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	line.Parent = text
end
local function gear(slot: string): {{id: string, color: Color3}}
	local out = {}
	for _, id in ipairs(C.gearOrder) do
		local g = C.gear[id]
		-- Endless Night, boutique and invite looks have displays of their own.
		if g.slot == slot and not g.endless and not g.pass and not g.invite then table.insert(out, {id = id, color = Color3.fromHex((g.color:gsub("#", "")))}) end
	end
	return out
end
local function display(parent: Instance, name: string, spin: number): Model
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("Spin", spin)
	m.Parent = parent
	return m
end

-- A small tiara for a display cushion, in the style of tiara `id`.
local function miniTiara(parent: Instance, cf: CFrame, id: string, color: Color3)
	local m = display(parent, "Tiara_" .. id, 30)
	local band = part(m, {Name = "Band", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.16, 1.5, 1.5), CFrame = cf * upright,
		Color = if id == "petal" then rgb(150, 200, 130) else palette.gold, Material = Enum.Material.Metal, Reflectance = .2})
	m.PrimaryPart = band
	if id == "forgetmenot" then
		Princess.circlet(function(props: {[string]: any}): BasePart return oval(part(m, props)) end, cf, 1.3, color)
		return
	end
	for i = 0, 4 do
		local a = math.rad(-64 + i * 32)
		local mid = i == 2
		local at = cf * CFrame.new(math.sin(a) * .62, 0, -math.cos(a) * .62)
		if id == "frost" then
			part(m, {Name = "Icicle", Size = Vector3.new(.14, if mid then .9 else .55, .14), CFrame = at * CFrame.new(0, if mid then .45 else .28, 0) * CFrame.Angles(0, math.rad(45), 0), Color = color:Lerp(Color3.new(1, 1, 1), .3), Material = Enum.Material.Glass, Transparency = .1})
		elseif id == "petal" then
			part(m, {Name = "Bloom", Shape = Enum.PartType.Ball, Size = Vector3.one * (if mid then .46 else .34), CFrame = at * CFrame.new(0, .14, 0), Color = color})
		elseif id == "starburst" then
			part(m, {Name = "StarSpike", Size = Vector3.new(.1, if mid then .6 else .42, .1), CFrame = at * CFrame.new(0, if mid then .3 else .21, 0), Color = palette.gold, Material = Enum.Material.Metal})
			part(m, {Name = "Star", Shape = Enum.PartType.Ball, Size = Vector3.one * (if mid then .32 else .24), CFrame = at * CFrame.new(0, if mid then .64 else .46, 0), Color = color, Material = Enum.Material.Neon})
		elseif id == "butterfly" then
			if i % 2 == 0 then
				for side = -1, 1, 2 do
					part(m, {Name = "Wing", Shape = Enum.PartType.Ball, Size = Vector3.new(.36, if mid then .55 else .42, .06),
						CFrame = at * CFrame.new(side * .16, .27, 0) * CFrame.Angles(0, 0, math.rad(-side * 25)), Color = color, Transparency = .15})
				end
			end
		elseif id == "nightstar" then
			if mid then
				for k = -3, 3 do
					local b = math.rad(180 + k * 33)
					part(m, {Name = "Crescent", Shape = Enum.PartType.Ball, Size = Vector3.one * (.24 - math.abs(k) * .035), CFrame = at * CFrame.new(math.cos(b) * .28, .6 + math.sin(b) * .28, 0), Color = rgb(255, 246, 214), Material = Enum.Material.Neon})
				end
			else
				part(m, {Name = "NightStar", Shape = Enum.PartType.Ball, Size = Vector3.one * .24, CFrame = at * CFrame.new(0, .4, 0), Color = color, Material = Enum.Material.Neon})
			end
		else
			part(m, {Name = "Leaf", Shape = Enum.PartType.Ball, Size = Vector3.new(.2, if mid then .6 else .42, .32), CFrame = at * CFrame.new(0, .24, 0), Color = color})
		end
	end
	part(m, {Name = "Gem", Shape = Enum.PartType.Ball, Size = Vector3.one * .32, CFrame = cf * CFrame.new(0, .22, -.62), Color = color, Material = Enum.Material.Neon})
	for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") then oval(p) end end
end

-- A dress form wearing gown `id` (the same design the princess wears), on a plinth at cf.
local function mannequin(parent: Instance, cf: CFrame, id: string, color: Color3)
	standing(parent, cf * CFrame.new(0, .3, 0), .6, 4.4, palette.marble, "Plinth").Material = Enum.Material.Marble
	standing(parent, cf * CFrame.new(0, .62, 0), .1, 4.6, palette.gold, "PlinthRim").Material = Enum.Material.Metal
	standing(parent, cf * CFrame.new(0, 4.6, 0), 8, .22, palette.gold, "Stand").Material = Enum.Material.Metal
	local base = cf.Position.Y + .7
	local waistY = base + 3.7
	local form = cf * CFrame.new(0, waistY - cf.Position.Y + 1, 0)
	part(parent, {Name = "Form", Size = Vector3.new(1.9, 1.9, 1), CFrame = form, Color = color})
	part(parent, {Name = "FormTop", Shape = Enum.PartType.Ball, Size = Vector3.new(.9, .5, .9), CFrame = form * CFrame.new(0, 1.1, 0), Color = palette.gold, Material = Enum.Material.Metal})
	local frame = {
		at = function(y: number): CFrame return CFrame.new(cf.Position.X, y, cf.Position.Z) * cf.Rotation end,
		topY = waistY, groundY = base, h = 3.62, waist = 1.05,
		chest = form * CFrame.new(0, .57, -.5), back = form * CFrame.new(0, .57, .5), chestW = 1.9, shoulderY = form.Position.Y + .95,
		arms = {{anchor = "left", cf = form * CFrame.new(-1.15, .6, 0), size = Vector3.new(.9, 1.8, .9)}, {anchor = "right", cf = form * CFrame.new(1.15, .6, 0), size = Vector3.new(.9, 1.8, .9)}},
	}
	Princess.gown(id, color, frame, function(props: {[string]: any}): BasePart
		local p = oval(part(parent, props))
		p.CanCollide = false
		return p
	end)
end

local function chandelier(parent: Instance, x: number, z: number, y: number, size: number)
	standing(parent, CFrame.new(x, (y + .6 + floorY + 16) / 2, z), floorY + 16 - y - .6, .18, palette.gold, "Chain").Material = Enum.Material.Metal
	local hub = part(parent, {Name = "ChandelierHub", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.1 * size, CFrame = CFrame.new(x, y, z), Color = palette.gold, Material = Enum.Material.Metal})
	-- An open ring of candles on four curved arms, with a rose at the hub.
	local r = 2.4 * size
	for i = 0, 11 do
		local a = CFrame.new(x, y - .3, z) * CFrame.Angles(0, i * math.pi / 6, 0)
		part(parent, {Name = "ChandelierRing", Size = Vector3.new(2 * r * math.tan(math.pi / 12) + .1, .28, .3), CFrame = a * CFrame.new(0, 0, r), Color = palette.gold, Material = Enum.Material.Metal})
		if i % 3 == 0 then
			part(parent, {Name = "ChandelierArm", Size = Vector3.new(.2, .2, r), CFrame = a * CFrame.new(0, .1, r / 2), Color = palette.gold, Material = Enum.Material.Metal, CastShadow = false})
		end
	end
	part(parent, {Name = "ChandelierRose", Shape = Enum.PartType.Ball, Size = Vector3.one * .8 * size, CFrame = CFrame.new(x, y - .75 * size, z), Color = palette.rose, CastShadow = false})
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local cx, cz = x + math.cos(a) * 2.4 * size, z + math.sin(a) * 2.4 * size
		standing(parent, CFrame.new(cx, y + .2, cz), .7, .32, palette.marble, "Candle")
		part(parent, {Name = "Flame", Shape = Enum.PartType.Ball, Size = Vector3.new(.28, .42, .28), CFrame = CFrame.new(cx, y + .75, cz), Color = palette.lamp, Material = Enum.Material.Neon})
		part(parent, {Name = "Crystal", Size = Vector3.new(.22, .7, .22), CFrame = CFrame.new(x + math.cos(a + .4) * r, y - .85, z + math.sin(a + .4) * r) * CFrame.Angles(0, math.rad(45), 0),
			Color = rgb(196, 206, 250), Material = Enum.Material.Glass, Transparency = .15, CastShadow = false})
	end
	light(hub, "PointLight", rgb(255, 214, 176), 26, .5)
end

local function buildDressingRoom(world: Instance)
	local room = Instance.new("Folder")
	room.Name = "DressingRoom"
	room.Parent = world
	local white, gold = palette.marble, palette.gold
	local x0, x1, z0, z1 = 80, 148, -44, 44
	-- Checkered marble floor.
	local tile = 8
	for x = x0, x1 - tile, tile do
		for z = z0, z1 - tile, tile do
			local even = ((x - x0) / tile + (z - z0) / tile) % 2 == 0
			part(room, {Name = "Tile", Size = Vector3.new(tile, .3, tile), CFrame = CFrame.new(x + tile / 2, floorY - .15, z + tile / 2),
				Color = if even then white else palette.marblePink, Material = Enum.Material.Marble, Reflectance = .04})
		end
	end
	-- Colonnades along both sides and the back, linked by garlands of roses.
	local function column(x: number, z: number)
		part(room, {Name = "ColumnBase", Size = Vector3.new(3, 1, 3), CFrame = CFrame.new(x, floorY + .5, z), Color = palette.stoneShade, Material = Enum.Material.Marble})
		standing(room, CFrame.new(x, floorY + 8, z), 14, 1.9, white, "Column").Material = Enum.Material.Marble
		part(room, {Name = "Capital", Size = Vector3.new(2.8, .9, 2.8), CFrame = CFrame.new(x, floorY + 15.4, z), Color = gold, Material = Enum.Material.Metal})
		for _, h in ipairs({1.3, 14.6}) do standing(room, CFrame.new(x, floorY + h, z), .3, 2.25, gold, "ColumnCollar").Material = Enum.Material.Metal end
		-- A lantern on a bracket, facing into the hall.
		local inward = if math.abs(z) > 45 then CFrame.new(0, 0, if z < 0 then 1.5 else -1.5) else CFrame.new(-1.5, 0, 0)
		local at = CFrame.new(x, floorY + 9, z) * inward
		local sconce = part(room, {Name = "Sconce", Size = Vector3.new(.7, 1.1, .7), CFrame = at, Color = palette.lamp, Material = Enum.Material.Neon, CastShadow = false})
		for _, h in ipairs({-.65, .65}) do part(room, {Name = "SconceCap", Size = Vector3.new(1, .2, 1), CFrame = at * CFrame.new(0, h, 0), Color = gold, Material = Enum.Material.Metal, CastShadow = false}) end
		light(sconce, "PointLight", palette.glow, 12, .35)
	end
	local function garland(a: Vector3, b: Vector3)
		for k = 0, 14 do
			local f = k / 14
			local at = a:Lerp(b, f) - Vector3.new(0, math.sin(f * math.pi) * 2.4, 0)
			local bloom = k % 3 == 1
			part(room, {Name = "Garland", Shape = Enum.PartType.Ball, Size = Vector3.one * (if bloom then .95 elseif k % 2 == 0 then 1.05 else .85), CFrame = CFrame.new(at) * CFrame.new(0, if bloom then -.2 else 0, 0),
				Color = if not bloom then palette.leaf elseif k % 2 == 0 then palette.blossom else palette.rose, CanCollide = false, CastShadow = false})
		end
	end
	local colX = {82, 94, 106, 118, 130, 142}
	for _, side in ipairs({-46, 46}) do
		for i, x in ipairs(colX) do
			column(x, side)
			if i > 1 then garland(Vector3.new(colX[i - 1], floorY + 14.6, side), Vector3.new(x, floorY + 14.6, side)) end
		end
		part(room, {Name = "Entablature", Size = Vector3.new(66, 1.4, 3.2), CFrame = CFrame.new(112, floorY + 16.5, side), Color = white, Material = Enum.Material.Marble})
	end
	local backZ = {-46, -30, -14, 14, 30, 46}
	for i, z in ipairs(backZ) do
		if math.abs(z) < 46 then column(148, z) end
		if i > 1 and not (backZ[i - 1] == -14 and z == 14) then garland(Vector3.new(148, floorY + 14.6, backZ[i - 1]), Vector3.new(148, floorY + 14.6, z)) end
	end
	part(room, {Name = "Entablature", Size = Vector3.new(3.2, 1.4, 95), CFrame = CFrame.new(148, floorY + 16.5, 0), Color = white, Material = Enum.Material.Marble})
	-- Gold trim under the stone, panelled walls, stained glass and banners.
	for _, side in ipairs({-46, 46}) do
		part(room, {Name = "Trim", Size = Vector3.new(66, .25, 3.4), CFrame = CFrame.new(112, floorY + 15.95, side), Color = gold, Material = Enum.Material.Metal})
	end
	part(room, {Name = "Trim", Size = Vector3.new(3.4, .25, 95), CFrame = CFrame.new(148, floorY + 15.95, 0), Color = gold, Material = Enum.Material.Metal})
	local stained = {rgb(150, 100, 125), rgb(122, 106, 148), rgb(100, 122, 148), palette.lamp}
	local function wallDressing(cf: CFrame, length: number)
		part(room, {Name = "Panel", Size = Vector3.new(length, 3.6, .5), CFrame = cf * CFrame.new(0, 1.8, 0), Color = palette.marblePink, Material = Enum.Material.Marble})
		part(room, {Name = "PanelRail", Size = Vector3.new(length, .3, .8), CFrame = cf * CFrame.new(0, 3.7, 0), Color = gold, Material = Enum.Material.Metal})
	end
	for _, side in ipairs({-1, 1}) do
		local wall = face(114, side * 52.8, 0, -side)
		wallDressing(wall * CFrame.new(0, floorY - Y, 0), 74)
		for i, x in ipairs({88, 100, 112, 124, 136}) do
			local at = face(x, side * 52.9, 0, -side)
			if i % 2 == 1 then window(room, at * CFrame.new(0, 9.4, 0), 4, 6.5, stained, palette.stoneShade)
			else banner(room, at * CFrame.new(0, 14.4, -.2), 4.4, 7.4, if i == 2 then palette.drape else palette.silk) end
		end
		wallDressing(face(150.8, side * 31, -1, 0) * CFrame.new(0, floorY - Y, 0), 42)
		wallDressing(face(77.5, side * 32, 1, 0) * CFrame.new(0, floorY - Y, 0), 40)
		window(room, face(77.1, side * 22, 1, 0) * CFrame.new(0, 9.4, 0), 4, 6.5, stained, palette.stoneShade)
		banner(room, face(77.3, side * 30, 1, 0) * CFrame.new(0, 14.4, 0), 4.4, 7.4, palette.silk)
		window(room, face(77.1, side * 38, 1, 0) * CFrame.new(0, 9.4, 0), 4, 6.5, stained, palette.stoneShade)
		window(room, face(150.9, side * 22, -1, 0) * CFrame.new(0, 9.4, 0), 4, 6.5, stained, palette.stoneShade)
		window(room, face(150.9, side * 38, -1, 0) * CFrame.new(0, 9.4, 0), 4, 6.5, stained, palette.stoneShade)
		ivy(room, face(150.9, side * 30, -1, 0) * CFrame.new(0, 3.6, 0), 4, 17, side + 3)
		ivy(room, face(94, side * 52.9, 0, -side) * CFrame.new(0, 3.6, 0), 4, 17, side + 7)
		ivy(room, face(130, side * 52.9, 0, -side) * CFrame.new(0, 3.6, 0), 4, 17, side + 4)
	end
	-- Cross beams carry the chandeliers.
	for _, x in ipairs({100, 124}) do
		part(room, {Name = "CrossBeam", Size = Vector3.new(1.6, 1.2, 92), CFrame = CFrame.new(x, floorY + 16.6, 0), Color = white, Material = Enum.Material.Marble})
	end
	chandelier(room, 100, 0, floorY + 12.5, 1.1)
	chandelier(room, 124, 0, floorY + 12.5, 1.1)
	chandelier(room, 100, -26, floorY + 13.5, .8)
	chandelier(room, 100, 26, floorY + 13.5, .8)
	chandelier(room, 124, -26, floorY + 13.5, .8)
	chandelier(room, 124, 26, floorY + 13.5, .8)
	-- Rose petals drifting down through the hall.
	local sky = part(room, {Name = "PetalSky", Size = Vector3.new(60, 1, 84), CFrame = CFrame.new(114, floorY + 17, 0), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false})
	local petals = Instance.new("ParticleEmitter")
	petals.Shape = Enum.ParticleEmitterShape.Box
	petals.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	petals.Color = ColorSequence.new(rgb(250, 170, 206), rgb(255, 222, 238))
	petals.Size = NumberSequence.new(.35)
	petals.Squash = NumberSequence.new(-.5)
	petals.Lifetime = NumberRange.new(8, 11)
	petals.Rate = 9
	petals.Speed = NumberRange.new(1, 2)
	petals.EmissionDirection = Enum.NormalId.Bottom
	petals.Rotation = NumberRange.new(0, 360)
	petals.RotSpeed = NumberRange.new(-60, 60)
	petals.Acceleration = Vector3.new(.4, 0, .2)
	petals.Parent = sky

	-- Runway from the portal to the mirror stage.
	part(room, {Name = "Runway", Size = Vector3.new(36, .12, 7), CFrame = CFrame.new(106, floorY + .06, 0), Color = palette.carpet, Material = Enum.Material.Carpet})
	for side = -1, 1, 2 do
		part(room, {Name = "RunwayEdge", Size = Vector3.new(36, .14, .4), CFrame = CFrame.new(106, floorY + .07, side * 3.6), Color = gold, Material = Enum.Material.Metal})
	end
	for x = 91, 121, 3.75 do
		part(room, {Name = "RunwayDiamond", Size = Vector3.new(1, .14, 1), CFrame = CFrame.new(x, floorY + .065, 0) * CFrame.Angles(0, math.rad(45), 0), Color = gold, Material = Enum.Material.Metal, CastShadow = false})
	end
	for x = 92, 120, 7 do
		for side = -1, 1, 2 do
			part(room, {Name = "RunwayLight", Shape = Enum.PartType.Ball, Size = Vector3.one * .5, CFrame = CFrame.new(x, floorY + .2, side * 4.3), Color = palette.lamp, Material = Enum.Material.Neon})
		end
	end
	-- Mirror stage and the great mirror on the back wall. Its glass is a painted sheen: a real
	-- reflection here only mirrors the bright sky, which read as a blank white panel.
	local function mirrorGlass(p: BasePart)
		local sheen = Instance.new("SurfaceGui")
		sheen.Face = Enum.NormalId.Left
		sheen.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sheen.PixelsPerStud = 20
		sheen.LightInfluence = .35
		sheen.Parent = p
		local pane = Instance.new("Frame")
		pane.Size = UDim2.fromScale(1, 1)
		pane.BackgroundColor3 = rgb(255, 255, 255)
		pane.BackgroundTransparency = .15
		pane.BorderSizePixel = 0
		pane.ClipsDescendants = true
		pane.Parent = sheen
		local tone = Instance.new("UIGradient")
		tone.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, rgb(142, 172, 232)), ColorSequenceKeypoint.new(.55, rgb(196, 176, 236)), ColorSequenceKeypoint.new(1, rgb(240, 172, 208))})
		tone.Rotation = 70
		tone.Parent = pane
		for _, k in ipairs({{.3, .16}, {.52, .05}}) do
			local shine = Instance.new("Frame")
			shine.AnchorPoint, shine.Position = Vector2.new(.5, .5), UDim2.fromScale(k[1], .5)
			shine.Size = UDim2.fromScale(k[2], 1.6)
			shine.Rotation = 24
			shine.BackgroundColor3 = rgb(255, 255, 255)
			shine.BackgroundTransparency = .72
			shine.BorderSizePixel = 0
			shine.Parent = pane
		end
	end
	disc(room, 132, 0, 17, .3, floorY + .15, gold, "MirrorStageRim").Material = Enum.Material.Metal
	disc(room, 132, 0, 16, .5, floorY + .3, palette.dais, "MirrorStage").Material = Enum.Material.Marble
	disc(room, 132, 0, 9, .54, floorY + .32, palette.marblePink, "MirrorStageStar").Material = Enum.Material.Marble
	part(room, {Name = "GreatMirrorFrame", Size = Vector3.new(.8, 18, 13), CFrame = CFrame.new(143.6, floorY + 9.5, 0), Color = gold, Material = Enum.Material.Metal})
	mirrorGlass(part(room, {Name = "GreatMirror", Size = Vector3.new(.3, 16.4, 11.4), CFrame = CFrame.new(143.15, floorY + 9.5, 0), Color = rgb(170, 188, 226), Material = Enum.Material.Glass, Reflectance = .2}))
	part(room, {Name = "GreatMirrorCrest", Shape = Enum.PartType.Ball, Size = Vector3.new(.8, 3, 3), CFrame = CFrame.new(143.4, floorY + 19, 0), Color = palette.roof, Material = Enum.Material.Metal})
	crest(room, face(142.7, 0, -1, 0) * CFrame.new(0, floorY - Y + 19, 0), 3.4)
	for side = -1, 1, 2 do
		local holder = part(room, {Name = "Spotlight", Size = Vector3.new(1, 1, 1.6), CFrame = CFrame.lookAt(Vector3.new(124, floorY + 15.6, side * 44), Vector3.new(132, floorY, 0)), Color = rgb(70, 56, 78), Material = Enum.Material.Metal})
		local spot = light(holder, "SpotLight", rgb(255, 234, 246), 60, 1.2);
		(spot :: any).Angle = 26
		-- Curtains framing the mirror.
		for k = 0, 3 do
			standing(room, CFrame.new(143, floorY + 8.6, side * (6.2 + k * .95)), 17, 1.15, if k % 2 == 0 then palette.drape else palette.drape:Lerp(palette.silk, .3), "Curtain").Material = Enum.Material.Carpet
		end
		part(room, {Name = "CurtainTie", Size = Vector3.new(1.4, .5, 4.3), CFrame = CFrame.new(142.8, floorY + 6, side * 7.6), Color = gold, Material = Enum.Material.Metal})
	end
	station(room, face(132, 0, -1, 0), "pose", "Royal Runway", "Strike a pose", rgb(255, 150, 200))

	-- Tiara Vanity.
	local cf = face(96, -38, 0, 1)
	part(room, {Name = "VanityTable", Size = Vector3.new(8, .5, 3.4), CFrame = cf * CFrame.new(0, 3.2, 0), Color = white, Material = Enum.Material.Marble})
	part(room, {Name = "VanitySkirt", Size = Vector3.new(7.8, 2.6, 3.2), CFrame = cf * CFrame.new(0, 1.7, 0), Color = palette.marblePink, Material = Enum.Material.SmoothPlastic})
	part(room, {Name = "VanityTrim", Size = Vector3.new(8.2, .3, .2), CFrame = cf * CFrame.new(0, 2.9, -1.75), Color = gold, Material = Enum.Material.Metal})
	part(room, {Name = "VanityMirror", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.3, 5, 5), CFrame = cf * CFrame.new(0, 7, 1.2) * CFrame.Angles(0, math.rad(90), 0),
		Color = rgb(210, 234, 248), Material = Enum.Material.Glass, Reflectance = .4})
	part(room, {Name = "VanityFrame", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.2, 5.8, 5.8), CFrame = cf * CFrame.new(0, 7, 1.4) * CFrame.Angles(0, math.rad(90), 0), Color = gold, Material = Enum.Material.Metal})
	standing(room, cf * CFrame.new(0, 1.1, -3.4), 2.2, 2.2, palette.roof, "Stool").Material = Enum.Material.SmoothPlastic
	-- Cushions spread evenly along the table, however many tiaras there are.
	local tiaras = gear("tiara")
	local step = math.min(2.6, 7.4 / #tiaras)
	for i, g in ipairs(tiaras) do
		local at = cf * CFrame.new((i - (#tiaras + 1) / 2) * step, 3.65, -.2)
		part(room, {Name = "Cushion", Size = Vector3.new(step - .12, .45, 1.9), CFrame = at, Color = palette.velvet, Material = Enum.Material.SmoothPlastic})
		miniTiara(room, at * CFrame.new(0, .4, 0), g.id, g.color)
	end
	-- The invite reward, on a stand of its own beside the table.
	standing(room, cf * CFrame.new(5.5, 1.75 + (floorY - Y), -.2), 3.5, 1.3, white, "Pedestal").Material = Enum.Material.Marble
	part(room, {Name = "Cushion", Size = Vector3.new(1.7, .4, 1.7), CFrame = cf * CFrame.new(5.5, 3.7 + (floorY - Y), -.2), Color = palette.velvet, Material = Enum.Material.SmoothPlastic})
	miniTiara(room, cf * CFrame.new(5.5, 4.05 + (floorY - Y), -.2), "forgetmenot", Color3.fromHex((C.gear.forgetmenot.color:gsub("#", ""))))
	station(room, cf, "hair", "Hair & Tiara Vanity", "Do your hair", rgb(255, 214, 123))
	-- Gown Gallery: a dress form for every gown.
	cf = face(119, -38, 0, 1)
	part(room, {Name = "GalleryArch", Size = Vector3.new(30, 1, 1.2), CFrame = cf * CFrame.new(0, 11, 6.2), Color = gold, Material = Enum.Material.Metal})
	for side = -1, 1, 2 do standing(room, cf * CFrame.new(side * 14.8, 5.5, 6.2), 11, .7, gold, "GalleryPost").Material = Enum.Material.Metal end
	for k = 0, 21 do
		standing(room, cf * CFrame.new((k - 10.5) * 1.34, 6, 6.8), 9.8, 1.6, if k % 2 == 0 then palette.drape else palette.drape:Lerp(palette.silk, .3), "GalleryDrape").Material = Enum.Material.Carpet
	end
	local gowns = gear("dress")
	local gap = math.min(6.8, 28.6 / #gowns)
	for i, g in ipairs(gowns) do
		mannequin(room, cf * CFrame.new((i - (#gowns + 1) / 2) * gap, floorY - Y, 0), g.id, g.color)
	end
	station(room, cf, "dress", "Gown Gallery", "Try on gowns", rgb(186, 162, 236))
	-- Slipper Wall.
	cf = face(96, 38, 0, -1)
	part(room, {Name = "ShoeCabinet", Size = Vector3.new(10, 8, 1), CFrame = cf * CFrame.new(0, 4.6, 1.2), Color = white, Material = Enum.Material.Marble})
	part(room, {Name = "CabinetCrown", Size = Vector3.new(10.6, .6, 1.6), CFrame = cf * CFrame.new(0, 8.8, 1), Color = gold, Material = Enum.Material.Metal})
	for s = 1, 2 do part(room, {Name = "Shelf", Size = Vector3.new(9.6, .3, 1.8), CFrame = cf * CFrame.new(0, s * 2.7 + .4, .2), Color = gold, Material = Enum.Material.Metal}) end
	local shoes = gear("shoes")
	local shoeStep = math.min(3.2, 9 / #shoes)
	for i, g in ipairs(shoes) do
		local x = (i - (#shoes + 1) / 2) * shoeStep
		for s = 1, 2 do
			local tall = g.id == "boots"
			local glass = g.id == "glass"
			for pair = -1, 1, 2 do
				part(room, {Name = "Shoe", Size = Vector3.new(.55, if tall then 1.2 else .45, 1.1), CFrame = cf * CFrame.new(x + pair * .35, s * 2.7 + .55 + (if tall then .6 else .22), .2),
					Color = g.color, Material = if glass then Enum.Material.Glass else Enum.Material.SmoothPlastic, Transparency = if glass then .15 else 0})
			end
			part(room, {Name = "ShoeBow", Shape = Enum.PartType.Ball, Size = Vector3.new(.9, .3, .3), CFrame = cf * CFrame.new(x, s * 2.7 + .95, -.3), Color = g.color:Lerp(Color3.new(1, 1, 1), .4)})
		end
	end
	standing(room, cf * CFrame.new(0, 1, -3.4), 2, 3.4, palette.velvet, "Ottoman").Material = Enum.Material.SmoothPlastic
	station(room, cf, "shoes", "Slipper Wall", "Try on slippers", rgb(158, 230, 238))
	-- Charm Case.
	cf = face(119, 38, 0, -1)
	part(room, {Name = "CasePedestal", Size = Vector3.new(8, 3, 3.4), CFrame = cf * CFrame.new(0, 1.5 + (floorY - Y), 0), Color = white, Material = Enum.Material.Marble})
	part(room, {Name = "CaseTrim", Size = Vector3.new(8.2, .3, 3.6), CFrame = cf * CFrame.new(0, 3.1 + (floorY - Y), 0), Color = gold, Material = Enum.Material.Metal})
	part(room, {Name = "CaseGlass", Size = Vector3.new(7.6, 2.8, 3), CFrame = cf * CFrame.new(0, 4.7 + (floorY - Y), 0), Color = rgb(226, 242, 252), Material = Enum.Material.Glass, Transparency = .65})
	local charms = gear("charm")
	local charmStep = math.min(1.8, 7 / #charms)
	for i, g in ipairs(charms) do
		local at = cf * CFrame.new((i - (#charms + 1) / 2) * charmStep, 4.3 + (floorY - Y), 0)
		local m = display(room, "Charm_" .. g.id, 45)
		local gem
		if g.id == "lantern" then
			part(m, {Name = "Cap", Size = Vector3.new(.7, .14, .7), CFrame = at * CFrame.new(0, .5, 0), Color = gold, Material = Enum.Material.Metal})
			gem = part(m, {Name = "Lantern", Size = Vector3.new(.55, .8, .55), CFrame = at, Color = g.color, Material = Enum.Material.Neon})
		elseif g.id == "mirror" then
			part(m, {Name = "Frame", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.12, 1, 1), CFrame = at * CFrame.Angles(0, math.rad(90), 0), Color = gold, Material = Enum.Material.Metal})
			gem = part(m, {Name = "Mirror", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.14, .78, .78), CFrame = at * CFrame.Angles(0, math.rad(90), 0), Color = g.color, Material = Enum.Material.Glass, Reflectance = .4})
		elseif g.id == "wish" then
			gem = part(m, {Name = "Star", Shape = Enum.PartType.Ball, Size = Vector3.one * .5, CFrame = at, Color = g.color, Material = Enum.Material.Neon})
			for k = 0, 4 do
				part(m, {Name = "StarPoint", Size = Vector3.new(.16, .42, .1), CFrame = at * CFrame.Angles(0, 0, k * math.pi * 2 / 5) * CFrame.new(0, .32, 0), Color = g.color, Material = Enum.Material.Neon})
			end
		elseif g.id == "locket" then
			for side = -1, 1, 2 do
				part(m, {Name = "Heart", Shape = Enum.PartType.Ball, Size = Vector3.new(.42, .42, .16), CFrame = at * CFrame.new(side * .15, .1, 0), Color = palette.gold, Material = Enum.Material.Metal})
			end
			gem = part(m, {Name = "HeartTip", Size = Vector3.new(.34, .34, .16), CFrame = at * CFrame.new(0, -.1, 0) * CFrame.Angles(0, 0, math.rad(45)), Color = palette.gold, Material = Enum.Material.Metal})
			part(m, {Name = "LocketGem", Shape = Enum.PartType.Ball, Size = Vector3.one * .18, CFrame = at * CFrame.new(0, .04, -.1), Color = g.color, Material = Enum.Material.Neon})
		else
			gem = part(m, {Name = "Gem", Shape = Enum.PartType.Ball, Size = Vector3.one * .8, CFrame = at, Color = g.color, Material = if g.id == "brooch" then Enum.Material.Glass else Enum.Material.Neon})
		end
		m.PrimaryPart = gem
		if i == 1 then light(gem, "PointLight", g.color, 10, 1) end
	end
	station(room, cf, "charm", "Charm Case", "Try on charms", rgb(241, 171, 222))
	-- Crown Pedestals: one crown per play style.
	cf = face(142, -24, -1, 0)
	for i, id in ipairs(C.heroOrder) do
		local hero = C.heroes[id]
		local hc = Color3.fromHex((hero.color:gsub("#", "")))
		local at = cf * CFrame.new((i - (#C.heroOrder + 1) / 2) * 2.9, 0, 0)
		standing(room, at * CFrame.new(0, floorY - Y + 2, 0), 4, 2.2, white, "Pedestal").Material = Enum.Material.Marble
		standing(room, at * CFrame.new(0, floorY - Y + 4.1, 0), .3, 2.6, gold, "PedestalTop").Material = Enum.Material.Metal
		part(room, {Name = "CrownDome", Shape = Enum.PartType.Ball, Size = Vector3.one * 2.6, CFrame = at * CFrame.new(0, floorY - Y + 5.4, 0), Color = rgb(230, 244, 255), Material = Enum.Material.Glass, Transparency = .75, CanCollide = false})
		local m = display(room, "Crown_" .. id, 25)
		local ring = part(m, {Name = "CrownBand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.55, 1.5, 1.5), CFrame = at * CFrame.new(0, floorY - Y + 4.9, 0) * upright, Color = gold, Material = Enum.Material.Metal, Reflectance = .2})
		m.PrimaryPart = ring
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2
			part(m, {Name = "CrownPoint", Size = Vector3.new(.2, .55, .2), CFrame = at * CFrame.new(math.cos(a) * .62, floorY - Y + 5.4, math.sin(a) * .62) * CFrame.Angles(0, math.rad(45), 0), Color = gold, Material = Enum.Material.Metal})
			part(m, {Name = "CrownJewel", Shape = Enum.PartType.Ball, Size = Vector3.one * .22, CFrame = at * CFrame.new(math.cos(a) * .62, floorY - Y + 5.75, math.sin(a) * .62), Color = hc:Lerp(Color3.new(1, 1, 1), .25), Material = Enum.Material.Neon})
		end
		local emblem = part(m, {Name = "Emblem_" .. id, Shape = Enum.PartType.Ball, Size = Vector3.one * .55, CFrame = at * CFrame.new(0, floorY - Y + 4.9, -.78), Color = hc:Lerp(Color3.new(1, 1, 1), .2), Material = Enum.Material.Neon})
		light(emblem, "PointLight", hc, 9, 1)
		local plate = part(room, {Name = "CrownPlate", Size = Vector3.new(2, .6, .1), CFrame = at * CFrame.new(0, floorY - Y + 2.6, -1.15), Color = gold, Material = Enum.Material.Metal})
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.PixelsPerStud = 60
		sg.Parent = plate
		local name = Instance.new("TextLabel")
		name.Size = UDim2.fromScale(1, 1)
		name.BackgroundTransparency = 1
		name.FontFace = Theme.bold
		name.TextScaled = true
		name.TextColor3 = rgb(80, 52, 82)
		name.Text = hero.name
		name.Parent = sg
	end
	station(room, cf, "hero", "Crown Pedestals", "Choose your crown", rgb(255, 214, 123))
	-- Royal Workshop.
	cf = face(142, 24, -1, 0)
	part(room, {Name = "WorkTable", Size = Vector3.new(7, 3, 3.5), CFrame = cf * CFrame.new(0, 1.5 + (floorY - Y), 0), Color = palette.trunk, Material = Enum.Material.WoodPlanks})
	part(room, {Name = "Forge", Size = Vector3.new(2.4, 2.4, 2.4), CFrame = cf * CFrame.new(2.2, 4.2 + (floorY - Y), .5), Color = rgb(70, 56, 78), Material = Enum.Material.Slate})
	local ember = part(room, {Name = "ForgeFire", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.4, CFrame = cf * CFrame.new(2.2, 4.2 + (floorY - Y), -.7), Color = rgb(255, 170, 110), Material = Enum.Material.Neon})
	light(ember, "PointLight", rgb(255, 170, 110), 12, 1.4)
	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(rgb(255, 200, 120))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(.15, 0)
	sparks.Lifetime = NumberRange.new(.4, .9)
	sparks.Rate = 8
	sparks.Speed = NumberRange.new(2, 4)
	sparks.SpreadAngle = Vector2.new(30, 30)
	sparks.Acceleration = Vector3.new(0, -6, 0)
	sparks.Parent = ember
	standing(room, cf * CFrame.new(-2, 3.6 + (floorY - Y), 0), 1.6, 1.2, palette.roof, "Spool").Material = Enum.Material.SmoothPlastic
	part(room, {Name = "Blueprint", Size = Vector3.new(2, .1, 1.4), CFrame = cf * CFrame.new(-.2, 3.1 + (floorY - Y), -.4), Color = rgb(160, 200, 245)})
	station(room, cf, "tree", "Royal Workshop", "Unlock towers and outfits", rgb(255, 176, 120))
	-- War Table: choose the run's tower loadout.
	cf = face(88, -26, 1, 0)
	part(room, {Name = "WarTable", Size = Vector3.new(7, 3, 4.4), CFrame = cf * CFrame.new(0, 1.5 + (floorY - Y), 0), Color = palette.trunk, Material = Enum.Material.WoodPlanks})
	part(room, {Name = "WarMap", Size = Vector3.new(6.4, .2, 3.8), CFrame = cf * CFrame.new(0, 3.1 + (floorY - Y), 0), Color = palette.grass, Material = Enum.Material.SmoothPlastic})
	for i, id in ipairs({"damage", "utility", "troops", "damage", "troops"}) do
		standing(room, cf * CFrame.new(-2.4 + (i - 1) * 1.2, 3.7 + (floorY - Y), (i % 2) * .8 - .4), 1, .7, Color3.fromHex((C.families[id].color:gsub("#", ""))), "TowerPiece")
	end
	station(room, cf, "towers", "War Table", "Choose your towers", rgb(169, 189, 245))
	-- Hall of Nights, between the slippers and the charms: the leaderboard, with the
	-- Endless Night looks on show beneath it.
	cf = face(108, 41, 0, -1)
	local function lookColor(id: string): Color3 return Color3.fromHex((C.gear[id].color:gsub("#", ""))) end
	mannequin(room, cf * CFrame.new(3.6, floorY - Y, 0), "nightfall", lookColor("nightfall"))
	mannequin(room, cf * CFrame.new(-3.6, floorY - Y, 0), "aurora", lookColor("aurora"))
	standing(room, cf * CFrame.new(0, 2 + (floorY - Y), -1.6), 4, 1.5, white, "Pedestal").Material = Enum.Material.Marble
	part(room, {Name = "Cushion", Size = Vector3.new(1.7, .4, 1.7), CFrame = cf * CFrame.new(0, 4.2 + (floorY - Y), -1.6), Color = palette.velvet})
	miniTiara(room, cf * CFrame.new(0, 4.55 + (floorY - Y), -1.6), "nightstar", lookColor("nightstar"))
	part(room, {Name = "BoardFrame", Size = Vector3.new(13.6, 6.8, .5), CFrame = cf * CFrame.new(0, 11.6 + (floorY - Y), 2.4), Color = gold, Material = Enum.Material.Metal})
	local board = part(room, {Name = "Leaderboard", Size = Vector3.new(13, 6.2, .3), CFrame = cf * CFrame.new(0, 11.6 + (floorY - Y), 2.1), Color = rgb(44, 38, 82)})
	part(room, {Name = "BoardMoon", Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, .8), CFrame = cf * CFrame.new(0, 15.3 + (floorY - Y), 2.3), Color = rgb(255, 244, 206), Material = Enum.Material.Neon})
	local bg = Instance.new("SurfaceGui")
	bg.Face = Enum.NormalId.Front
	bg.PixelsPerStud = 50
	bg.LightInfluence = .2
	bg.MaxDistance = 120
	bg.Parent = board
	local rows = Instance.new("Frame")
	rows.Name = "BoardRows"
	rows.Size = UDim2.fromScale(1, 1)
	rows.BackgroundTransparency = 1
	rows.Parent = bg
	for i = 0, 5 do
		local line = Instance.new("TextLabel")
		line.Name = "Row" .. i
		line.Size = UDim2.new(1, -40, 0, if i == 0 then 58 else 44)
		line.Position = UDim2.fromOffset(20, if i == 0 then 6 else 66 + (i - 1) * 47)
		line.BackgroundTransparency = 1
		line.FontFace = if i == 0 then Theme.display else Theme.bold
		line.TextSize = if i == 0 then 46 else 34
		line.TextTruncate = Enum.TextTruncate.AtEnd
		line.TextColor3 = if i == 0 then rgb(255, 214, 236) elseif i == 1 then rgb(255, 224, 150) else rgb(240, 234, 255)
		line.Text = if i == 0 then "Best Waves Worldwide" else ""
		line.Parent = rows
	end
	station(room, cf, "board", "Hall of Nights", "See the leaderboard", rgb(180, 188, 255), 3.4)
	-- Royal Boutique: its gowns on dress forms, and a gift counter. The stall opens once one
	-- of its passes exists on the experience; Studio always shows it, for trying things on.
	local studio = game:GetService("RunService"):IsStudio()
	local function onSale(key) return C.passes[key].id > 0 or studio end
	local open = false
	for _, key in ipairs(C.passOrder) do open = open or onSale(key) end
	if open then
		cf = face(134, 40, 0, -1)
		if onSale("swan") then mannequin(room, cf * CFrame.new(4, floorY - Y, 0), "swan", lookColor("swan")) end
		if onSale("blossom") then mannequin(room, cf * CFrame.new(-4, floorY - Y, 0), "blossom", lookColor("blossom")) end
		part(room, {Name = "Awning", Size = Vector3.new(15, .5, 5), CFrame = cf * CFrame.new(0, 9.6 + (floorY - Y), .6) * CFrame.Angles(math.rad(-14), 0, 0), Color = palette.rose})
		for k = -3, 3 do
			oval(part(room, {Name = "AwningScallop", Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 1.5, .5), CFrame = cf * CFrame.new(k * 2.14, 8.9 + (floorY - Y), -1.8), Color = if k % 2 == 0 then palette.rose else white}))
		end
		for side = -1, 1, 2 do standing(room, cf * CFrame.new(side * 7.2, 4.8 + (floorY - Y), 2.6), 9.6, .4, gold, "AwningPost").Material = Enum.Material.Metal end
		for k, gift in ipairs({{0, 1.5, palette.roof}, {.5, 1, palette.rose}, {-.2, .8, palette.glow}}) do
			local y = ({.75, 2, 2.9})[k]
			part(room, {Name = "Gift", Size = Vector3.one * gift[2] :: any, CFrame = cf * CFrame.new(gift[1] :: any * .3, y + (floorY - Y), -.8) * CFrame.Angles(0, k * .5, 0), Color = gift[3] :: any})
		end
		part(room, {Name = "GiftBow", Shape = Enum.PartType.Ball, Size = Vector3.new(.9, .4, .4), CFrame = cf * CFrame.new(0, 3.45 + (floorY - Y), -.8), Color = gold, Material = Enum.Material.Metal})
		station(room, cf, "shop", "Royal Boutique", "Browse boutique looks", rgb(255, 170, 205), 9.6)
	end
	-- Fashion Show bell beside the runway, and the pet judges' table across from it.
	cf = face(110, 14, 0, -1)
	-- A bronze bell in a rose-wreathed marble frame; darker than the palette's gold, so the
	-- hall's light picks out its curve instead of bleaching it.
	local lift = floorY - Y
	standing(room, cf * CFrame.new(0, .2 + lift, 0), .4, 5, palette.marblePink, "BellBase").Material = Enum.Material.Marble
	standing(room, cf * CFrame.new(0, .55 + lift, 0), .4, 4.2, white, "BellBase").Material = Enum.Material.Marble
	for side = -1, 1, 2 do
		standing(room, cf * CFrame.new(side * 1.6, 3.5 + lift, 0), 5.6, .5, white, "BellPost").Material = Enum.Material.Marble
		for _, y in ipairs({.95, 6.2}) do standing(room, cf * CFrame.new(side * 1.6, y + lift, 0), .3, .8, gold, "BellPostCap").Material = Enum.Material.Metal end
		part(room, {Name = "BellFinial", Shape = Enum.PartType.Ball, Size = Vector3.one * .7, CFrame = cf * CFrame.new(side * 1.6, 6.95 + lift, 0), Color = gold, Material = Enum.Material.Metal})
	end
	part(room, {Name = "BellBeam", Size = Vector3.new(3.6, .4, .5), CFrame = cf * CFrame.new(0, 6.4 + lift, 0), Color = palette.trunk, Material = Enum.Material.Wood})
	for k = -3, 3 do
		part(room, {Name = "BellRose", Shape = Enum.PartType.Ball, Size = Vector3.one * (if k % 2 == 0 then .6 else .7), CFrame = cf * CFrame.new(k * .5, 6.75 + lift - k * k * .02, -.1),
			Color = if k % 2 ~= 0 then palette.leaf elseif k == 0 then palette.blossom else palette.rose, CanCollide = false, CastShadow = false})
	end
	-- The bell's curve, from its crown down to the flared lip.
	for k = 0, 15 do
		local f = k / 15
		local wide = 1 + 2 * (.12 + .33 * math.sin(math.min(1, f * 2.6) * math.pi / 2) + .4 * f ^ 4)
		local ring = standing(room, cf * CFrame.new(0, 5.75 - f * 1.95 + lift, 0), .14, wide - .55, if k == 11 then palette.bell:Lerp(palette.iron, .35) else palette.bell, "Bell")
		ring.Material, ring.Reflectance = Enum.Material.Metal, .08
	end
	standing(room, cf * CFrame.new(0, 6.05 + lift, 0), .5, .3, palette.iron, "BellHook").Material = Enum.Material.Metal
	part(room, {Name = "BellClapper", Shape = Enum.PartType.Ball, Size = Vector3.one * .6, CFrame = cf * CFrame.new(0, 3.6 + lift, 0), Color = palette.iron, Material = Enum.Material.Metal})
	for side = -1, 1, 2 do
		oval(part(room, {Name = "BellBow", Shape = Enum.PartType.Ball, Size = Vector3.new(.8, .5, .3), CFrame = cf * CFrame.new(side * .4, 5.75 + lift, -.45) * CFrame.Angles(0, 0, math.rad(side * 18)), Color = palette.rose, CanCollide = false, CastShadow = false}))
		part(room, {Name = "BellRibbon", Size = Vector3.new(.24, .9, .08), CFrame = cf * CFrame.new(side * .24, 5.25 + lift, -.6) * CFrame.Angles(math.rad(-8), 0, math.rad(side * 14)), Color = palette.rose, CanCollide = false, CastShadow = false})
	end
	part(room, {Name = "BellBow", Shape = Enum.PartType.Ball, Size = Vector3.one * .34, CFrame = cf * CFrame.new(0, 5.75 + lift, -.55), Color = palette.rose, CanCollide = false, CastShadow = false})
	station(room, cf, "show", "Fashion Show Bell", "Join the Fashion Show", rgb(255, 150, 200), 5.8)
	cf = face(121, -12, 0, 1)
	part(room, {Name = "JudgesTable", Size = Vector3.new(9.6, 2.2, 2), CFrame = cf * CFrame.new(0, 1.1 + (floorY - Y), -1), Color = palette.velvet})
	part(room, {Name = "JudgesTrim", Size = Vector3.new(9.9, .25, 2.3), CFrame = cf * CFrame.new(0, 2.3 + (floorY - Y), -1), Color = gold, Material = Enum.Material.Metal})
	for k = -3, 3 do
		oval(part(room, {Name = "JudgesCloth", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1, .2), CFrame = cf * CFrame.new(k * 1.37, 1.85 + (floorY - Y), -2.02), Color = if k % 2 == 0 then white else palette.rose, CastShadow = false}))
	end
	for k, judge in ipairs(Show.judges) do
		local seat = part(room, {Name = "JudgeSeat", Size = Vector3.new(2.4, 2.2, 2), CFrame = cf * CFrame.new((2 - k) * 3.1, 1.1 + (floorY - Y), 1.2), Color = palette.marblePink})
		seat:SetAttribute("Pet", judge.pet)
	end
	-- Rose fountain across from the War Table.
	standing(room, CFrame.new(88, floorY + .6, 26), 1.2, 9, white, "FountainBasin").Material = Enum.Material.Marble
	standing(room, CFrame.new(88, floorY + 1.15, 26), .2, 8, palette.water, "FountainWater").Material = Enum.Material.Glass
	standing(room, CFrame.new(88, floorY + 2.6, 26), 3.6, 1, white, "FountainStem").Material = Enum.Material.Marble
	local bowl = standing(room, CFrame.new(88, floorY + 4.5, 26), .6, 3.4, white, "FountainBowl")
	bowl.Material = Enum.Material.Marble
	local spray = Instance.new("ParticleEmitter")
	spray.Color = ColorSequence.new(rgb(214, 236, 255))
	spray.LightEmission = .4
	spray.Transparency = NumberSequence.new(.3, 1)
	spray.Size = NumberSequence.new(.25, .1)
	spray.Lifetime = NumberRange.new(.8, 1.1)
	spray.Rate = 40
	spray.Speed = NumberRange.new(6, 8)
	spray.SpreadAngle = Vector2.new(14, 14)
	spray.Acceleration = Vector3.new(0, -18, 0)
	spray.EmissionDirection = Enum.NormalId.Top
	spray.Parent = bowl
	flowers(room, 88, 26, 10, 3)

	-- Mirror Portal to the castle grounds.
	cf = face(84, 0, 1, 0)
	for side = -1, 1, 2 do
		part(room, {Name = "PortalPillar", Size = Vector3.new(1.8, 14, 1.8), CFrame = cf * CFrame.new(side * 5.6, 7, 0), Color = white, Material = Enum.Material.Marble})
		part(room, {Name = "PortalUrn", Shape = Enum.PartType.Ball, Size = Vector3.one * 2.2, CFrame = cf * CFrame.new(side * 8, 1.2 + (floorY - Y), -1), Color = white, Material = Enum.Material.Marble})
		flowers(room, (cf * CFrame.new(side * 8, 0, -1)).Position.X, (cf * CFrame.new(side * 8, 0, -1)).Position.Z, 4, side + 2)
	end
	part(room, {Name = "PortalTop", Size = Vector3.new(13, 1.6, 2), CFrame = cf * CFrame.new(0, 14.6, 0), Color = gold, Material = Enum.Material.Metal})
	local mirror = part(room, {Name = "PortalMirror", Size = Vector3.new(9.6, 13, .3), CFrame = cf * CFrame.new(0, 7, .1), Color = rgb(120, 96, 146),
		Material = Enum.Material.Neon, Transparency = .35, CanCollide = false})
	light(mirror, "PointLight", rgb(201, 166, 242), 18, 1.2)
	local motes = Instance.new("ParticleEmitter")
	motes.Color = ColorSequence.new(rgb(255, 220, 245))
	motes.LightEmission = .8
	motes.Size = NumberSequence.new(.4, 0)
	motes.Lifetime = NumberRange.new(1, 2)
	motes.Rate = 14
	motes.Speed = NumberRange.new(.5, 1.5)
	motes.SpreadAngle = Vector2.new(60, 60)
	motes.Parent = mirror
	station(room, cf, "begin", "Mirror Portal", "Defend the castle", rgb(201, 166, 242))
end

-- The castle's afternoon light (C.sky.hall); battles brighten it and warm it toward sunset
-- wave by wave. The place file carries the same settings (default.project.json), so
-- nothing changes on load.
local function applyLighting()
	local sky = C.sky.hall
	Lighting.ClockTime = sky.ClockTime
	Lighting.Brightness = sky.Brightness
	Lighting.ExposureCompensation = sky.ExposureCompensation
	Lighting.OutdoorAmbient = rgb(table.unpack(sky.OutdoorAmbient))
	Lighting.Ambient = rgb(table.unpack(sky.Ambient))
	Lighting.EnvironmentDiffuseScale = .5
	Lighting.EnvironmentSpecularScale = .6
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = .35
	-- Realistic lighting, with quality kept ahead of view distance. Only Studio and plugins
	-- may set these, so in the live game this is refused and default.project.json's copy
	-- applies. Without that copy Roblox falls back to its retired "Compatibility" look, whose
	-- Retro tone mapping turns pale marble, gold and lamps flat white.
	pcall(function()
		Lighting.LightingStyle = Enum.LightingStyle.Realistic
		Lighting.PrioritizeLightingQuality = true
	end)
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmo.Density = .3
	atmo.Offset = .25
	atmo.Color = rgb(226, 190, 210)
	atmo.Decay = rgb(120, 96, 150)
	atmo.Glare = 0
	atmo.Haze = .15
	atmo.Parent = Lighting
	local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
	sky.SunAngularSize = 16
	sky.MoonAngularSize = 13
	sky.StarCount = 4000
	sky.CelestialBodiesShown = true
	sky.Parent = Lighting
	-- Soft storybook glow.
	local function effect(class: string, props: {[string]: any})
		local e = Lighting:FindFirstChild("Princess" .. class) or Instance.new(class)
		e.Name = "Princess" .. class
		for k, v in pairs(props) do (e :: any)[k] = v end
		e.Parent = Lighting
	end
	local grade = Lighting:FindFirstChildOfClass("ColorGradingEffect") or Instance.new("ColorGradingEffect")
	grade.TonemapperPreset = Enum.TonemapperPreset.Default
	grade.Parent = Lighting
	effect("BloomEffect", {Intensity = .25, Size = 18, Threshold = 2.2})
	effect("ColorCorrectionEffect", {Saturation = .2, Contrast = .12, Brightness = 0, TintColor = rgb(255, 248, 250)})
	effect("SunRaysEffect", {Intensity = .04, Spread = .5})
end

function W.build(): Model
	applyLighting()
	local old = workspace:FindFirstChild("MoonroseCastle")
	if old then old:Destroy() end
	local world = Instance.new("Model")
	world.Name = "MoonroseCastle"
	buildTerrain(world)
	buildRoads(world)
	buildPads(world)
	buildCastle(world)
	buildScenery(world)
	buildRoadLamps(world)
	buildDressingRoom(world)
	world.Parent = workspace
	return world
end

return W
