--!nonstrict
-- The 3D match view: renders towers, enemies and highlights in Moonrose Castle from
-- server snapshots, and drives the match HUD and controls. The server owns all rules;
-- this module only sends the same requests the old board did (place, upgrade, sell,
-- cast, wave, retreat, return).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Shared = RS:WaitForChild("PrincessShared")
local C = require(Shared:WaitForChild("Content"))
local Theme = require(Shared:WaitForChild("Theme"))
local L = require(Shared:WaitForChild("Layout"))
local Models = require(script.Parent:WaitForChild("Models"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local Y = L.groundY

local function hex(s) return Color3.fromHex((s:gsub("#", ""))) end
-- Tiara casts glow in the tiara's colour: frost blue, starburst gold, thorn green.
local function pulseColor(kind)
	return if kind == "frost" then hex("91E6FF") elseif kind == "starburst" then hex("FFD95C") else hex("A1D888")
end
local color = {bg = hex("161629"), plate = hex("25233D"), card = hex("302B47"), line = hex("504163"), text = hex("FFEDF8"),
	muted = hex("D3C2E0"), pink = hex("EEAAD8"), gold = hex("F3CC89"), green = hex("A0E2C0"), warn = hex("FAC2A6"), dark = hex("25172D")}
local padColor, padHover, padTaken = hex("F6B0D6"), hex("F3CC89"), hex("C9B6D8")
local statusColor = {root = hex("A1E591"), frost = hex("8FE4ED"), slow = hex("B7E5D0"), sleep = hex("C9B8FF"), drowsy = hex("DCD2FF"), burn = hex("FFB27A")}
local CaptureService = game:GetService("CaptureService")
local photoText = 'Take a photo\n<font size="12" color="#D3C2E0">Optional</font>'
local enemyGlyph = {runner = "Runner", armor = "Knight", shade = "Shade", witch = "WITCH", echo = "Echo", moth = "Moths", ogre = "OGRE", healer = "Healer"}

local function make(klass, parent, props)
	local x = Instance.new(klass)
	for k, v in pairs(props or {}) do x[k] = v end
	x.Parent = parent
	return x
end
local function corner(x, r)
	make("UICorner", x, {CornerRadius = UDim.new(0, r or 10)})
	return x
end
local function stroke(x, c, t)
	return make("UIStroke", x, {Color = c or color.line, Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end
local function text(parent, props)
	local base = {BackgroundTransparency = 1, FontFace = Theme.bold, TextColor3 = color.text, TextSize = 14, TextWrapped = true}
	for k, v in pairs(props) do base[k] = v end
	return make("TextLabel", parent, base)
end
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
	p.Parent = parent
	return p
end
local function upright(x, y, z) -- cylinders stand on their X axis
	return CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(90))
end

local Match3D = {}
Match3D.__index = Match3D

-- Construction ------------------------------------------------------------------

function Match3D.new(send)
	local self = setmetatable({}, Match3D)
	self.send = send
	task.spawn(Models.preload)
	self.selected = "archer"
	self.hover = nil
	self.preview = nil
	self.inspect = nil
	self.confirmRetreat = false
	self.royal = false
	self.enemies = {}
	self.towers = {}
	self.spans = {}
	self.conns = {}
	self.world = workspace:WaitForChild("MoonroseCastle")
	self.pads = {}
	local padFolder = self.world:WaitForChild("Pads")
	for i = 1, C.padCount do self.pads[i] = padFolder:WaitForChild("Pad" .. i) end
	self.door = self.world:WaitForChild("Castle"):WaitForChild("GateDoor")
	self.doorColor = self.door.Color
	self.folder = make("Folder", workspace, {Name = "PrincessView"})
	self.towerFolder = make("Folder", self.folder, {Name = "Towers"})
	self.effects = Effects.new(self.folder)
	self.postRing = part(self.folder, {Name = "PostRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(.3, L.padRadius * 2 + 5, L.padRadius * 2 + 5),
		Color = color.pink, Material = Enum.Material.Neon, Transparency = .35, CanQuery = false})
	self:buildHud()
	self:bindInput()
	table.insert(self.conns, RunService.RenderStepped:Connect(function(dt) self:step(dt) end))
	player.CameraMaxZoomDistance = 90
	return self
end

function Match3D:buildHud()
	local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), {Name = "PrincessMatchHUD", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
	self.gui = gui
	self.scale = make("UIScale", gui, {})
	-- On phones the status panel moves into the empty strip beside Roblox's top buttons.
	self.strip = make("ScreenGui", player.PlayerGui, {Name = "PrincessMatchStrip", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets})
	local stripScale = make("UIScale", self.strip, {})
	-- Top status panel.
	local top = corner(make("Frame", gui, {AnchorPoint = Vector2.new(.5, 0), Position = UDim2.new(.5, 0, 0, 6), Size = UDim2.fromOffset(560, 80),
		BackgroundColor3 = color.plate, BackgroundTransparency = .12, BorderSizePixel = 0}), 12)
	stroke(top)
	self.stat = text(top, {Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(8, 4), TextColor3 = color.gold, TextSize = 18})
	self.note = text(top, {Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 32), FontFace = Theme.body, TextSize = 13})
	-- Next wave preview: which foes, and how many.
	self.previewText = text(top, {Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 56), FontFace = Theme.semibold, TextSize = 12, TextColor3 = color.muted})
	self.boss = corner(make("Frame", gui, {AnchorPoint = Vector2.new(.5, 0), Position = UDim2.new(.5, 0, 0, 92), Size = UDim2.fromOffset(360, 20),
		BackgroundColor3 = hex("322347"), BorderSizePixel = 0, Visible = false}), 6)
	stroke(self.boss)
	self.bossFill = corner(make("Frame", self.boss, {Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("F09EEF"), BorderSizePixel = 0}), 6)
	self.bossText = text(self.boss, {Size = UDim2.fromScale(1, 1), TextSize = 12, TextColor3 = color.dark})
	-- First-run guide: a pink tip card for players who haven't cleared a wave yet.
	self.tip = corner(text(gui, {AnchorPoint = Vector2.new(.5, 0), Position = UDim2.new(.5, 0, 0, 92), Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X,
		TextWrapped = false, TextSize = 14, TextColor3 = color.dark, BackgroundColor3 = color.pink, BackgroundTransparency = 0, Visible = false}), 10)
	make("UIPadding", self.tip, {PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14)})
	-- Wave and boss banner.
	self.bannerFrame = corner(make("CanvasGroup", gui, {AnchorPoint = Vector2.new(.5, 0), Position = UDim2.new(.5, 0, 0, 120), Size = UDim2.fromOffset(440, 74),
		BackgroundColor3 = color.plate, BackgroundTransparency = .1, BorderSizePixel = 0, GroupTransparency = 1, Visible = false}), 14)
	stroke(self.bannerFrame, color.pink, 1.5)
	self.bannerTitle = text(self.bannerFrame, {Size = UDim2.new(1, -20, 0, 38), Position = UDim2.fromOffset(10, 6), TextSize = 28, FontFace = Theme.display, TextColor3 = color.pink})
	self.bannerSub = text(self.bannerFrame, {Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 44), TextSize = 13, FontFace = Theme.body})
	-- Top-right buttons.
	local function smallButton(label, y, fn)
		local b = corner(make("TextButton", gui, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, y), Size = UDim2.fromOffset(132, 36),
			BackgroundColor3 = color.card, BorderSizePixel = 0, FontFace = Theme.bold, TextSize = 13, TextColor3 = color.text, Text = label}), 9)
		stroke(b)
		b.Activated:Connect(fn)
		return b
	end
	self.royalButton = smallButton("Royal View", 6, function() self:toggleRoyal() end)
	self.retreatButton = smallButton("Retreat", 48, function() self:retreat() end)
	-- Wave controls: game speed and auto-start for the next wave.
	self.speedButton = smallButton("Speed 1x", 96, function() self:cycleSpeed() end)
	self.autoButton = smallButton("Auto waves: Off", 138, function() self:toggleAuto() end)
	-- Bottom hotbar.
	local bar = make("Frame", gui, {AnchorPoint = Vector2.new(.5, 1), Position = UDim2.new(.5, 0, 1, -10), Size = UDim2.fromOffset(7 * 104 + 6 * 6, 70), BackgroundTransparency = 1})
	self.barLayout = make("UIGridLayout", bar, {CellSize = UDim2.fromOffset(104, 70), CellPadding = UDim2.fromOffset(6, 6), FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Bottom})
	self.bar = bar
	self.cards = {}
	local function card(key, order, fn)
		local b = corner(make("TextButton", bar, {Size = UDim2.fromOffset(104, 70), BackgroundColor3 = color.card, BorderSizePixel = 0, Text = "", AutoButtonColor = true, LayoutOrder = order}), 10)
		local s = stroke(b)
		local title = text(b, {Size = UDim2.new(1, -8, 0, 34), Position = UDim2.fromOffset(4, 4), TextSize = 13})
		local sub = text(b, {Size = UDim2.new(1, -8, 0, 16), Position = UDim2.fromOffset(4, 38), TextSize = 12, FontFace = Theme.body, TextColor3 = color.muted})
		local hint = text(b, {Size = UDim2.fromOffset(26, 16), Position = UDim2.new(1, -28, 1, -18), TextSize = 11, TextColor3 = color.gold})
		if C.towers[key] then
			corner(make("Frame", b, {Size = UDim2.new(1, -16, 0, 4), Position = UDim2.fromOffset(8, 2), BackgroundColor3 = hex(C.towers[key].color), BorderSizePixel = 0}), 2)
		end
		b.Activated:Connect(fn)
		self.cards[key] = {button = b, title = title, sub = sub, hint = hint, stroke = s}
	end
	-- Tower cards follow the run's loadout and are added on the first snapshot.
	self.addCard = card
	card("tiara", 6, function() self:cast() end)
	card("wave", 7, function() self:nextWave() end)
	-- The hint and message lines sit on soft pills that fit their text, so they stay
	-- readable over the bright field without a heavy text outline.
	local function pill(y, size, props)
		local l = corner(text(gui, {AnchorPoint = Vector2.new(.5, 1), Position = UDim2.new(.5, 0, 1, y), Size = UDim2.fromOffset(0, size + 10), AutomaticSize = Enum.AutomaticSize.X,
			TextSize = size, TextWrapped = false, BackgroundTransparency = .25, BackgroundColor3 = color.plate}), 8)
		for k, v in pairs(props) do l[k] = v end
		make("UIPadding", l, {PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)})
		return l
	end
	self.hint = pill(-84, 13, {FontFace = Theme.semibold})
	self.message = pill(-112, 14, {TextColor3 = color.warn})
	-- Tower inspect panel.
	local panel = corner(make("Frame", gui, {AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -10, .5, 0), Size = UDim2.fromOffset(260, 168),
		BackgroundColor3 = color.plate, BorderSizePixel = 0, Visible = false}), 12)
	stroke(panel)
	self.panel = panel
	self.panelTitle = text(panel, {Size = UDim2.new(1, -44, 0, 26), Position = UDim2.fromOffset(12, 8), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color.pink, TextSize = 16})
	self.panelNote = text(panel, {Size = UDim2.new(1, -24, 0, 50), Position = UDim2.fromOffset(12, 36), TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, FontFace = Theme.body, TextSize = 12, TextColor3 = color.muted})
	local function panelButton(x, w, fn)
		local b = corner(make("TextButton", panel, {Position = UDim2.fromOffset(x, 100), Size = UDim2.fromOffset(w, 56), BackgroundColor3 = color.card, BorderSizePixel = 0,
			FontFace = Theme.bold, TextSize = 13, TextColor3 = color.text, TextWrapped = true, RichText = true}), 9)
		stroke(b)
		b.Activated:Connect(fn)
		return b
	end
	-- Level 1: Upgrade and Sell. Level 2: two specialty cards (tap one, then tap it again
	-- to buy), Sell below. Level 3: Fully upgraded and Sell.
	self.upgradeButton = panelButton(12, 104, function() self:upgradeInspected("a") end)
	self.pathButton = panelButton(134, 104, function() self:upgradeInspected("b") end)
	self.sellButton = panelButton(134, 104, function() if self.inspect then self.send("sell", self.inspect) end end)
	self.targetButton = panelButton(12, 216, function() self:cycleTarget() end)
	local close = corner(make("TextButton", panel, {Position = UDim2.new(1, -36, 0, 8), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = color.card, BorderSizePixel = 0,
		FontFace = Theme.bold, TextSize = 14, TextColor3 = color.text, Text = "X"}), 8)
	close.Activated:Connect(function() self.inspect = nil; self:refresh() end)
	-- Result panel.
	local result = corner(make("Frame", gui, {AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .45), Size = UDim2.fromOffset(380, 190),
		BackgroundColor3 = color.plate, BorderSizePixel = 0, Visible = false}), 14)
	stroke(result, color.pink, 1.5)
	self.result = result
	self.resultTitle = text(result, {Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 10), TextColor3 = color.pink, TextSize = 20})
	self.resultDetail = text(result, {Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 46), FontFace = Theme.body, TextSize = 14, TextColor3 = color.muted})
	self.resultReward = text(result, {Size = UDim2.new(1, -20, 0, 42), Position = UDim2.fromOffset(10, 70), TextSize = 14, TextColor3 = color.gold})
	self.resultButton = corner(make("TextButton", result, {Position = UDim2.new(0, 14, 1, -60), Size = UDim2.new(1, -28, 0, 46), BackgroundColor3 = color.pink, BorderSizePixel = 0,
		FontFace = Theme.bold, TextSize = 15, TextColor3 = color.dark, Text = "Saving…"}), 10)
	self.resultButton.Activated:Connect(function()
		local s = self.state
		if s and (s.rewarded or s.settleBlocked) then self.send("return") end
	end)
	-- After a win: keep going into Endless Night.
	self.endlessButton = corner(make("TextButton", result, {Position = UDim2.new(0, 14, 1, -112), Size = UDim2.new(1, -28, 0, 46), BackgroundColor3 = hex("5B4FA8"), BorderSizePixel = 0,
		FontFace = Theme.bold, TextSize = 15, TextColor3 = color.text, Text = "Keep going: Endless Night", Visible = false}), 10)
	stroke(self.endlessButton, hex("BFC8FF"), 1.5)
	self.endlessButton.Activated:Connect(function()
		local s = self.state
		if s and s.rewarded then self.send("endless") end
	end)
	-- Beside the card: an optional photo of her victory pose, taken only when she asks.
	self.photoButton = corner(make("TextButton", result, {Position = UDim2.new(1, 12, 0, 0), Size = UDim2.fromOffset(148, 56), BackgroundColor3 = color.card, BorderSizePixel = 0,
		FontFace = Theme.bold, TextSize = 15, TextColor3 = color.text, RichText = true, Text = photoText, Visible = false}), 10)
	stroke(self.photoButton)
	self.photoButton.Activated:Connect(function() self:takePhoto() end)
	local function fit()
		-- Phones in landscape are short: scale by height too, and fold the hotbar into two
		-- rows in the middle so the lower corners stay free for the thumbstick and jump button.
		local v = workspace.CurrentCamera.ViewportSize
		local compact = v.Y < 520
		self.scale.Scale = math.clamp(math.min((v.X - 16) / 780, v.Y / (if compact then 560 else 640)), .5, 1)
		local perRow = if compact then 4 else 7
		self.barLayout.FillDirectionMaxCells = perRow
		self.bar.Size = UDim2.fromOffset(perRow * 104 + (perRow - 1) * 6, if compact then 146 else 70)
		local above = if compact then 164 else 84
		self.hint.Position = UDim2.new(.5, 0, 1, -above)
		self.message.Position = UDim2.new(.5, 0, 1, -above - 28)
		local free = self.strip.AbsoluteSize
		local inStrip = compact and free.X >= 340 and free.Y >= 36
		stripScale.Scale = math.clamp(math.min(free.X / 568, (free.Y - 2) / 80), .5, 1)
		top.Parent = if inStrip then self.strip else gui
		top.AnchorPoint = Vector2.new(.5, if inStrip then .5 else 0)
		top.Position = if inStrip then UDim2.fromScale(.5, .5) else UDim2.new(.5, 0, 0, 6)
		local lift = if inStrip then 86 else 0
		self.boss.Position = UDim2.new(.5, 0, 0, 92 - lift)
		self.tip.Position = UDim2.new(.5, 0, 0, 92 - lift)
		self.bannerY = 120 - lift
		self.bannerFrame.Position = UDim2.new(.5, 0, 0, self.bannerY)
	end
	table.insert(self.conns, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit))
	table.insert(self.conns, self.strip:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	fit()
end

-- Input --------------------------------------------------------------------------

local function preferred()
	local ok, v = pcall(function() return UIS.PreferredInput end)
	if not ok then return "KeyboardAndMouse" end
	return v.Name
end

function Match3D:bindInput()
	local K = Enum.KeyCode
	local bindings = {
		{"Tower1", {K.One}, function() self:selectSlot(1) end},
		{"Tower2", {K.Two}, function() self:selectSlot(2) end},
		{"Tower3", {K.Three}, function() self:selectSlot(3) end},
		{"Tower4", {K.Four}, function() self:selectSlot(4) end},
		{"Tower5", {K.Five}, function() self:selectSlot(5) end},
		{"TowerPrev", {K.DPadLeft}, function() self:cycle(-1) end},
		{"TowerNext", {K.DPadRight}, function() self:cycle(1) end},
		{"BuildHere", {K.E, K.ButtonX}, function() self:buildHere() end},
		{"Tiara", {K.F, K.ButtonY}, function() self:cast() end},
		{"Upgrade", {K.U}, function() self:upgradeTarget() end},
		{"Sell", {K.X}, function() if self.inspect then self.send("sell", self.inspect) end end},
		{"NextWave", {K.Q, K.ButtonL2}, function() self:nextWave() end},
		{"RoyalView", {K.R, K.ButtonL1}, function() self:toggleRoyal() end},
		{"GameSpeed", {K.Z, K.ButtonR2}, function() self:cycleSpeed() end},
		{"AutoWaves", {K.C}, function() self:toggleAuto() end},
		{"Targeting", {K.T}, function() self:cycleTarget() end},
		{"Close", {K.ButtonB, K.Backspace}, function() self.inspect = nil; self.preview = nil; self:refresh() end},
	}
	local function guarded(fn)
		return function()
			if UIS:GetFocusedTextBox() or not self.state or not self.state.match then return end
			fn()
		end
	end
	local ok, err = pcall(function()
		local ctx = Instance.new("InputContext")
		ctx.Name = "PrincessMatch"
		for _, b in ipairs(bindings) do
			local action = Instance.new("InputAction")
			action.Name = b[1]
			for _, key in ipairs(b[2]) do
				local binding = Instance.new("InputBinding")
				binding.KeyCode = key
				binding.Parent = action
			end
			action.Pressed:Connect(guarded(b[3]))
			action.Parent = ctx
		end
		local folder = RS:FindFirstChild("Inputs") or make("Folder", RS, {Name = "Inputs"})
		ctx.Parent = folder
		self.context = ctx
	end)
	if not ok then
		-- Older clients without the Input Action System fall back to plain key events.
		warn("PrincessMatch input actions unavailable, using key events:", err)
		local byKey = {}
		for _, b in ipairs(bindings) do for _, key in ipairs(b[2]) do byKey[key] = guarded(b[3]) end end
		table.insert(self.conns, UIS.InputBegan:Connect(function(input, processed)
			if not processed and byKey[input.KeyCode] then byKey[input.KeyCode]() end
		end))
	end
	-- Pointer picking in the world: click or tap a rose pad or a tower.
	local touchStart = {}
	table.insert(self.conns, UIS.InputBegan:Connect(function(input, processed)
		if processed or not self.state or not self.state.match then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			self:pick(self:padAt(input.Position), false)
		elseif input.UserInputType == Enum.UserInputType.Touch then
			touchStart[input] = {pos = input.Position, t = os.clock()}
		end
	end))
	table.insert(self.conns, UIS.InputEnded:Connect(function(input)
		local start = touchStart[input]
		touchStart[input] = nil
		-- Drags are ruled out by distance. The time limit is loose because a phone that drops frames reports quick taps as long ones.
		if start and (input.Position - start.pos).Magnitude < 12 and os.clock() - start.t < 1 then
			self:pick(self:padAt(input.Position), true)
		end
	end))
	table.insert(self.conns, UIS.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			local pad = self:padAt(input.Position)
			if pad ~= self.hover then self.hover = pad; self:refreshHighlights() end
		end
	end))
	pcall(function()
		table.insert(self.conns, UIS:GetPropertyChangedSignal("PreferredInput"):Connect(function() self:refresh() end))
	end)
end

function Match3D:padAt(screen)
	local cam = workspace.CurrentCamera
	local ray = cam:ScreenPointToRay(screen.X, screen.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = {self.world.Pads, self.towerFolder}
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, params)
	local inst = hit and hit.Instance
	while inst and inst ~= workspace do
		local pad = inst:GetAttribute("Pad")
		if pad then return pad end
		inst = inst.Parent
	end
	return nil
end

function Match3D:pick(pad, touch)
	local m = self.state and self.state.match
	if not m or m.phase == "won" or m.phase == "lost" then return end
	self.confirmRetreat = false
	if not pad then
		self.inspect, self.preview = nil, nil
	elseif m.towers[tostring(pad)] then
		self.preview = nil
		self.inspect = if self.inspect == pad then nil else pad
	else
		self.inspect = nil
		if touch and self.preview ~= pad then
			self.preview = pad
		else
			self.preview = nil
			self.send("place", pad, self.selected)
		end
	end
	self:refresh()
end

function Match3D:princessXZ()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	return root.Position.X, root.Position.Z
end

function Match3D:standingPad()
	local x, z = self:princessXZ()
	if not x then return nil end
	return L.postAt(x, z)
end

function Match3D:loadout()
	local p = self.state and self.state.profile
	return if p then p.loadout else {}
end

function Match3D:select(id)
	if not table.find(self:loadout(), id) then return end
	self.selected = id
	self.localMessage = nil
	self.inspect = nil
	self:refresh()
end

function Match3D:selectSlot(i)
	local id = self:loadout()[i]
	if id then self:select(id) end
end

function Match3D:cycle(dir)
	local order = self:loadout()
	if #order == 0 then return end
	local at = table.find(order, self.selected) or 1
	self:select(order[(at - 1 + dir) % #order + 1])
end

-- Upgrades are deliberate: after one, the panel waits until the new tower has risen, and
-- a level 3 specialty is bought with a second tap on its card.
function Match3D:upgradeInspected(path)
	local m = self.state and self.state.match
	local t = m and self.inspect and m.towers[tostring(self.inspect)]
	if not t or (t.tier or 1) >= 3 or os.clock() < (self.upgradeLock or 0) then return end
	if (t.tier or 1) == 2 then
		if self.pendingPath ~= path then
			self.pendingPath = path
			self:refresh()
			return
		end
		self.send("upgrade", self.inspect, path)
	else
		self.send("upgrade", self.inspect)
	end
	self.pendingPath = nil
	self.upgradeLock = os.clock() + 1.2
	self:refresh()
	task.delay(1.25, function() if self.gui and self.gui.Parent then self:refresh() end end)
end

function Match3D:buildHere()
	local m = self.state and self.state.match
	if not m then return end
	local pad = self:standingPad()
	if not pad then
		self.localMessage = "Stand on a rose pad to build there."
		self:refresh()
		return
	end
	if m.towers[tostring(pad)] then
		self.inspect = pad
		self:refresh()
	else
		self.send("place", pad, self.selected)
	end
end

function Match3D:upgradeTarget()
	local pad = self.inspect or self:standingPad()
	local m = self.state and self.state.match
	local t = m and pad and m.towers[tostring(pad)]
	if not t or os.clock() < (self.upgradeLock or 0) then return end
	if (t.tier or 1) == 2 then
		-- The specialty is a choice: open the panel rather than pick one.
		self.inspect = pad
		self:refresh()
		return
	end
	self.send("upgrade", pad)
	self.upgradeLock = os.clock() + 1.2
end

function Match3D:cast()
	local m = self.state and self.state.match
	if m then self.send("cast", m.post) end
end

function Match3D:nextWave()
	local m = self.state and self.state.match
	if m and m.canCall then self.send("wave") end
end
function Match3D:cycleSpeed()
	local m = self.state and self.state.match
	if not m then return end
	local at = table.find(C.speeds, m.speed or 1) or 1
	self.send("speed", tostring(C.speeds[at % #C.speeds + 1]))
end
function Match3D:toggleAuto()
	local m = self.state and self.state.match
	if m then self.send("auto", if m.auto then "off" else "on") end
end
-- Cycle the inspected tower's targeting order: First, Last, Strongest, Closest.
function Match3D:cycleTarget()
	local m = self.state and self.state.match
	local t = m and self.inspect and m.towers[tostring(self.inspect)]
	if not t or not C.towerStats(t.kind, t.tier, t.path).damage then return end
	local at = table.find(C.targetModes, t.mode or "first") or 1
	self.send("target", self.inspect, C.targetModes[at % #C.targetModes + 1])
end

function Match3D:retreat()
	local m = self.state and self.state.match
	if not m or m.phase == "won" or m.phase == "lost" then return end
	if self.confirmRetreat then
		self.confirmRetreat = false
		self.send("retreat")
	else
		self.confirmRetreat = true
		task.delay(3, function() if self.confirmRetreat then self.confirmRetreat = false; self:refresh() end end)
	end
	self:refresh()
end

function Match3D:toggleRoyal()
	if self.victoryAt then return end
	self.royal = not self.royal
	local cam = workspace.CurrentCamera
	if self.royal then
		cam.CameraType = Enum.CameraType.Scriptable
		local focus = Vector3.new(-50, Y, 0)
		TweenService:Create(cam, TweenInfo.new(.6, Enum.EasingStyle.Sine), {CFrame = CFrame.lookAt(focus + Vector3.new(0, 235, 75), focus)}):Play()
	else
		cam.CameraType = Enum.CameraType.Custom
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then cam.CameraSubject = hum end
	end
	self:refresh()
end

-- Highlights -----------------------------------------------------------------------

-- A soft wash over the road covering lane progress [center - radius, center + radius],
-- with thin glowing lines along both road edges. Pieces meet end to end (never
-- overlap), so the see-through wash stays even instead of banding.
function Match3D:span(key, lane, center, radius, tint, alpha)
	local sig = if lane then string.format("%d:%.3f:%.3f:%s:%.2f", lane, center, radius, tint:ToHex(), alpha) else nil
	local old = self.spans[key]
	if old and old.sig == sig then return end
	if old then for _, p in ipairs(old.parts) do p:Destroy() end end
	self.spans[key] = nil
	if not sig then return end
	local a, b = math.max(0, center - radius), math.min(1, center + radius)
	local parts = {}
	local steps = math.max(1, math.ceil((b - a) * L.studsPerPos(lane) / 5))
	for i = 1, steps do
		local u, v = a + (b - a) * (i - 1) / steps, a + (b - a) * i / steps
		local ax, az = L.point(lane, u)
		local bx, bz = L.point(lane, v)
		local pa, pb = Vector3.new(ax, Y + .3, az), Vector3.new(bx, Y + .3, bz)
		local len = (pb - pa).Magnitude
		if len > .05 then
			local cf = CFrame.lookAt((pa + pb) / 2, pb)
			table.insert(parts, part(self.folder, {Name = "Span_" .. key, Size = Vector3.new(L.roadWidth - 1.4, .06, len),
				CFrame = cf, Color = tint, Material = Enum.Material.SmoothPlastic, Transparency = alpha, CanQuery = false, CastShadow = false}))
			for side = -1, 1, 2 do
				table.insert(parts, part(self.folder, {Name = "SpanEdge_" .. key, Size = Vector3.new(.35, .08, len),
					CFrame = cf * CFrame.new(side * (L.roadWidth / 2 - .9), .02, 0), Color = tint, Material = Enum.Material.Neon, Transparency = math.max(.1, alpha - .55), CanQuery = false, CastShadow = false}))
			end
		end
	end
	self.spans[key] = {sig = sig, parts = parts}
end

function Match3D:refreshHighlights()
	local m = self.state and self.state.match
	if not m then return end
	local live = m.phase ~= "won" and m.phase ~= "lost"
	-- Range preview: inspected tower, else the pad under the pointer or a touch preview.
	local rangePad, rangeTint, rangeValue = nil, nil, nil
	if self.inspect and m.towers[tostring(self.inspect)] then
		local t = m.towers[tostring(self.inspect)]
		rangePad, rangeTint, rangeValue = self.inspect, color.gold, C.towerStats(t.kind, t.tier).range
	else
		local pad = self.preview or self.hover
		if pad and live then
			local t = m.towers[tostring(pad)]
			if t then rangePad, rangeTint, rangeValue = pad, color.gold, C.towerStats(t.kind, t.tier).range
			else rangePad, rangeTint, rangeValue = pad, hex(C.towers[self.selected].color), C.towers[self.selected].range end
		end
	end
	if rangePad then
		local lane, pos = C.pad(rangePad)
		self:span("range", lane, pos, rangeValue, rangeTint, .72)
		-- Back plots cover both roads: show the reach on the other road too.
		self:span("range2", if C.coversBoth(rangePad) then 3 - lane else nil, pos, rangeValue, rangeTint, .72)
	else
		self:span("range", nil)
		self:span("range2", nil)
	end
	-- See-through preview of the selected tower on the pad under the pointer.
	local ghostPad = if not self.inspect and live then (self.preview or self.hover) else nil
	if ghostPad and m.towers[tostring(ghostPad)] then ghostPad = nil end
	local ghostKey = if ghostPad then self.selected .. ghostPad else nil
	if ghostKey ~= self.ghostKey then
		if self.ghost then self.ghost:Destroy(); self.ghost = nil end
		self.ghostKey = ghostKey
		if ghostPad then
			local gx, gz = L.pad(ghostPad)
			local gl, gp = C.pad(ghostPad)
			local rx, rz = L.point(gl, gp)
			self.ghost = (Models.ghost(self.selected))
			self.ghost:PivotTo(CFrame.lookAt(Vector3.new(gx, Y + L.padTop, gz), Vector3.new(rx, Y + L.padTop, rz)))
			self.ghost.Parent = self.folder
		end
	end
	-- Tiara: bright when a cast just fired, faint while ready during a wave.
	local lane, pos = C.pad(m.post)
	if m.pulse then
		self:span("tiara", lane, pos, m.radius, pulseColor(m.pulse), .5)
	elseif live and m.phase == "wave" and m.cast <= 0 and not m.away then
		self:span("tiara", lane, pos, m.radius, hex("B59CF0"), .86)
	else
		self:span("tiara", nil)
	end
	-- Pads.
	for i, p in ipairs(self.pads) do
		local taken = m.towers[tostring(i)] ~= nil
		p.Color = if (self.preview == i or self.hover == i) and not taken and live then padHover elseif taken then padTaken else padColor
		p.Transparency = 0
	end
	local px, pz = L.pad(m.post)
	self.postRing.CFrame = upright(px, Y + .12, pz)
	self.postRing.Color = if m.away then color.muted else color.pink
	self.postRing.Transparency = if m.away then .7 else .3
end

-- Ambience and moments --------------------------------------------------------------

-- The afternoon sun sinks toward a golden sunset as the waves go by (C.sky), and the
-- castle's own light always comes back when the battle ends.
local function lightFor(a, b, f)
	local function rgb(x, y) return Color3.fromRGB(x[1] + (y[1] - x[1]) * f, x[2] + (y[2] - x[2]) * f, x[3] + (y[3] - x[3]) * f) end
	return {ClockTime = a.ClockTime + (b.ClockTime - a.ClockTime) * f, Brightness = a.Brightness + (b.Brightness - a.Brightness) * f,
		ExposureCompensation = a.ExposureCompensation + (b.ExposureCompensation - a.ExposureCompensation) * f,
		OutdoorAmbient = rgb(a.OutdoorAmbient, b.OutdoorAmbient), Ambient = rgb(a.Ambient, b.Ambient)}
end
local function skyAt(f) return lightFor(C.sky.field, C.sky.dusk, f) end
function Match3D:ambience(wave)
	-- Endless Night falls: moonlight, but bright enough to read every foe.
	if self.nightFell then
		TweenService:Create(Lighting, TweenInfo.new(4, Enum.EasingStyle.Sine), lightFor(C.sky.night, C.sky.night, 0)):Play()
		-- The haze at the horizon darkens too, or it would stay daytime blue.
		local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
		if atmo then
			self.dayHaze = self.dayHaze or {Color = atmo.Color, Decay = atmo.Decay}
			TweenService:Create(atmo, TweenInfo.new(4, Enum.EasingStyle.Sine), {Color = Color3.fromRGB(58, 52, 104), Decay = Color3.fromRGB(34, 30, 72)}):Play()
		end
		return
	end
	local f = math.clamp((wave - 1) / math.max(1, #C.waves - 1), 0, 1)
	TweenService:Create(Lighting, TweenInfo.new(4, Enum.EasingStyle.Sine), skyAt(f)):Play()
end

function Match3D:banner(title, sub)
	local b = self.bannerFrame
	self.bannerTitle.Text, self.bannerSub.Text = title, sub or ""
	self.bannerToken = (self.bannerToken or 0) + 1
	local token = self.bannerToken
	b.GroupTransparency = 1
	b.Visible = true
	b.Position = UDim2.new(.5, 0, 0, self.bannerY + 12)
	TweenService:Create(b, TweenInfo.new(.35, Enum.EasingStyle.Back), {GroupTransparency = 0, Position = UDim2.new(.5, 0, 0, self.bannerY)}):Play()
	task.delay(2.8, function()
		if self.bannerToken == token and b.Parent then TweenService:Create(b, TweenInfo.new(.5), {GroupTransparency = 1}):Play() end
	end)
	-- Its outline isn't part of the faded group, so hide the banner once it has faded.
	task.delay(3.4, function() if self.bannerToken == token and b.Parent then b.Visible = false end end)
end

function Match3D:tiaraEffect(m)
	local lane, pos = C.pad(m.post)
	local pts = {}
	for k = -4, 4 do
		local x, z = L.point(lane, pos + m.radius * k / 4)
		table.insert(pts, Vector3.new(x, Y + 1.2, z))
	end
	local px, pz = L.pad(m.post)
	self.effects:tiara(pts, Vector3.new(px, Y + .6, pz), pulseColor(m.pulse))
	if m.pulse == "starburst" then
		-- A star for every foe in reach (nearest the gate first), and a few on the road so it always rains.
		local spots, hit = {}, {}
		for _, e in ipairs(m.enemies) do
			if e.lane == lane and math.abs(e.pos - pos) <= m.radius then table.insert(hit, e) end
		end
		table.sort(hit, function(a, b) return a.pos > b.pos end)
		for i = 1, math.min(#hit, 12) do
			local v = self.enemies[hit[i].id]
			if v and v.body then table.insert(spots, v.body.Position) end
		end
		for k = 1, 5 do
			if #spots >= 8 then break end
			table.insert(spots, pts[k * 2 - 1] + Vector3.new(0, .3, math.random(-3, 3)))
		end
		self.effects:starRain(spots, pulseColor(m.pulse))
	end
	Sfx.play("tiara", Vector3.new(px, Y + 3, pz))
end

-- Victory: the camera circles the princess while she strikes her pose, with confetti
-- around her and fireworks over the castle. The result card waits a moment, then
-- appears low on the screen so the pose stays in view.
local confetti = {hex("F79EBF"), hex("F3CC89"), hex("A9BDF5"), hex("92DCAD"), hex("FFFFFF"), hex("C9A2F2")}
function Match3D:victory()
	if self.victoryAt then return end
	self.victoryAt = os.clock()
	Sfx.play("victory")
	self.resultAt = os.clock() + 3.6
	if self.royal then self.royal = false end
	workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	self.result.Position = UDim2.new(.5, 0, 1, -146)
	task.delay(3.7, function() if self.gui and self.gui.Parent then self:refresh() end end)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	self.victoryFacing = if root then root.CFrame.LookVector * Vector3.new(1, 0, 1) else Vector3.new(-1, 0, 0)
	for i = 0, 9 do
		task.delay(i * .45, function()
			if not (self.folder and self.folder.Parent) then return end
			local here = root and root.Position or Vector3.new(L.spawn.x, Y, L.spawn.z)
			local c = confetti[i % #confetti + 1]
			if i % 3 == 0 then self.effects:confetti(here + Vector3.new(math.random(-3, 3), 1, math.random(-3, 3)), confetti, 90) end
			self.effects:burst(here + Vector3.new(math.random(-6, 6), 6 + math.random() * 3, math.random(-6, 6)), c, 26, 14, .5)
			local sky = Vector3.new(L.gate.x + math.random(-10, 30), Y + 46 + math.random() * 22, math.random(-40, 40))
			self.effects:burst(sky, confetti[(i + 2) % #confetti + 1], 40, 30, 1.1)
			self.effects:shockwave(sky, c, 18, .7)
		end)
	end
end

-- Victory photo, with Roblox's own capture tools: hide the HUD and name tags, take one picture of the
-- scene, put the HUD back, then let Roblox ask whether to save it to her captures. Nothing
-- is taken before she taps, and the game never uploads or keeps the picture.
function Match3D:takePhoto()
	if self.shooting or not self.victoryAt then return end
	local shot = {}
	self.shooting = shot
	local hidden = {}
	for _, d in ipairs(player.PlayerGui:GetChildren()) do
		if d:IsA("LayerCollector") and d.Enabled then d.Enabled = false; table.insert(hidden, d) end
	end
	-- Floating name tags and badges are part of the scene, so they'd be in the picture too.
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BillboardGui") and d.Enabled then d.Enabled = false; table.insert(hidden, d) end
	end
	local function done(message)
		if self.shooting ~= shot then return end
		self.shooting = nil
		for _, d in ipairs(hidden) do d.Enabled = true end
		if not (self.photoButton and self.photoButton.Parent) then return end
		self.photoButton.Text = message
		task.delay(3, function() if self.photoButton.Parent and not self.shooting then self.photoButton.Text = photoText end end)
	end
	-- Whatever happens to the capture, the HUD comes back.
	task.delay(5, function() done("No photo this time") end)
	task.spawn(function()
		RunService.RenderStepped:Wait()
		RunService.RenderStepped:Wait()
		local ok = pcall(function()
			CaptureService:TakeScreenshotCaptureAsync(function(result, capture)
				if self.shooting ~= shot then return end
				if result ~= Enum.ScreenshotCaptureResult.Success or not capture then done("No photo this time"); return end
				done(photoText)
				pcall(function()
					CaptureService:PromptSaveCapturesToGallery({capture}, function(results)
						if results and results[capture] and self.photoButton.Parent then self.photoButton.Text = "Photo saved" end
					end)
				end)
			end, {UICaptureMode = Enum.UICaptureMode.None})
		end)
		if not ok then done("No photo this time") end
	end)
end

-- Endless Night begins: put the result card away and hand the camera back.
function Match3D:beginNight()
	self.nightFell = true
	self.victoryAt, self.resultAt, self.resultFocused = nil, nil, nil
	self.result.Position = UDim2.fromScale(.5, .45)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then cam.CameraSubject = hum end
	self.litWave = nil
	self.bannerWave = nil
	self:banner("Endless Night", "The gate is repaired. How many waves can you hold?")
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(self.gui) then GuiService.SelectedObject = nil end
end

function Match3D:stepVictory()
	if not self.victoryAt then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local t = os.clock() - self.victoryAt
	local face = self.victoryFacing
	if face.Magnitude < .1 then face = Vector3.new(-1, 0, 0) end
	-- A photo is taken from just off her front.
	local angle = if self.shooting then .3 else math.sin(t * .35) * .9
	local dist = 13 - math.min(t, 3) * 1.2
	local dir = (CFrame.Angles(0, angle, 0) * face.Unit)
	local center = root.Position + Vector3.new(0, 1.2, 0)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(center + dir * dist + Vector3.new(0, 2.6, 0), center)
end

function Match3D:gateHit()
	self.effects:burst(self.door.Position - Vector3.new(3, 0, 0), hex("FF8FA3"), 22, 16, .9)
	self.effects:shockwave(self.door.Position - Vector3.new(3, 8, 0), hex("FF8FA3"), 16, .4)
end

-- Rendering --------------------------------------------------------------------------

function Match3D:render(state)
	self.state = state
	local m = state.match
	if not m then return end
	if self.inspect and not m.towers[tostring(self.inspect)] then self.inspect = nil end
	if self.preview and m.towers[tostring(self.preview)] then self.preview = nil end
	if m.endless and not self.nightFell and m.phase ~= "won" then self:beginNight() end
	local wave = math.max(1, m.wave)
	if wave ~= self.litWave then self.litWave = wave; self:ambience(wave) end
	-- Battle music: playful for chapters 1 and 2, spooky-fun for the Mirror Witch chapter.
	Sfx.music(if C.chapterOf(math.max(1, m.wave)) >= #C.chapters then "witch" else "battle")
	if m.phase == "wave" and m.wave ~= self.bannerWave then
		self.bannerWave = m.wave
		Sfx.play("wave")
		local chapter = C.chapterOf(m.wave)
		if m.endless then
			self:banner("Endless Night: Wave " .. m.wave, C.waveRow(m.wave).note)
		elseif C.chapters[chapter].first == m.wave then
			self:banner("Chapter " .. chapter .. ": " .. C.chapters[chapter].name, "Wave " .. m.wave .. " of " .. #C.waves .. ". " .. C.waves[m.wave].note)
		else
			self:banner("Wave " .. m.wave .. " of " .. #C.waves, C.waves[m.wave].note)
		end
	end
	if not m.boss and m.phase ~= "wave" then self.bossShown = false end
	if m.boss and not self.bossShown then
		self.bossShown = true
		self:banner("The Mirror Witch!", "She sends a copy of herself down the other road. Guard both.")
	end
	if m.phase ~= self.lastPhase then
		if m.phase == "won" then
			self:banner("You won!", "Moonrose Castle is safe tonight.")
			self:victory()
		end
		self.lastPhase = m.phase
	end
	if m.pulse and not self.lastPulse then self:tiaraEffect(m) end
	self.lastPulse = m.pulse
	if self.lastGate and m.gate < self.lastGate then self:gateHit() end
	self.lastGate = m.gate
	if not self.addedCards and state.profile then
		self.addedCards = true
		for i, id in ipairs(state.profile.loadout) do self.addCard(id, i, function() self:select(id) end) end
		if not table.find(state.profile.loadout, self.selected) then self.selected = state.profile.loadout[1] end
	end
	if m.phase == "build" and self.incomeWave ~= m.wave and (m.lastIncome or 0) > 0 then
		self.incomeWave = m.wave
		for key, t in pairs(m.towers) do
			if t.kind == "fountain" and self.towers[key] then
				self.effects:float(self.towers[key].root.Position + Vector3.new(0, 7, 0), "+" .. C.towerStats(t.kind, t.tier, t.path).income, color.gold)
			end
		end
	end
	self:renderTowers(m)
	self:renderTroops(m)
	self:renderEnemies(m)
	self:refresh()
end

function Match3D:renderTowers(m)
	for key, t in pairs(m.towers) do
		local have = self.towers[key]
		local sig = t.kind .. t.tier .. (t.path or "")
		if not have or have.sig ~= sig then
			-- Building or upgrading takes a moment: the old tower sinks into its pad, then the
			-- new one rises out of it with a little overshoot and a burst of gold.
			local upgraded = have ~= nil
			local old = nil
			if have then
				if have.old then have.old.model:Destroy() end
				old = {model = have.model, info = have.info, t0 = os.clock()}
				if self.inspect == tonumber(key) then self.pendingPath = nil end
			end
			local pad = tonumber(key)
			local x, z = L.pad(pad)
			local lane, pos = C.pad(pad)
			local rx, rz = L.point(lane, pos)
			local root = CFrame.lookAt(Vector3.new(x, Y + L.padTop, z), Vector3.new(rx, Y + L.padTop, rz))
			local model, info = Models.tower(t.kind, t.tier, t.path)
			model:PivotTo(root - Vector3.new(0, 12, 0))
			model:SetAttribute("Pad", pad)
			model.Parent = self.towerFolder
			-- A gold "Upgrade" badge shows over the tower whenever its next upgrade is affordable.
			local badge = make("BillboardGui", info.top, {Size = UDim2.fromOffset(120, 26), StudsOffset = Vector3.new(0, 4.4, 0), MaxDistance = 160, AlwaysOnTop = true, Enabled = false})
			corner(make("TextLabel", badge, {Size = UDim2.fromScale(1, 1), BackgroundColor3 = color.gold, BorderSizePixel = 0, FontFace = Theme.bold,
				TextSize = 13, TextColor3 = color.dark, Text = "\u{25B2} Upgrade"}), 8)
			have = {model = model, info = info, root = root, sig = sig, badge = badge, old = old,
				rise = {t0 = os.clock() + (if upgraded then .35 else 0), dur = if upgraded then .9 else .55, depth = if upgraded then 12 else 8}}
			self.towers[key] = have
			local tint = hex(C.towers[t.kind].color)
			Sfx.play(if upgraded then "upgrade" else "build", root.Position)
			self.effects:shockwave(root.Position + Vector3.new(0, .4, 0), tint, 14, .5)
			if upgraded then
				self.effects:burst(root.Position + Vector3.new(0, 1.5, 0), hex("F3CC89"), 16, 10, .6)
				task.delay(1.1, function()
					if self.towers[key] == have then
						self.effects:burst(root.Position + Vector3.new(0, 6, 0), hex("F3CC89"), 36, 18, 1)
						self.effects:shockwave(root.Position + Vector3.new(0, .4, 0), hex("F3CC89"), 18, .6)
					end
				end)
			else
				self.effects:burst(root.Position + Vector3.new(0, 3, 0), tint, 24, 14, .8)
			end
		end
		if t.target and self.enemies[t.target] then have.aim = self.enemies[t.target].body.Position end
		if t.flash and t.target and self.enemies[t.target] and (not have.fired or os.clock() - have.fired > .2) then
			have.fired = os.clock()
			self:shot(t.kind, have.info.top.Position, self.enemies[t.target])
		end
	end
	for key, have in pairs(self.towers) do
		if not m.towers[key] then
			have.model:Destroy()
			if have.old then have.old.model:Destroy() end
			self.towers[key] = nil
		end
	end
end

-- Troops: knights stand at their hall's rally point; cavalry ride toward the enemy gates.
local knightSpots = {{0, -3}, {0, 3}, {1.5, 0}, {-1.5, 0}, {0, 0}}
function Match3D:renderTroops(m)
	self.squadViews = self.squadViews or {}
	self.rides = self.rides or {}
	local squads = m.squads or {}
	for key, sq in pairs(squads) do
		-- Knights wear their hall's upgrades; rebuild them when the hall changes.
		local hall = m.towers[key]
		local look = if hall then (hall.tier or 1) .. (hall.path or "") else "1"
		local v = self.squadViews[key]
		if v and v.look ~= look then
			for _, k in ipairs(v.knights) do k.model:Destroy() end
			v = nil
		end
		if not v then v = {knights = {}, look = look}; self.squadViews[key] = v end
		v.lane, v.rally, v.held = sq.lane, sq.rally, sq.held
		for i, ratio in ipairs(sq.knights) do
			local k = v.knights[i]
			if not k then
				local model, body, top = Models.knightUnit(hex(C.towers.knight.color), hall and hall.tier or 1, hall and hall.path)
				k = {model = model, body = body, fill = self:healthBar(body, top, "knight", false), spot = knightSpots[(i - 1) % #knightSpots + 1]}
				v.knights[i] = k
			end
			k.alive = ratio > 0
			k.model.Parent = if k.alive then self.folder else nil
			k.fill.Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
		end
	end
	for key, v in pairs(self.squadViews) do
		if not squads[key] then
			for _, k in ipairs(v.knights) do k.model:Destroy() end
			self.squadViews[key] = nil
		end
	end
	local alive = {}
	for _, c in ipairs(m.charges or {}) do
		alive[c.id] = true
		local r = self.rides[c.id]
		if not r then
			local horn, tier, path = false, 1, nil
			for key, t in pairs(m.towers) do
				if t.kind == "stables" and C.pad(tonumber(key)) == c.lane then
					tier, path = math.max(tier, t.tier or 1), t.path or path
					if t.path == "b" then horn = true end
				end
			end
			local model = Models.rider(hex(C.towers.stables.color), horn, tier, path)
			model.Parent = self.folder
			local cx, cz = L.point(c.lane, c.pos)
			Sfx.play("charge", Vector3.new(cx, Y + 2, cz))
			r = {model = model, lane = c.lane, shown = c.pos}
			self.rides[c.id] = r
		end
		r.target = c.pos
	end
	for id, r in pairs(self.rides) do
		if not alive[id] then r.model:Destroy(); self.rides[id] = nil end
	end
end

function Match3D:stepTroops(dt, t)
	for _, v in pairs(self.squadViews or {}) do
		local x, z, dx, dz = L.point(v.lane, v.rally)
		local fwd = Vector3.new(-dx, 0, -dz) -- knights face the oncoming foes
		local side = Vector3.new(-dz, 0, dx)
		for i, k in ipairs(v.knights) do
			if k.alive then
				local lunge = if (v.held or 0) > 0 then math.abs(math.sin(t * 6 + i)) * .8 else 0
				local at = Vector3.new(x, Y + .3, z) + side * k.spot[2] + fwd * (k.spot[1] + lunge)
				k.model:PivotTo(CFrame.lookAt(at, at + fwd))
				if (v.held or 0) > 0 and i == 1 then Sfx.play("knights", at) end
			end
		end
	end
	for _, r in pairs(self.rides or {}) do
		r.shown += ((r.target or r.shown) - r.shown) * math.min(1, dt * 9)
		local x, z, dx, dz = L.point(r.lane, r.shown)
		local at = Vector3.new(x, Y + .3 + math.abs(math.sin(t * 10)) * .3, z)
		r.model:PivotTo(CFrame.lookAt(at, at - Vector3.new(dx, 0, dz)))
	end
end

function Match3D:shot(kind, from, enemy)
	local to = enemy.body.Position
	Sfx.play(kind, from)
	local tint = hex(C.towers[kind].color)
	if kind == "archer" or kind == "ballista" or kind == "griffin" then self.effects:arrow(from, to, tint)
	elseif kind == "mage" then self.effects:orb(from, to, tint, 9)
	elseif kind == "starfall" then self.effects:orb(to + Vector3.new(0, 40, 0), to, hex("F3CC89"), 16)
	elseif kind == "hedge" then self.effects:thorns(to, hex("4C8A60"))
	elseif kind == "guard" then self.effects:shield(to, tint) end
end

function Match3D:healthBar(body, top, kind, hidden)
	local bb = make("BillboardGui", body, {Size = UDim2.fromOffset(if kind == "witch" then 90 else 56, 18), StudsOffset = Vector3.new(0, top + .8, 0), MaxDistance = 220})
	local back = corner(make("Frame", bb, {Size = UDim2.new(1, 0, 0, 6), Position = UDim2.new(0, 0, 1, -6), BackgroundColor3 = color.dark, BorderSizePixel = 0}), 3)
	local fill = corner(make("Frame", back, {Size = UDim2.fromScale(1, 1), BackgroundColor3 = color.green, BorderSizePixel = 0}), 3)
	text(bb, {Size = UDim2.new(1, 0, 0, 11), Text = if hidden then "?" else (enemyGlyph[kind] or ""), TextSize = 10, TextStrokeTransparency = .3})
	return fill
end

function Match3D:renderEnemies(m)
	local alive = {}
	for _, e in ipairs(m.enemies) do
		alive[e.id] = true
		local v = self.enemies[e.id]
		local look = if e.hidden then "hidden" else e.kind
		if v and v.look ~= look then v.model:Destroy(); v = nil; self.enemies[e.id] = nil end
		if not v then
			local model, info = Models.enemy(e.kind, e.hidden)
			local fill = self:healthBar(info.body, info.top, e.kind, e.hidden)
			model.Parent = self.folder
			-- Each foe walks its own line across the road, so packs spread out sideways.
			v = {model = model, info = info, body = info.body, fill = fill, base = info.base, kind = e.kind, look = look, lane = e.lane, shown = e.pos, seed = math.random() * 6,
				lateral = (math.random() - .5) * (L.roadWidth - 4.5)}
			info.seed = v.seed
			self.enemies[e.id] = v
		end
		v.target = e.pos
		v.lane = e.lane
		v.fill.Size = UDim2.fromScale(math.clamp(e.hp, 0, 1), 1)
		v.fill.BackgroundColor3 = if e.hp > .5 then color.green elseif e.hp > .25 then color.gold else color.warn
		local tint = if e.status then statusColor[e.status] else nil
		Models.tintFoe(v.info, e.flash, tint, if e.status == "drowsy" then .35 else .6)
		-- Sleepy foes: a drifting "Zz" (small while drowsy, big asleep).
		local sleepy = e.status == "sleep" or e.status == "drowsy"
		if sleepy and not v.zz then
			v.zz = Instance.new("BillboardGui")
			v.zz.Size = UDim2.fromOffset(60, 40)
			v.zz.StudsOffset = Vector3.new(1.2, 2.6, 0)
			v.zz.MaxDistance = 90
			v.zz.AlwaysOnTop = false
			local z = Instance.new("TextLabel")
			z.Name = "Z"
			z.Size = UDim2.fromScale(1, 1)
			z.BackgroundTransparency = 1
			z.FontFace = Theme.bold
			z.TextColor3 = hex("D9CCFF")
			z.TextStrokeColor3 = hex("4B3B7A")
			z.TextStrokeTransparency = .2
			z.Parent = v.zz
			v.zz.Parent = v.body
		end
		if v.zz then
			v.zz.Enabled = sleepy
			if sleepy then
				local z = v.zz:FindFirstChild("Z")
				z.Text = if e.status == "sleep" then "Zz" else "z"
				z.TextSize = if e.status == "sleep" then 26 else 16
			end
		end
	end
	for id, v in pairs(self.enemies) do
		if not alive[id] then
			self.enemies[id] = nil
			local reached = (v.target or 0) > .9
			local pos = v.body.Position
			if reached then
				self.effects:float(pos + Vector3.new(0, 3, 0), "Gate hit!", color.warn)
				Sfx.play("gate", pos)
			else
				Sfx.play("defeat", pos)
				self.effects:burst(pos, v.base, 20, 14, .7)
				self.effects:burst(pos, hex("FFD1E6"), 8, 8, .5)
				self.effects:float(pos + Vector3.new(0, 3, 0), "+" .. C.enemy[v.kind].bounty, color.gold)
			end
			for _, d in ipairs(v.model:GetDescendants()) do
				if d:IsA("BasePart") then
					local grow = if reached then .4 else 1.6
					TweenService:Create(d, TweenInfo.new(.25), {Transparency = 1, Size = d.Size * grow}):Play()
					local file = d:FindFirstChildOfClass("SpecialMesh")
					if file and file.MeshType == Enum.MeshType.FileMesh then TweenService:Create(file, TweenInfo.new(.25), {Scale = file.Scale * grow}):Play() end
				elseif d:IsA("BillboardGui") then d:Destroy() end
			end
			Debris:AddItem(v.model, .3)
		end
	end
end

function Match3D:step(dt)
	local t = os.clock()
	-- Far-off foes wiggle their limbs every third frame instead of every frame (their walk
	-- along the road stays smooth): big waves move a lot of parts, and phones feel it.
	self.frame = (self.frame or 0) + 1
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, v in pairs(self.enemies) do
		v.shown += ((v.target or v.shown) - v.shown) * math.min(1, dt * 9)
		local x, z, dx, dz = L.point(v.lane, v.shown)
		local info = v.info
		local floats = info.lift > 0
		local bob = if floats then math.sin(t * 2 + v.seed) * .6 else math.abs(math.sin(t * 8 + v.seed)) * .5
		local at = Vector3.new(x - dz * (v.lateral or 0), Y + .3 + info.ground + info.lift + bob, z + dx * (v.lateral or 0))
		local wobble = if floats then 0 else math.sin(t * 8 + v.seed) * .1
		local cf = CFrame.lookAt(at, at + Vector3.new(dx, 0, dz)) * CFrame.Angles(math.rad(-info.lean), 0, wobble)
		v.model:PivotTo(cf)
		if (at - eye).Magnitude < 110 or (self.frame + math.floor(v.seed * 10)) % 3 == 0 then Models.animate(info, cf, t) end
	end
	local now = os.clock()
	for _, tw in pairs(self.towers) do
		local root = tw.root
		if tw.old then
			local f = (now - tw.old.t0) / .35
			if f >= 1 then
				tw.old.model:Destroy()
				tw.old = nil
			else
				local r = tw.root - Vector3.new(0, f * f * 12, 0)
				tw.old.model:PivotTo(r)
				Models.animate(tw.old.info, r, t)
			end
		end
		if tw.rise then
			local f = math.clamp((now - tw.rise.t0) / tw.rise.dur, 0, 1)
			local e = 1 + 2.70158 * (f - 1) ^ 3 + 1.70158 * (f - 1) ^ 2 -- ease out, with a little overshoot
			root = tw.root - Vector3.new(0, (1 - e) * tw.rise.depth, 0)
			tw.model:PivotTo(root)
			if f >= 1 then tw.rise = nil end
		end
		Models.animate(tw.info, root, t, tw.aim)
	end
	self:stepTroops(dt, t)
	self:stepVictory()
	local pulse = (math.sin(t * 3) + 1) / 2
	-- First-run guide marker: a bobbing pink gem over the nearest free rose pad.
	if self.guidePad then
		if not self.guideMark then
			self.guideMark = part(self.folder, {Name = "GuideMark", Shape = Enum.PartType.Ball, Size = Vector3.one * 2.2, Color = Color3.fromRGB(160, 84, 128), Material = Enum.Material.Neon, CanQuery = false, CastShadow = false})
		end
		local gx, gz = L.pad(self.guidePad)
		self.guideMark.CFrame = CFrame.new(gx, Y + L.padTop + 7 + math.sin(t * 3) * .8, gz)
		self.guideMark.Transparency = 0
	elseif self.guideMark then
		self.guideMark.Transparency = 1
	end
	if self.postRing then self.postRing.Size = Vector3.new(.3, L.padRadius * 2 + 4 + pulse * 1.5, L.padRadius * 2 + 4 + pulse * 1.5) end
end

-- HUD ----------------------------------------------------------------------------------

function Match3D:refresh()
	local state = self.state
	local m = state and state.match
	if not m then return end
	local p = state.profile
	local live = m.phase ~= "won" and m.phase ~= "lost"
	local input = preferred()
	local keys = input == "KeyboardAndMouse"
	local pad = input == "Gamepad"
	-- Status line and wave note.
	local left = if m.phase == "wave" and m.waveRemaining and m.waveRemaining > 0 then string.format(" (%d left)", m.waveRemaining) else ""
	-- Co-op: name the princesses defending with her.
	local others = {}
	for _, other in ipairs(m.team or {}) do if not other.me then table.insert(others, other.name) end end
	local with = if #others > 0 then "   •   With " .. table.concat(others, ", ") else ""
	local waveText = if m.endless then "Endless Night, wave " .. m.wave else string.format("Wave %d of %d", math.max(1, m.wave), #C.waves)
	self.stat.Text = string.format("%s%s   •   Gate hearts %d of %d   •   %d crowns%s", waveText, left, m.gate, m.maxGate, m.crowns, with)
	if m.phase == "first" then self.note.Text = "Build a tower on a rose pad to start wave one."
	elseif m.alarm then self.note.Text = "Mirror copy coming down " .. L.names[m.alarm.lane] .. " in " .. m.alarm.seconds .. "s"
	elseif m.phase == "build" then
		local bonus = if m.lastWaveBonus and m.lastWaveBonus > 0 then "   •   Charm +" .. m.lastWaveBonus .. " crowns" else ""
		self.note.Text = C.waveRow(m.wave + 1).note .. "   Next wave in " .. m.breakTime .. "s" .. bonus
	elseif m.wave >= 1 then self.note.Text = C.waveRow(m.wave).note
	else self.note.Text = "" end
	self.note.TextColor3 = if m.alarm then color.warn else color.text
	if m.boss and m.phase == "wave" then
		self.boss.Visible = true
		self.bossFill.Size = UDim2.fromScale(math.clamp(m.boss.hp / math.max(1, m.boss.maxHp), 0, 1), 1)
		self.bossText.Text = string.format("Mirror Witch   %d / %d", math.ceil(m.boss.hp), m.boss.maxHp)
	else
		self.boss.Visible = false
	end
	-- Gate door darkens as hearts are lost.
	local ratio = math.clamp(m.gate / math.max(1, m.maxGate), 0, 1)
	self.door.Color = self.doorColor:Lerp(hex("4A2030"), 1 - ratio)
	-- Hotbar.
	for i, id in ipairs(self:loadout()) do
		local def = C.towers[id]
		local c = self.cards[id]
		if not c then continue end
		local unlocked = not def.unlock or (p and p.nodes[def.unlock])
		local selected = self.selected == id
		c.title.Text = def.name
		c.sub.Text = if unlocked then def.cost .. " crowns" else "Locked"
		c.hint.Text = if keys then tostring(i) else ""
		c.button.BackgroundColor3 = if selected then color.pink else color.card
		c.title.TextColor3 = if selected then color.dark elseif unlocked and m.crowns >= def.cost then color.text else color.muted
		c.sub.TextColor3 = if selected then color.dark else color.muted
		c.stroke.Color = if selected then color.gold else color.line
	end
	local tiara = p and C.gear[p.equip.tiara]
	local tc = self.cards.tiara
	tc.title.Text = if tiara and tiara.power then tiara.name else "No tiara power"
	tc.sub.Text = if not (tiara and tiara.power) then "Equip one first" elseif m.cast > 0 then "Ready in " .. math.ceil(m.cast) .. "s" elseif m.away then "Stand on a rose pad" else "Cast now"
	tc.hint.Text = if keys then "F" elseif pad then "Y" else ""
	local ready = tiara and tiara.power and m.cast <= 0 and m.phase == "wave" and not m.away
	tc.button.BackgroundColor3 = if ready then hex("7E5AA3") else color.card
	local wc = self.cards.wave
	wc.title.Text = if m.phase == "wave" then "Call early" else "Next wave"
	wc.sub.Text = if m.canCall then "+" .. (m.callBonus or 0) .. " crowns" elseif m.phase == "first" then "Build a tower first" elseif m.wave >= #C.waves and not m.endless then "Final wave" else "Wave on its way"
	wc.hint.Text = if keys then "Q" elseif pad then "L2" else ""
	wc.button.BackgroundColor3 = if m.canCall then color.pink else color.card
	wc.title.TextColor3 = if m.canCall then color.dark else color.text
	wc.sub.TextColor3 = if m.canCall then color.dark else color.muted
	-- Wave controls and the next wave preview.
	self.speedButton.Text = "Speed " .. (m.speed or 1) .. "x" .. (if keys then "  (Z)" else "")
	self.speedButton.BackgroundColor3 = if (m.speed or 1) > 1 then color.pink else color.card
	self.speedButton.TextColor3 = if (m.speed or 1) > 1 then color.dark else color.text
	self.autoButton.Text = "Auto waves: " .. (if m.auto then "On" else "Off") .. (if keys then "  (C)" else "")
	self.autoButton.BackgroundColor3 = if m.auto then color.pink else color.card
	self.autoButton.TextColor3 = if m.auto then color.dark else color.text
	if m.preview and #m.preview > 0 then
		local parts = {}
		for _, row in ipairs(m.preview) do
			local foe = C.enemy[row[1]]
			table.insert(parts, row[2] .. " " .. (if foe then foe.name else row[1]))
		end
		self.previewText.Text = "Next wave: " .. table.concat(parts, ", ")
	else
		self.previewText.Text = if m.wave >= #C.waves and not m.endless then "Final wave: defeat the Mirror Witch!" else ""
	end
	-- Upgrade badges over towers whose next upgrade is affordable.
	for key, have in pairs(self.towers) do
		local tw = m.towers[key]
		local cost = tw and (tw.tier or 1) < 3 and C.towers[tw.kind].upgrade[tw.tier or 1]
		if have.badge then have.badge.Enabled = live and cost ~= nil and cost ~= false and tw.mine ~= false and m.crowns >= cost and self.inspect ~= tonumber(key) end
	end
	-- Hint line.
	local def = C.towers[self.selected]
	local verb = if pad then "Press X on a rose pad" elseif keys then "Click a rose pad, or stand on one and press E," else "Tap a rose pad twice"
	local inspected = self.inspect and m.towers[tostring(self.inspect)]
	if self.inspect and inspected and inspected.mine == false then self.hint.Text = if keys then "T changes targeting." else "Change targeting in the tower panel."
	elseif self.inspect then self.hint.Text = if keys then "U upgrades, X sells, T changes targeting." else "Upgrade, sell or change targeting in the tower panel."
	elseif self.hover and m.towers[tostring(self.hover)] and m.towers[tostring(self.hover)].mine == false then
		self.hint.Text = "Princess " .. (m.towers[tostring(self.hover)].owner or "") .. " built this tower. Only she can upgrade or sell it."
	elseif self.hover and m.towers[tostring(self.hover)] then self.hint.Text = (if pad then "Press X" elseif keys then "Click" else "Tap") .. " this tower to upgrade it, sell it or change its targeting."
	elseif m.away and m.phase ~= "first" then self.hint.Text = "Stand on a rose pad: towers near you attack faster, and your tiara casts there."
	else self.hint.Text = verb .. " to build " .. def.name .. ". " .. def.text end
	-- First-run guide for a princess who hasn't cleared a wave yet: one step at a time,
	-- plus a marker over the nearest free rose pad until her first tower is up.
	local tip = nil
	self.guidePad = nil
	if p and (p.best or 0) == 0 and live and not m.left then
		local tap = if pad then "press X" elseif keys then "click it" else "tap it"
		if m.phase == "first" then
			tip = if pad then "Walk onto a glowing rose pad, then press X to build your first tower."
				elseif keys then "Click a glowing rose pad to build your first tower."
				else "Tap a glowing rose pad twice to build your first tower."
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root then
				local best, bestD = nil, math.huge
				for i = 1, C.padCount do
					if not m.towers[tostring(i)] then
						local x, z = L.pad(i)
						local d = (Vector3.new(x, root.Position.Y, z) - root.Position).Magnitude
						if d < bestD then best, bestD = i, d end
					end
				end
				self.guidePad = best
			end
		elseif m.phase == "wave" and m.wave == 1 then
			local tiaraDef = C.gear[p.equip.tiara]
			tip = if tiaraDef and tiaraDef.power and m.cast <= 0 and not m.away
				then "Foes are coming! " .. (if pad then "Press Y" elseif keys then "Press F" else "Tap the tiara card") .. " to cast your tiara on the road beside you."
				else "Foes walk to the castle gate. Your towers shoot them when they come close."
		elseif m.phase == "build" and m.wave == 1 then
			tip = "Wave cleared! To upgrade a tower, " .. tap .. ". Or build another before the next wave."
		elseif m.phase == "wave" and m.wave == 2 then
			tip = "Stand near your towers: they attack faster, and your outfit powers them up."
		end
	end
	self.tip.Text = tip or ""
	self.tip.Visible = tip ~= nil and not self.boss.Visible
	self.message.Text = self.localMessage or (state.message or "")
	self.message.Visible = self.message.Text ~= ""
	if state.message and state.message ~= "" then self.localMessage = nil end
	-- Inspect panel.
	local t = self.inspect and m.towers[tostring(self.inspect)]
	self.panel.Visible = t ~= nil and live
	if t then
		local spec = C.towers[t.kind]
		local tier = t.tier or 1
		local function afford(b, cost)
			local can = cost ~= nil and m.crowns >= cost
			b.BackgroundColor3 = if can then color.gold else color.card
			b.TextColor3 = if can then color.dark else color.muted
		end
		self.panelTitle.Text = (if tier >= 3 and t.path then spec.paths[t.path].name else spec.name) .. "  \u{2022}  Level " .. tier
		-- A teammate's tower: she alone upgrades or sells it; anyone can change its targeting.
		local theirs = t.mine == false
		self.upgradeButton.Visible = not theirs
		self.sellButton.Visible = not theirs
		local both = if C.coversBoth(self.inspect) and C.towerStats(t.kind, tier, t.path).damage then "Covers both roads. " else ""
		local busy = os.clock() < (self.upgradeLock or 0)
		if self.pendingFor ~= self.inspect then self.pendingFor, self.pendingPath = self.inspect, nil end
		self.pathButton.Visible = tier == 2 and not theirs
		self.upgradeButton.Size = UDim2.fromOffset(114, if tier == 2 then 104 else 56)
		self.pathButton.Size = UDim2.fromOffset(114, 104)
		self.upgradeButton.Position = UDim2.fromOffset(12, if tier == 2 then 88 else 100)
		self.pathButton.Position = UDim2.fromOffset(134, 88)
		if busy then
			self.panelNote.Text = "Upgrading\u{2026}"
			self.upgradeButton.Text = "Upgrading\u{2026}"
			self.pathButton.Text = "Upgrading\u{2026}"
			afford(self.upgradeButton, nil)
			afford(self.pathButton, nil)
		elseif tier == 1 then
			self.panelNote.Text = both .. "Level 2: " .. spec.tier2.note
			self.upgradeButton.Text = "<b>Upgrade to Level 2</b>\n" .. spec.upgrade[1] .. " crowns"
			afford(self.upgradeButton, spec.upgrade[1])
		elseif tier == 2 then
			self.panelNote.Text = both .. "Level 3: pick one specialty. You can't switch later."
			for _, pair in ipairs({{"a", self.upgradeButton}, {"b", self.pathButton}}) do
				local p, b = spec.paths[pair[1]], pair[2]
				local chosen = self.pendingPath == pair[1]
				b.Text = string.format("<font size=\"15\"><b>%s</b></font>\n<font size=\"13\">%s</font>\n<b>%s</b>", p.name, p.note,
					if chosen then "Tap again to buy" else spec.upgrade[2] .. " crowns")
				afford(b, spec.upgrade[2])
				if chosen then b.BackgroundColor3 = color.pink end
			end
		else
			self.panelNote.Text = both .. spec.paths[t.path].note
			self.upgradeButton.Text = "Fully upgraded"
			afford(self.upgradeButton, nil)
		end
		if theirs then self.panelNote.Text = "Princess " .. (t.owner or "") .. " built this tower. Only she can upgrade or sell it." end
		local shoots = C.towerStats(t.kind, tier, t.path).damage ~= nil
		self.targetButton.Visible = shoots
		self.targetButton.Position = UDim2.fromOffset(12, if theirs then 96 elseif tier == 2 then 256 else 164)
		self.targetButton.Size = UDim2.fromOffset(236, 38)
		self.targetButton.Text = "Target: " .. C.targetNames[t.mode or "first"] .. (if keys then "  (T)" else "")
		self.panel.Size = UDim2.fromOffset(260, (if theirs then 92 elseif tier == 2 then 256 else 168) + (if shoots then 46 else 0))
		self.sellButton.Position = if tier == 2 then UDim2.fromOffset(12, 200) else UDim2.fromOffset(134, 100)
		self.sellButton.Size = if tier == 2 then UDim2.fromOffset(236, 48) else UDim2.fromOffset(114, 56)
		self.sellButton.Text = "Sell\n+" .. C.sellRefund(t.kind, t.tier) .. " crowns"
		self.sellButton.BackgroundColor3 = color.warn
		self.sellButton.TextColor3 = color.dark
	end
	self.retreatButton.Text = if self.confirmRetreat then "Tap again to leave" else "Retreat"
	self.retreatButton.BackgroundColor3 = if self.confirmRetreat then color.warn else color.card
	self.retreatButton.TextColor3 = if self.confirmRetreat then color.dark else color.text
	self.royalButton.Text = (if self.royal then "Follow me" else "Royal View") .. (if keys then "  (R)" else "")
	-- Result.
	self.result.Visible = not live and os.clock() >= (self.resultAt or 0)
	if not live then
		local canGoOn = m.phase == "won" and not m.left and not state.settleBlocked
		self.endlessButton.Visible = canGoOn
		self.endlessButton.Text = if state.rewarded then "Keep going: Endless Night" else "Saving your win…"
		self.result.Size = UDim2.fromOffset(380, if canGoOn then 242 else 190)
		self.photoButton.Visible = canGoOn and not m.endless and self.victoryAt ~= nil
		self.resultTitle.Text = if m.endless then "Endless Night: you reached wave " .. math.max(m.wave, #C.waves) elseif m.left then "You left the battle" elseif m.phase == "won" then "You won!" else "The gate fell"
		local last = state.lastReward
		self.resultDetail.Text = if m.endless then (if last and last.record then "New record! " else "") .. string.format("Waves cleared: %d   •   Your best: %d", if last then last.wave else m.cleared, if p then math.max(p.best, p.endless) else m.cleared)
			elseif m.left then string.format("Your team has cleared %d of %d waves so far   •   Gate hearts: %d of %d", m.cleared, #C.waves, m.gate, m.maxGate)
			else string.format("You cleared %d of %d waves   •   Gate hearts left: %d of %d", m.cleared, #C.waves, m.gate, m.maxGate)
		local r = state.lastReward
		if r then
			local line = string.format("+%d Stitchstone%s", r.stones, if r.stones == 1 then "" else "s")
			if r.plans > 0 then line ..= string.format("   •   +%d Blueprint%s", r.plans, if r.plans == 1 then "" else "s") end
			if r.milestones and #r.milestones > 0 then line ..= "\n" .. table.concat(r.milestones, "  •  ") end
			self.resultReward.Text = line
		elseif state.settleBlocked then
			self.resultReward.Text = state.message or "You started a newer battle somewhere else, so this one wasn't saved."
		else
			self.resultReward.Text = "Saving…"
		end
		local canReturn = state.rewarded or state.settleBlocked
		self.resultButton.Text = if canReturn then "Back to the Dressing Room" else "Saving…"
		if canReturn and pad and not self.resultFocused then GuiService.SelectedObject = self.resultButton; self.resultFocused = true end
	end
	self:refreshHighlights()
end

function Match3D:destroy()
	for _, c in ipairs(self.conns) do c:Disconnect() end
	if self.context then self.context:Destroy() end
	if self.gui then self.gui:Destroy() end
	if self.strip then self.strip:Destroy() end
	if self.folder then self.folder:Destroy() end
	if self.door then self.door.Color = self.doorColor end
	TweenService:Create(Lighting, TweenInfo.new(1.5), lightFor(C.sky.hall, C.sky.hall, 0)):Play()
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmo and self.dayHaze then TweenService:Create(atmo, TweenInfo.new(1.5), self.dayHaze):Play() end
	local cam = workspace.CurrentCamera
	-- Look into the castle from behind her, even if she left from the overhead Royal View.
	cam.CFrame = CFrame.lookAt(cam.CFrame.Position, cam.CFrame.Position + Vector3.new(1, -.3, 0))
	cam.CameraType = Enum.CameraType.Custom
	if GuiService.SelectedObject and not GuiService.SelectedObject:IsDescendantOf(game) then GuiService.SelectedObject = nil end
end

return Match3D
