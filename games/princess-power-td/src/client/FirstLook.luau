--!nonstrict
-- The first visit: three ready-made looks on her own avatar. One tap puts the look on and
-- starts her first battle. It never holds her: Explore (or Backspace, or gamepad B) puts
-- the cards away, and so does walking off, opening a station or using the Mirror Portal.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local C = require(RS:WaitForChild("PrincessShared"):WaitForChild("Content"))
local Theme = require(RS:WaitForChild("PrincessShared"):WaitForChild("Theme"))
local me = Players.LocalPlayer

local FirstLook = {}

-- ctx: gui, color, make, rounded, label (the menu's helpers), pick(id), changed().
function FirstLook.start(ctx)
	local make, rounded, label, color = ctx.make, ctx.rounded, ctx.label, ctx.color
	local self = {}
	local open, explored, offered = false, false, false
	local pickedAt = nil
	local from = nil

	-- Only the cards and buttons take input, so she can still walk and look around.
	local panel = make("Frame", ctx.gui, {Name = "FirstLook", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 12})
	local plate = rounded(make("Frame", panel, {AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), BackgroundColor3 = color.bg, BackgroundTransparency = .12, BorderSizePixel = 0}), 16, true)
	local title = label(plate, "Choose your look", UDim2.new(1, -20, 0, 30), UDim2.fromOffset(10, 8), 22, color.pink, true)
	title.FontFace = Theme.display
	local note = label(plate, "", UDim2.new(1, -20, 0, 20), UDim2.fromOffset(10, 38), 13, color.muted)
	local cards = {}
	for i, id in ipairs(C.firstLookOrder) do
		local look = C.firstLooks[id]
		local tint = Color3.fromHex((C.palettes[look.tint].color:gsub("#", "")))
		local card = rounded(make("TextButton", plate, {Name = id, Text = "", AutoButtonColor = true, BorderSizePixel = 0, BackgroundColor3 = color.card, Selectable = true, LayoutOrder = i}), 14)
		make("UIStroke", card, {Color = tint, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
		-- Her avatar in this look; a glow in the gown's colour until it arrives.
		local view = make("ViewportFrame", card, {Size = UDim2.new(1, -8, 1, -82), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = tint:Lerp(color.bg, .45), BorderSizePixel = 0,
			Ambient = Color3.fromRGB(190, 180, 200), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-.4, -1, .5)})
		make("UICorner", view, {CornerRadius = UDim.new(0, 11)})
		local name = label(card, look.name, UDim2.new(1, -8, 0, 22), UDim2.new(0, 4, 1, -76), 15, color.text, true)
		local text = label(card, look.text, UDim2.new(1, -8, 0, 16), UDim2.new(0, 4, 1, -55), 11, color.muted)
		local go = rounded(make("TextLabel", card, {Size = UDim2.new(1, -16, 0, 30), Position = UDim2.new(0, 8, 1, -36), BackgroundColor3 = color.pink, BorderSizePixel = 0,
			Text = "Wear this", FontFace = Theme.display, TextSize = 16, TextColor3 = color.dark}), 9)
		cards[id] = {card = card, view = view, name = name, text = text, go = go}
		card.Activated:Connect(function()
			-- One tap is enough: the rest wait until the server answers (or a few seconds pass).
			if pickedAt then return end
			pickedAt = os.clock()
			go.Text = "Getting ready…"
			ctx.pick(id)
		end)
	end
	local explore = rounded(make("TextButton", plate, {AnchorPoint = Vector2.new(.5, 1), Position = UDim2.new(.5, 0, 1, -8), Size = UDim2.fromOffset(230, 36), BackgroundColor3 = color.plate, BorderSizePixel = 0,
		Text = "Explore the Dressing Room", FontFace = Theme.semibold, TextSize = 15, TextColor3 = color.muted, Selectable = true}), 10, true)
	-- While she explores, a way back to the cards.
	local again = rounded(make("TextButton", ctx.gui, {Name = "FirstLookAgain", AnchorPoint = Vector2.new(.5, 1), Position = UDim2.new(.5, 0, 1, -12), Size = UDim2.fromOffset(200, 44), BackgroundColor3 = color.pink, BorderSizePixel = 0,
		Text = "Start your first battle", FontFace = Theme.display, TextSize = 16, TextColor3 = color.dark, Selectable = true, Visible = false}), 12)

	local function frameView(slot)
		local model = slot.model
		local root = model and model:FindFirstChild("HumanoidRootPart")
		local size = slot.view.AbsoluteSize
		if not root or size.X < 1 or size.Y < 1 then return end
		-- Fit her height, and most of the gown's width on a narrow card.
		local half = math.tan(math.rad(15))
		local dist = math.max(3.25 / half, 2.6 / (half * size.X / size.Y))
		local look = root.Position + Vector3.new(0, -.1, 0)
		local away = (CFrame.Angles(0, math.rad(-18), 0):VectorToWorldSpace(root.CFrame.LookVector) + Vector3.new(0, .12, 0)).Unit
		slot.camera.CFrame = CFrame.lookAt(look + away * dist, look)
	end
	local function layout()
		local w, h = ctx.gui.AbsoluteSize.X, ctx.gui.AbsoluteSize.Y
		local cardW = math.floor(math.min(270, (w - 48) / 3))
		-- Phones held sideways: a tighter header and no descriptions, so she stays big.
		local short = h < 420
		local top = if short then 48 else 64
		local foot = if short then 44 else 54
		local cardH = math.floor(math.clamp(h - top - foot - 12, 150, 470))
		if cardH > cardW * 2.1 then cardH = math.floor(math.max(cardW * 2.1, 220)) end
		plate.Size = UDim2.fromOffset(cardW * 3 + 40, top + cardH + foot)
		title.Position = UDim2.fromOffset(10, if short then 2 else 8)
		note.Position = UDim2.fromOffset(10, if short then 27 else 38)
		explore.Size = UDim2.fromOffset(230, if short then 32 else 36)
		explore.Position = UDim2.new(.5, 0, 1, if short then -6 else -9)
		local wide = cardW >= 180 and not short
		for i, id in ipairs(C.firstLookOrder) do
			local slot = cards[id]
			slot.card.Size = UDim2.fromOffset(cardW, cardH)
			slot.card.Position = UDim2.fromOffset(10 + (i - 1) * (cardW + 10), top)
			-- Narrow cards drop the description and give her the room.
			slot.text.Visible = wide
			slot.name.TextSize = if cardW >= 180 then 17 else 14
			slot.name.Position = UDim2.new(0, 4, 1, if wide then -76 else -60)
			slot.view.Size = UDim2.new(1, -8, 1, if wide then -82 else -66)
			frameView(slot)
		end
	end
	ctx.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()

	-- The server sends her avatar in each look a moment after she loads.
	local function show(model)
		local slot = cards[model.Name]
		if not slot or slot.model then return end
		if not model:WaitForChild("HumanoidRootPart", 5) then return end
		task.wait(.1)
		local world = make("WorldModel", slot.view, {})
		slot.camera = make("Camera", slot.view, {FieldOfView = 30})
		slot.view.CurrentCamera = slot.camera
		slot.model = model:Clone()
		slot.model.Parent = world
		frameView(slot)
	end
	local function setOpen(on)
		if open == on then return end
		open = on
		panel.Visible = on
		pickedAt = nil
		from = nil
		if on then
			for _, slot in pairs(cards) do slot.go.Text = "Wear this" end
			if UIS.PreferredInput == Enum.PreferredInput.Gamepad then GuiService.SelectedObject = cards[C.firstLookOrder[1]].card end
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then GuiService.SelectedObject = nil end
		ctx.changed()
	end
	local function away()
		if not open then return end
		explored = true
		setOpen(false)
	end
	self.isOpen = function() return open end
	self.explore = away
	explore.Activated:Connect(away)
	again.Activated:Connect(function() if offered then setOpen(true) end end)
	UIS.InputBegan:Connect(function(input)
		if open and (input.KeyCode == Enum.KeyCode.Backspace or input.KeyCode == Enum.KeyCode.ButtonB) and not UIS:GetFocusedTextBox() then away() end
	end)

	local waiting = false
	-- Called with every Dressing Room snapshot. `first` is true until she starts a battle.
	self.update = function(data, party)
		offered = data.first == true
		if not offered then setOpen(false); return end
		if not waiting then
			waiting = true
			task.spawn(function()
				local folder = me:WaitForChild("PlayerGui"):WaitForChild("FirstLooks", 60)
				if not folder then return end
				folder.ChildAdded:Connect(show)
				for _, model in ipairs(folder:GetChildren()) do task.spawn(show, model) end
			end)
		end
		if not explored then setOpen(true) end
		if pickedAt and not data.busy then
			-- The battle didn't start (her save couldn't be written): say why and let her try again.
			pickedAt = nil
			for _, slot in pairs(cards) do slot.go.Text = "Wear this" end
			if data.message and data.message ~= "" then note.Text = data.message; return end
		end
		if not pickedAt then
			note.Text = if party > 0 then "Pick one to put it on and join the battle under way." else "Pick one to put it on and start your first battle."
		end
	end
	-- A battle began, by a card or the portal.
	self.close = function() offered = false; setOpen(false) end
	RunService.Heartbeat:Connect(function()
		again.Visible = offered and not open and ctx.idle()
		if not open then return end
		-- A tap the server never answered: let her tap again.
		if pickedAt and os.clock() - pickedAt > 6 then
			pickedAt = nil
			for _, slot in pairs(cards) do slot.go.Text = "Wear this" end
		end
		local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		if not root then return end
		-- She is moved to her place just after her avatar loads, so start from where she rests.
		if not from or root.AssemblyLinearVelocity.Magnitude < .5 and (root.Position - from).Magnitude > 40 then from = root.Position end
		local moved = (root.Position - from) * Vector3.new(1, 0, 1)
		if not pickedAt and moved.Magnitude > 7 and moved.Magnitude <= 40 then away() end
	end)
	return self
end

return FirstLook
