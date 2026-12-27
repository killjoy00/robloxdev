--!nonstrict
-- Pet cuddles on this player's screen: the Cuddle button on each pet in the Dressing Room,
-- turning her to the camera for the hug, and the hearts and squeaks as the cuddle plays.
-- PetDriver moves the pets; the server says who is cuddling whom.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = RS:WaitForChild("PrincessShared")
local C = require(Shared:WaitForChild("Content"))
local Cuddle = require(Shared:WaitForChild("Cuddle"))
local PetDriver = require(script.Parent:WaitForChild("PetDriver"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))

local Cuddles = {}
local me = Players.LocalPlayer
-- How high each pet squeaks.
local voice = {bunny = 1.25, puppy = .95, kitten = 1.1, sloth = .6, fox = 1.05, dragon = .75}
local pinks = {Color3.fromHex("FF6FA8"), Color3.fromHex("FF9CC4"), Color3.fromHex("FFC1DA")}
local warm = {Color3.fromHex("FF7A5C"), Color3.fromHex("FFB04D"), Color3.fromHex("FF6FA8")}

local fx
local function beat(kind, id, cf)
	local head = cf.Position + Vector3.new(0, C.pets[id].height * .9, 0)
	if kind == "hug" then
		Sfx.play("hug", head)
		fx:hearts(head, pinks, 4, .7)
	elseif kind == "heart" then
		fx:hearts(head, pinks, 1, .65)
	elseif id == "dragon" then
		-- Ember's sneeze puffs hearts out in front of its nose.
		local nose = cf * CFrame.new(0, C.pets[id].height * .6, -.9)
		fx:burst(nose.Position, warm[2], 14, 9, .5)
		fx:hearts(nose.Position, warm, 5, .8, nose.LookVector * 3)
		Sfx.play("squeak", head, voice[id])
	else
		fx:hearts(head, pinks, 5, .75)
		Sfx.play("squeak", head, voice[id])
	end
end

-- For the hug she turns to face the camera, so the player sees both faces.
local function faceCamera(char)
	local root, hum = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then return end
	local away = (workspace.CurrentCamera.CFrame.Position - root.Position) * Vector3.new(1, 0, 1)
	if away.Magnitude < 2 then return end -- first person
	hum.AutoRotate = false
	TweenService:Create(root, TweenInfo.new(.35, Enum.EasingStyle.Sine), {CFrame = CFrame.lookAt(root.Position, root.Position + away)}):Play()
	task.delay(Cuddle.trick, function() if hum.Parent then hum.AutoRotate = true end end)
end

-- `ctx.ask(action, id)` sends a request; `ctx.free()` is true while she can walk around the
-- Dressing Room with nothing open.
function Cuddles.start(ctx)
	local folder = Instance.new("Folder")
	folder.Name = "CuddleEffects"
	folder.Parent = workspace
	fx = Effects.new(folder)
	PetDriver.onBeat = beat

	-- A station's own prompt comes first, so the two never crowd each other.
	local stations = 0
	ProximityPromptService.PromptShown:Connect(function(p) if p:GetAttribute("Station") then stations += 1 end end)
	ProximityPromptService.PromptHidden:Connect(function(p) if p:GetAttribute("Station") then stations = math.max(0, stations - 1) end end)

	local prompts = setmetatable({}, {__mode = "k"}) -- a pet's handle -> its prompt
	local function promptFor(pet, owner)
		local prompt = prompts[pet.handle]
		if prompt then return prompt end
		prompt = Instance.new("ProximityPrompt")
		prompt.Name = "Cuddle"
		prompt.ActionText = "Cuddle"
		prompt.ObjectText = C.pets[pet.id].name
		prompt.KeyboardKeyCode = Enum.KeyCode.G -- E and gamepad X belong to the stations
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = Cuddle.reach
		prompt.RequiresLineOfSight = false
		prompt.UIOffset = Vector2.new(0, 38) -- sits just over its head
		prompt.Enabled = false
		prompt.Triggered:Connect(function()
			local char = me.Character
			if not char or not ctx.free() then return end
			prompt.Enabled = false
			faceCamera(char)
			ctx.ask("cuddle", tostring(owner.UserId))
		end)
		prompt.Parent = pet.handle
		prompts[pet.handle] = prompt
		return prompt
	end

	local still = 0
	while true do
		local dt = task.wait(.15)
		local char = me.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		still = if root and (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude < 1 then still + dt else 0
		local free = root ~= nil and stations == 0 and char:GetAttribute("Pose") == nil and ctx.free()
		for owner, pet in pairs(PetDriver.pets) do
			local player = Players:GetPlayerFromCharacter(owner)
			if player then
				-- Her own pet is always beside her, so its button waits until she stops.
				promptFor(pet, player).Enabled = free and not pet.cuddle and (player ~= me or still > .6)
			end
		end
	end
end

return Cuddles
