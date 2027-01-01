-- Monster rounds: every so often one player becomes Murkhide and hunts everyone else.
-- This script runs the rounds. MurkhideAI moves the monster for whoever is named in its Controller
-- attribute; MurkhideVersusGui is the screen and the controls.
-- Attributes on the monster: Controller (UserId, nil when it hunts by itself), HideUntil, RoundEnds and
-- NextRound (server times), PreyLeft, Ping (goes up each time the sonar fires), Result (text).
-- Attributes on each player: View ("Monster" or "Caught", nil when playing normally).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

---------------------------------------------------------------- tuning
local MIN_PLAYERS = RunService:IsStudio() and 1 or 2 -- alone in Studio you can still try being the monster
local BREAK_TIME = 60 -- seconds between rounds, while it hunts by itself
local HIDE_TIME = 8 -- the monster is blind and frozen while the others run
local ROUND_TIME = 120
local PING_FIRST, PING_EVERY = 20, 25 -- sonar: everyone sees everyone for a moment
local CATCH_REWARD = 150 -- bones to the monster, for each player caught
local SURVIVE_REWARD = 200 -- bones to each player still alive at the end
local SAFE_TIME = 5 -- seconds of safety when you come back after a round

local monster = workspace:WaitForChild("Murkhide")
local humanoid = monster:WaitForChild("Humanoid")
local STASH = CFrame.new(0, 900, -6000) -- where the bodies of the monster and the caught wait

local round = nil -- { pilot, prey = { [player] = true }, result }
local turns = {} -- how many times each player has been the monster

local function now()
	return workspace:GetServerTimeNow()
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
local function reward(player, amount)
	if player.Parent and player:GetAttribute("Loaded") then
		player:SetAttribute("Bones", (player:GetAttribute("Bones") or 0) + amount)
	end
end

---------------------------------------------------------------- putting bodies away and bringing them back
local function stash(player)
	local c, h, r = body(player)
	if not c then
		return
	end
	h:UnequipTools()
	if not c:FindFirstChild("RoundShield") then
		local shield = Instance.new("ForceField")
		shield.Name = "RoundShield"
		shield.Visible = false
		shield.Parent = c
	end
	r.Anchored = true
	c:PivotTo(STASH * CFrame.new(math.random(-40, 40), 0, math.random(-40, 40)))
end

local function release(player)
	player:SetAttribute("View", nil)
	local c, _, r = body(player)
	local shield = c and c:FindFirstChild("RoundShield")
	if not shield then
		return
	end
	local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
	local at = spawn and spawn.Position or Vector3.zero
	c:PivotTo(CFrame.new(at + Vector3.new(math.random(-4, 4), 4, math.random(-4, 4))))
	r.Anchored = false
	task.delay(SAFE_TIME, function()
		-- a new round may have begun and want the shield kept
		if not player:GetAttribute("View") then
			shield:Destroy()
		end
	end)
end

---------------------------------------------------------------- rounds
local function playing()
	local list = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Playing") and body(p) then
			table.insert(list, p)
		end
	end
	return list
end

local function countPrey()
	local n = 0
	for _ in round.prey do
		n += 1
	end
	monster:SetAttribute("PreyLeft", n)
	return n
end

local function caught(player)
	if not round or not round.prey[player] then
		return
	end
	round.prey[player] = nil
	player:SetAttribute("View", "Caught")
	reward(round.pilot, CATCH_REWARD)
	if countPrey() == 0 then
		round.result = "EVERYONE WAS CAUGHT"
	end
end

-- whoever has had the fewest turns goes next
local function choosePilot(list)
	local least, pool = math.huge, {}
	for _, p in list do
		local n = turns[p] or 0
		if n < least then
			least, pool = n, {}
		end
		if n == least then
			table.insert(pool, p)
		end
	end
	return pool[math.random(#pool)]
end

local function playRound(list)
	local pilot = choosePilot(list)
	turns[pilot] = (turns[pilot] or 0) + 1
	round = { pilot = pilot, prey = {}, result = nil }
	for _, p in list do
		if p ~= pilot then
			round.prey[p] = true
		end
	end
	countPrey()
	local hideUntil = now() + HIDE_TIME
	local ends = hideUntil + ROUND_TIME
	local nextPing = hideUntil + PING_FIRST
	monster:SetAttribute("NextRound", nil)
	monster:SetAttribute("Result", nil)
	monster:SetAttribute("HideUntil", hideUntil)
	monster:SetAttribute("RoundEnds", ends)
	pilot:SetAttribute("View", "Monster")
	stash(pilot)
	humanoid.Health = humanoid.MaxHealth
	monster:SetAttribute("Controller", pilot.UserId) -- MurkhideAI hands over and goes home

	while not round.result do
		task.wait(0.1)
		if round.result then
			break
		elseif humanoid.Health <= 0 then
			round.result = "MURKHIDE WAS KILLED"
		elseif not pilot.Parent or not body(pilot) then
			round.result = "THE MONSTER GAVE UP"
		elseif now() >= ends then
			round.result = "TIME IS UP"
		elseif now() >= nextPing then
			nextPing += PING_EVERY
			monster:SetAttribute("Ping", (monster:GetAttribute("Ping") or 0) + 1)
		end
	end

	local done = round
	round = nil
	for p in done.prey do
		reward(p, SURVIVE_REWARD)
	end
	monster:SetAttribute("Controller", nil)
	monster:SetAttribute("HideUntil", nil)
	monster:SetAttribute("RoundEnds", nil)
	monster:SetAttribute("Result", done.result)
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("View") then
			release(p)
		end
	end
end

---------------------------------------------------------------- players
local function onPlayer(player)
	local function onCharacter(character)
		local h = character:WaitForChild("Humanoid", 10)
		if not h or not character:WaitForChild("HumanoidRootPart", 10) then
			return
		end
		h.Died:Connect(function()
			caught(player)
		end)
		if player:GetAttribute("View") == "Caught" then
			task.wait(0.2) -- after Roblox has put the new body on its spawn
			if player.Character == character and player:GetAttribute("View") == "Caught" then
				stash(player)
			end
		end
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayer, p)
end
Players.PlayerRemoving:Connect(function(p)
	turns[p] = nil
	if round and round.prey[p] then
		round.prey[p] = nil
		if countPrey() == 0 then
			round.result = "NOBODY IS LEFT"
		end
	end
end)

---------------------------------------------------------------- the clock
local nextRound = nil
while true do
	task.wait(0.25)
	local list = playing()
	if #list < MIN_PLAYERS then
		if nextRound then
			nextRound = nil
			monster:SetAttribute("NextRound", nil)
		end
	elseif not nextRound then
		nextRound = now() + BREAK_TIME
		monster:SetAttribute("NextRound", nextRound)
	elseif now() >= nextRound and humanoid.Health > 0 then
		playRound(list)
		nextRound = nil
	end
end
