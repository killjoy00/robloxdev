--!nonstrict
-- Dresses a character as the player's princess: a gown in her dress (or palette) colour,
-- a tiara, a glowing charm and coloured shoes, from what she wears (looks first, then
-- equipped gear), plus sparkles and a name tag. Re-running replaces the old outfit.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS:WaitForChild("PrincessShared"):WaitForChild("Content"))

local Princess = {}
local white = Color3.new(1, 1, 1)
local function hex(s) return Color3.fromHex((s:gsub("#", ""))) end
local function shown(p, slot)
	local id = p.looks[slot] or p.equip[slot]
	return C.gear[id]
end

function Princess.gownColor(p)
	if p.tint and C.palettes[p.tint] then return hex(C.palettes[p.tint].color) end
	local dress = shown(p, "dress")
	return if dress then hex(dress.color) else hex(C.heroes[p.hero].color)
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
	local tiara, charm, shoes = shown(p, "tiara"), shown(p, "charm"), shown(p, "shoes")
	-- Clothing textures would hide the gown colour on the torso.
	for _, d in ipairs(char:GetChildren()) do
		if d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") then d:Destroy() end
	end
	local colors = char:FindFirstChildOfClass("BodyColors")
	if colors then colors.TorsoColor3 = gown end
	upper.Color = gown
	lower.Color = gown
	-- Gown: three widening tiers from the hips to just above the ground.
	local upright = CFrame.Angles(0, 0, math.rad(90))
	local facing = CFrame.new(root.Position) * root.CFrame.Rotation
	local topY = lower.Position.Y - lower.Size.Y * .25
	local groundY = root.Position.Y - root.Size.Y / 2 - hum.HipHeight
	if hum.RigType == Enum.HumanoidRigType.R6 then groundY = root.Position.Y - 3 end
	local h = math.max(1.4, topY - groundY - .1)
	local w = math.max(1.6, lower.Size.X) * 1.4
	for i = 1, 3 do
		local y = topY - h * (i - .5) / 3
		wear(lower, {Name = "GownTier" .. i, Shape = Enum.PartType.Cylinder, Size = Vector3.new(h / 3 + .05, w + (i - 1) * 1, w + (i - 1) * 1),
			CFrame = (facing + Vector3.new(0, y - root.Position.Y, 0)) * upright, Color = gown:Lerp(white, (i - 1) * .07)})
	end
	wear(lower, {Name = "GownHem", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.18, w + 2, w + 2),
		CFrame = (facing + Vector3.new(0, topY - h - root.Position.Y + .1, 0)) * upright, Color = gown:Lerp(white, .55)})
	wear(lower, {Name = "Sash", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.25, w * .95, w * .95),
		CFrame = (facing + Vector3.new(0, topY - root.Position.Y + .05, 0)) * upright, Color = gown:Lerp(white, .45)})
	-- Tiara: a band with five points and a centre gem.
	local tColor = if tiara then hex(tiara.color) else hex("FFD47B")
	local crown = head.CFrame * CFrame.new(0, head.Size.Y / 2 + .05, 0)
	wear(head, {Name = "TiaraBand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.18, head.Size.X * .8, head.Size.X * .8), CFrame = crown * upright,
		Color = tColor, Material = Enum.Material.Neon})
	for i = 0, 4 do
		local a = math.rad(-60 + i * 30)
		local r = head.Size.X * .4
		wear(head, {Name = "TiaraPoint", Shape = Enum.PartType.Ball, Size = Vector3.one * (if i == 2 then .42 else .28),
			CFrame = crown * CFrame.new(math.sin(a) * r, if i == 2 then .3 else .18, -math.cos(a) * r), Color = if i == 2 then white else tColor, Material = Enum.Material.Neon})
	end
	-- Charm: a glowing gem at the chest.
	if charm then
		local gem = wear(upper, {Name = "Charm", Shape = Enum.PartType.Ball, Size = Vector3.one * .45,
			CFrame = upper.CFrame * CFrame.new(0, upper.Size.Y * .18, -upper.Size.Z / 2 - .12), Color = hex(charm.color), Material = Enum.Material.Neon})
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = hex(charm.color), 7, 1.2
		light.Parent = gem
	end
	-- Shoes colour the feet (R15) or lower legs (R6).
	if shoes then
		for _, name in ipairs({"LeftFoot", "RightFoot", "Left Leg", "Right Leg"}) do
			local foot = char:FindFirstChild(name)
			if foot then foot.Color = hex(shoes.color) end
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
	local tag = Instance.new("BillboardGui")
	tag.Name = "PrincessTag"
	tag.Size = UDim2.fromOffset(120, 24)
	tag.StudsOffset = Vector3.new(0, 2.6, 0)
	tag.MaxDistance = 90
	tag.Parent = outfit
	tag.Adornee = head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 15
	label.TextColor3 = hex("FFEDF8")
	label.TextStrokeColor3 = gown:Lerp(Color3.new(0, 0, 0), .45)
	label.TextStrokeTransparency = .1
	label.Text = "Princess " .. p.hero
	label.Parent = tag
end

return Princess
