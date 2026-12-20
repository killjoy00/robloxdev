--!strict
-- Builds the graybox Moonrose Castle map from Layout, so the world lives in source
-- control rather than in a saved place. Rebuilt fresh each server start.
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local S = RS:WaitForChild("PrincessShared")
local C = require(S:WaitForChild("Content"))
local L = require(S:WaitForChild("Layout"))

local W = {}
local Y = L.groundY

local palette = {
	grass = Color3.fromRGB(170, 214, 138),
	grassDark = Color3.fromRGB(118, 168, 116),
	road = Color3.fromRGB(214, 194, 205),
	roadEdge = Color3.fromRGB(176, 150, 170),
	stone = Color3.fromRGB(228, 214, 232),
	stoneShade = Color3.fromRGB(205, 190, 214),
	roof = Color3.fromRGB(226, 132, 176),
	door = Color3.fromRGB(150, 92, 120),
	pad = Color3.fromRGB(246, 176, 214),
	padRim = Color3.fromRGB(255, 228, 244),
	water = Color3.fromRGB(128, 170, 226),
	trunk = Color3.fromRGB(122, 88, 96),
	leaf = Color3.fromRGB(108, 164, 120),
	rose = Color3.fromRGB(236, 120, 168),
	enemyGate = Color3.fromRGB(92, 72, 118),
	dais = Color3.fromRGB(206, 182, 236),
}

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

-- A flat slab from (ax, az) to (bx, bz) at height y.
local function slab(parent: Instance, ax: number, az: number, bx: number, bz: number, width: number, thick: number, y: number, color: Color3, name: string?): BasePart
	local a, b = Vector3.new(ax, y, az), Vector3.new(bx, y, bz)
	local len = (b - a).Magnitude
	return part(parent, {Name = name or "Slab", Size = Vector3.new(width, thick, len), CFrame = CFrame.lookAt((a + b) / 2, b), Color = color})
end

-- A flat disc (cylinder lying on the ground) centred at (x, z).
local function disc(parent: Instance, x: number, z: number, diameter: number, thick: number, y: number, color: Color3, name: string?): BasePart
	return part(parent, {Name = name or "Disc", Shape = Enum.PartType.Cylinder, Size = Vector3.new(thick, diameter, diameter),
		CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(90)), Color = color})
end

local function tower(parent: Instance, x: number, z: number, d: number, h: number)
	part(parent, {Name = "Tower", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, d, d),
		CFrame = CFrame.new(x, Y + h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), Color = palette.stone})
	part(parent, {Name = "Cap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, d + 3, d + 3),
		CFrame = CFrame.new(x, Y + h + 1.5, z) * CFrame.Angles(0, 0, math.rad(90)), Color = palette.roof})
	local spire = part(parent, {Name = "Spire", Shape = Enum.PartType.Ball, Size = Vector3.new(d * .7, d * .7, d * .7),
		CFrame = CFrame.new(x, Y + h + 4, z), Color = palette.roof})
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = Color3.fromRGB(255, 190, 220), 26, .8
	light.Parent = spire
end

local function tree(parent: Instance, x: number, z: number, s: number)
	part(parent, {Name = "Trunk", Shape = Enum.PartType.Cylinder, Size = Vector3.new(6 * s, 1.6 * s, 1.6 * s),
		CFrame = CFrame.new(x, Y + 3 * s, z) * CFrame.Angles(0, 0, math.rad(90)), Color = palette.trunk})
	part(parent, {Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(7 * s, 7 * s, 7 * s),
		CFrame = CFrame.new(x, Y + 8 * s, z), Color = palette.leaf})
	part(parent, {Name = "Rose", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6 * s, 1.6 * s, 1.6 * s),
		CFrame = CFrame.new(x + 2.6 * s, Y + 9 * s, z + 1.2 * s), Color = palette.rose})
end

local function sign(parent: Instance, x: number, z: number, text: string)
	local post = part(parent, {Name = "Sign", Size = Vector3.new(1, 6, 1), CFrame = CFrame.new(x, Y + 3, z), Color = palette.trunk})
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(180, 34)
	bb.StudsOffset = Vector3.new(0, 5, 0)
	bb.MaxDistance = 260
	bb.Parent = post
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(48, 36, 64)
	label.BackgroundTransparency = .2
	label.TextColor3 = Color3.fromRGB(255, 237, 248)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 15
	label.Text = text
	label.Parent = bb
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
end

local function buildRoads(world: Instance)
	local roads = Instance.new("Folder")
	roads.Name = "Roads"
	roads.Parent = world
	for lane, l in ipairs(L.lanes) do
		local pts = l.points
		for i = 2, #pts do
			local a, b = pts[i - 1], pts[i]
			slab(roads, a[1], a[2], b[1], b[2], L.roadWidth + 2, .2, Y + .08, palette.roadEdge, "Edge")
			slab(roads, a[1], a[2], b[1], b[2], L.roadWidth, .3, Y + .15, palette.road, "Road" .. lane)
		end
		for i = 1, #pts do
			disc(roads, pts[i][1], pts[i][2], L.roadWidth + 2, .2, Y + .08, palette.roadEdge, "EdgeJoint")
			disc(roads, pts[i][1], pts[i][2], L.roadWidth, .3, Y + .15, palette.road, "Joint")
		end
		-- Enemy gate where the lane starts.
		local x, z, dx, dz = L.point(lane, 0)
		local nx, nz = -dz, dx
		for side = -1, 1, 2 do
			part(roads, {Name = "EnemyGatePillar", Size = Vector3.new(3, 16, 3),
				CFrame = CFrame.new(x + nx * side * 9, Y + 8, z + nz * side * 9), Color = palette.enemyGate})
		end
		part(roads, {Name = "EnemyGateBeam", Size = Vector3.new(3, 3, 21),
			CFrame = CFrame.lookAt(Vector3.new(x, Y + 16, z), Vector3.new(x + nx, Y + 16, z + nz)), Color = palette.enemyGate})
		sign(roads, x + dx * 10 - nx * 10, z + dz * 10 - nz * 10, L.names[lane])
	end
end

local function buildPads(world: Instance)
	local pads = Instance.new("Folder")
	pads.Name = "Pads"
	pads.Parent = world
	for i = 1, C.padCount do
		local x, z = L.pad(i)
		disc(pads, x, z, L.padRadius * 2 + 1.4, .4, Y + .2, palette.padRim, "Rim" .. i)
		local p = disc(pads, x, z, L.padRadius * 2, .6, Y + .3, palette.pad, "Pad" .. i)
		p.Material = Enum.Material.Neon
		p.Transparency = .25
		p:SetAttribute("Pad", i)
	end
end

local function buildCastle(world: Instance)
	local castle = Instance.new("Model")
	castle.Name = "Castle"
	castle.Parent = world
	local gx = L.gate.x
	local front, back, half, h, t = gx + 4, gx + 84, 56, 24, 6
	-- Front wall with the gate opening (z -10..10).
	part(castle, {Name = "WallFrontN", Size = Vector3.new(t, h, half - 10), CFrame = CFrame.new(front, Y + h / 2, -(half + 10) / 2), Color = palette.stone})
	part(castle, {Name = "WallFrontS", Size = Vector3.new(t, h, half - 10), CFrame = CFrame.new(front, Y + h / 2, (half + 10) / 2), Color = palette.stone})
	part(castle, {Name = "GateLintel", Size = Vector3.new(t + 2, 6, 24), CFrame = CFrame.new(front, Y + h - 3, 0), Color = palette.stoneShade})
	part(castle, {Name = "WallBack", Size = Vector3.new(t, h, half * 2), CFrame = CFrame.new(back, Y + h / 2, 0), Color = palette.stone})
	part(castle, {Name = "WallN", Size = Vector3.new(back - front, h, t), CFrame = CFrame.new((front + back) / 2, Y + h / 2, -half), Color = palette.stone})
	part(castle, {Name = "WallS", Size = Vector3.new(back - front, h, t), CFrame = CFrame.new((front + back) / 2, Y + h / 2, half), Color = palette.stone})
	part(castle, {Name = "Courtyard", Size = Vector3.new(back - front, .4, half * 2), CFrame = CFrame.new((front + back) / 2, Y + .1, 0), Color = palette.stoneShade})
	for _, p in ipairs({{front, -half}, {front, half}, {back, -half}, {back, half}}) do tower(castle, p[1], p[2], 16, 34) end
	tower(castle, back, 0, 20, 50) -- the keep, set into the back wall
	-- Gate pillars and door; the client recolours the door as the gate loses hearts.
	for side = -1, 1, 2 do
		part(castle, {Name = "GatePillar", Size = Vector3.new(t + 3, h + 4, 4), CFrame = CFrame.new(front, Y + (h + 4) / 2, side * 12), Color = palette.stoneShade})
	end
	local door = part(castle, {Name = "GateDoor", Size = Vector3.new(2, h - 6, 20), CFrame = CFrame.new(front - 1, Y + (h - 6) / 2, 0), Color = palette.door})
	door.Material = Enum.Material.WoodPlanks
	-- Battlements along the front wall.
	for z = -half + 4, half - 4, 8 do
		if math.abs(z) > 14 then
			part(castle, {Name = "Merlon", Size = Vector3.new(t, 3, 4), CFrame = CFrame.new(front, Y + h + 1.5, z), Color = palette.stone})
		end
	end
end

local function buildScenery(world: Instance)
	local scenery = Instance.new("Folder")
	scenery.Name = "Scenery"
	scenery.Parent = world
	-- Royal dais where the princess arrives.
	disc(scenery, L.spawn.x, L.spawn.z, 18, .5, Y + .25, palette.dais, "Dais")
	-- Trees never crowd a rose pad.
	local function clearOfPads(x: number, z: number): boolean
		for i = 1, C.padCount do
			local px, pz = L.pad(i)
			if (px - x) ^ 2 + (pz - z) ^ 2 < 144 then return false end
		end
		return true
	end
	disc(scenery, L.spawn.x, L.spawn.z, 12, .7, Y + .35, palette.padRim, "DaisTop")
	-- Thornwood: trees outside the upper road.
	local trees = {{-185, -100}, {-160, -108}, {-128, -90}, {-96, -78}, {-70, -82}, {-40, -102}, {-12, -98}, {18, -104}, {-150, -125}, {-100, -118}, {-55, -130}, {-5, -130}}
	for i, p in ipairs(trees) do if clearOfPads(p[1], p[2] + 34) then tree(scenery, p[1], p[2] + 34, 1 + (i % 3) * .2) end end
	-- Moonlake: water outside the lower road.
	local lake = part(scenery, {Name = "Moonlake", Size = Vector3.new(170, .3, 46), CFrame = CFrame.new(-90, Y + .05, 92), Color = palette.water})
	lake.Material = Enum.Material.Glass
	lake.Transparency = .15
	-- A few trees on the meadow between the roads.
	for _, p in ipairs({{-150, -12}, {-128, 20}, {-12, -18}, {-4, 24}}) do if clearOfPads(p[1], p[2]) then tree(scenery, p[1], p[2], .8) end end
end

-- Royal Dressing Room ---------------------------------------------------------------
-- Stations stand around the castle courtyard. Each has a ProximityPrompt whose
-- "Station" attribute tells the client which wardrobe panel to open.
local function face(x: number, z: number, fx: number, fz: number): CFrame
	local p = Vector3.new(x, Y, z)
	return CFrame.lookAt(p, p + Vector3.new(fx, 0, fz))
end
local function standing(parent: Instance, cf: CFrame, h: number, d: number, color: Color3, name: string?): BasePart
	return part(parent, {Name = name or "Column", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, d, d), CFrame = cf * CFrame.Angles(0, 0, math.rad(90)), Color = color})
end
local function station(parent: Instance, cf: CFrame, key: string, label: string, action: string)
	local anchor = part(parent, {Name = "Station_" .. key, Size = Vector3.new(2, 2, 2), CFrame = cf * CFrame.new(0, 3, -2.5), Transparency = 1, CanCollide = false})
	anchor:SetAttribute("Station", key)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = label
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Station", key)
	prompt.Parent = anchor
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(170, 30)
	bb.StudsOffset = Vector3.new(0, 7, 0)
	bb.MaxDistance = 70
	bb.Parent = anchor
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundColor3 = Color3.fromRGB(48, 36, 64)
	text.BackgroundTransparency = .25
	text.TextColor3 = Color3.fromRGB(255, 237, 248)
	text.Font = Enum.Font.GothamBold
	text.TextSize = 15
	text.Text = label
	text.Parent = bb
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = text
end
local function gearColors(slot: string): {Color3}
	local out = {}
	for _, id in ipairs(C.gearOrder) do
		local g = C.gear[id]
		if g.slot == slot then table.insert(out, Color3.fromHex((g.color:gsub("#", "")))) end
	end
	return out
end

local function buildDressingRoom(world: Instance)
	local room = Instance.new("Folder")
	room.Name = "DressingRoom"
	room.Parent = world
	local white, gold = Color3.fromRGB(248, 238, 246), Color3.fromRGB(243, 204, 137)
	-- Carpet and the mirror stage.
	part(room, {Name = "Carpet", Size = Vector3.new(50, .12, 9), CFrame = CFrame.new(108, Y + .36, 0), Color = Color3.fromRGB(199, 107, 154)})
	disc(room, 112, 0, 16, .5, Y + .45, palette.dais, "MirrorStage")
	disc(room, 112, 0, 17, .2, Y + .32, gold, "MirrorStageRim")
	-- Tiara Vanity.
	local cf = face(100, -44, 0, 1)
	part(room, {Name = "VanityTable", Size = Vector3.new(7, 3, 3.2), CFrame = cf * CFrame.new(0, 1.5, 0), Color = white})
	part(room, {Name = "VanityTrim", Size = Vector3.new(6.4, .3, .1), CFrame = cf * CFrame.new(0, 2.3, -1.65), Color = gold})
	part(room, {Name = "VanityMirror", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.3, 4.6, 4.6), CFrame = cf * CFrame.new(0, 6, 1.2) * CFrame.Angles(0, math.rad(90), 0),
		Color = Color3.fromRGB(201, 232, 247), Material = Enum.Material.Glass, Reflectance = .3})
	part(room, {Name = "VanityFrame", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.2, 5.3, 5.3), CFrame = cf * CFrame.new(0, 6, 1.4) * CFrame.Angles(0, math.rad(90), 0), Color = gold})
	standing(room, cf * CFrame.new(0, .8, -2.8), 1.6, 2, palette.roof, "Stool")
	for i, c in ipairs(gearColors("tiara")) do
		part(room, {Name = "TiaraDisplay", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.25, 1.3, 1.3), CFrame = cf * CFrame.new(-2.4 + (i - 1) * 2.4, 3.2, -.3) * CFrame.Angles(0, 0, math.rad(90)), Color = c, Material = Enum.Material.Neon})
	end
	station(room, cf, "tiara", "Tiara Vanity", "Try on tiaras")
	-- Gown Racks.
	cf = face(122, -44, 0, 1)
	for side = -1, 1, 2 do standing(room, cf * CFrame.new(side * 5.8, 3.6, 0), 7.2, .45, gold, "RackPost") end
	part(room, {Name = "Rail", Shape = Enum.PartType.Cylinder, Size = Vector3.new(11.8, .35, .35), CFrame = cf * CFrame.new(0, 7, 0), Color = gold})
	for i, c in ipairs(gearColors("dress")) do
		local x = -4.4 + (i - 1) * 2.2
		part(room, {Name = "Bodice", Size = Vector3.new(1.1, 1.3, .6), CFrame = cf * CFrame.new(x, 6, 0), Color = c})
		for t = 0, 2 do standing(room, cf * CFrame.new(x, 4.9 - t * .9, 0), .95, 1.4 + t * .45, c:Lerp(Color3.new(1, 1, 1), t * .08), "Skirt") end
	end
	station(room, cf, "dress", "Gown Racks", "Try on gowns")
	-- Slipper Wall.
	cf = face(100, 44, 0, -1)
	part(room, {Name = "ShoeWall", Size = Vector3.new(10, 7, .6), CFrame = cf * CFrame.new(0, 3.5, 1), Color = white})
	for s = 1, 2 do part(room, {Name = "Shelf", Size = Vector3.new(10, .3, 1.6), CFrame = cf * CFrame.new(0, s * 2.4, .3), Color = gold}) end
	for i, c in ipairs(gearColors("shoes")) do
		for s = 1, 2 do
			local tall = (i == 2)
			part(room, {Name = "Shoe", Size = Vector3.new(.7, if tall then 1.1 else .5, 1.2), CFrame = cf * CFrame.new(-3.2 + (i - 1) * 3.2 + (s - 1.5) * .9, s * 2.4 + .15 + (if tall then .55 else .25), .2),
				Color = c, Material = if i == 1 then Enum.Material.Glass else Enum.Material.SmoothPlastic})
		end
	end
	station(room, cf, "shoes", "Slipper Wall", "Try on slippers")
	-- Charm Case.
	cf = face(122, 44, 0, -1)
	part(room, {Name = "CasePedestal", Size = Vector3.new(6, 2.4, 3), CFrame = cf * CFrame.new(0, 1.2, 0), Color = white})
	part(room, {Name = "CaseGlass", Size = Vector3.new(5.4, 2.4, 2.6), CFrame = cf * CFrame.new(0, 3.6, 0), Color = Color3.fromRGB(220, 240, 250), Material = Enum.Material.Glass, Transparency = .6})
	for i, c in ipairs(gearColors("charm")) do
		local gem = part(room, {Name = "CharmDisplay", Shape = Enum.PartType.Ball, Size = Vector3.one * .9, CFrame = cf * CFrame.new(-1.8 + (i - 1) * 1.2, 3.4, 0), Color = c, Material = Enum.Material.Neon})
		if i == 1 then
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = c, 10, 1
			light.Parent = gem
		end
	end
	station(room, cf, "charm", "Charm Case", "Try on charms")
	-- Princess Portraits.
	cf = face(138, -14, -1, 0)
	for i, id in ipairs(C.heroOrder) do
		local hero = C.heroes[id]
		local x = if i == 1 then -3.6 else 3.6
		part(room, {Name = "PortraitFrame", Size = Vector3.new(6, 8, .5), CFrame = cf * CFrame.new(x, 5.5, .5), Color = gold})
		local canvas = part(room, {Name = "Portrait_" .. id, Size = Vector3.new(5.2, 7.2, .2), CFrame = cf * CFrame.new(x, 5.5, .2),
			Color = Color3.fromHex((hero.color:gsub("#", ""))):Lerp(Color3.new(1, 1, 1), .3)})
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.PixelsPerStud = 40
		sg.Parent = canvas
		local name = Instance.new("TextLabel")
		name.Size = UDim2.fromScale(1, .3)
		name.Position = UDim2.fromScale(0, .66)
		name.BackgroundTransparency = 1
		name.Font = Enum.Font.GothamBold
		name.TextScaled = true
		name.TextColor3 = Color3.fromRGB(255, 248, 252)
		name.TextStrokeTransparency = .3
		name.Text = hero.name
		name.Parent = sg
	end
	station(room, cf, "hero", "Princess Portraits", "Choose your princess")
	-- Royal Workshop.
	cf = face(138, 18, -1, 0)
	part(room, {Name = "WorkTable", Size = Vector3.new(7, 3, 3.5), CFrame = cf * CFrame.new(0, 1.5, 0), Color = palette.trunk, Material = Enum.Material.WoodPlanks})
	part(room, {Name = "Forge", Size = Vector3.new(2.4, 2.4, 2.4), CFrame = cf * CFrame.new(2.2, 4.2, .5), Color = Color3.fromRGB(70, 56, 78)})
	local ember = part(room, {Name = "ForgeFire", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.4, CFrame = cf * CFrame.new(2.2, 4.2, -.7), Color = Color3.fromRGB(255, 170, 110), Material = Enum.Material.Neon})
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = Color3.fromRGB(255, 170, 110), 12, 1.4
	glow.Parent = ember
	part(room, {Name = "Spool", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 1.2, 1.2), CFrame = cf * CFrame.new(-2, 3.6, 0), Color = palette.roof})
	part(room, {Name = "Blueprint", Size = Vector3.new(2, .1, 1.4), CFrame = cf * CFrame.new(-.2, 3.05, -.4), Color = Color3.fromRGB(160, 200, 245)})
	station(room, cf, "tree", "Royal Workshop", "Unlock recipes")
	-- War Table: choose the run's tower loadout.
	cf = face(124, 24, 0, -1)
	part(room, {Name = "WarTable", Size = Vector3.new(7, 3, 4), CFrame = cf * CFrame.new(0, 1.5, 0), Color = palette.trunk, Material = Enum.Material.WoodPlanks})
	part(room, {Name = "WarMap", Size = Vector3.new(6.4, .2, 3.4), CFrame = cf * CFrame.new(0, 3.1, 0), Color = Color3.fromRGB(170, 214, 138)})
	for i, id in ipairs({"damage", "utility", "troops", "damage", "troops"}) do
		standing(room, cf * CFrame.new(-2.4 + (i - 1) * 1.2, 3.7, (i % 2) * .8 - .4), 1, .7, Color3.fromHex((C.families[id].color:gsub("#", ""))), "TowerPiece")
	end
	station(room, cf, "towers", "War Table", "Choose your towers")
	-- Mirror Portal to the castle grounds.
	cf = face(84, 0, 1, 0)
	for side = -1, 1, 2 do part(room, {Name = "PortalPillar", Size = Vector3.new(1.6, 14, 1.6), CFrame = cf * CFrame.new(side * 5.6, 7, 0), Color = palette.stone}) end
	part(room, {Name = "PortalTop", Size = Vector3.new(12.8, 1.6, 1.8), CFrame = cf * CFrame.new(0, 14.6, 0), Color = gold})
	local mirror = part(room, {Name = "PortalMirror", Size = Vector3.new(9.6, 13, .3), CFrame = cf * CFrame.new(0, 7, .1), Color = Color3.fromRGB(201, 166, 242),
		Material = Enum.Material.Neon, Transparency = .35, CanCollide = false})
	local motes = Instance.new("ParticleEmitter")
	motes.Color = ColorSequence.new(Color3.fromRGB(255, 220, 245))
	motes.LightEmission = .8
	motes.Size = NumberSequence.new(.4, 0)
	motes.Lifetime = NumberRange.new(1, 2)
	motes.Rate = 12
	motes.Speed = NumberRange.new(.5, 1.5)
	motes.SpreadAngle = Vector2.new(60, 60)
	motes.Parent = mirror
	station(room, cf, "begin", "Mirror Portal", "Defend Moonrose Castle")
	-- Courtyard lamps.
	for _, p in ipairs({{88, -30}, {88, 30}, {130, -30}, {130, 30}}) do
		standing(room, CFrame.new(p[1], Y + 3.5, p[2]), 7, .5, Color3.fromRGB(70, 56, 78), "LampPost")
		local lamp = part(room, {Name = "Lamp", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.4, CFrame = CFrame.new(p[1], Y + 7.6, p[2]), Color = Color3.fromRGB(255, 226, 170), Material = Enum.Material.Neon})
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = Color3.fromRGB(255, 214, 170), 22, 1.1
		light.Parent = lamp
	end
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
			part(lamps, {Name = "LampPost", Shape = Enum.PartType.Cylinder, Size = Vector3.new(7, .5, .5), CFrame = CFrame.new(lx, Y + 3.5, lz) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(70, 56, 78)})
			local lamp = part(lamps, {Name = "Lamp", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.3, CFrame = CFrame.new(lx, Y + 7.5, lz), Color = Color3.fromRGB(255, 226, 170), Material = Enum.Material.Neon})
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = Color3.fromRGB(255, 214, 170), 20, 1
			light.Parent = lamp
		end
	end
end

function W.build(): Model
	local old = workspace:FindFirstChild("MoonroseCastle")
	if old then old:Destroy() end
	local world = Instance.new("Model")
	world.Name = "MoonroseCastle"
	part(world, {Name = "Ground", Size = Vector3.new(520, 2, 320), CFrame = CFrame.new(-40, Y - 1, 0), Color = palette.grass, Material = Enum.Material.SmoothPlastic})
	buildRoads(world)
	buildPads(world)
	buildCastle(world)
	buildScenery(world)
	buildRoadLamps(world)
	buildDressingRoom(world)
	world.Parent = workspace
	-- Twilight lighting; milestone 2 darkens it wave by wave.
	Lighting.ClockTime = 17.4
	Lighting.Brightness = 2.2
	Lighting.OutdoorAmbient = Color3.fromRGB(160, 140, 170)
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmo = Instance.new("Atmosphere")
		atmo.Density = .2
		atmo.Color = Color3.fromRGB(240, 200, 220)
		atmo.Decay = Color3.fromRGB(150, 120, 170)
		atmo.Parent = Lighting
	end
	-- Soft storybook glow.
	local function effect(class: string, props: {[string]: any})
		local e = Lighting:FindFirstChild("Princess" .. class) or Instance.new(class)
		e.Name = "Princess" .. class
		for k, v in pairs(props) do (e :: any)[k] = v end
		e.Parent = Lighting
	end
	effect("BloomEffect", {Intensity = .3, Size = 24, Threshold = 1.9})
	effect("ColorCorrectionEffect", {Saturation = .12, Contrast = .05, TintColor = Color3.fromRGB(255, 246, 250)})
	effect("SunRaysEffect", {Intensity = .05, Spread = .6})
	return world
end

return W
