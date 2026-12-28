--!nonstrict
-- One-shot visual effects for the 3D match: shots, bursts, shockwaves and floating text.
-- Uses Roblox's built-in particle texture only (no uploaded assets).
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Theme = require(game:GetService("ReplicatedStorage"):WaitForChild("PrincessShared"):WaitForChild("Theme"))

local Effects = {}
Effects.__index = Effects

function Effects.new(folder)
	return setmetatable({folder = folder}, Effects)
end

local function part(parent, props)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	local shape = props.Shape
	for k, v in pairs(props) do if k ~= "Shape" then p[k] = v end end
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end
local function tween(x, t, goal, style)
	local tw = TweenService:Create(x, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end

-- Particle burst at a point.
function Effects:burst(pos, color, count, speed, size)
	local holder = part(self.folder, {Name = "Burst", Size = Vector3.one * .2, CFrame = CFrame.new(pos), Transparency = 1})
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(color)
	pe.LightEmission = .6
	pe.Size = NumberSequence.new(size or .6, 0)
	pe.Transparency = NumberSequence.new(0, 1)
	pe.Lifetime = NumberRange.new(.35, .8)
	pe.Speed = NumberRange.new((speed or 10) * .4, speed or 10)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Drag = 4
	pe.Rate = 0
	pe.Parent = holder
	pe:Emit(count or 12)
	Debris:AddItem(holder, 1.2)
end

-- Confetti: bright flakes that pop up, flutter and fall.
function Effects:confetti(pos, colors, count)
	local holder = part(self.folder, {Name = "Confetti", Size = Vector3.one * .2, CFrame = CFrame.new(pos), Transparency = 1})
	for _, c in ipairs(colors) do
		local pe = Instance.new("ParticleEmitter")
		pe.Color = ColorSequence.new(c)
		pe.LightEmission = .25
		pe.Size = NumberSequence.new(.32)
		pe.Squash = NumberSequence.new(-.6)
		pe.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(.8, 0), NumberSequenceKeypoint.new(1, 1)})
		pe.Lifetime = NumberRange.new(2.2, 3.2)
		pe.Speed = NumberRange.new(10, 18)
		pe.SpreadAngle = Vector2.new(40, 40)
		pe.EmissionDirection = Enum.NormalId.Top
		pe.Acceleration = Vector3.new(0, -9, 0)
		pe.Drag = 1.4
		pe.Rotation = NumberRange.new(0, 360)
		pe.RotSpeed = NumberRange.new(-260, 260)
		pe.Rate = 0
		pe.Parent = holder
		pe:Emit(math.floor((count or 60) / #colors))
	end
	Debris:AddItem(holder, 3.6)
end

-- Little hearts that float up on either side of `pos` (so they never hide a face) and
-- shrink away. `push`: they pour out of `pos` itself and drift this far instead.
function Effects:hearts(pos, colors, count, size, push)
	local right = workspace.CurrentCamera.CFrame.RightVector
	self.side = -(self.side or 1)
	for i = 1, count do
		local out = (if i % 2 == 0 then 1 else -1) * self.side * (1.3 + math.random() * .9)
		local from = pos + (if push then Vector3.zero else right * out) + Vector3.new(0, (math.random() - .5) * 1.2, 0)
		local holder = part(self.folder, {Name = "Heart", Size = Vector3.one * .2, CFrame = CFrame.new(from), Transparency = 1})
		local s = size * (.75 + math.random() * .5)
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromScale(0, 0)
		bb.LightInfluence = 0
		bb.MaxDistance = 90
		bb.Parent = holder
		local color = colors[(i - 1) % #colors + 1]
		-- A heart is a square on its corner with a circle on each upper side.
		for k = -1, 1 do
			local f = Instance.new("Frame")
			f.AnchorPoint = Vector2.new(.5, .5)
			f.BorderSizePixel = 0
			f.BackgroundColor3 = color
			f.Size = UDim2.fromScale(.5, .5)
			f.Position = if k == 0 then UDim2.fromScale(.5, .56) else UDim2.fromScale(.5 + k * .177, .56 - .177)
			if k == 0 then f.Rotation = 45
			else
				local round = Instance.new("UICorner")
				round.CornerRadius = UDim.new(.5, 0)
				round.Parent = f
			end
			f.Parent = bb
		end
		local life = 1.1 + math.random() * .5
		tween(bb, .22, {Size = UDim2.fromScale(s, s)}, Enum.EasingStyle.Back)
		tween(holder, life, {CFrame = CFrame.new(from + Vector3.new((math.random() - .5) * 1.4, 1.8 + math.random(), 0) + (push or Vector3.zero))}, Enum.EasingStyle.Sine)
		task.delay(life - .3, function() if bb.Parent then tween(bb, .3, {Size = UDim2.fromScale(0, 0)}) end end)
		Debris:AddItem(holder, life + .1)
	end
end

-- Flat ring that expands and fades.
function Effects:shockwave(pos, color, size, time)
	local ring = part(self.folder, {Name = "Shockwave", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.15, 1, 1),
		CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = Enum.Material.Neon, Transparency = .2})
	tween(ring, time or .45, {Size = Vector3.new(.15, size, size), Transparency = 1})
	Debris:AddItem(ring, (time or .45) + .05)
end

-- Arrow: a thin bolt flying to the target, then a spark.
function Effects:arrow(from, to, color)
	local len = math.min(2.4, (to - from).Magnitude)
	local bolt = part(self.folder, {Name = "Arrow", Size = Vector3.new(.18, .18, len), CFrame = CFrame.lookAt(from, to), Color = color, Material = Enum.Material.Neon})
	local t = math.clamp((to - from).Magnitude / 120, .08, .2)
	tween(bolt, t, {CFrame = CFrame.lookAt(to, to + (to - from).Unit)}, Enum.EasingStyle.Linear)
	task.delay(t, function()
		if bolt.Parent then bolt:Destroy() end
		self:burst(to, color, 6, 8, .35)
	end)
end

-- Magic orb that arcs to the target and blooms on impact.
function Effects:orb(from, to, color, splash)
	local orb = part(self.folder, {Name = "Orb", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.4, CFrame = CFrame.new(from), Color = color, Material = Enum.Material.Neon})
	tween(orb, .22, {CFrame = CFrame.new(to)}, Enum.EasingStyle.Sine)
	task.delay(.22, function()
		if orb.Parent then orb:Destroy() end
		self:burst(to, color, 16, 12, .7)
		self:shockwave(to - Vector3.new(0, 1.2, 0), color, splash or 8, .35)
	end)
end

-- Brambles that burst out of the road under a foe.
function Effects:thorns(at, color)
	for i = 0, 4 do
		local a = i * math.pi * 2 / 5
		local base = at + Vector3.new(math.cos(a) * 1.4, -1.5, math.sin(a) * 1.4)
		local spike = part(self.folder, {Name = "Thorn", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.2, .4, .4),
			CFrame = CFrame.new(base) * CFrame.Angles(0, -a, math.rad(70)), Color = color})
		tween(spike, .12, {Size = Vector3.new(2.6, .4, .4)})
		task.delay(.35, function() if spike.Parent then tween(spike, .2, {Transparency = 1}) end end)
		Debris:AddItem(spike, .6)
	end
end

-- Crystal shield flash for the Glass Guard's stall.
function Effects:shield(at, color)
	local dome = part(self.folder, {Name = "Shield", Shape = Enum.PartType.Ball, Size = Vector3.one * 2, CFrame = CFrame.new(at), Color = color,
		Material = Enum.Material.ForceField, Transparency = .1})
	tween(dome, .4, {Size = Vector3.one * 6, Transparency = 1})
	Debris:AddItem(dome, .45)
end

-- Floating text (crowns earned, gate hits) that rises and fades.
function Effects:float(pos, text, color)
	local holder = part(self.folder, {Name = "FloatText", Size = Vector3.one * .2, CFrame = CFrame.new(pos), Transparency = 1})
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(90, 26)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 160
	bb.Parent = holder
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Theme.display
	label.TextSize = 18
	label.TextColor3 = color
	label.TextStrokeTransparency = .2
	label.Text = text
	label.Parent = bb
	tween(holder, 1, {CFrame = CFrame.new(pos + Vector3.new(0, 4, 0))})
	tween(label, 1, {TextTransparency = 1, TextStrokeTransparency = 1}, Enum.EasingStyle.Quad)
	Debris:AddItem(holder, 1.05)
end

-- Tiara cast: sparkles along the covered road and a ring at the princess's post.
function Effects:tiara(points, post, color)
	for _, p in ipairs(points) do self:burst(p, color, 5, 6, .5) end
	self:shockwave(post, color, 18, .6)
end

-- Starburst Tiara: a chubby five-pointed star streaks down onto each spot and pops.
-- Looks only: the server has already struck the foes.
local STAR_FALL = .42
function Effects:starRain(spots, color)
	local eye = workspace.CurrentCamera.CFrame.Position
	for i, spot in ipairs(spots) do
		task.delay((i - 1) * .035, function()
			if not self.folder.Parent then return end
			local from = spot + Vector3.new(-7 + math.random() * 3, 24, -3 + math.random() * 6)
			-- Five points are welded to the core, so one tween moves the whole star.
			local flat = Vector3.new(eye.X - spot.X, 0, eye.Z - spot.Z)
			local face = if flat.Magnitude > .1 then CFrame.lookAt(Vector3.zero, flat) else CFrame.identity
			local core = part(self.folder, {Name = "FallingStar", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.25,
				CFrame = CFrame.new(from) * face, Color = color, Material = Enum.Material.Neon})
			for k = 0, 4 do
				local point = part(core, {Name = "Point", Size = Vector3.one, Color = color, Material = Enum.Material.Neon,
					CFrame = core.CFrame * CFrame.Angles(0, 0, math.rad(k * 72)) * CFrame.new(0, .72, 0)})
				point.Anchored, point.Massless = false, true
				local round = Instance.new("SpecialMesh")
				round.MeshType = Enum.MeshType.Sphere
				round.Scale = Vector3.new(.72, 1.35, .6)
				round.Parent = point
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = core, point
				weld.Parent = point
			end
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Position, b.Position = Vector3.new(-.6, 0, 0), Vector3.new(.6, 0, 0)
			a.Parent, b.Parent = core, core
			local trail = Instance.new("Trail")
			trail.Attachment0, trail.Attachment1 = a, b
			trail.Color = ColorSequence.new(color)
			trail.LightEmission = .7
			trail.Transparency = NumberSequence.new(.25, 1)
			trail.WidthScale = NumberSequence.new(1, .1)
			trail.Lifetime = .3
			trail.FaceCamera = true
			trail.Parent = core
			TweenService:Create(core, TweenInfo.new(STAR_FALL, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{CFrame = CFrame.new(spot) * face * CFrame.Angles(0, 0, math.rad(144))}):Play()
			task.delay(STAR_FALL, function()
				if not core.Parent then return end
				core:Destroy()
				self:burst(spot, color, 16, 14, .8)
				self:shockwave(spot - Vector3.new(0, .9, 0), color, 7, .4)
			end)
		end)
	end
end

return Effects
