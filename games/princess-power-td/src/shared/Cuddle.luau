--!strict
-- Pet cuddles: a princess scoops a pet up, hugs it, sets it down, and it does its own happy
-- trick. Just for fun: no power, no rewards, nothing saved. The timing, the rules and each
-- pet's trick live here as plain numbers so the command-line tests can check them; the
-- client (PetDriver, Cuddles) draws them.
local Cuddle = {}

export type Offset = {x: number, y: number, z: number, pitch: number, yaw: number, roll: number}

-- Seconds from the start: she crouches with open arms, the pet leaps up, they hug, it
-- hops down, and it does its trick.
Cuddle.leap = .4
Cuddle.hug = .85
Cuddle.down = 2.9
Cuddle.trick = 3.3
Cuddle.length = 5
-- How near she must be (studs) to cuddle a pet, measured to the pet's own princess: a pet
-- trots about four studs from its princess, and the server allows for lag.
Cuddle.reach = 9
Cuddle.serverReach = 20

function Cuddle.phase(t: number): (string, number)
	if t < 0 or t >= Cuddle.length then return "none", 0 end
	if t < Cuddle.leap then return "open", t / Cuddle.leap end
	if t < Cuddle.hug then return "leap", (t - Cuddle.leap) / (Cuddle.hug - Cuddle.leap) end
	if t < Cuddle.down then return "hug", (t - Cuddle.hug) / (Cuddle.down - Cuddle.hug) end
	if t < Cuddle.trick then return "down", (t - Cuddle.down) / (Cuddle.trick - Cuddle.down) end
	return "trick", (t - Cuddle.trick) / (Cuddle.length - Cuddle.trick)
end

-- May she cuddle this pet now? `now`, `lastCuddle` and `petBusyUntil` share a clock.
function Cuddle.can(now: number, lastCuddle: number?, petBusyUntil: number?, distance: number): boolean
	if lastCuddle and now - lastCuddle < Cuddle.length then return false end
	if petBusyUntil and now < petBusyUntil then return false end
	return distance <= Cuddle.serverReach
end

local function smooth(a: number): number return a * a * (3 - 2 * a) end
local function clamp01(a: number): number return math.clamp(a, 0, 1) end
-- 0 at a, 1 at b, eased.
local function ease(f: number, a: number, b: number): number return smooth(clamp01((f - a) / (b - a))) end
-- A jump: 0 at a and b, 1 halfway.
local function arc(f: number, a: number, b: number): number
	local k = clamp01((f - a) / (b - a))
	return 4 * k * (1 - k)
end

-- Each trick runs f from 0 to 1 and starts and ends at rest (whole turns count as rest).
-- Degrees and studs in the pet's own space: x right, y up, -z forward; +pitch leans back.
local tricks: {[string]: (f: number, o: Offset) -> ()} = {
	-- Hoppy: a big backflip, then two pleased little hops.
	bunny = function(f, o)
		o.y = arc(f, .08, .56) * 2.6 + arc(f, .62, .78) * .6 + arc(f, .8, .94) * .4
		o.pitch = 360 * ease(f, .1, .54)
	end,
	-- Biscuit: chases his tail in circles.
	puppy = function(f, o)
		local out = ease(f, 0, .15) * (1 - ease(f, .85, 1))
		local a = ease(f, 0, 1) * 6 * math.pi
		o.x, o.z = math.sin(a) * .9 * out, (1 - math.cos(a)) * -.9 * out
		o.yaw = -math.deg(a)
		o.y = math.abs(math.sin(a * 1.5)) * .25 * out
	end,
	-- Mittens: flops onto her back, wriggles for a tummy rub, and rolls up again.
	kitten = function(f, o)
		local flop = ease(f, .04, .26) * (1 - ease(f, .76, .97))
		local wriggle = ease(f, .24, .34) * (1 - ease(f, .66, .76))
		o.pitch = 84 * flop
		o.yaw = 60 * flop
		o.roll = math.sin(f * 36) * 16 * wriggle
	end,
	-- Snooze: drifts back in for one more slow, sleepy squeeze.
	sloth = function(f, o)
		local near = ease(f, 0, .4) * (1 - ease(f, .7, 1))
		o.z = -1.3 * near
		o.roll = 16 * near + math.sin(f * 2 * math.pi) * 8
		o.y = math.sin(f * 2 * math.pi) * .25
	end,
	-- Pip: crouches, wiggles, and pounces on a heart.
	fox = function(f, o)
		local crouch = ease(f, 0, .12) * (1 - ease(f, .34, .4))
		o.pitch = -16 * crouch + 34 * arc(f, .36, .52) - 30 * arc(f, .5, .7)
		o.yaw = math.sin(f * 60) * 9 * crouch
		o.y = 2.1 * arc(f, .36, .68)
		o.z = -2 * ease(f, .36, .68) * (1 - ease(f, .76, 1))
	end,
	-- Ember: ah... ah... CHOO, and a puff of hearts.
	dragon = function(f, o)
		local wind = ease(f, .05, .22) * .5 + ease(f, .26, .44) * .5
		local sneeze = ease(f, .46, .52)
		local back = 1 - ease(f, .62, .95)
		o.pitch = (30 * wind * (1 - sneeze) - 26 * sneeze) * back
		o.z = .8 * sneeze * back
		o.y = .35 * arc(f, .46, .66)
	end,
}
-- When in its trick (0 to 1) each pet's big moment comes: hearts pop and it squeaks.
Cuddle.moment = {bunny = .32, puppy = .5, kitten = .4, sloth = .45, fox = .54, dragon = .5}

function Cuddle.pose(id: string, f: number): Offset
	local o: Offset = {x = 0, y = 0, z = 0, pitch = 0, yaw = 0, roll = 0}
	local fn = tricks[id] or tricks.bunny
	fn(clamp01(f), o)
	return o
end

return Cuddle
