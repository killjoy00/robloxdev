--!nonstrict
-- Sound effects for the match, from Roblox's licensed libraries: Pro Sound Effects
-- ("Courtesy of Pro Sound Effects") and APM Music. Played with the Audio API: an
-- AudioPlayer wired to an AudioEmitter at the spot (3D) or to the device output (2D),
-- heard through an AudioListener on the camera. Falls back to a plain Sound if the Audio
-- API is unavailable. Each sound has a short cooldown so hordes don't drown the mix.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sfx = {}

-- id: asset; volume; speed (playback rate, randomised a little); gap: seconds between
-- plays of the same sound.
local library = {
	archer = {id = 9125648149, volume = .35, speed = 1.6, gap = .12},
	mage = {id = 9125647922, volume = .45, speed = 1.2, gap = .2},
	ballista = {id = 9113161406, volume = .5, speed = 1.1, gap = .3},
	starfall = {id = 9125647212, volume = .55, speed = 1, gap = .4},
	guard = {id = 9116653976, volume = .4, speed = 1.3, gap = .3},
	hedge = {id = 9120888980, volume = .35, speed = 1.2, gap = .25},
	griffin = {id = 9125646918, volume = .4, speed = 1.3, gap = .3},
	knights = {id = 9119747138, volume = .4, speed = 1.1, gap = .35},
	charge = {id = 9113225979, volume = .5, speed = 1.4, gap = .5},
	defeat = {id = 9125648137, volume = .25, speed = 2.2, gap = .07},
	gate = {id = 9113225985, volume = .7, speed = .9, gap = .3},
	wave = {id = 9113804401, volume = .45, speed = 1, gap = 2},
	build = {id = 9120888980, volume = .5, speed = .9, gap = .1},
	upgrade = {id = 9120752412, volume = .45, speed = 1.5, gap = .2},
	tiara = {id = 9125647212, volume = .6, speed = 1.2, gap = .5},
	-- Pet cuddles: one squeaky toy, pitched for each pet, and a soft chime for the hug.
	squeak = {id = 9125994310, volume = .4, speed = 1.2, gap = .15},
	hug = {id = 9125647212, volume = .3, speed = 1.7, gap = .4},
	victory = {id = 1844584698, volume = .6, speed = 1, gap = 5},
}
Sfx.library = library

local last = {}
local output, listener = nil, nil
local audioApi = pcall(function()
	output = Instance.new("AudioDeviceOutput")
	output.Name = "PrincessSfxOutput"
	output.Parent = SoundService
	listener = Instance.new("AudioListener")
	listener.Name = "PrincessSfxListener"
	listener.Parent = workspace.CurrentCamera
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance = listener, output
	wire.Parent = listener
end)
local holder = Instance.new("Folder")
holder.Name = "PrincessSfx"
holder.Parent = workspace

local function wire(from, to, parent)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = from, to
	w.Parent = parent
end

-- Play sound `key` at world position `at` (or as a 2D sound when `at` is nil), its speed
-- times `pitch` if given.
function Sfx.play(key, at, pitch)
	local def = library[key]
	if not def then return end
	local now = os.clock()
	if last[key] and now - last[key] < def.gap then return end
	last[key] = now
	local speed = def.speed * (pitch or 1) * (.92 + math.random() * .16)
	local ok = audioApi and pcall(function()
		local playerNode = Instance.new("AudioPlayer")
		playerNode.Asset = "rbxassetid://" .. def.id
		playerNode.Volume = def.volume
		playerNode.PlaybackSpeed = speed
		if at then
			local spot = Instance.new("Part")
			spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch = true, false, false, false
			spot.Transparency, spot.Size, spot.Position = 1, Vector3.one * .2, at
			spot.Parent = holder
			playerNode.Parent = spot
			local emitter = Instance.new("AudioEmitter")
			emitter.Parent = spot
			wire(playerNode, emitter, spot)
			Debris:AddItem(spot, 6)
		else
			playerNode.Parent = holder
			wire(playerNode, output, playerNode)
			Debris:AddItem(playerNode, 8)
		end
		playerNode:Play()
	end)
	if not ok then
		local sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://" .. def.id
		sound.Volume = def.volume
		sound.PlaybackSpeed = speed
		if at then
			local spot = Instance.new("Part")
			spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch = true, false, false, false
			spot.Transparency, spot.Size, spot.Position = 1, Vector3.one * .2, at
			spot.Parent = holder
			sound.Parent = spot
			Debris:AddItem(spot, 6)
		else
			sound.Parent = holder
			Debris:AddItem(sound, 8)
		end
		sound:Play()
	end
end

-- Background music: one looping track at a time, cross-faded over 1.5 seconds. Courtesy of
-- APM Music.
local tracks = {
	castle = {id = 1838892274, volume = .3}, -- "Charming Music Box": the Royal Dressing Room
	battle = {id = 9043509434, volume = .26}, -- "Playful Times (b)": chapters 1 and 2
	witch = {id = 9043602056, volume = .28}, -- "Ghost Ship (a 60)": the Mirror Witch chapter
}
Sfx.tracks = tracks
local current, currentKey = nil, nil
function Sfx.music(key)
	if key == currentKey then return end
	currentKey = key
	local old = current
	current = nil
	if old then
		local fade = TweenService:Create(old, TweenInfo.new(1.5), {Volume = 0})
		fade.Completed:Connect(function() old:Destroy() end)
		fade:Play()
	end
	local def = tracks[key]
	if not def then return end
	local ok, node = pcall(function()
		if audioApi then
			local p = Instance.new("AudioPlayer")
			p.Asset = "rbxassetid://" .. def.id
			p.Looping = true
			p.Volume = 0
			p.Parent = holder
			wire(p, output, p)
			p:Play()
			return p
		end
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. def.id
		s.Looped = true
		s.Volume = 0
		s.Parent = holder
		s:Play()
		return s
	end)
	if ok and node then
		current = node
		TweenService:Create(node, TweenInfo.new(1.5), {Volume = def.volume}):Play()
	end
end

return Sfx
