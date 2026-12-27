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
	nightfall = function(t, a, b) return a + (b - a) * t ^ .6 end, -- midnight ball gown
	aurora = function(t, a, b) return a + (b - a) * t ^ 1.15 end, -- flowing A-line
	swan = function(t, a, b) return a + (b - a) * t ^ .7 end, -- feathered tutu gown
	blossom = function(t, a, b) return a + (b - a) * t ^ .75 end, -- petal tiers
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
		-- Straight straps over the shoulders: angled inward they met under the chin and
		-- read as a beard.
		for side = -1, 1, 2 do
			add({Name = "Halter", Size = Vector3.new(.14, .42, .08), CFrame = f.chest * CFrame.new(side * f.chestW * .33, .16, -.02), Color = trim, Material = Fabric}, "upper")
		end
		sash(trim)
		add({Name = "Moon", Shape = Enum.PartType.Ball, Size = Vector3.one * .55, CFrame = f.at(topY + .05) * CFrame.new(0, 0, -waist - .18), Color = Color3.fromRGB(255, 244, 200), Material = Enum.Material.Neon}, "lower")
		add({Name = "MoonShadow", Shape = Enum.PartType.Ball, Size = Vector3.one * .48, CFrame = f.at(topY + .1) * CFrame.new(.14, 0, -waist - .25), Color = gown}, "lower")
	elseif id == "nightfall" then
		-- Midnight ball gown: the skirt is a night sky, with constellations drawn across it,
		-- a glowing horizon at the hem, a sheer cape and a crescent moon at the waist.
		local hem = waist + h * .66
		local prof = function(t) return waist + (hem - waist) * t ^ .6 end
		local star = Color3.fromRGB(255, 248, 220)
		skirt(prof, 10, function(t) return gown:Lerp(black, .28 * (1 - t)):Lerp(Color3.fromRGB(176, 132, 214), math.max(0, t - .55) * .9) end)
		-- Each constellation is a row of {angle in degrees, depth} joined star to star.
		for _, sky in ipairs({
			{{-52, .34}, {-36, .5}, {-46, .68}, {-22, .78}},
			{{8, .4}, {22, .56}, {10, .72}, {34, .84}},
			{{64, .36}, {80, .55}, {70, .74}},
			{{128, .4}, {146, .6}, {166, .5}, {184, .7}},
			{{-128, .42}, {-108, .58}, {-122, .76}},
		}) do
			local last = nil
			for i, s in ipairs(sky) do
				local at = onSkirt(s[2], math.rad(s[1]), prof(s[2]), .13)
				add({Name = "Star", Shape = Enum.PartType.Ball, Size = Vector3.one * (if i == 2 then .3 else .2), CFrame = at, Color = star, Material = Enum.Material.Neon}, "lower")
				if last then
					add({Name = "StarLine", Size = Vector3.new(.045, .045, (at.Position - last).Magnitude), CFrame = CFrame.lookAt((at.Position + last) / 2, at.Position),
						Color = Color3.fromRGB(196, 200, 255), Material = Enum.Material.Neon, Transparency = .25}, "lower")
				end
				last = at.Position
			end
		end
		ring(groundY + .13, hem + .1, .16, Color3.fromRGB(200, 208, 255), {Name = "Hem", Material = Enum.Material.Metal})
		local cape = f.shoulderY - groundY - .5
		back(cape, f.chestW * 1.7, gown:Lerp(Color3.fromRGB(150, 130, 220), .45), {Transparency = .4})
		for i = 1, 6 do
			add({Name = "CapeStar", Shape = Enum.PartType.Ball, Size = Vector3.one * .15,
				CFrame = f.back * CFrame.new(((i * 41) % 11 / 11 - .5) * f.chestW * 1.3, .1 - (i / 7) * cape, .32), Color = star, Material = Enum.Material.Neon}, "upper")
		end
		sash(Color3.fromRGB(200, 208, 255), Enum.Material.Metal)
		for k = -3, 3 do -- a crescent moon, drawn as an arc of beads
			local a = math.rad(200 + k * 32)
			add({Name = "Crescent", Shape = Enum.PartType.Ball, Size = Vector3.one * (.24 - math.abs(k) * .04),
				CFrame = f.at(topY + .05) * CFrame.new(math.cos(a) * .26, math.sin(a) * .26, -waist - .2), Color = star, Material = Enum.Material.Neon}, "lower")
		end
		for _, arm in ipairs(f.arms) do
			add({Name = "Sleeve", Shape = Enum.PartType.Ball, Size = Vector3.new(arm.size.X * 1.7, arm.size.Y * .5, arm.size.Z * 1.7), CFrame = arm.cf, Color = gown:Lerp(Color3.fromRGB(150, 130, 220), .4), Transparency = .15}, arm.anchor)
			add({Name = "SleeveStar", Shape = Enum.PartType.Ball, Size = Vector3.one * .18, CFrame = arm.cf * CFrame.new(0, 0, -arm.size.Z * .85), Color = star, Material = Enum.Material.Neon}, arm.anchor)
		end
	elseif id == "aurora" then
		-- Northern lights: the skirt shifts colour from waist to hem, with ribbons of light
		-- winding down around it, a short train and floating sleeves.
		local hem = waist + h * .6
		local prof = function(t) return waist + (hem - waist) * t ^ 1.15 end
		local hue, sat, val = gown:ToHSV()
		local function glow(t, s) return Color3.fromHSV((hue + t * .32) % 1, math.clamp(sat * (s or 1), .2, .75), math.max(val, .82)) end
		skirt(prof, 12, function(t) return glow(t):Lerp(white, .12) end)
		for r = 0, 2 do
			local last = nil
			for k = 0, 14 do
				local t = .08 + k / 14 * .86
				local a = r * math.pi * 2 / 3 + k * .24
				local at = onSkirt(t, a, prof(t), .1 + math.sin(k * 1.2) * .05)
				if last then
					add({Name = "Ribbon", Size = Vector3.new(.06, .2, (at.Position - last.Position).Magnitude + .06), CFrame = CFrame.lookAt((at.Position + last.Position) / 2, at.Position, -at.LookVector:Cross(at.Position - last.Position)),
						Color = glow(t + .3, .7):Lerp(white, .45), Transparency = .1}, "lower")
				end
				last = at
			end
		end
		for k = 1, 2 do
			add({Name = "Train", Size = Vector3.new(hem * 1.15 - k * .35, .12, 1.4), CFrame = f.at(groundY + .07) * CFrame.new(0, 0, hem * .62 + k * 1.05), Color = glow(1):Lerp(white, .15)}, "lower")
		end
		sash(gold, Enum.Material.Metal)
		add({Name = "SashGem", Shape = Enum.PartType.Ball, Size = Vector3.new(.42, .42, .25), CFrame = f.at(topY + .05) * CFrame.new(0, 0, -waist - .12), Color = glow(.6):Lerp(white, .3), Material = Enum.Material.Neon}, "lower")
		for _, arm in ipairs(f.arms) do
			for k = 0, 2 do
				add({Name = "FloatSleeve", Shape = Enum.PartType.Ball, Size = Vector3.new(arm.size.X * (1.4 + k * .3), arm.size.Y * .26, arm.size.Z * (1.4 + k * .3)),
					CFrame = arm.cf * CFrame.new(0, -k * arm.size.Y * .2, 0), Color = glow(k * .35):Lerp(white, .3), Transparency = .1 + k * .2}, arm.anchor)
			end
		end
		add({Name = "Neckline", Size = Vector3.new(f.chestW * .84, .12, .08), CFrame = f.chest * CFrame.new(0, 0, -.03), Color = gold, Material = Enum.Material.Metal}, "upper")
	elseif id == "swan" then
		-- Swan princess: tiers of soft feathers, a pearl belt, feather cuffs and a pair of
		-- wings folded behind her.
		local hem = waist + h * .64
		local prof = function(t) return waist + (hem - waist) * t ^ .7 end
		local shade = gown:Lerp(Color3.fromRGB(140, 156, 214), .6)
		skirt(prof, 6, function(t) return gown:Lerp(shade, .7 - t * .3) end)
		for tier = 1, 3 do
			local t = .1 + tier * .27
			local n = 8 + tier * 2
			for i = 1, n do
				local a = (i + tier * .5) / n * math.pi * 2
				add({Name = "Feather", Shape = Enum.PartType.Ball, Size = Vector3.new(prof(t) * .5, h * .4, .2),
					CFrame = onSkirt(t, a, prof(t) * .98) * CFrame.Angles(math.rad(-20), 0, 0), Color = if i % 2 == 0 then gown else gown:Lerp(shade, .45)}, "lower")
			end
		end
		sash(gown:Lerp(white, .6))
		for k = -3, 3 do
			add({Name = "Pearl", Shape = Enum.PartType.Ball, Size = Vector3.one * (.26 - math.abs(k) * .02), CFrame = f.at(topY + .05) * CFrame.Angles(0, math.rad(k * 17), 0) * CFrame.new(0, 0, -waist - .14), Color = Color3.fromRGB(255, 246, 232), Reflectance = .15}, "lower")
		end
		for side = -1, 1, 2 do
			for k = 0, 4 do -- long feathers fanning down and out from each shoulder blade
				local long = 2.7 - k * .3
				add({Name = "Wing", Shape = Enum.PartType.Ball, Size = Vector3.new(.62, long, .18),
					CFrame = f.back * CFrame.new(side * .3, .35, .3 + k * .04) * CFrame.Angles(math.rad(12), 0, math.rad(side * (14 + k * 19))) * CFrame.new(0, -long * .42, 0),
					Color = if k % 2 == 0 then gown else gown:Lerp(shade, .5)}, "upper")
			end
			add({Name = "WingTop", Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, .7, .45), CFrame = f.back * CFrame.new(side * .6, .4, .3) * CFrame.Angles(0, 0, math.rad(side * 18)), Color = gown}, "upper")
		end
		for _, arm in ipairs(f.arms) do
			for k = -1, 1 do
				add({Name = "FeatherCuff", Shape = Enum.PartType.Ball, Size = Vector3.new(arm.size.X * .85, arm.size.Y * .42, arm.size.Z * .6),
					CFrame = arm.cf * CFrame.Angles(0, k * 1.2, 0) * CFrame.new(0, 0, -arm.size.Z * .5) * CFrame.Angles(math.rad(-16), 0, 0), Color = if k == 0 then gown else gown:Lerp(shade, .35)}, arm.anchor)
			end
		end
	elseif id == "blossom" then
		-- Cherry blossom: three cloud-soft petal tiers with a blossoming branch climbing
		-- from the hem to her waist, and blossoms on her sleeves.
		local hem = waist + h * .62
		local prof = function(t) return waist + (hem - waist) * t ^ .75 end
		local bark, heart = Color3.fromRGB(134, 92, 84), Color3.fromRGB(255, 226, 140)
		skirt(prof, 7, function(t) return gown:Lerp(white, .12 - t * .12) end)
		for tier = 1, 3 do
			local t = .08 + tier * .29
			local n = 7 + tier * 2
			for i = 1, n do
				local a = (i + tier * .5) / n * math.pi * 2
				add({Name = "PetalTier", Shape = Enum.PartType.Ball, Size = Vector3.new(prof(t) * .74, h * .22, .5), CFrame = onSkirt(t, a, prof(t) * .93),
					Color = gown:Lerp(white, if (i + tier) % 2 == 0 then .22 else 0)}, "lower")
			end
		end
		local function flower(at, size, anchor)
			for k = 0, 4 do
				add({Name = "Blossom", Shape = Enum.PartType.Ball, Size = Vector3.new(size * .62, size * .62, size * .3),
					CFrame = at * CFrame.Angles(0, 0, k * math.pi * 2 / 5) * CFrame.new(0, size * .34, 0), Color = Color3.fromRGB(255, 236, 244)}, anchor)
			end
			add({Name = "BlossomHeart", Shape = Enum.PartType.Ball, Size = Vector3.one * size * .34, CFrame = at * CFrame.new(0, 0, -size * .12), Color = heart, Material = Enum.Material.Neon}, anchor)
		end
		local last = nil
		for k = 0, 6 do
			local t = .94 - k * .15
			local at = onSkirt(math.max(t, .02), math.rad(46 - k * 13 + (k % 2) * 7), prof(math.max(t, .02)), .34)
			if last then
				add({Name = "Branch", Size = Vector3.new(.13 - k * .01, .13 - k * .01, (at.Position - last).Magnitude + .08), CFrame = CFrame.lookAt((at.Position + last) / 2, at.Position), Color = bark}, "lower")
			end
			last = at.Position
			if k == 1 or k == 3 or k == 5 then flower(at * CFrame.new(if k == 3 then .3 else -.3, .1, -.06), if k == 3 then .8 else .62, "lower") end
		end
		sash(gown:Lerp(Color3.fromRGB(206, 84, 130), .55))
		for _, arm in ipairs(f.arms) do
			add({Name = "Puff", Shape = Enum.PartType.Ball, Size = Vector3.new(arm.size.X * 1.8, arm.size.Y * .5, arm.size.Z * 1.8), CFrame = arm.cf, Color = gown:Lerp(white, .12)}, arm.anchor)
			flower(arm.cf * CFrame.new(0, .05, -arm.size.Z * .9), .5, arm.anchor)
		end
		for side = -1, 1, 2 do
			add({Name = "Scallop", Shape = Enum.PartType.Ball, Size = Vector3.new(f.chestW * .38, .26, .14), CFrame = f.chest * CFrame.new(side * f.chestW * .2, -.03, -.04), Color = gown:Lerp(white, .6)}, "upper")
		end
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

-- Hairstyles (see C.hairstyles), built onto the head from soft rounded pieces. `add(props)`
-- makes one part welded to the head; `color` is the hair colour and `accent` the ribbon
-- colour. Returns the height above the head's centre where a tiara should sit.
-- Head space: x to her right, y up, z toward her back (her face looks along -z).
function Princess.hair(id, headCf, headSize, color, accent, add)
	local u = math.clamp(headSize.X, .9, 1.6)
	local light, dark = color:Lerp(white, .16), color:Lerp(black, .16)
	local function at(x, y, z) return headCf * CFrame.new(x * u, y * u, z * u) end
	local function blob(name, sx, sy, sz, cf, c)
		return add({Name = name, Shape = Enum.PartType.Ball, Size = Vector3.new(sx * u, sy * u, sz * u), CFrame = cf, Color = c or color, Reflectance = .03})
	end
	local function ribbon(cf, size)
		for side = -1, 1, 2 do
			blob("Bow", .42 * size, .28 * size, .14 * size, cf * CFrame.new(side * .2 * u * size, 0, 0) * CFrame.Angles(0, 0, math.rad(side * 20)), accent)
		end
		blob("BowKnot", .14 * size, .14 * size, .14 * size, cf, accent:Lerp(black, .15))
	end
	-- Every style: a cap over the crown and back of the head, locks framing the face,
	-- and side-swept bangs.
	local big = id == "bob"
	blob("HairCap", if big then 1.22 else 1.14, if big then 1.04 else 1, if big then 1.22 else 1.16, at(0, .2, .16))
	blob("HairBack", 1.1, 1, .9, at(0, -.04, .3), dark)
	-- Locks framing the face end above the chin: hanging past the jaw they read as a beard.
	for side = -1, 1, 2 do
		blob("FaceLock", .22, .66, .44, at(side * .55, .1, .04))
	end
	for k = -1, 1 do
		blob("Bangs", .5, .3, .3, at(k * .27, .44 - math.abs(k) * .04, -.36) * CFrame.Angles(0, 0, math.rad(-22 + k * 6)), if k == 0 then light else color)
	end
	local top = .5
	if id == "waves" then
		-- Long waves down her back, and a lock over each shoulder.
		for i = 0, 4 do
			blob("Waves", 1.2 - i * .06, .78, .5, at((i % 2 * 2 - 1) * .07, -.5 - i * .52, .6 + i * .02), if i % 2 == 0 then color else light)
		end
		for side = -1, 1, 2 do
			for k = 0, 2 do
				blob("Lock", .3 - k * .03, .56, .3, at(side * (.62 + k % 2 * .05), -.45 - k * .45, -.36 - k * .04), if k == 1 then light else color)
			end
		end
	elseif id == "bun" then
		-- A high bun with a ribbon round its base, and a ringlet at each side.
		blob("Bun", .78, .7, .78, at(0, .8, .3), light)
		add({Name = "BunRibbon", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.14 * u, .74 * u, .74 * u), CFrame = at(0, .55, .3) * CFrame.Angles(0, 0, math.rad(90)), Color = accent})
		ribbon(at(0, .62, .66), 1)
		for side = -1, 1, 2 do
			for k = 0, 3 do
				blob("Ringlet", .26 - k * .02, .26, .26, at(side * (.6 + (k % 2) * .06), .02 - k * .14, .08), if k % 2 == 0 then color else light)
			end
		end
		top = .48
	elseif id == "pony" then
		-- A high ponytail tied with a bow, falling to her shoulder blades.
		blob("Tie", .3, .3, .3, at(0, .52, .58), accent)
		ribbon(at(0, .66, .66), 1.1)
		local tail = {{.42, .85, .52}, {.06, 1.02, .5}, {-.38, 1.06, .46}, {-.82, 1, .4}, {-1.22, .9, .3}}
		for i, v in ipairs(tail) do
			blob("Ponytail", v[3], .62, v[3], at(0, v[1], v[2]), if i % 2 == 0 then light else color)
		end
	elseif id == "twintails" then
		-- Two long tails tied up high, swinging out and down.
		for side = -1, 1, 2 do
			blob("Tie", .26, .26, .26, at(side * .6, .36, .18), accent)
			ribbon(at(side * .62, .5, .2) * CFrame.Angles(0, math.rad(side * 90), 0), .8)
			local tail = {{.86, .22, .46}, {.98, -.24, .44}, {1, -.7, .4}, {.96, -1.14, .36}, {.9, -1.52, .28}}
			for i, v in ipairs(tail) do
				blob("Twintail", v[3], .58, v[3], at(side * v[1], v[2], .34), if i % 2 == 0 then light else color)
			end
		end
	elseif id == "bob" then
		-- A ring of bouncy curls at jaw length.
		for row = 0, 1 do
			for i = 0, 8 do
				local a = math.rad(-112 + i * 28)
				blob("Curl", .44, .44, .44, at(math.sin(a) * (.6 - row * .04), -.24 + row * .3, math.cos(a) * .52 + .1), if (i + row) % 2 == 0 then color else light)
			end
		end
		top = .52
	elseif id == "braid" then
		-- A braid from behind her ear, over her shoulder and down the front.
		local from, to = Vector3.new(.5, -.3, .26), Vector3.new(.66, -1.95, -.44)
		for i = 0, 7 do
			local t = i / 7
			local v = from:Lerp(to, t)
			blob("Braid", .36 - t * .1, .34, .3 - t * .06, at(v.X + (i % 2 * 2 - 1) * .05, v.Y, v.Z) * CFrame.Angles(0, 0, math.rad((i % 2 * 2 - 1) * 24)), if i % 2 == 0 then color else light)
		end
		blob("Tie", .2, .16, .2, at(to.X, to.Y - .2, to.Z), accent)
		blob("Tuft", .22, .34, .2, at(to.X, to.Y - .42, to.Z))
	end
	return top * u
end

local function isHair(x)
	return x:IsA("Accessory") and x.AccessoryType == Enum.AccessoryType.Hair
end
-- Hides (or shows again) an avatar hair accessory, remembering how see-through it was.
local function hideHair(x, hide)
	for _, d in ipairs(x:GetDescendants()) do
		if d:IsA("BasePart") then
			local was = d:GetAttribute("PrincessShown")
			if hide then
				if was == nil then d:SetAttribute("PrincessShown", d.Transparency) end
				d.Transparency = 1
			elseif was ~= nil then
				d.Transparency = was
				d:SetAttribute("PrincessShown", nil)
			end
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

	-- Set aside clashing clothes now, and any that finish loading later. A princess
	-- hairstyle hides her avatar's own hair, which comes back with "My Own Hair".
	local style = if C.hairstyles[p.hair or "own"] then p.hair or "own" else "own"
	char:SetAttribute("PrincessHair", style)
	-- Her pet follows her; every client draws it (see PetDriver).
	char:SetAttribute("Pet", if C.pets[p.pet or ""] then p.pet else "bunny")
	char:SetAttribute("PetOutfit", p.petOutfit or "none")
	for _, x in ipairs(char:GetChildren()) do
		if clashes(x) then x:Destroy()
		elseif isHair(x) then hideHair(x, style ~= "own") end
	end
	if not char:GetAttribute("PrincessWatch") then
		char:SetAttribute("PrincessWatch", true)
		char.ChildAdded:Connect(function(x)
			if clashes(x) then task.defer(function() if x.Parent then x:Destroy() end end)
			elseif isHair(x) then task.defer(function() if x.Parent then hideHair(x, char:GetAttribute("PrincessHair") ~= "own") end end) end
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

	-- Hair, then the tiara raised above it.
	local crownY = head.Position.Y + head.Size.Y / 2 - .05
	if style ~= "own" then
		local hairColor = hex((C.hairColors[p.hairColor] or C.hairColors.chestnut).color)
		crownY = head.Position.Y + Princess.hair(style, head.CFrame, head.Size, hairColor, gown:Lerp(white, .2), function(props) return wear(head, props) end)
	else
		for _, x in ipairs(char:GetChildren()) do
			local handle = isHair(x) and x:FindFirstChild("Handle")
			if handle and handle:IsA("BasePart") then
				crownY = math.max(crownY, math.min(handle.Position.Y + handle.Size.Y / 2 - .3, head.Position.Y + head.Size.Y / 2 + .7))
			end
		end
	end
	local crown = head.CFrame.Rotation + Vector3.new(head.Position.X, crownY, head.Position.Z)
	local tColor = if tiara then hex(tiara.color) else gold
	local ring = math.min(head.Size.X, 1.6) * .82
	wear(head, {Name = "TiaraBand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.16, ring, ring), CFrame = crown * upright,
		Color = if tiaraId == "petal" then Color3.fromRGB(150, 200, 130) else gold, Material = Enum.Material.Metal, Reflectance = .25})
	local circlet = if tiaraId == "forgetmenot" then Princess.circlet(function(props) return wear(head, props) end, crown, ring, tColor) else nil
	for i = 0, if circlet then -1 else 4 do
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
		elseif tiaraId == "nightstar" then
			-- Glowing stars on silver stems, and a crescent moon over the middle.
			if mid then
				for k = -3, 3 do
					local b = math.rad(180 + k * 33)
					wear(head, {Name = "Crescent", Shape = Enum.PartType.Ball, Size = Vector3.one * (.2 - math.abs(k) * .03), CFrame = place * CFrame.new(math.cos(b) * .24, .5 + math.sin(b) * .24, 0),
						Color = Color3.fromRGB(255, 246, 214), Material = Enum.Material.Neon})
				end
			else
				local tall = if i == 1 or i == 3 then .42 else .26
				wear(head, {Name = "StarStem", Size = Vector3.new(.06, tall, .06), CFrame = place * CFrame.new(0, tall / 2, 0), Color = Color3.fromRGB(222, 226, 246), Material = Enum.Material.Metal})
				for k = 0, 1 do
					wear(head, {Name = "NightStar", Size = Vector3.new(.17, .17, .08), CFrame = place * CFrame.new(0, tall + .06, 0) * CFrame.Angles(0, 0, math.rad(k * 45)), Color = tColor, Material = Enum.Material.Neon})
				end
			end
		elseif tiaraId == "thorn" then
			wear(head, {Name = "Leaf", Shape = Enum.PartType.Ball, Size = Vector3.new(.18, if mid then .55 else .4, .3), CFrame = place * CFrame.new(0, .22, 0), Color = tColor})
		else
			wear(head, {Name = "TiaraPoint", Size = Vector3.new(.12, if mid then .5 else .32, .12), CFrame = place * CFrame.new(0, .2, 0) * CFrame.Angles(0, math.rad(45), 0), Color = gold, Material = Enum.Material.Metal})
		end
	end
	local gem = circlet or wear(head, {Name = "TiaraGem", Shape = Enum.PartType.Ball, Size = Vector3.one * .3,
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

-- The Forget-Me-Not Circlet above its band: four little blue flowers with leaves between
-- them, and a gold heart in front. `add` makes a part; the crown's centre is at cf, front -Z,
-- and the band is `ring` studs across. Returns the heart. The vanity shows the same design.
function Princess.circlet(add, cf, ring, blue)
	local gold, leaf = Color3.fromRGB(255, 206, 84), Color3.fromRGB(122, 184, 118)
	local function around(degrees, up, out)
		return cf * CFrame.Angles(0, math.rad(-degrees), 0) * CFrame.new(0, up, -ring * .5 - out)
	end
	for i, degrees in ipairs({-76, -40, 40, 76}) do
		local near = i == 2 or i == 3
		local size = if near then 1 else .82
		local at = around(degrees, .26, .04) * CFrame.Angles(math.rad(14), 0, 0)
		for k = 0, 4 do
			add({Name = "ForgetMeNot", Shape = Enum.PartType.Ball, Size = Vector3.new(.2, .22, .1) * size,
				CFrame = at * CFrame.Angles(0, 0, k * math.pi * 2 / 5) * CFrame.new(0, .14 * size, 0), Color = if k % 2 == 0 then blue else blue:Lerp(Color3.new(1, 1, 1), .22)})
		end
		add({Name = "FlowerEye", Shape = Enum.PartType.Ball, Size = Vector3.one * .13 * size, CFrame = at * CFrame.new(0, 0, -.05), Color = Color3.fromRGB(255, 226, 120), Material = Enum.Material.Neon})
	end
	for _, degrees in ipairs({-58, -22, 22, 58}) do
		add({Name = "CircletLeaf", Shape = Enum.PartType.Ball, Size = Vector3.new(.3, .13, .08), CFrame = around(degrees, .16, .03) * CFrame.Angles(0, 0, math.rad(if degrees < 0 then 24 else -24)), Color = leaf})
	end
	local heart = around(0, .32, .07)
	for side = -1, 1, 2 do
		add({Name = "HeartHalf", Shape = Enum.PartType.Ball, Size = Vector3.new(.22, .22, .12), CFrame = heart * CFrame.new(side * .078, .075, 0), Color = gold, Reflectance = .08})
	end
	return add({Name = "Heart", Size = Vector3.new(.21, .21, .11), CFrame = heart * CFrame.Angles(0, 0, math.rad(45)), Color = gold, Reflectance = .08})
end

-- A still copy of her in another outfit, for the first-visit cards.
function Princess.preview(char, p)
	local was = char.Archivable
	char.Archivable = true
	local copy = char:Clone()
	char.Archivable = was
	if not copy then return nil end
	Princess.dress(copy, p)
	for _, d in ipairs(copy:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Sound") then d:Destroy() end
	end
	return copy
end

return Princess
