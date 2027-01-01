-- Money, purchases, saving, and what every shop item does. All of it is decided here; the shop screen
-- only asks. Attributes on each player: Bones (money), Has_<item> (how many they own), and Loaded
-- (true once their save has been read, or reading it has failed).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local Debris = game:GetService("Debris")

---------------------------------------------------------------- tuning
local START_BONES = 100
local BONES_PER_SECOND = 1
local BONES_WHILE_HUNTED = 3 -- a second, while it is after someone within 60 studs of you
local KILL_REWARD = 400 -- for everyone who hurt it
local BASE_SPEED, BOOTS_SPEED, ADRENALINE_SPEED = 16, 3, 9
local BASE_HEALTH, VEST_HEALTH = 100, 150
local EFFECT_TIME = 8 -- adrenaline and ghost jar
local MAX_STACK = 9
local AUTOSAVE = 90 -- seconds
local SAVE_NAME = "MurkhideSave_v1" -- changing this starts everyone from nothing

local Items = require(ReplicatedStorage:WaitForChild("MurkhideItems"))
local buy = ReplicatedStorage:WaitForChild("MurkhideBuy")
local monster = workspace:WaitForChild("Murkhide")
local monsterRoot = monster:WaitForChild("Root")
local monsterHumanoid = monster:WaitForChild("Humanoid")

local hurtBy = {} -- players who damaged it this life
local boostUntil = {}
local ready = {} -- [player][item] = time it can be used again

local function has(player, id)
	return player:GetAttribute("Has_" .. id) or 0
end
local function give(player, amount)
	player:SetAttribute("Bones", (player:GetAttribute("Bones") or 0) + amount)
end
local function body(player)
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if h and r and h.Health > 0 then
		return c, h, r
	end
	return nil
end
local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end
local function sound(file, speed, volume, parent)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/" .. file
	s.PlaybackSpeed = speed
	s.Volume = volume
	s.RollOffMaxDistance = 150
	s.Parent = parent
	s:Play()
	Debris:AddItem(s, 6)
end
local function wound(player, damage)
	if monsterHumanoid.Health > 0 then
		hurtBy[player] = true
		monsterHumanoid:TakeDamage(damage)
		return true
	end
	return false
end

local function applyPerks(player)
	local _, h = body(player)
	if not h then
		return
	end
	local speed = BASE_SPEED
	if has(player, "Boots") > 0 then
		speed += BOOTS_SPEED
	end
	if (boostUntil[player] or 0) > os.clock() then
		speed += ADRENALINE_SPEED
	end
	h.WalkSpeed = speed
	local maxHealth = has(player, "Vest") > 0 and VEST_HEALTH or BASE_HEALTH
	if h.MaxHealth < maxHealth then
		local gain = maxHealth - h.MaxHealth
		h.MaxHealth = maxHealth
		h.Health += gain
	end
end

---------------------------------------------------------------- what items do
-- each returns true if it was really used (so a wasted press costs nothing)
local USE = {}
local COOLDOWN = { Bandage = 1, Adrenaline = 1, Trap = 1, Ghost = 1, Machete = 0.6, Rifle = 2.2 }

function USE.Bandage(player)
	local _, h, r = body(player)
	if h.Health >= h.MaxHealth then
		return false
	end
	h.Health = math.min(h.MaxHealth, h.Health + 50)
	sound("volume_slider.ogg", 0.8, 1, r)
	return true
end

function USE.Adrenaline(player)
	local _, _, r = body(player)
	if (boostUntil[player] or 0) > os.clock() then
		return false
	end
	boostUntil[player] = os.clock() + EFFECT_TIME
	applyPerks(player)
	sound("swoosh.wav", 0.7, 1, r)
	task.delay(EFFECT_TIME + 0.05, applyPerks, player)
	return true
end

function USE.Ghost(player)
	local c, _, r = body(player)
	if c:FindFirstChildOfClass("ForceField") then
		return false
	end
	local shield = Instance.new("ForceField") -- MurkhideAI ignores anyone who has one
	shield.Name = "GhostJar"
	shield.Visible = false
	shield.Parent = c
	local before = {}
	for _, p in c:GetDescendants() do
		if p:IsA("BasePart") or p:IsA("Decal") then
			before[p] = p.Transparency
			p.Transparency = math.max(p.Transparency, 0.75)
		end
	end
	sound("electronicpingshort.wav", 0.4, 1, r)
	task.delay(EFFECT_TIME, function()
		shield:Destroy()
		for p, value in before do
			p.Transparency = value
		end
	end)
	return true
end

function USE.Trap(player)
	local c, _, r = body(player)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { c, monster }
	local hit = workspace:Raycast(r.Position + r.CFrame.LookVector * 3, Vector3.new(0, -12, 0), params)
	if not hit then
		return false
	end
	local trap = Instance.new("Model")
	trap.Name = "BearTrap"
	local handle = Items.Build("Trap", trap)
	trap.PrimaryPart = handle
	trap:PivotTo(CFrame.new(hit.Position + Vector3.new(0, 0.1, 0)))
	for _, p in trap:GetChildren() do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	trap.Parent = workspace
	sound("switch.wav", 0.6, 1, handle)
	task.spawn(function()
		local placed = os.clock()
		while os.clock() - placed < 120 do
			local near = flat(monsterRoot.Position - handle.Position).Magnitude < 3.5
			if near and wound(player, 75) then
				sound("snap.wav", 0.7, 2, handle)
				sound("collide.wav", 1.3, 1.5, handle)
				for _, p in trap:GetChildren() do -- jaws shut
					if p.Name == "Detail" and p.Size.Y > 0.5 and p.Size.X < 0.11 then
						p.CFrame = CFrame.new(handle.Position:Lerp(p.Position, 0.35) + Vector3.new(0, 0.3, 0)) * p.CFrame.Rotation
					end
				end
				task.wait(1.5)
				break
			end
			task.wait(0.05)
		end
		trap:Destroy()
	end)
	return true
end

-- is it roughly where the player is facing?
local function facing(r, limit)
	local to = flat(monsterRoot.Position - r.Position)
	return to.Magnitude < 3 or to.Unit:Dot(flat(r.CFrame.LookVector).Unit) > limit
end

function USE.Machete(player, tool)
	local _, _, r = body(player)
	local swing = Instance.new("StringValue") -- the standard Animate script plays its slash for this
	swing.Name = "toolanim"
	swing.Value = "Slash"
	swing.Parent = tool
	sound("swordslash.wav", 0.9, 0.8, r)
	task.delay(0.15, function()
		if body(player) and (monsterRoot.Position - r.Position).Magnitude < 11 and facing(r, 0.2) and wound(player, 35) then
			sound("splat.wav", 0.8, 1.5, r)
		end
	end)
	return true
end

function USE.Rifle(player, tool)
	local c, _, r = body(player)
	local handle = tool:FindFirstChild("Handle")
	local from = r.Position + Vector3.new(0, 1, 0)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { c, monster }
	-- aims for you, as long as you face it and nothing is in the way
	local to = monsterRoot.Position + Vector3.new(0, 1.5, 0) - from
	local aimed = to.Magnitude < 140 and facing(r, 0.6) and not workspace:Raycast(from, to, params)
	local finish = aimed and from + to or from + r.CFrame.LookVector * 120
	if aimed then
		wound(player, 60)
	else
		local hit = workspace:Raycast(from, finish - from, params)
		finish = hit and hit.Position or finish
	end
	local start = handle and (handle.CFrame * CFrame.new(0, 0.44, -3)).Position or from
	local tracer = Instance.new("Part")
	tracer.Name = "Tracer"
	tracer.Anchored = true
	tracer.CanCollide = false
	tracer.CanQuery = false
	tracer.CanTouch = false
	tracer.Material = Enum.Material.Neon
	tracer.Color = Color3.fromRGB(255, 200, 110)
	tracer.Size = Vector3.new(0.08, 0.08, (finish - start).Magnitude)
	tracer.CFrame = CFrame.lookAt((start + finish) / 2, finish)
	local flash = Instance.new("PointLight")
	flash.Color = Color3.fromRGB(255, 190, 100)
	flash.Brightness = 6
	flash.Range = 22
	flash.Parent = handle or r
	tracer.Parent = workspace
	Debris:AddItem(tracer, 0.07)
	Debris:AddItem(flash, 0.07)
	sound("impact_explosion_03.mp3", 1.9, 1.2, r)
	sound("snap.wav", 0.6, 1.5, r)
	task.delay(1.3, function()
		if handle and handle.Parent then
			sound("switch.wav", 0.6, 1, handle)
		end
	end)
	return true
end

---------------------------------------------------------------- tools in the backpack
local function findTool(player, id)
	for _, place in { player.Character, player:FindFirstChildOfClass("Backpack") } do
		for _, t in place:GetChildren() do
			if t:IsA("Tool") and t:GetAttribute("Item") == id then
				return t
			end
		end
	end
	return nil
end

local refresh
local function activate(player, item, tool)
	local id = item.id
	local now = os.clock()
	local mine = ready[player]
	if not mine or not body(player) or player:GetAttribute("View") or tool.Parent ~= player.Character or has(player, id) < 1 or now < (mine[id] or 0) then
		return
	end
	if USE[id](player, tool) then
		mine[id] = now + COOLDOWN[id]
		if item.kind == "use" then
			player:SetAttribute("Has_" .. id, has(player, id) - 1)
			refresh(player)
		end
	end
end

function refresh(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack or not player.Character then
		return
	end
	for _, item in Items.List do
		if item.kind ~= "perk" then
			local count = has(player, item.id)
			local tool = findTool(player, item.id)
			if count < 1 then
				if tool then
					tool:Destroy()
				end
			else
				if not tool then
					tool = Instance.new("Tool")
					tool:SetAttribute("Item", item.id)
					tool.CanBeDropped = false
					tool.ToolTip = item.text
					Items.Build(item.id, tool)
					tool.Activated:Connect(function()
						activate(player, item, tool)
					end)
					tool.Parent = backpack
				end
				tool.Name = count > 1 and item.name .. " x" .. count or item.name
			end
		end
	end
	applyPerks(player)
end

---------------------------------------------------------------- saving
-- Works once the game is published. Anywhere else the game still runs, it just forgets.
local opened, store = pcall(function()
	return DataStoreService:GetDataStore(SAVE_NAME)
end)
if not opened then
	warn("Murkhide: saving is off until the game is published (" .. tostring(store) .. ")")
	store = nil
end
local canSave = {} -- only players whose save was read: never write over one we couldn't see

local function load(player)
	if not store then
		return
	end
	for try = 1, 3 do
		local ok, data = pcall(store.GetAsync, store, tostring(player.UserId))
		if ok then
			if type(data) == "table" then
				if type(data.bones) == "number" then
					player:SetAttribute("Bones", math.max(0, math.floor(data.bones)))
				end
				local owned = type(data.items) == "table" and data.items or {}
				for _, item in Items.List do
					local count = owned[item.id]
					if type(count) == "number" and count > 0 then
						player:SetAttribute("Has_" .. item.id, math.min(math.floor(count), item.kind == "use" and MAX_STACK or 1))
					end
				end
			end
			canSave[player] = true
			return
		end
		if try == 3 then
			warn("Murkhide: couldn't read " .. player.Name .. "'s save, so this visit won't be saved: " .. tostring(data))
		else
			task.wait(try)
		end
	end
end

local function save(player)
	if not canSave[player] then
		return
	end
	local data = { bones = player:GetAttribute("Bones") or 0, items = {} }
	for _, item in Items.List do
		local count = has(player, item.id)
		if count > 0 then
			data.items[item.id] = count
		end
	end
	for try = 1, 3 do
		local ok, problem = pcall(store.SetAsync, store, tostring(player.UserId), data)
		if ok then
			return
		end
		if try == 3 then
			warn("Murkhide: couldn't save " .. player.Name .. ": " .. tostring(problem))
		else
			task.wait(try)
		end
	end
end

---------------------------------------------------------------- buying
buy.OnServerInvoke = function(player, id)
	local item = type(id) == "string" and Items.ById[id]
	if not item or not player:GetAttribute("Playing") then
		return false, "Not available."
	elseif not player:GetAttribute("Loaded") then
		return false, "Still loading your save. Try again in a moment."
	end
	local owned = has(player, id)
	if item.kind ~= "use" and owned > 0 then
		return false, "You already own this."
	elseif owned >= MAX_STACK then
		return false, "You can't carry any more."
	end
	local bones = player:GetAttribute("Bones") or 0
	if bones < item.price then
		return false, "You need " .. (item.price - bones) .. " more bones."
	end
	player:SetAttribute("Bones", bones - item.price)
	player:SetAttribute("Has_" .. id, owned + 1)
	refresh(player)
	return true, item.name .. " is yours."
end

---------------------------------------------------------------- players and income
local function onPlayer(player)
	ready[player] = {}
	player:SetAttribute("Bones", START_BONES)
	local function spawned(character)
		if character:WaitForChild("Humanoid", 10) then
			boostUntil[player] = nil
			player:WaitForChild("Backpack", 10)
			refresh(player)
		end
	end
	player.CharacterAdded:Connect(spawned)
	load(player)
	player:SetAttribute("Loaded", true)
	if player.Character then
		spawned(player.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayer, p)
end
Players.PlayerRemoving:Connect(function(p)
	save(p)
	ready[p], boostUntil[p], hurtBy[p], canSave[p] = nil, nil, nil, nil
end)
game:BindToClose(function() -- the server is shutting down: save everyone at once
	local waiting = 0
	for _, p in Players:GetPlayers() do
		waiting += 1
		task.spawn(function()
			save(p)
			waiting -= 1
		end)
	end
	local started = os.clock()
	while waiting > 0 and os.clock() - started < 25 do
		task.wait()
	end
end)
task.spawn(function()
	while task.wait(AUTOSAVE) do
		for _, p in Players:GetPlayers() do
			task.spawn(save, p)
		end
	end
end)

-- a monster round starts it at full health, so earlier wounds no longer count
monster:GetAttributeChangedSignal("Controller"):Connect(function()
	if monster:GetAttribute("Controller") ~= nil then
		table.clear(hurtBy)
	end
end)

local slain = false
monsterHumanoid.HealthChanged:Connect(function(h)
	if h <= 0 and not slain then
		slain = true
		for p in hurtBy do
			if p.Parent then
				give(p, KILL_REWARD)
			end
		end
		table.clear(hurtBy)
	elseif h > 0 then
		slain = false
	end
end)

while task.wait(1) do
	local state = monster:GetAttribute("State")
	local hunting = state == "Chase" or state == "Attack"
	for _, p in Players:GetPlayers() do
		local _, _, r = body(p)
		if r and p:GetAttribute("Playing") and p:GetAttribute("Loaded") then
			local hunted = hunting and (r.Position - monsterRoot.Position).Magnitude < 60
			give(p, hunted and BONES_WHILE_HUNTED or BONES_PER_SECOND)
		end
	end
end
