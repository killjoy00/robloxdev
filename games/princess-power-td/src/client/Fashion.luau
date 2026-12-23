--!nonstrict
-- Royal Fashion Show on screen: the card with the theme, countdown, votes and results, the
-- runway camera, her walk to the stage, and the three pet judges at their table. The
-- server runs the show (server FashionShow, rules in shared Show).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local shared = RS:WaitForChild("PrincessShared")
local C = require(shared:WaitForChild("Content"))
local L = require(shared:WaitForChild("Layout"))
local Show = require(shared:WaitForChild("Show"))
local Theme = require(shared:WaitForChild("Theme"))
local Models = require(script.Parent:WaitForChild("Models"))
local me = Players.LocalPlayer
local Fashion = {}
local floorY = L.groundY + .6
local starInk, dimInk = Color3.fromRGB(255, 214, 110), Color3.fromRGB(98, 84, 120)

-- ctx: gui, color, make, rounded, label, button (the menu's helpers), inLobby(),
-- station(), closeStation(), ask(action, id).
function Fashion.start(ctx)
	local color, make, rounded, label = ctx.color, ctx.make, ctx.rounded, ctx.label
	local state = {phase = "idle", entrants = {}}
	local myVote, votedFor, watching, waved = nil, nil, false, nil
	local card = rounded(make("Frame", ctx.gui, {AnchorPoint = Vector2.new(.5, 0), Position = UDim2.new(.5, 0, 0, 70), Size = UDim2.fromOffset(460, 120),
		BackgroundColor3 = color.plate, BackgroundTransparency = .06, BorderSizePixel = 0, Visible = false, ZIndex = 5}), 14)
	make("UIStroke", card, {Color = color.pink, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
	local function line(y, h, size, ink, bold)
		local t = label(card, "", UDim2.new(1, -20, 0, h), UDim2.fromOffset(10, y), size, ink, bold)
		t.ZIndex = 6
		return t
	end
	local title = line(6, 24, 17, color.pink, true)
	title.FontFace = Theme.display
	local detail = line(30, 20, 12, color.text)
	local status = line(50, 20, 12, color.gold, true)
	local buttons = {}
	for i = 1, 2 do
		local b = rounded(make("TextButton", card, {BorderSizePixel = 0, FontFace = Theme.display, TextSize = 16, ZIndex = 6, Selectable = true, Visible = false}), 9)
		b.Activated:Connect(function() if buttons[i].run then buttons[i].run() end end)
		buttons[i] = {b = b}
	end
	local stars = {}
	for i = 1, 5 do
		local b = rounded(make("TextButton", card, {BorderSizePixel = 0, FontFace = Theme.bold, TextSize = 30, Text = "★", ZIndex = 6, BackgroundColor3 = color.card, Selectable = true, Visible = false}), 10)
		b.Activated:Connect(function()
			if state.phase ~= "walk" or state.walker == me.UserId then return end
			myVote, votedFor = i, state.walker
			ctx.ask("showVote", i)
			Fashion.refresh()
		end)
		stars[i] = b
	end
	local results = {}
	for i = 1, Show.maxEntrants do
		local r = label(card, "", UDim2.new(1, -28, 0, 22), UDim2.fromOffset(14, 34 + (i - 1) * 22), 14, color.text, true)
		r.ZIndex, r.Visible = 6, false
		results[i] = r
	end

	local function entry(id)
		for _, e in ipairs(state.entrants) do if e.id == id then return e end end
		return nil
	end
	local function secondsLeft() return math.max(0, math.ceil((state.endsAt or 0) - workspace:GetServerTimeNow())) end
	local function setButton(i, text, primary, run, w, x, y)
		local s = buttons[i]
		s.b.Visible = text ~= nil
		s.run = run
		if not text then return end
		s.b.Text = text
		s.b.BackgroundColor3 = if primary then color.pink else color.card
		s.b.TextColor3 = if primary then color.dark else color.text
		s.b.Size, s.b.Position = UDim2.fromOffset(w, 36), UDim2.fromOffset(x, y)
	end
	-- The judges' stars appear one by one after she strikes her pose.
	local function shownMarks()
		if state.phase ~= "walk" or not state.marks then return 0 end
		return math.clamp(math.floor((workspace:GetServerTimeNow() - state.poseAt - 1) / .6) + 1, 0, #Show.judges)
	end
	-- The runway camera, for everyone in the show and anyone who chose to watch.
	local function onRunway()
		return ctx.inLobby() and not ctx.station() and (state.phase == "walk" or state.phase == "results") and (watching or entry(me.UserId) ~= nil)
	end
	function Fashion.refresh()
		local open = ctx.station() ~= nil
		local on = state.phase ~= "idle" and ctx.inLobby()
		local runway = onRunway()
		card.Visible = on
		ctx.runway(runway)
		if not on then return end
		local theme = Show.themes[state.theme]
		local mine = entry(me.UserId)
		-- Beside an open wardrobe panel, and on phones, the card is narrower and sits to the
		-- left so it never covers her. On the runway the top panel makes room for it.
		local short = ctx.gui.AbsoluteSize.Y < 460
		local below = if ctx.onPhone() then 32 else 70 -- under the top panel, which is slim on phones
		local side = open or short
		local w = if side then 300 else 460
		card.AnchorPoint = if side then Vector2.zero else Vector2.new(.5, 0)
		card.Position = if open then UDim2.fromOffset(12, 104) elseif side then UDim2.fromOffset(8, if runway then 6 else below) else UDim2.new(.5, 0, 0, if runway then 6 else below)
		for _, b in ipairs(stars) do b.Visible = false end
		for _, r in ipairs(results) do r.Visible = false end
		setButton(1); setButton(2)
		detail.Visible, status.Visible = true, true
		title.Text = if side then theme.name else "Royal Fashion Show:  " .. theme.name
		local half = (w - 30) / 2
		if state.phase == "dress" then
			local n = #state.entrants
			detail.Text = theme.hint
			status.Text = string.format("Starts in %ds   •   %d in the show", secondsLeft(), n)
			if not mine then
				setButton(1, "Join the show", true, function() ctx.ask("showJoin") end, w - 20, 10, 76)
			else
				setButton(1, if mine.ready then "Ready! Waiting…" else "I'm dressed!", not mine.ready, function() if not mine.ready then ctx.ask("showReady") end end, half, 10, 76)
				setButton(2, "Leave show", false, function() ctx.ask("showLeave") end, half, 20 + half, 76)
			end
			card.Size = UDim2.fromOffset(w, 122)
		elseif state.phase == "walk" then
			local walker = entry(state.walker)
			local own = state.walker == me.UserId
			local shown = shownMarks()
			detail.Text = string.format("%s   (%d of %d)", if own then "Your turn on the runway!" else "On the runway: " .. (if walker then walker.name else ""), state.at, #state.entrants)
			local parts = {}
			for i = 1, shown do table.insert(parts, C.pets[Show.judges[i].pet].name .. " " .. string.rep("★", state.marks[i])) end
			status.Text = if shown > 0 then table.concat(parts, "    ") elseif own then "The judges are watching…" elseif short and not runway then "" else "Give her your stars:"
			local y = 74
			if not own and (runway or not short) then
				local sw = math.min(56, (w - 20 - 24) // 5)
				local left = (w - (sw * 5 + 24)) / 2
				for i, b in ipairs(stars) do
					b.Visible = true
					b.Size, b.Position = UDim2.fromOffset(sw, 40), UDim2.fromOffset(left + (i - 1) * (sw + 6), y)
					b.TextColor3 = if votedFor == state.walker and myVote and i <= myVote then starInk else dimInk
				end
				y += 46
			end
			if not mine and not open then
				setButton(1, if watching then "Back to walking around" else "Watch and vote", false, function() watching = not watching; Fashion.refresh() end, w - 20, 10, y)
				y += 42
			end
			card.Size = UDim2.fromOffset(w, y + 4)
		elseif state.phase == "results" and state.scores then
			title.Text = theme.name .. ":  Results"
			detail.Visible, status.Visible = false, false
			for i, r in ipairs(state.scores) do
				local row, e = results[i], entry(r.id)
				row.Visible = true
				local pay = state.paid and state.paid[tostring(r.id)]
				row.Text = string.format("%s%s   •   %.1f stars%s", if r.crown then "♛  " else "", if e then e.name else "Princess", r.score,
					if r.id == me.UserId and pay then (if pay > 0 then "   •   +" .. pay .. (if side then " stones" else " Stitchstones") elseif side then "" else "   •   Daily rewards collected") else "")
				row.TextColor3 = if r.crown then color.gold elseif r.id == me.UserId then color.pink else color.text
			end
			local y = 38 + #state.scores * 22
			if #state.scores == 1 and not state.scores[1].crown then
				status.Visible = true
				status.Position = UDim2.fromOffset(10, y)
				status.Text = "Score 4 stars or more to win the crown."
				y += 22
			end
			card.Size = UDim2.fromOffset(w, y + 6)
		end
		if state.phase ~= "results" then status.Position = UDim2.fromOffset(10, 50) end
	end

	-- Her walk: steer her down the runway; the server sets her speed and places her.
	local controls = nil
	local function setControls(on)
		pcall(function()
			controls = controls or require(me:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 5)):GetControls()
			if on then controls:Enable() else controls:Disable() end
		end)
	end
	local walking = false
	local function stopWalking() if walking then walking = false; setControls(true) end end
	local lastPhase = "idle"
	ctx.remote.OnClientEvent:Connect(function(data)
		state = data
		if data.phase ~= "walk" or data.walker ~= votedFor then myVote, votedFor = nil, nil end
		if data.phase == "idle" then watching = false end
		if data.phase == "walk" and data.walker == me.UserId and waved ~= data.poseAt then
			waved = data.poseAt
			if ctx.station() then ctx.closeStation() end
			walking = true
			setControls(false)
			task.spawn(function()
				task.wait(.15) -- she has been placed at the start by now
				while walking and workspace:GetServerTimeNow() < data.poseAt do
					local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
					if hum then hum:MoveTo(Vector3.new(132, floorY, 0)) end
					task.wait(.5)
				end
				while walking and state.walker == me.UserId and state.phase == "walk" do task.wait(.2) end
				stopWalking()
			end)
		elseif data.phase ~= "walk" or data.walker ~= me.UserId then
			stopWalking()
		end
		if data.phase == "results" and lastPhase ~= "results" and data.scores and ctx.inLobby() then
			for _, r in ipairs(data.scores) do if r.id == me.UserId and r.crown then ctx.celebrate() end end
		end
		lastPhase = data.phase
		Fashion.refresh()
	end)

	-- The pet judges, and their stars as cards over the table.
	local seats = {}
	task.spawn(function()
		local room = workspace:WaitForChild("MoonroseCastle"):WaitForChild("DressingRoom")
		local folder = Instance.new("Folder")
		folder.Name = "PrincessJudges"
		folder.Parent = workspace
		while true do
			for _, seat in ipairs(room:GetChildren()) do
				local id = seat.Name == "JudgeSeat" and seat:GetAttribute("Pet")
				if id then
					local have = seats[id]
					local meshes = RS:FindFirstChild("PetMeshes")
					if not have or (not have.info.mesh and meshes and meshes:FindFirstChild(id)) then
						if have then have.model:Destroy() end
						local model, info = Models.pet(id)
						model.Parent = folder
						local bb = if have then have.bb else make("BillboardGui", seat, {Size = UDim2.fromOffset(120, 30), StudsOffsetWorldSpace = Vector3.new(0, 5, 0), MaxDistance = 90, Enabled = false})
						local text = if have then have.text else make("TextLabel", bb, {Size = UDim2.fromScale(1, 1), BackgroundColor3 = color.plate, BackgroundTransparency = .1, FontFace = Theme.bold, TextSize = 20, TextColor3 = starInk, Text = ""})
						if not have then make("UICorner", text, {CornerRadius = UDim.new(0, 8)}) end
						seats[id] = {seat = seat, model = model, info = info, bb = bb, text = text}
					end
				end
			end
			task.wait(3)
		end
	end)

	local active, tick = false, 0
	RunService.RenderStepped:Connect(function(dt)
		local lobby = ctx.inLobby()
		local t = os.clock()
		local shown = shownMarks()
		for i, judge in ipairs(Show.judges) do
			local s = seats[judge.pet]
			if s and lobby then
				local voted = i <= shown
				local hop = if voted then math.abs(math.sin(t * 7)) * .5 else math.sin(t * 1.6 + i) * .04
				local base = s.seat.CFrame * CFrame.new(0, s.seat.Size.Y / 2 + hop + (if s.info.fly then .9 else 0), 0) * CFrame.Angles(0, math.sin(t * .9 + i) * .15, 0)
				s.model:PivotTo(base)
				Models.animate(s.info, base, t)
				s.bb.Enabled = voted
				if voted then s.text.Text = string.rep("★", state.marks[i]) end
			end
		end
		tick += dt
		if tick > .25 then tick = 0; if state.phase ~= "idle" then Fashion.refresh() end end
		local cam = workspace.CurrentCamera
		local want = onRunway()
		if not want then
			if active then
				active = false
				if lobby and not ctx.station() then
					cam.CameraType = Enum.CameraType.Custom
					local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
					if hum then cam.CameraSubject = hum end
				end
			end
			return
		end
		local goal = CFrame.lookAt(Vector3.new(117, floorY + 5.5, 0), Vector3.new(136, floorY + 3.2, 0))
		if state.phase == "walk" then
			local walker = Players:GetPlayerByUserId(state.walker)
			local root = walker and walker.Character and walker.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local at = root.Position
				if workspace:GetServerTimeNow() >= state.poseAt - .7 then
					goal = CFrame.lookAt(Vector3.new(121.5, floorY + 4.2, 2.2), Vector3.new(132, floorY + 3.4, 0))
				else
					goal = CFrame.lookAt(Vector3.new(math.min(at.X + 11, 139), floorY + 4.4, 4.5), at + Vector3.new(0, .4, 0))
				end
			end
		end
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = if active then cam.CFrame:Lerp(goal, math.min(1, dt * 5)) else goal
		active = true
	end)
	ctx.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() Fashion.refresh() end)
	Fashion.joined = function() return entry(me.UserId) ~= nil end
	Fashion.phase = function() return state.phase end
end

return Fashion
