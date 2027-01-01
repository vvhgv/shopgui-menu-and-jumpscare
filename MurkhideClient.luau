-- Builds Murkhide on this client and animates it: breathing, watching, running, attacking, dying.
-- Where it goes and who it hits is decided by ServerScriptService.MurkhideAI.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Sculptor = require(ReplicatedStorage:WaitForChild("MurkhideSculptor"))
local model = workspace:WaitForChild("Murkhide")
local root = model:WaitForChild("Root")

local LOOK_RANGE = 90
local STRIDE = 8.4 -- studs per full gait cycle
-- keep in step with ATTACKS in MurkhideAI
local TIMES = {
	Swipe = { hit = 0.5, total = 1.15 },
	Bite = { hit = 0.45, total = 1.05 },
	Lunge = { hit = 0.55, fly = 0.45, total = 1.6 },
}

local visual = Instance.new("Folder")
visual.Name = "Visual"
visual.Parent = model
local pieces, tris, seconds = Sculptor.Build(visual)
model:SetAttribute("Triangles", tris)
model:SetAttribute("BuildSeconds", seconds)

local sin, abs, noise, clamp, rad = math.sin, math.abs, math.noise, math.clamp, math.rad
local function ramp(a, b, x)
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- pose: bone name -> summed rotation (and shift), rebuilt every frame
local turn, shift = {}, {}
local ZERO = Vector3.zero
local function add(name, x, y, z)
	turn[name] = (turn[name] or ZERO) + Vector3.new(x, y or 0, z or 0)
end
local function move(name, x, y, z)
	shift[name] = (shift[name] or ZERO) + Vector3.new(x, y, z)
end

local smoothed = root.CFrame * CFrame.new(0, -root.Size.Y / 2, 0)
local lastPos = smoothed.Position
local lastLook = smoothed.LookVector
local speed, gait, phase = 0, 0, 0
local yaw, pitch, snarl, flinch, fall = 0, 0, 0, 0, 0
local nextSnarl, snarlEnd = os.clock() + 5, 0

local attackKind, attackStart, attackArm = nil, 0, 1
model:GetAttributeChangedSignal("AttackId"):Connect(function()
	attackKind = model:GetAttribute("AttackKind")
	attackStart = os.clock()
	attackArm = -attackArm
end)

task.spawn(function()
	local humanoid = model:WaitForChild("Humanoid", 30)
	if humanoid then
		local last = humanoid.Health
		humanoid.HealthChanged:Connect(function(h)
			if h < last - 1 then
				flinch = 1
			end
			last = h
		end)
	end
end)

-- one limb through a stride: planted for half the cycle, lifted and swung forward for the other half
local function limb(p, swing)
	p %= 1
	if p < 0.5 then
		return swing * (1 - 4 * p), 0
	end
	local t = (p - 0.5) * 2
	return -swing + 2 * swing * ramp(0, 1, t), sin(t * math.pi)
end

local function animateAttack(t)
	local times = attackKind and TIMES[attackKind]
	if not times or t > times.total then
		attackKind = nil
		return 0, 0
	end
	local hit = times.hit
	local out = 1 - ramp(times.total - 0.4, times.total, t)
	if attackKind == "Swipe" then
		local wind = ramp(0, hit * 0.75, t) * (1 - ramp(hit * 0.8, hit + 0.05, t))
		local slash = ramp(hit * 0.8, hit + 0.08, t) * out
		local n, x = attackArm > 0 and "R" or "L", attackArm
		local other = attackArm > 0 and "L" or "R"
		add("Chest", 0.28 * wind - 0.16 * slash, x * (-0.35 * wind + 0.4 * slash))
		add("Shoulder" .. n, 1.55 * wind + 0.75 * slash, x * 0.9 * slash, x * (0.75 * wind - 0.15 * slash))
		add("Elbow" .. n, 0.75 * wind + 0.1 * slash)
		add("Hand" .. n, 0.5 * wind - 0.35 * slash)
		add("Fingers" .. n, 0.5 * wind - 0.5 * slash)
		add("Shoulder" .. other, -0.28 * wind + 0.16 * slash)
		add("Jaw", -0.45 * (wind + slash * 0.6))
	elseif attackKind == "Bite" then
		local wind = ramp(0, hit * 0.7, t) * (1 - ramp(hit * 0.7, hit, t))
		local snap = ramp(hit * 0.7, hit, t) * out
		move("Chest", 0, 0.2 * wind - 0.35 * snap, 0.45 * wind - 0.6 * snap)
		move("Neck", 0, 0, 0.2 * wind - 0.4 * snap)
		add("Spine", 0.1 * wind - 0.12 * snap)
		add("Chest", 0.15 * wind - 0.15 * snap)
		add("Neck", 0.35 * wind - 0.2 * snap)
		add("Head", 0.1 * wind + 0.15 * snap, 0, 0.22 * attackArm * snap)
		add("Jaw", -0.6 * ramp(0, hit * 0.6, t) * (1 - ramp(hit - 0.02, hit + 0.08, t)) + 0.15 * snap)
		for _, n in { "R", "L" } do
			add("Shoulder" .. n, -0.25 * wind + 0.15 * snap)
			add("Elbow" .. n, 0.1 * wind + 0.25 * snap)
			add("Hand" .. n, -0.15 * snap)
		end
	else
		local crouch = ramp(0, hit * 0.8, t) * (1 - ramp(hit * 0.85, hit + 0.08, t))
		local air = ramp(hit, hit + 0.12, t) * (1 - ramp(hit + times.fly - 0.05, hit + times.fly + 0.15, t))
		local f = clamp((t - hit) / times.fly, 0, 1)
		local land = ramp(hit + times.fly, hit + times.fly + 0.12, t) * out
		local sink = crouch + land * 0.7
		add("Chest", -0.1 * sink + 0.2 * air)
		add("Neck", 0.15 * sink)
		add("Jaw", -0.5 * (crouch + air) - 0.1 * land)
		for _, s in { { "R", 1 }, { "L", -1 } } do
			local n, x = s[1], s[2]
			add("Shoulder" .. n, -0.3 * sink + 1.15 * air, 0, x * (0.15 * sink + 0.3 * air))
			add("Elbow" .. n, 0.65 * sink + 0.2 * air)
			add("Hand" .. n, -0.3 * sink + 0.3 * air)
			add("Fingers" .. n, 0.4 * air)
			add("Hip" .. n, 0.4 * sink - 0.75 * air)
			add("Knee" .. n, -0.72 * sink + 0.35 * air)
			add("Hock" .. n, 0.5 * sink - 0.4 * air)
			add("Foot" .. n, -0.18 * sink - 0.3 * air)
		end
		return -0.55 * sink + 3.2 * sin(f * math.pi), 1
	end
	return 0, 1
end

local function update(dt)
	local t = os.clock()
	local state = model:GetAttribute("State")
	table.clear(turn)
	table.clear(shift)

	-- follow the server's position smoothly
	local goal = root.CFrame * CFrame.new(0, -root.Size.Y / 2, 0)
	if (goal.Position - smoothed.Position).Magnitude > 30 then
		smoothed = goal
		lastPos = goal.Position
	end
	smoothed = smoothed:Lerp(goal, 1 - math.exp(-dt * 13))
	local moved = (smoothed.Position - lastPos) * Vector3.new(1, 0, 1)
	local lookNow = smoothed.LookVector
	local turned = abs(lastLook:Cross(lookNow).Y)
	lastPos = smoothed.Position
	lastLook = lookNow
	speed += (moved.Magnitude / math.max(dt, 1e-3) - speed) * (1 - math.exp(-dt * 10))

	local lift, busy = animateAttack(t - attackStart)
	local lunging = attackKind == "Lunge"
	local wantGait = lunging and 0 or clamp(math.max(speed / 7, turned / math.max(dt, 1e-3) * 0.35), 0, 1)
	gait += (wantGait - gait) * (1 - math.exp(-dt * 9))
	phase = (phase + (moved.Magnitude + turned * 2.5) / STRIDE) % 1

	-- diagonal gait: right hand with left foot
	local drop = 0
	if gait > 0.01 and state ~= "Dead" then
		for _, s in { { "L", 0 }, { "R", 0.5 } } do
			local n = s[1]
			local a, up = limb(phase + s[2], 0.4)
			a *= gait
			up *= gait
			if up == 0 then
				drop = math.max(drop, 5.2 * (1 - math.cos(a)))
			end
			add("Hip" .. n, a + 0.15 * up)
			add("Knee" .. n, -0.75 * up)
			add("Hock" .. n, 0.55 * up)
			add("Foot" .. n, -a * 0.8 - 0.3 * up)
			if not (attackKind == "Swipe" and (attackArm > 0) == (n == "R")) then
				local b, lifted = limb(phase + s[2] + 0.5, 0.3)
				b *= gait
				lifted *= gait
				add("Shoulder" .. n, b + 0.1 * lifted)
				add("Elbow" .. n, 0.5 * lifted)
				add("Hand" .. n, -b * 0.5 - 0.7 * lifted)
				add("Fingers" .. n, -0.3 * lifted)
			end
		end
		local w = phase * math.pi * 2
		add("Spine", 0.035 * gait * sin(w * 2), 0.06 * gait * sin(w), 0.04 * gait * math.cos(w))
		add("Chest", -0.03 * gait * sin(w * 2 + 0.6), -0.1 * gait * sin(w))
		add("Neck", 0.03 * gait * sin(w * 2 + 1.4), 0.05 * gait * sin(w))
	end

	-- look at the nearest character
	local targetYaw, targetPitch, near = noise(t * 0.13, 4) * 0.7, noise(t * 0.11, 9) * 0.25, math.huge
	for _, p in Players:GetPlayers() do
		local head = p.Character and p.Character:FindFirstChild("Head")
		if head then
			local q = smoothed:PointToObjectSpace(head.Position) - Vector3.new(0, 7.2, -2.5)
			if q.Magnitude < near and q.Magnitude < LOOK_RANGE then
				near = q.Magnitude
				targetYaw = clamp(math.atan2(-q.X, -q.Z), -1.15, 1.15)
				targetPitch = clamp(math.atan2(q.Y, math.sqrt(q.X ^ 2 + q.Z ^ 2)), -0.6, 0.45)
			end
		end
	end
	local k = 1 - math.exp(-dt * 3.5)
	yaw += (targetYaw - yaw) * k
	pitch += (targetPitch - pitch) * k

	if t > nextSnarl and busy == 0 then
		snarlEnd = t + 1.3
		nextSnarl = t + (state == "Chase" and 3 or 9) + math.random() * 4
	end
	snarl += ((t < snarlEnd and state ~= "Dead" and 1 or 0) - snarl) * (1 - math.exp(-dt * 7))
	flinch *= math.exp(-dt * 5)
	fall += ((state == "Dead" and 1 or 0) - fall) * (1 - math.exp(-dt * (state == "Dead" and 3.5 or 20)))
	local alive = 1 - fall

	local rate = 1.5 + 2.5 * gait
	local b = sin(t * rate) * alive
	local shake = (snarl * 0.025 + flinch * 0.06) * sin(t * 31)
	add("Spine", rad(0.9) * b, 0, rad(1.5) * noise(t * 0.25, 1.7) * alive)
	add("Chest", rad(1.3) * b + snarl * 0.04 + flinch * 0.14, yaw * 0.12 * alive)
	add("Neck", (pitch * 0.4 + rad(1.2) * sin(t * rate - 0.6)) * alive - 0.35 * fall, yaw * 0.4 * alive)
	add("Head", (pitch * 0.6 + snarl * 0.14) * alive, yaw * 0.48 * alive + shake, rad(6) * noise(t * 0.3, 6) * alive + shake)
	add("Jaw", 0.2 + 0.03 * b - snarl * 0.34 - flinch * 0.3 + shake - 0.3 * fall)
	for _, s in { { "R", 1 }, { "L", -1 } } do
		local n, x = s[1], s[2]
		add("Shoulder" .. n, -rad(2.2) * b - flinch * 0.14 + 0.5 * fall, -yaw * 0.12 * alive, x * rad(0.8) * b)
		add("Elbow" .. n, rad(1) * b + 0.5 * fall)
		add("Hand" .. n, rad(3) * noise(t * 0.5, x * 5) * alive - 0.4 * fall)
		add("Fingers" .. n, -abs(noise(t * 0.9, x * 11)) * 0.4 * alive - snarl * 0.2 - 0.5 * fall)
		add("Hip" .. n, 0.5 * fall)
		add("Knee" .. n, -0.6 * fall)
	end
	for i = 1, 4 do
		local sway = (1 + gait * 0.6) * alive
		add("Tail" .. i, sin(t * 0.9 - i * 0.7) * 0.05 * alive, sin(t * (0.75 + 2 * gait) - i * 0.75) * (0.05 + 0.045 * i) * sway)
	end

	-- dying: it topples onto its side
	local ground = smoothed * CFrame.new(0, lift - drop + 1.5 * fall, 0) * CFrame.Angles(0, 0, 1.45 * fall)
	Sculptor.Pose(pieces, ground, turn, shift)
end

RunService.RenderStepped:Connect(update)
model:SetAttribute("Ready", true)
