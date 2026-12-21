--!nonstrict
-- Dresses the player's own avatar as a princess. Her face, skin, hair and back or
-- shoulder accessories stay; hats and clothing are set aside for a ball gown cut from
-- her dress (or palette colour), a tiara, a charm, slippers, puff sleeves and a sash bow,
-- plus sparkles and a name tag. Re-running replaces the old outfit.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS:WaitForChild("PrincessShared"):WaitForChild("Content"))
local Theme = require(RS:WaitForChild("PrincessShared"):WaitForChild("Theme"))

local Princess = {}
local white = Color3.new(1, 1, 1)
local black = Color3.new(0, 0, 0)
local gold = Color3.fromRGB(246, 210, 140)
local function hex(s) return Color3.fromHex((s:gsub("#", ""))) end
local function shownId(p, slot) return p.looks[slot] or p.equip[slot] end
local function shown(p, slot) return C.gear[shownId(p, slot)] end

-- Accessories that would clash with the gown or tiara. Hair, face, back, shoulder,
-- neck and front accessories stay on.
local setAside = {}
for _, name in ipairs({"Hat", "Shirt", "TShirt", "Jacket", "Sweater", "Pants", "Shorts", "DressSkirt", "Waist", "LeftShoe", "RightShoe"}) do
	local ok, value = pcall(function() return (Enum.AccessoryType :: any)[name] end)
	if ok and value then setAside[value] = true end
end
local function clashes(x)
	if x:IsA("Shirt") or x:IsA("Pants") or x:IsA("ShirtGraphic") then return true end
	return x:IsA("Accessory") and setAside[x.AccessoryType] == true
end

function Princess.gownColor(p)
	if p.tint and C.palettes[p.tint] then return hex(C.palettes[p.tint].color) end
	local dress = shown(p, "dress")
	return if dress then hex(dress.color) else hex(C.heroes[p.hero].color)
end

-- Skirt silhouette for each dress: radius at depth t (0 at the waist, 1 at the hem),
-- given the waist radius a and hem radius b.
local cuts = {
	starlight = function(t, a, b) return a + (b - a) * math.sqrt(t) end, -- full ball gown
	roseguard = function(t, a, b) return a + (b - a) * t ^ .7 end, -- petal gown
	wanderweave = function(t, a, b) return a + (b - a) * (math.ceil(t * 3 - 1e-6) / 3) ^ .9 end, -- three tiers
	moon = function(t, a, b) return a + (b - a) * .9 * t end, -- A-line
	bluebell = function(t, a, b) return a + (b - a) * t ^ 1.6 end, -- bell flower
}

Princess.cuts = cuts

-- Gown designs, after dress-up games like Royale High and Dress to Impress: each dress has
-- its own silhouette and signature details, not just its own colour. Princess.gown builds
-- one onto a body described by `f`; `add(props, anchor)` makes each part (welded to the
-- avatar's "lower", "upper", "left" or "right" part, or anchored on a dress form).
--   f.at(y)     CFrame at the body's centre line, height y, facing forward (-Z)
--   f.topY      waist height; f.groundY floor height; f.h = topY - groundY
--   f.waist     waist radius; f.chest / f.back front and back of the bust
--   f.chestW    torso width; f.shoulderY shoulder height
--   f.arms      {{anchor = "left", cf = top of the upper arm, size = arm size}, ...}
local leaf = Color3.fromRGB(104, 160, 96)
local up = CFrame.Angles(0, 0, math.rad(90))
-- Gowns are smooth: Roblox's Fabric material renders pastel colours as dark knit.
local Fabric = Enum.Material.SmoothPlastic

function Princess.gown(id, gown, f, add)
	local trim = gown:Lerp(white, .5)
	local deep = gown:Lerp(black, .2)
	local h, waist, topY, groundY = f.h, f.waist, f.topY, f.groundY
	local function ring(y, r, thick, color, props)
		local p = {Name = "Skirt", Shape = Enum.PartType.Cylinder, Size = Vector3.new(thick, r * 2, r * 2), CFrame = f.at(y) * up, Color = color}
		for k, v in pairs(props or {}) do p[k] = v end
		return add(p, "lower")
	end
	local function skirt(profile, slices, shade, from, to)
		from, to = from or 0, to or 1
		for i = 1, slices do
			local t = from + (to - from) * (i - .5) / slices
			ring(topY - h * t, profile(t), h * (to - from) / slices + .06, shade(t), {Reflectance = .04})
		end
	end
	local function onSkirt(t, angle, r, out) -- a point on the skirt surface, facing out
		return f.at(topY - h * t) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -(r + (out or 0)))
	end
	local function back(length, width, color, props, drop) -- a panel hanging from the shoulders
		local p = {Name = "Cape", Size = Vector3.new(width, length, .12), CFrame = f.back * CFrame.new(0, -length / 2 + (drop or .5), .22) * CFrame.Angles(math.rad(7), 0, 0), Color = color, Material = Fabric}
		for k, v in pairs(props or {}) do p[k] = v end
		return add(p, "upper")
	end
	local function sash(color, material)
		ring(topY + .05, waist + .07, .32, color, {Name = "Sash", Material = material or Fabric})
	end

	if id == "roseguard" then
		-- Rose garden: tiers of overlapping petals, a leaf belt and a rose corsage.
		local hem = waist + h * .52
		local prof = function(t) return waist + (hem - waist) * t ^ .85 end
		skirt(prof, 7, function(t) return gown:Lerp(black, .1 - t * .1) end)
		for tier = 1, 3 do
			local t = .22 + tier * .25
			local r = prof(t)
			local n = 8 + tier * 2
			for i = 1, n do
				local a = (i / n) * math.pi * 2 + tier * .35
				add({Name = "Petal", Shape = Enum.PartType.Ball, Size = Vector3.new(r * .62, h * .3, .4),
					CFrame = onSkirt(t, a, r * .96) * CFrame.Angles(math.rad(-14), 0, 0), Color = if i % 2 == 0 then gown:Lerp(white, .22) else gown}, "lower")
			end
		end
		sash(leaf)
		for k = 0, 2 do
			add({Name = "Rose", Shape = Enum.PartType.Ball, Size = Vector3.one * (.5 - k * .06), CFrame = f.at(topY + .05) * CFrame.Angles(0, math.rad(-48 + k * 14), 0) * CFrame.new(0, k * .12, -waist - .2), Color = gown:Lerp(black, .25)}, "lower")
			add({Name = "Leaf", Size = Vector3.new(.45, .08, .25), CFrame = f.at(topY - .15) * CFrame.Angles(0, math.rad(-40 + k * 16), 0) * CFrame.new(0, 0, -waist - .25) * CFrame.Angles(0, 0, math.rad(25)), Color = leaf}, "lower")
		end
		for _, arm in ipairs(f.arms) do
			for k = -1, 1 do
				add({Name = "PetalSleeve", Shape = Enum.PartType.Ball, Size = Vector3.new(arm.size.X * 1.2, arm.size.Y * .35, arm.size.Z * .9),
					CFrame = arm.cf * CFrame.Angles(0, k * 1.1, 0) * CFrame.new(0, 0, -arm.size.Z * .35), Color = gown:Lerp(white, .15)}, arm.anchor)
			end
		end
		add({Name = "Neckline", Size = Vector3.new(f.chestW * .86, .14, .1), CFrame = f.chest * CFrame.new(0, 0, -.03), Color = leaf, Material = Fabric}, "upper")
	elseif id == "wanderweave" then
		-- Adventurer's high-low: short in front, long sweeping panels behind, a hooded
		-- cloak and a belt with a pouch.
		local knee = .5
		local hem = waist + h * .42
		local prof = function(t) return waist + (hem - waist) * t ^ .8 end
		skirt(prof, 5, function(t) return if t > .3 then gown:Lerp(white, .18) else gown end, 0, knee)
		ring(topY - h * knee, prof(knee) + .14, .2, trim, {Name = "Ruffle", Material = Fabric})
		ring(topY - h * knee * .55, prof(knee * .55) + .1, .16, trim, {Name = "Ruffle", Material = Fabric})
		local tail = h * (1 - knee) + .3
		for k = -2, 2 do
			add({Name = "Tail", Size = Vector3.new(prof(knee) * .9, tail, .12),
				CFrame = f.at(topY - h * knee - tail / 2 + .2) * CFrame.Angles(0, math.rad(k * 30), 0) * CFrame.new(0, 0, prof(knee) * .95) * CFrame.Angles(math.rad(10), 0, 0),
				Color = if k % 2 == 0 then gown else deep, Material = Fabric}, "lower")
		end
		local cloak = f.shoulderY - (groundY + h * .25)
		back(cloak, f.chestW * 1.45, deep)
		add({Name = "Hood", Shape = Enum.PartType.Ball, Size = Vector3.new(1.5, .9, .9), CFrame = f.back * CFrame.new(0, .75, .35), Color = deep, Material = Fabric}, "upper")
		sash(Color3.fromRGB(122, 86, 64), Enum.Material.Leather)
		add({Name = "Buckle", Size = Vector3.new(.38, .3, .08), CFrame = f.at(topY + .05) * CFrame.new(0, 0, -waist - .1), Color = gold, Material = Enum.Material.Metal}, "lower")
		add({Name = "Pouch", Size = Vector3.new(.5, .55, .3), CFrame = f.at(topY - .2) * CFrame.Angles(0, math.rad(55), 0) * CFrame.new(0, 0, -waist - .2), Color = Color3.fromRGB(122, 86, 64), Material = Enum.Material.Leather}, "lower")
		for _, arm in ipairs(f.arms) do
			add({Name = "Sleeve", Shape = Enum.PartType.Ball, Size = Vector3.new(arm.size.X * 1.45, arm.size.Y * .4, arm.size.Z * 1.45), CFrame = arm.cf, Color = trim, Material = Fabric}, arm.anchor)
		end
	elseif id == "bluebell" then
		-- Bluebell: a bell-flower skirt, slim at the waist and flaring into a ring of
		-- scalloped petals, a white petticoat peeking below, leafy cap sleeves and a sprig
		-- of bluebells at the waist.
		local hem = waist + h * .56
		local prof = function(t) return waist + (hem - waist) * t ^ 1.6 end
		skirt(prof, 8, function(t) return gown:Lerp(white, .04 + t * .14) end, 0, .86)
		ring(groundY + h * .08, prof(.86) * .8, h * .16, white, {Name = "Petticoat", Material = Fabric})
		for i = 1, 8 do
			local a = i / 8 * math.pi * 2
			add({Name = "BellPetal", Shape = Enum.PartType.Ball, Size = Vector3.new(prof(.86) * .82, h * .26, .3),
				CFrame = onSkirt(.88, a, prof(.86) * .92) * CFrame.Angles(math.rad(14), 0, 0), Color = gown:Lerp(white, .1)}, "lower")
			add({Name = "PetalVein", Shape = Enum.PartType.Ball, Size = Vector3.new(.12, h * .22, .1),
				CFrame = onSkirt(.86, a, prof(.86) * .92, .14) * CFrame.Angles(math.rad(14), 0, 0), Color = deep}, "lower")
		end
		sash(deep)
		add({Name = "Stem", Size = Vector3.new(.1, .9, .08), CFrame = f.at(topY - .3) * CFrame.Angles(0, math.rad(-38), 0) * CFrame.new(0, 0, -waist - .16) * CFrame.Angles(0, 0, math.rad(12)), Color = leaf}, "lower")
		for k = 0, 2 do
			add({Name = "Bell", Shape = Enum.PartType.Ball, Size = Vector3.new(.26, .32, .26),
				CFrame = f.at(topY - .05 - k * .26) * CFrame.Angles(0, math.rad(-38 + k * 6), 0) * CFrame.new(.12 - k * .06, 0, -waist - .26), Color = gown:Lerp(black, .25)}, "lower")
		end
		for _, arm in ipairs(f.arms) do
			add({Name = "Sleeve", Shape = Enum.PartType.Ball, Size = Vector3.new(arm.size.X * 1.55, arm.size.Y * .42, arm.size.Z * 1.55), CFrame = arm.cf, Color = gown:Lerp(white, .25), Material = Fabric}, arm.anchor)
			for k = -1, 1, 2 do
				add({Name = "LeafCap", Shape = Enum.PartType.Ball, Size = Vector3.new(arm.size.X * .9, arm.size.Y * .24, arm.size.Z * .5),
					CFrame = arm.cf * CFrame.new(0, arm.size.Y * .18, 0) * CFrame.Angles(0, k * .7, math.rad(k * 18)) * CFrame.new(0, 0, -arm.size.Z * .35), Color = leaf}, arm.anchor)
			end
		end
		for side = -1, 1, 2 do
			add({Name = "Scallop", Shape = Enum.PartType.Ball, Size = Vector3.new(f.chestW * .34, .26, .14), CFrame = f.chest * CFrame.new(side * f.chestW * .2, -.02, -.04), Color = white, Material = Fabric}, "upper")
		end
	elseif id == "moon" then
		-- Moonlit mermaid: fitted to the knee, then a tulle fishtail; a sheer star cape,
		-- halter straps and a crescent-moon clasp.
		local fit, flare = waist * 1.08, .66
		local hem = waist + h * .6
		local prof = function(t)
			if t < flare then return fit + (t / flare) * .12 end
			return fit + .12 + (hem - fit - .12) * ((t - flare) / (1 - flare)) ^ 1.5
		end
		skirt(prof, 10, function(t) return if t < flare then gown else gown:Lerp(white, (t - flare) * .9) end)
		for i = 1, 3 do
			local t = flare + (i - .5) / 3 * (1 - flare)
			ring(topY - h * t, prof(t) + .25, h * (1 - flare) / 3 + .05, gown:Lerp(white, .55), {Name = "Tulle", Material = Fabric, Transparency = .5})
		end
		local cape = f.shoulderY - groundY - .3
		back(cape, f.chestW * 1.8, gown:Lerp(white, .6), {Transparency = .5})
		for i = 1, 7 do
			add({Name = "CapeStar", Shape = Enum.PartType.Ball, Size = Vector3.one * .16,
				CFrame = f.back * CFrame.new(((i * 37) % 9 / 9 - .5) * f.chestW * 1.4, .2 - (i / 8) * cape, .32), Color = Color3.fromRGB(255, 250, 225), Material = Enum.Material.Neon}, "upper")
		end
		for side = -1, 1, 2 do
			add({Name = "Halter", Size = Vector3.new(.14, .7, .08), CFrame = f.chest * CFrame.new(side * f.chestW * .2, .3, -.02) * CFrame.Angles(0, 0, math.rad(side * 22)), Color = trim, Material = Fabric}, "upper")
		end
		sash(trim)
		add({Name = "Moon", Shape = Enum.PartType.Ball, Size = Vector3.one * .55, CFrame = f.at(topY + .05) * CFrame.new(0, 0, -waist - .18), Color = Color3.fromRGB(255, 244, 200), Material = Enum.Material.Neon}, "lower")
		add({Name = "MoonShadow", Shape = Enum.PartType.Ball, Size = Vector3.one * .48, CFrame = f.at(topY + .1) * CFrame.new(.14, 0, -waist - .25), Color = gown}, "lower")
	else
		-- Starlight ball gown (and the fallback): a huge bell skirt with a sheer sparkling
		-- overskirt, a train, off-shoulder puffs, a sweetheart neckline and a back bow.
		local hem = waist + h * .72
		local prof = function(t) return waist + (hem - waist) * math.sqrt(t) end
		skirt(prof, 9, function(t) return gown:Lerp(white, t * .1) end)
		for i = 1, 5 do
			local t = (i - .5) / 5 * .96
			ring(topY - h * t, prof(t) + .2, h * .96 / 5 + .04, gown:Lerp(white, .45), {Name = "Overskirt", Material = Fabric, Transparency = .55})
		end
		for k = 1, 3 do
			add({Name = "Train", Size = Vector3.new(hem * 1.3 - k * .35, .14, 1.5), CFrame = f.at(groundY + .07) * CFrame.new(0, 0, hem * .62 + k * 1.15),
				Color = gown:Lerp(white, .1 + k * .04), Material = Fabric}, "lower")
		end
		for i = 1, 16 do
			local t = .3 + (i % 6) * .11
			add({Name = "Star", Shape = Enum.PartType.Ball, Size = Vector3.one * .17, CFrame = onSkirt(t, i * 2.39996, prof(t), .2),
				Color = Color3.fromRGB(255, 250, 225), Material = Enum.Material.Neon}, "lower")
		end
		ring(groundY + .13, hem + .12, .18, gold, {Name = "Hem", Material = Enum.Material.Metal})
		sash(gold, Enum.Material.Metal)
		local bowAt = f.at(topY + .05) * CFrame.new(0, 0, waist + .2)
		for side = -1, 1, 2 do
			add({Name = "Bow", Shape = Enum.PartType.Ball, Size = Vector3.new(1.15, .75, .32), CFrame = bowAt * CFrame.new(side * .58, .05, 0) * CFrame.Angles(0, 0, math.rad(side * 18)), Color = deep, Material = Fabric}, "lower")
			add({Name = "BowTail", Size = Vector3.new(.28, 1.3, .08), CFrame = bowAt * CFrame.new(side * .3, -.7, .02) * CFrame.Angles(0, 0, math.rad(side * 12)), Color = deep, Material = Fabric}, "lower")
			add({Name = "Sweetheart", Shape = Enum.PartType.Ball, Size = Vector3.new(f.chestW * .42, .3, .16), CFrame = f.chest * CFrame.new(side * f.chestW * .2, -.04, -.04), Color = trim, Material = Fabric}, "upper")
		end
		for _, arm in ipairs(f.arms) do
			add({Name = "Puff", Shape = Enum.PartType.Ball, Size = Vector3.new(arm.size.X * 2.1, math.min(1.3, arm.size.Y * .6), arm.size.Z * 2.1), CFrame = arm.cf, Color = gown:Lerp(white, .15), Material = Fabric}, arm.anchor)
		end
	end
end

function Princess.dress(char, p)
	local old = char:FindFirstChild("PrincessOutfit")
	if old then old:Destroy() end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local head = char:FindFirstChild("Head")
	local root = char:FindFirstChild("HumanoidRootPart")
	local upper = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	local lower = char:FindFirstChild("LowerTorso") or upper
	if not (hum and head and root and upper) then return end
	local r6 = hum.RigType == Enum.HumanoidRigType.R6
	local outfit = Instance.new("Folder")
	outfit.Name = "PrincessOutfit"
	outfit.Parent = char
	local function wear(anchor, props)
		local shape = props.Shape
		local part = Instance.new("Part")
		part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, true
		part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		part.Material = Enum.Material.SmoothPlastic
		for k, v in pairs(props) do if k ~= "Shape" then part[k] = v end end
		if shape then part.Shape = shape end
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = anchor, part
		weld.Parent = part
		part.Parent = outfit
		return part
	end
	local gown = Princess.gownColor(p)
	local dressId = shownId(p, "dress")
	local tiaraId, charmId, shoesId = shownId(p, "tiara"), shownId(p, "charm"), shownId(p, "shoes")
	local tiara, charm, shoes = shown(p, "tiara"), shown(p, "charm"), shown(p, "shoes")

	-- Set aside clashing clothes now, and any that finish loading later.
	for _, x in ipairs(char:GetChildren()) do if clashes(x) then x:Destroy() end end
	if not char:GetAttribute("PrincessWatch") then
		char:SetAttribute("PrincessWatch", true)
		char.ChildAdded:Connect(function(x)
			if clashes(x) then task.defer(function() if x.Parent then x:Destroy() end end) end
		end)
	end
	local colors = char:FindFirstChildOfClass("BodyColors")
	if colors then colors.TorsoColor3 = gown end
	upper.Color = gown
	lower.Color = gown

	-- The gown itself: see Princess.gown. Describe this avatar's body for it.
	local facing = CFrame.new(root.Position) * root.CFrame.Rotation
	local topY = if r6 then upper.Position.Y - upper.Size.Y * .3 else lower.Position.Y + lower.Size.Y * .1
	local groundY = if r6 then root.Position.Y - 3 else root.Position.Y - root.Size.Y / 2 - hum.HipHeight
	local arms = {}
	for _, pair in ipairs({{"left", if r6 then "Left Arm" else "LeftUpperArm"}, {"right", if r6 then "Right Arm" else "RightUpperArm"}}) do
		local arm = char:FindFirstChild(pair[2])
		if arm then table.insert(arms, {anchor = pair[1], part = arm, cf = arm.CFrame * CFrame.new(0, arm.Size.Y * (if r6 then .36 else .22), 0), size = arm.Size}) end
	end
	local frame = {
		at = function(y) return facing + Vector3.new(0, y - root.Position.Y, 0) end,
		topY = topY, groundY = groundY, h = math.max(1.4, topY - groundY - .08),
		waist = math.max(lower.Size.X, 1.6) / 2 * 1.08,
		chest = upper.CFrame * CFrame.new(0, upper.Size.Y * .3, -upper.Size.Z / 2), back = upper.CFrame * CFrame.new(0, upper.Size.Y * .3, upper.Size.Z / 2),
		chestW = upper.Size.X, shoulderY = upper.Position.Y + upper.Size.Y / 2, arms = arms,
	}
	local anchors = {lower = lower, upper = upper}
	for _, arm in ipairs(arms) do anchors[arm.anchor] = arm.part end
	Princess.gown(dressId, gown, frame, function(props, anchor) return wear(anchors[anchor] or lower, props) end)
	local upright = CFrame.Angles(0, 0, math.rad(90))

	-- Tiara, raised above any hair.
	local crownY = head.Position.Y + head.Size.Y / 2 - .05
	for _, x in ipairs(char:GetChildren()) do
		local handle = x:IsA("Accessory") and x.AccessoryType == Enum.AccessoryType.Hair and x:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then
			crownY = math.max(crownY, math.min(handle.Position.Y + handle.Size.Y / 2 - .3, head.Position.Y + head.Size.Y / 2 + .7))
		end
	end
	local crown = head.CFrame.Rotation + Vector3.new(head.Position.X, crownY, head.Position.Z)
	local tColor = if tiara then hex(tiara.color) else gold
	local ring = math.min(head.Size.X, 1.6) * .82
	wear(head, {Name = "TiaraBand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.16, ring, ring), CFrame = crown * upright,
		Color = if tiaraId == "petal" then Color3.fromRGB(150, 200, 130) else gold, Material = Enum.Material.Metal, Reflectance = .25})
	for i = 0, 4 do
		local a = math.rad(-64 + i * 32)
		local mid = i == 2
		local place = crown * CFrame.new(math.sin(a) * ring * .48, 0, -math.cos(a) * ring * .48)
		if tiaraId == "frost" then
			wear(head, {Name = "Icicle", Size = Vector3.new(.14, if mid then .8 else .5, .14), CFrame = place * CFrame.new(0, if mid then .4 else .25, 0) * CFrame.Angles(0, math.rad(45), 0),
				Color = tColor:Lerp(white, .3), Material = Enum.Material.Glass, Transparency = .1})
		elseif tiaraId == "petal" then
			wear(head, {Name = "Bloom", Shape = Enum.PartType.Ball, Size = Vector3.one * (if mid then .42 else .32), CFrame = place * CFrame.new(0, .12, 0), Color = tColor})
			wear(head, {Name = "BloomHeart", Shape = Enum.PartType.Ball, Size = Vector3.one * .14, CFrame = place * CFrame.new(0, .14, -.16), Color = Color3.fromRGB(255, 236, 160), Material = Enum.Material.Neon})
		elseif tiaraId == "starburst" then
			-- Gold spikes, each tipped with a glowing star.
			wear(head, {Name = "StarSpike", Size = Vector3.new(.1, if mid then .55 else .38, .1), CFrame = place * CFrame.new(0, if mid then .28 else .2, 0), Color = gold, Material = Enum.Material.Metal})
			wear(head, {Name = "Star", Shape = Enum.PartType.Ball, Size = Vector3.one * (if mid then .3 else .22), CFrame = place * CFrame.new(0, if mid then .6 else .42, 0), Color = tColor, Material = Enum.Material.Neon})
		elseif tiaraId == "butterfly" then
			-- Pairs of sheer wings standing up from the band.
			if i % 2 == 0 then
				for side = -1, 1, 2 do
					wear(head, {Name = "Wing", Shape = Enum.PartType.Ball, Size = Vector3.new(.34, if mid then .5 else .4, .06),
						CFrame = place * CFrame.new(side * .15, .25, 0) * CFrame.Angles(0, 0, math.rad(-side * 25)), Color = tColor, Transparency = .15})
				end
			end
		elseif tiaraId == "thorn" then
			wear(head, {Name = "Leaf", Shape = Enum.PartType.Ball, Size = Vector3.new(.18, if mid then .55 else .4, .3), CFrame = place * CFrame.new(0, .22, 0), Color = tColor})
		else
			wear(head, {Name = "TiaraPoint", Size = Vector3.new(.12, if mid then .5 else .32, .12), CFrame = place * CFrame.new(0, .2, 0) * CFrame.Angles(0, math.rad(45), 0), Color = gold, Material = Enum.Material.Metal})
		end
	end
	local gem = wear(head, {Name = "TiaraGem", Shape = Enum.PartType.Ball, Size = Vector3.one * .3,
		CFrame = crown * CFrame.new(0, .2, -ring * .5), Color = tColor:Lerp(white, .15), Material = Enum.Material.Neon})
	local glint = Instance.new("PointLight")
	glint.Color, glint.Range, glint.Brightness = tColor, 5, .8
	glint.Parent = gem

	-- Charm at the chest.
	if charm then
		local cColor = hex(charm.color)
		local chest = upper.CFrame * CFrame.new(0, upper.Size.Y * .12, -upper.Size.Z / 2 - .14)
		local piece
		if charmId == "lantern" then
			wear(upper, {Name = "LanternCap", Size = Vector3.new(.34, .08, .34), CFrame = chest * CFrame.new(0, .24, 0), Color = gold, Material = Enum.Material.Metal})
			piece = wear(upper, {Name = "Lantern", Size = Vector3.new(.28, .38, .28), CFrame = chest, Color = cColor, Material = Enum.Material.Neon})
		elseif charmId == "wish" then
			-- A glowing star with five points.
			piece = wear(upper, {Name = "Star", Shape = Enum.PartType.Ball, Size = Vector3.one * .26, CFrame = chest, Color = cColor, Material = Enum.Material.Neon})
			for k = 0, 4 do
				wear(upper, {Name = "StarPoint", Size = Vector3.new(.09, .24, .06), CFrame = chest * CFrame.Angles(0, 0, k * math.pi * 2 / 5) * CFrame.new(0, .17, 0), Color = cColor, Material = Enum.Material.Neon})
			end
		elseif charmId == "locket" then
			-- A gold heart on a fine chain.
			for side = -1, 1, 2 do
				wear(upper, {Name = "Heart", Shape = Enum.PartType.Ball, Size = Vector3.new(.22, .22, .1), CFrame = chest * CFrame.new(side * .08, .05, 0), Color = gold, Material = Enum.Material.Metal})
			end
			piece = wear(upper, {Name = "HeartTip", Size = Vector3.new(.18, .18, .1), CFrame = chest * CFrame.new(0, -.05, 0) * CFrame.Angles(0, 0, math.rad(45)), Color = gold, Material = Enum.Material.Metal})
			wear(upper, {Name = "LocketGem", Shape = Enum.PartType.Ball, Size = Vector3.one * .1, CFrame = chest * CFrame.new(0, .02, -.06), Color = cColor, Material = Enum.Material.Neon})
		elseif charmId == "mirror" then
			wear(upper, {Name = "MirrorFrame", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.08, .5, .5), CFrame = chest * CFrame.Angles(0, math.rad(90), 0), Color = gold, Material = Enum.Material.Metal})
			piece = wear(upper, {Name = "Mirror", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.06, .38, .38), CFrame = chest * CFrame.new(0, 0, -.03) * CFrame.Angles(0, math.rad(90), 0),
				Color = cColor, Material = Enum.Material.Glass, Reflectance = .4})
		else
			piece = wear(upper, {Name = "Charm", Shape = Enum.PartType.Ball, Size = Vector3.one * .4, CFrame = chest, Color = cColor, Material = if charmId == "brooch" then Enum.Material.Glass else Enum.Material.Neon})
		end
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = cColor, 7, 1.1
		light.Parent = piece
	end
	-- Slippers colour the feet (R15) or lower legs (R6); glass slippers turn to glass.
	-- Legs start from their skin colour each time, so changing slippers undoes the last pair.
	for _, name in ipairs({"LeftFoot", "RightFoot", "Left Leg", "Right Leg", "LeftLowerLeg", "RightLowerLeg"}) do
		local leg = char:FindFirstChild(name)
		if leg then
			local left = name:find("Left") ~= nil
			if colors then leg.Color = if left then colors.LeftLegColor3 else colors.RightLegColor3 end
			leg.Material, leg.Reflectance = Enum.Material.Plastic, 0
			local isFoot = name:find("Foot") ~= nil or r6
			if shoes and (isFoot or shoesId == "boots") then
				leg.Color = hex(shoes.color)
				if shoesId == "glass" then leg.Material, leg.Reflectance = Enum.Material.Glass, .2
				elseif shoesId == "ruby" then leg.Reflectance = .25 end
			end
		end
	end
	-- Sparkles and a name tag.
	local sparkle = root:FindFirstChild("PrincessSparkle") or Instance.new("ParticleEmitter")
	sparkle.Name = "PrincessSparkle"
	sparkle.Color = ColorSequence.new(gown:Lerp(white, .5))
	sparkle.LightEmission = .7
	sparkle.Size = NumberSequence.new(.3, 0)
	sparkle.Lifetime = NumberRange.new(.8, 1.3)
	sparkle.Rate = 5
	sparkle.Speed = NumberRange.new(.4, 1)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.Parent = root
	local player = Players:GetPlayerFromCharacter(char)
	local tag = Instance.new("BillboardGui")
	tag.Name = "PrincessTag"
	tag.Size = UDim2.fromOffset(170, 38)
	tag.StudsOffset = Vector3.new(0, 2.9, 0)
	tag.MaxDistance = 90
	tag.Parent = outfit
	tag.Adornee = head
	local function line(text, y, size, ink)
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 0, size + 4)
		label.Position = UDim2.fromOffset(0, y)
		label.BackgroundTransparency = 1
		label.FontFace = Theme.bold
		label.TextSize = size
		label.TextColor3 = ink
		label.TextStrokeColor3 = gown:Lerp(black, .45)
		label.TextStrokeTransparency = .1
		label.Text = text
		label.Parent = tag
	end
	line("Princess " .. (if player then player.DisplayName else "of Moonrose"), 0, 15, hex("FFEDF8"))
	line(C.heroes[p.hero].name, 19, 12, tColor:Lerp(white, .4))
end

return Princess
