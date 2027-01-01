-- The jumpscares, as pure choreography: what each one looks like at every moment, and when its sounds
-- play. MurkhideHorror puts it on screen. Fear comes from the quiet before, so each one has its own.
-- Light never flickers faster than about twice a second, on purpose: fast strobes can cause seizures.
local Scares = {}

local noise, clamp, sin, exp = math.noise, math.clamp, math.sin, math.exp
local function ramp(a, b, x)
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function mix(a, b, t)
	return a + (b - a) * t
end
-- a head that moves in sudden little jerks, like something wearing a neck it doesn't understand
local function jerk(s, seed)
	return noise(math.floor(s * 7) * 0.73 + 0.37, seed)
end

-- A frame: d = studs from its snout to your eyes; open = mouth; reach = arms; thrash, yaw, nod, tilt =
-- head; flip = hanging upside down; lift = studs above its
-- place; raise = studs its face is above yours; turn, pitch = where you look;
-- dark = 1 is blackness; hour, bright, fill = light; shake = camera
local function base()
	return { d = 10, open = 0.05, reach = 0, thrash = 0, yaw = 0, nod = -0.1, tilt = 0, flip = false, lift = 0, raise = 0, turn = 0, pitch = 0, dark = 0, hour = 7.4, bright = 1.5, fill = 12, fov = 62, shake = 0.004 }
end

-- the hit itself, shared by all: s = seconds since it lunged, from = where it was.
-- First its face stops in yours, eyes and fangs and all; then it lunges again and you are inside its mouth.
local function slam(f, s, from, hold)
	local hit = 1 - (1 - clamp(s / 0.1, 0, 1)) ^ 3
	local second = hold * 0.5
	local again = ramp(second, second + 0.1, s)
	local deep = ramp(second + 0.1, hold, s)
	f.d = mix(from, 1.6 - 0.25 * ramp(0.1, second, s), hit)
	f.d = mix(f.d, 0.9 - 1.2 * deep, again)
	f.open = mix(f.open, 1.55 + 0.1 * sin(s * 23), hit)
	f.reach = mix(f.reach, 0.5, hit)
	f.thrash = 0.045 * hit
	f.tilt = mix(f.tilt, 0.13 * sin(s * 8 + 1), hit)
	f.yaw *= 1 - hit
	f.nod = mix(mix(f.nod, -0.15, hit), 0.05 + 0.35 * deep, again)
	f.raise = mix(f.raise * (1 - hit), 0.2 + 0.6 * deep, again)
	f.hour = mix(f.hour, 11, hit)
	f.bright = mix(f.bright, 3.5, hit)
	f.fill = mix(f.fill, 46, hit)
	f.fov = mix(mix(f.fov, 50, hit), 60 + 24 * deep, again)
	f.shake = 0.04 + 0.2 * exp(-s * 5) + 0.18 * again * exp(-(s - second) * 4)
	f.dark = 0
end

-- length = seconds; cues = { second, sound }; hit = when it lunges (claws and red hit the screen)
Scares.Kinds = {
	-- it leans out of the dark, stops, and then
	Rush = {
		length = 1.75,
		hit = 1.05,
		cues = { { 0.05, "breath" }, { 1.05, "scream" } },
		frame = function(s)
			local f = base()
			local near = ramp(0, 0.75, s)
			f.d = 11 - 5 * near
			f.tilt = 0.5 * near + 0.25 * jerk(s, 3)
			f.fov = 62 - 8 * near
			if s > 1.05 then
				slam(f, s - 1.05, 6, 0.7)
			end
			return f
		end,
	},
	-- an empty clearing. You look around. Then it lets itself down from above, upside down, and waits
	Hanging = {
		length = 3.35,
		hit = 2.4,
		cues = { { 0.1, "wind" }, { 1.35, "drop" }, { 1.75, "breath" }, { 2.4, "scream" } },
		frame = function(s)
			local f = base()
			local fall = ramp(1.35, 1.6, s)
			f.flip = true
			f.d = 2.7
			f.raise = -0.45
			f.lift = 16 * (1 - fall)
			f.turn = 0.16 * sin(s * 1.5) * (1 - fall)
			f.pitch = 0.05 * sin(s * 1.1) * (1 - fall)
			f.bright, f.fill, f.hour = 2.3, 24, 8.6
			f.open = 0.1 + 0.1 * ramp(1.8, 2.35, s)
			f.tilt = 0.3 * jerk(s, 8) * fall
			f.yaw = 0.2 * jerk(s, 15) * fall
			f.fov = 64 - 6 * ramp(1.6, 2.4, s)
			f.shake = 0.004 + 0.06 * fall * exp(-math.max(0, s - 1.5) * 9)
			if s > 2.4 then
				slam(f, s - 2.4, 2.7, 0.95)
			end
			return f
		end,
	},
	-- something breathes behind you. Your head turns by itself
	Behind = {
		length = 3.3,
		hit = 2.45,
		cues = { { 0, "breath" }, { 0.7, "heart" }, { 1.25, "heart" }, { 1.6, "creak" }, { 2.0, "creak" }, { 2.45, "scream" } },
		frame = function(s)
			local f = base()
			f.turn = 2.5 * (1 - ramp(0.25, 1.45, s))
			f.d = 2.6 - 0.5 * ramp(1.5, 2.4, s)
			f.tilt = 1.25 * ramp(1.5, 2.3, s) + 0.18 * jerk(s, 21)
			f.open = 0.05 + 0.22 * ramp(1.7, 2.4, s)
			f.bright, f.fill, f.hour = 2.1, 21, 8.3
			f.fov = 66 - 10 * ramp(1.4, 2.4, s)
			if s > 2.45 then
				slam(f, s - 2.45, 2.1, 0.85)
			end
			return f
		end,
	},
	-- the light dies and comes back. Each time it is closer. The last time there is only silence
	Closer = {
		length = 4.45,
		hit = 3.2,
		bite = true,
		cues = { { 0.35, "click" }, { 0.85, "step" }, { 1.2, "click" }, { 1.7, "step" }, { 2.05, "click" }, { 2.5, "off" }, { 3.2, "scream" } },
		frame = function(s)
			local f = base()
			local stage = s < 1 and 1 or s < 1.85 and 2 or 3
			f.d = ({ 26, 12, 4.2 })[stage]
			f.tilt = ({ 0, 0.55, -1.15 })[stage] + 0.1 * jerk(s, 30)
			f.open = ({ 0.02, 0.15, 0.5 })[stage]
			f.reach = ({ 0, 0, 0.35 })[stage]
			f.bright, f.fill, f.hour = 2.3, 24, 8.6
			f.fov = ({ 46, 52, 60 })[stage]
			f.dark = (s > 0.35 and s < 0.85 or s > 1.2 and s < 1.7 or s > 2.05 and s < 2.5) and 0 or 1
			if s > 3.2 then
				local hold = 1.1
				slam(f, s - 3.2, 5, hold)
				local eat = ramp(3.2 + hold, 3.2 + hold + 0.14, s)
				f.d -= 1.2 * eat
				f.open -= 0.9 * eat -- the jaws close
				f.thrash *= 1 - eat
				f.dark = ramp(0.15, 0.6, eat) -- swallowed
			end
			return f
		end,
	},
	-- no warning at all: for when you think it is over
	Again = {
		length = 0.75,
		hit = 0,
		cues = { { 0, "scream" } },
		frame = function(s)
			local f = base()
			f.flip = true
			slam(f, s + 0.03, 4, 0.7)
			return f
		end,
	},
}
Scares.Ambush = { "Rush", "Hanging", "Behind" } -- the ones that can come at any time

-- where it stands and where you look from, for a frame; eye = camera position, looking along +Z
function Scares.Place(f, eye, s)
	local ground
	if f.flip then
		ground = CFrame.new(eye + Vector3.new(0, 6.8 - f.raise + f.lift, 5.1 + f.d)) * CFrame.Angles(0, 0, math.pi)
	else
		ground = CFrame.new(eye + Vector3.new(0, f.raise + f.lift - 6.8, 5.1 + f.d))
	end
	local function j(seed)
		return noise(s * 24, seed) * f.shake * 2
	end
	local camera = CFrame.lookAt(eye, eye + Vector3.new(0, 0, 1)) * CFrame.Angles(0, f.turn, 0) * CFrame.Angles(f.pitch - 0.03, 0, 0) * CFrame.new(j(1), j(2), 0) * CFrame.Angles(j(3) * 0.5, j(4) * 0.5, j(5) * 0.9)
	return ground, camera
end

return Scares
