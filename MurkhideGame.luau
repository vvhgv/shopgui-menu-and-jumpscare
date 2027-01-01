-- Keeps players safe while they are on the title screen, and tells a player's client when Murkhide
-- killed them so it can play the jumpscare. (MurkhideAI ignores anyone with a ForceField.)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HEAD_START = 4 -- seconds of safety after pressing Play

local playEvent = ReplicatedStorage:WaitForChild("MurkhidePlay")
local scareEvent = ReplicatedStorage:WaitForChild("MurkhideScare")
local monster = workspace:WaitForChild("Murkhide")
local monsterRoot = monster:WaitForChild("Root")

local function onCharacter(player, character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not root or not humanoid then
		return
	end
	if not player:GetAttribute("Playing") then
		local shield = Instance.new("ForceField")
		shield.Name = "MenuShield"
		shield.Visible = false
		shield.Parent = character
		root.Anchored = true
	end
	humanoid.Died:Connect(function()
		local near = (root.Position - monsterRoot.Position).Magnitude < 16
		if near and monster:GetAttribute("State") == "Attack" then
			scareEvent:FireClient(player)
		end
	end)
end

local function onPlayer(player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		onCharacter(player, player.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayer, p)
end

playEvent.OnServerEvent:Connect(function(player)
	if player:GetAttribute("Playing") then
		return
	end
	player:SetAttribute("Playing", true)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		root.Anchored = false
	end
	task.wait(HEAD_START)
	local shield = character and character:FindFirstChild("MenuShield")
	if shield then
		shield:Destroy()
	end
end)
