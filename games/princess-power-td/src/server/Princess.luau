--!nonstrict
-- Dresses the player's own avatar as a princess. Her face, skin, hair and back or
-- shoulder accessories stay; hats and clothing are set aside for a ball gown cut from
-- her dress (or palette colour), a tiara, a charm, slippers, puff sleeves and a sash bow,
-- plus sparkles and a name tag. Re-running replaces the old outfit.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS:WaitForChild("PrincessShared"):WaitForChild("Content"))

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
}

Princess.cuts = cuts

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
	local trim = gown:Lerp(white, .5)
	local deep = gown:Lerp(black, .18)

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

	-- Skirt: stacked slices following the dress's silhouette, from the waist to the floor.
	local upright = CFrame.Angles(0, 0, math.rad(90))
	local facing = CFrame.new(root.Position) * root.CFrame.Rotation
	local function at(y) return facing + Vector3.new(0, y - root.Position.Y, 0) end
	local topY = if r6 then upper.Position.Y - upper.Size.Y * .3 else lower.Position.Y + lower.Size.Y * .1
	local groundY = if r6 then root.Position.Y - 3 else root.Position.Y - root.Size.Y / 2 - hum.HipHeight
	local h = math.max(1.4, topY - groundY - .08)
	local waist = math.max(lower.Size.X, 1.6) / 2 * 1.08
	local hem = waist + h * .58
	local cut = cuts[dressId] or cuts.starlight
	local slices = 8
	for i = 1, slices do
		local t = (i - .5) / slices
		local r = cut(t, waist, hem)
		local band = if dressId == "wanderweave" then math.ceil(t * 3 - 1e-6) else 1
		local shade = if dressId == "wanderweave" and band % 2 == 0 then gown:Lerp(white, .22) else gown:Lerp(white, t * .12)
		wear(lower, {Name = "Skirt", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h / slices + .06, r * 2, r * 2),
			CFrame = at(topY - h * t) * upright, Color = shade, Reflectance = .04})
	end
	-- Hem trim, with pearls or petals.
	local hemR = cut(1, waist, hem)
	wear(lower, {Name = "Hem", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.2, hemR * 2 + .2, hemR * 2 + .2),
		CFrame = at(groundY + .14) * upright, Color = trim, Material = Enum.Material.Fabric})
	if dressId == "wanderweave" then
		for band = 1, 2 do
			local r = cut(band / 3, waist, hem)
			wear(lower, {Name = "Ruffle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.16, r * 2 + .18, r * 2 + .18),
				CFrame = at(topY - h * band / 3 + .05) * upright, Color = trim, Material = Enum.Material.Fabric})
		end
	end
	local around = if dressId == "roseguard" then 9 else 14
	for i = 1, around do
		local a = (i / around) * math.pi * 2
		if dressId == "roseguard" then
			-- Overlapping petals around the hem.
			wear(lower, {Name = "Petal", Shape = Enum.PartType.Ball, Size = Vector3.new(hemR * .75, h * .42, .5),
				CFrame = at(groundY + h * .22) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -hemR * .93) * CFrame.Angles(math.rad(-10), 0, 0),
				Color = gown:Lerp(white, .3)})
		else
			wear(lower, {Name = "Pearl", Shape = Enum.PartType.Ball, Size = Vector3.one * .28,
				CFrame = at(groundY + .3) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -hemR - .06), Color = white, Material = Enum.Material.Glass})
		end
	end
	if dressId == "starlight" or dressId == "moon" then
		-- A scatter of tiny stars over the lower skirt.
		for i = 1, 11 do
			local a = i * 2.39996
			local t = .45 + (i % 5) * .11
			local r = cut(t, waist, hem)
			wear(lower, {Name = "Star", Shape = Enum.PartType.Ball, Size = Vector3.one * .16,
				CFrame = at(topY - h * t) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -r - .02), Color = Color3.fromRGB(255, 250, 225), Material = Enum.Material.Neon})
		end
	end
	-- Sash with a bow at the back.
	wear(lower, {Name = "Sash", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.34, waist * 2 + .14, waist * 2 + .14),
		CFrame = at(topY + .05) * upright, Color = trim, Material = Enum.Material.Fabric})
	local bowAt = at(topY + .05) * CFrame.new(0, 0, waist + .2)
	for side = -1, 1, 2 do
		wear(lower, {Name = "Bow", Shape = Enum.PartType.Ball, Size = Vector3.new(.95, .62, .3),
			CFrame = bowAt * CFrame.new(side * .5, .05, 0) * CFrame.Angles(0, 0, math.rad(side * 18)), Color = deep, Material = Enum.Material.Fabric})
		wear(lower, {Name = "BowTail", Size = Vector3.new(.24, .9, .08),
			CFrame = bowAt * CFrame.new(side * .25, -.5, .02) * CFrame.Angles(0, 0, math.rad(side * 12)), Color = deep, Material = Enum.Material.Fabric})
	end
	wear(lower, {Name = "BowKnot", Shape = Enum.PartType.Ball, Size = Vector3.one * .34, CFrame = bowAt * CFrame.new(0, .05, .05), Color = trim})
	-- Neckline trim and puff sleeves that move with the arms.
	wear(upper, {Name = "Neckline", Size = Vector3.new(upper.Size.X * .86, .14, .1),
		CFrame = upper.CFrame * CFrame.new(0, upper.Size.Y * .3, -upper.Size.Z / 2 - .03), Color = trim, Material = Enum.Material.Fabric})
	for _, name in ipairs(if r6 then {"Left Arm", "Right Arm"} else {"LeftUpperArm", "RightUpperArm"}) do
		local arm = char:FindFirstChild(name)
		if arm then
			local top = if r6 then arm.Size.Y * .36 else arm.Size.Y * .22
			wear(arm, {Name = "Sleeve", Shape = Enum.PartType.Ball, Size = Vector3.new(arm.Size.X * 1.75, math.min(1.1, arm.Size.Y * .62), arm.Size.Z * 1.75),
				CFrame = arm.CFrame * CFrame.new(0, top, 0), Color = gown:Lerp(white, .12), Material = Enum.Material.Fabric})
		end
	end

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
				if shoesId == "glass" then leg.Material, leg.Reflectance = Enum.Material.Glass, .2 end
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
		label.Font = Enum.Font.GothamBold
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
