-- Murkhide's brain: hunts the nearest player, swipes, bites and lunges. The server decides every hit;
-- clients only animate from the attributes set here (see MurkhideClient).
-- During a monster round (see MurkhideVersus) a player steers it instead, through the same moves.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PathfindingService = game:GetService("PathfindingService")

---------------------------------------------------------------- tuning
local MAX_HEALTH = 500
local RESPAWN_TIME = 15
local SIGHT = 75 -- studs at which it notices someone
local LOSE_SIGHT = 110
local LEASH = 220 -- furthest it will stray from home
local RUN_SPEED = 14.5 -- players run at 16
local WALK_SPEED = 7
local TURN_SPEED = 3.4 -- radians a second
local SPAWN_GRACE = 8 -- seconds a fresh character is ignored (the death scare is still on screen)
local STOP_DISTANCE = 6
-- while a player is the monster
local PILOT_SPEED = 18
local PILOT_TURN = 6
local PILOT_LUNGE_COOLDOWN = 5

-- hit: seconds from the start until damage lands; total: until it can move again
local ATTACKS = {
	Swipe = { damage = 25, hit = 0.5, total = 1.15, range = 8.5, facing = 0.3 },
	Bite = { damage = 35, hit = 0.45, total = 1.05, range = 8, facing = 0.65 },
	Lunge = { damage = 30, hit = 0.55, fly = 0.45, total = 1.6, speed = 46, radius = 5.5 },
}
local LUNGE_MIN, LUNGE_MAX, LUNGE_COOLDOWN = 13, 25, 7

---------------------------------------------------------------- body
local model = workspace:WaitForChild("Murkhide")
local root = model:WaitForChild("Root")
root.Anchored = true
root.CanCollide = false -- it moves by script, and would otherwise shove players through walls
local home = root.CFrame
local half = root.Size.Y / 2

local humanoid = Instance.new("Humanoid") -- lets ordinary weapons hurt it
humanoid.RequiresNeck = false
humanoid.BreakJointsOnDeath = false
humanoid.EvaluateStateMachine = false
humanoid.DisplayName = "Murkhide"
humanoid.MaxHealth = MAX_HEALTH
humanoid.Health = MAX_HEALTH
humanoid.Parent = model

local position = home.Position
local look = home.LookVector
local yaw = math.atan2(-look.X, -look.Z)
local target = nil
local attack = nil
local nextAttack, nextLunge, attackId = 0, 0, 0
local spawnedAt = {}

local function setState(s)
	if model:GetAttribute("State") ~= s then
		model:SetAttribute("State", s)
	end
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local function refreshFilter()
	local skip = { model }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	params.FilterDescendantsInstances = skip
end

-- first solid thing along a ray (walks past things players can walk through)
local function solid(from, dir)
	local left = dir
	for _ = 1, 6 do
		local hit = workspace:Raycast(from, left, params)
		if not hit or hit.Instance.CanCollide then
			return hit
		end
		local used = (hit.Position - from).Magnitude + 0.05
		if used >= left.Magnitude then
			return nil
		end
		from += left.Unit * used
		left = left.Unit * (left.Magnitude - used)
	end
	return nil
end

---------------------------------------------------------------- the player steering it
local pilot = nil
local wish, wishAt = Vector3.zero, 0 -- where they want to go, and when they last said so

-- a direction from a client: never trust its length, its height or that it is a direction at all
local function direction(v)
	if typeof(v) ~= "Vector3" then
		return Vector3.zero
	end
	local f = flat(v)
	local m = f.Magnitude
	if not (m >= 0.05 and m <= 1000) then -- written so that NaN fails too
		return Vector3.zero
	end
	return m > 1 and f.Unit or f
end

---------------------------------------------------------------- targets
local function track(player)
	player.CharacterAdded:Connect(function()
		spawnedAt[player] = os.clock()
	end)
	spawnedAt[player] = os.clock()
end
Players.PlayerAdded:Connect(track)
Players.PlayerRemoving:Connect(function(p)
	spawnedAt[p] = nil
end)
for _, p in Players:GetPlayers() do
	track(p)
end

local function prey(player)
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if h and r and h.Health > 0 then
		return h, r, c
	end
	return nil
end

local function huntable(player, range)
	local _, r, c = prey(player)
	if not r or c:FindFirstChildOfClass("ForceField") or os.clock() - (spawnedAt[player] or 0) < SPAWN_GRACE then
		return nil
	end
	if (r.Position - home.Position).Magnitude > LEASH then
		return nil
	end
	local d = (r.Position - position).Magnitude
	return d < range and d or nil
end

local function chooseTarget()
	local best, bestD = nil, math.huge
	for _, p in Players:GetPlayers() do
		local d = huntable(p, p == target and LOSE_SIGHT or SIGHT)
		if d then
			if p == target then
				d *= 0.75 -- stick with the current prey unless another is clearly closer
			end
			if d < bestD then
				best, bestD = p, d
			end
		end
	end
	target = best
end

---------------------------------------------------------------- movement
local waypoints, waypointIndex, pathBusy, nextPath = nil, 1, false, 0

local function requestPath(goal)
	if pathBusy or os.clock() < nextPath then
		return
	end
	pathBusy = true
	nextPath = os.clock() + 0.7
	task.spawn(function()
		local path = PathfindingService:CreatePath({ AgentRadius = 2.5, AgentHeight = 8, AgentCanJump = false })
		local ok = pcall(function()
			path:ComputeAsync(position - Vector3.new(0, half - 1, 0), goal)
		end)
		if ok and path.Status == Enum.PathStatus.Success then
			waypoints = path:GetWaypoints()
			waypointIndex = 2
		else
			waypoints = nil
		end
		pathBusy = false
	end)
end

local function clearTo(goal)
	local to = flat(goal - position)
	if to.Magnitude < 4 then
		return true
	end
	local side = Vector3.new(-to.Unit.Z, 0, to.Unit.X) * 1.8
	local low = position - Vector3.new(0, half - 2.5, 0)
	return not solid(low + side, to) and not solid(low - side, to)
end

local function turnTo(dir, dt, rate)
	local want = math.atan2(-dir.X, -dir.Z)
	local diff = (want - yaw + math.pi) % (2 * math.pi) - math.pi
	yaw += math.clamp(diff, -rate * dt, rate * dt)
	return math.abs(diff)
end

local function facingVector()
	return Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
end

local function step(delta)
	if delta.Magnitude < 1e-4 then
		return
	end
	-- slide along walls
	local probe = delta.Unit * (delta.Magnitude + 2.6)
	local hit = solid(position - Vector3.new(0, half - 2.5, 0), probe)
	if hit then
		local n = flat(hit.Normal)
		if n.Magnitude > 0.5 then
			n = n.Unit
			delta -= n * math.min(0, delta:Dot(n))
		end
	end
	local nextPos = position + delta
	-- stay on the ground; refuse cliffs and tall ledges
	local ground = solid(nextPos + Vector3.new(0, 1, 0), Vector3.new(0, -half - 9, 0))
	if ground then
		local y = ground.Position.Y + half
		if y - position.Y < 3.5 then
			position = Vector3.new(nextPos.X, position.Y + math.clamp(y - position.Y, -0.6, 0.6), nextPos.Z)
		end
	end
end

local function travel(goal, speed, dt, stopAt)
	local aim = goal
	if clearTo(goal) then
		waypoints = nil
	else
		requestPath(goal)
		while waypoints and waypoints[waypointIndex] and flat(waypoints[waypointIndex].Position - position).Magnitude < 3 do
			waypointIndex += 1
		end
		if waypoints and waypoints[waypointIndex] then
			aim = waypoints[waypointIndex].Position
		end
	end
	local to = flat(aim - position)
	if to.Magnitude < 0.05 then
		return
	end
	local off = turnTo(to, dt, TURN_SPEED)
	local left = flat(goal - position).Magnitude - stopAt
	if left > 0 then
		-- slow through sharp turns so it runs in arcs instead of skating sideways
		local pace = speed * math.clamp(1.25 - off * 0.8, 0.1, 1)
		step(facingVector() * math.min(pace * dt, left))
	end
end

---------------------------------------------------------------- attacks
local function startAttack(kind)
	attackId += 1
	attack = { kind = kind, spec = ATTACKS[kind], t = 0, struck = {}, done = false }
	model:SetAttribute("AttackKind", kind)
	model:SetAttribute("AttackId", attackId) -- clients start the animation when this changes
	setState("Attack")
end

local function hurt(player, humanoidHit, damage)
	if not attack.struck[player] then
		attack.struck[player] = true
		humanoidHit:TakeDamage(damage) -- respects ForceFields
	end
end

local function strike(spec)
	local f = facingVector()
	for _, p in Players:GetPlayers() do
		local h, r = prey(p)
		if h then
			local to = r.Position - position
			local d = flat(to).Magnitude
			if d < spec.range and math.abs(to.Y) < half + 3 and (d < 3 or flat(to).Unit:Dot(f) > spec.facing) and not solid(position, to) then
				hurt(p, h, spec.damage)
			end
		end
	end
end

local function runAttack(dt)
	local a, spec = attack, attack.spec
	a.t += dt
	local _, r = nil, nil
	if target then
		_, r = prey(target)
	end
	if a.t < spec.hit * 0.75 and a.aim then
		turnTo(a.aim, dt, PILOT_TURN)
	elseif a.t < spec.hit * 0.75 and r then
		turnTo(flat(r.Position - position), dt, TURN_SPEED * 0.8) -- then it commits, so you can sidestep
	end
	if a.kind == "Lunge" then
		if a.t >= spec.hit and a.t < spec.hit + spec.fly then
			step(facingVector() * spec.speed * dt)
			for _, p in Players:GetPlayers() do
				local h, pr = prey(p)
				if h and (pr.Position - position - facingVector() * 2).Magnitude < spec.radius + 1 then
					hurt(p, h, spec.damage)
				end
			end
			if next(a.struck) then
				a.t = spec.hit + spec.fly -- land on the victim
			end
		end
	elseif a.t >= spec.hit and not a.done then
		a.done = true
		strike(spec)
	end
	if a.t >= spec.total then
		attack = nil
		nextAttack = os.clock() + 0.25 + math.random() * 0.35
	end
end

---------------------------------------------------------------- life and death
local dead = false
humanoid.HealthChanged:Connect(function(h)
	if h > 0 or dead then
		return
	end
	dead = true
	attack = nil
	target = nil
	setState("Dead")
	task.wait(RESPAWN_TIME)
	position = home.Position
	yaw = math.atan2(-look.X, -look.Z)
	humanoid.Health = MAX_HEALTH
	root.CFrame = home
	setState("Idle")
	dead = false
end)

---------------------------------------------------------------- handing over to a player and back
model:GetAttributeChangedSignal("Controller"):Connect(function()
	local id = model:GetAttribute("Controller")
	pilot = nil
	for _, p in Players:GetPlayers() do
		if p.UserId == id then
			pilot = p
		end
	end
	attack, target, waypoints = nil, nil, nil
	wish = Vector3.zero
	nextAttack, nextLunge = 0, 0
	model:SetAttribute("LungeReady", nil)
	if pilot then
		position = home.Position
		yaw = math.atan2(-look.X, -look.Z)
	end
end)

local function awake()
	return workspace:GetServerTimeNow() >= (model:GetAttribute("HideUntil") or 0)
end

ReplicatedStorage:WaitForChild("MurkhideControl").OnServerEvent:Connect(function(player, what, v)
	if player ~= pilot or dead then
		return
	end
	if what == "Move" then
		wish, wishAt = direction(v), os.clock()
		return
	end
	local now = os.clock()
	if attack or not awake() or now < nextAttack or (what ~= "Swipe" and what ~= "Bite" and what ~= "Lunge") then
		return
	end
	if what == "Lunge" then
		if now < nextLunge then
			return
		end
		nextLunge = now + PILOT_LUNGE_COOLDOWN
		model:SetAttribute("LungeReady", workspace:GetServerTimeNow() + PILOT_LUNGE_COOLDOWN)
	end
	startAttack(what)
	local aim = direction(v)
	attack.aim = aim.Magnitude > 0 and aim or facingVector()
end)

local function steer(dt)
	local go = awake() and os.clock() - wishAt < 0.5 and wish or Vector3.zero -- stop if they go quiet
	if go.Magnitude < 0.05 then
		setState("Idle")
		return
	end
	setState("Chase")
	local off = turnTo(go, dt, PILOT_TURN)
	step(facingVector() * PILOT_SPEED * go.Magnitude * math.clamp(1.25 - off * 0.6, 0.15, 1) * dt)
end

---------------------------------------------------------------- think
setState("Idle")
local sinceLook = 0
RunService.Heartbeat:Connect(function(dt)
	if dead then
		return
	end
	dt = math.min(dt, 0.1)
	sinceLook += dt
	if sinceLook > 0.25 then
		sinceLook = 0
		refreshFilter()
		if not pilot then
			chooseTarget()
		end
	end

	if attack then
		runAttack(dt)
	elseif pilot then
		steer(dt)
	else
		local _, r = nil, nil
		if target then
			_, r = prey(target)
		end
		if r then
			local to = flat(r.Position - position)
			local d = to.Magnitude
			local now = os.clock()
			local facing = d < 0.1 or to.Unit:Dot(facingVector()) > 0.85
			local level = math.abs(r.Position.Y - position.Y) < half + 3
			if d < 7.5 and facing and level and now > nextAttack then
				startAttack(math.random() < 0.6 and "Swipe" or "Bite")
			elseif d > LUNGE_MIN and d < LUNGE_MAX and facing and level and now > nextLunge and clearTo(r.Position) then
				nextLunge = now + LUNGE_COOLDOWN + math.random() * 3
				startAttack("Lunge")
			else
				setState("Chase")
				travel(r.Position, RUN_SPEED, dt, STOP_DISTANCE)
			end
		elseif flat(home.Position - position).Magnitude > 2 then
			setState("Return")
			travel(home.Position, WALK_SPEED, dt, 0)
			humanoid.Health = math.min(MAX_HEALTH, humanoid.Health + 20 * dt)
		else
			setState("Idle")
			turnTo(look, dt, 1)
		end
	end
	root.CFrame = CFrame.new(position) * CFrame.Angles(0, yaw, 0)
end)
