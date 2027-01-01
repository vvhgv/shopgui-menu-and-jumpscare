-- Monster rounds on this screen: the round clock, the sonar, and the controls for whoever is the monster.
-- The camera and the light for it are in MurkhideHorror; the rounds are in ServerScriptService.MurkhideVersus.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local control = ReplicatedStorage:WaitForChild("MurkhideControl")
local monster = workspace:WaitForChild("Murkhide")
local monsterRoot = monster:WaitForChild("Root")

local GOTHIC, PLAIN = Enum.Font.GrenzeGotisch, Enum.Font.SpecialElite
local BONE, RED, INK = Color3.fromRGB(232, 222, 200), Color3.fromRGB(215, 28, 20), Color3.fromRGB(18, 12, 12)
local CYAN = Color3.fromRGB(60, 220, 255)
local PING_SHOWS = 3 -- seconds the sonar keeps people lit
local SEND_EVERY = 0.05

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function text(props, parent)
	props.BackgroundTransparency = 1
	props.Font = props.Font or PLAIN
	props.TextColor3 = props.TextColor3 or BONE
	props.AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0)
	local label = make("TextLabel", props, parent)
	make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Transparency = 0.3 }, label)
	return label
end
local function tween(o, time, goal)
	TweenService:Create(o, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end
local function play(file, speed, volume)
	local s = make("Sound", { SoundId = "rbxasset://sounds/" .. file, PlaybackSpeed = speed, Volume = volume }, SoundService)
	s:Play()
	Debris:AddItem(s, 6)
end
local function clock(s)
	s = math.max(0, math.ceil(s))
	return string.format("%d:%02d", s // 60, s % 60)
end
local function now()
	return workspace:GetServerTimeNow()
end

---------------------------------------------------------------- interface
local gui = make("ScreenGui", { Name = "MurkhideVersus", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false }, player:WaitForChild("PlayerGui"))
local blind = make("Frame", { Name = "Blind", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Visible = false }, gui)
local count = text({ Text = "", Font = GOTHIC, TextSize = 90, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 100), TextColor3 = RED, ZIndex = 2 }, blind)
text({ Text = "They are running. You wake up in", TextSize = 20, TextWrapped = true, Position = UDim2.new(0.5, 0, 0.5, -40), Size = UDim2.new(0.9, 0, 0, 30), ZIndex = 2 }, blind)
local status = text({ Name = "Status", Text = "", TextSize = 20, Position = UDim2.new(0.5, 0, 0, 98), Size = UDim2.new(0.9, 0, 0, 24), ZIndex = 3 }, gui)
local banner = text({ Name = "Banner", Text = "", Font = GOTHIC, TextScaled = true, TextColor3 = RED, TextTransparency = 1, Position = UDim2.fromScale(0.5, 0.2), Size = UDim2.new(0.9, 0, 0, 64), ZIndex = 4 }, gui)
local detail = text({ Name = "Detail", Text = "", TextSize = 18, TextWrapped = true, TextTransparency = 1, Position = UDim2.new(0.5, 0, 0.2, 68), Size = UDim2.new(0.88, 0, 0, 44), ZIndex = 4 }, gui)
local shown = 0
local function announce(big, small, hold)
	shown += 1
	local mine = shown
	banner.Text, detail.Text = big, small
	banner.TextTransparency, detail.TextTransparency = 0, 0
	task.delay(hold, function()
		if mine == shown then
			tween(banner, 0.6, { TextTransparency = 1 })
			tween(detail, 0.6, { TextTransparency = 1 })
		end
	end)
end

---------------------------------------------------------------- being the monster
local function controlling()
	return monster:GetAttribute("Controller") == player.UserId
end
local function flatLook()
	local l = camera.CFrame.LookVector
	local f = Vector3.new(l.X, 0, l.Z)
	return f.Magnitude > 0.01 and f.Unit or Vector3.new(0, 0, -1)
end
local function attack(kind)
	if gui.Enabled and controlling() and now() >= (monster:GetAttribute("HideUntil") or 0) then
		control:FireServer(kind, flatLook()) -- it strikes where you are looking
	end
end

local pad = make("Frame", { Name = "Attacks", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.42, 0), Size = UDim2.fromOffset(84, 252), BackgroundTransparency = 1, Visible = false, ZIndex = 3 }, gui)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, pad)
local buttons = {}
for i, a in { { "Swipe", "click" }, { "Bite", "E" }, { "Lunge", "Q" } } do
	local b = make("TextButton", { Name = a[1], LayoutOrder = i, Text = a[1], Font = GOTHIC, TextSize = 28, TextColor3 = BONE, BackgroundColor3 = INK, BackgroundTransparency = 0.15, Size = UDim2.fromOffset(84, 76) }, pad)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, b)
	make("UIStroke", { Color = RED, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	if UserInputService.KeyboardEnabled then
		text({ Text = a[2], TextSize = 13, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, 0, 0, 14) }, b)
	end
	b.Activated:Connect(function()
		attack(a[1])
	end)
	buttons[a[1]] = b
end
UserInputService.InputBegan:Connect(function(input, used)
	if used then
		return
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		attack("Swipe")
	elseif input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX then
		attack("Bite")
	elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonL2 then
		attack("Lunge")
	end
end)

---------------------------------------------------------------- sonar
local function glow(target)
	local h = make("Highlight", { FillColor = CYAN, OutlineColor = CYAN, FillTransparency = 0.45, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Adornee = target }, workspace)
	tween(h, PING_SHOWS, { FillTransparency = 1, OutlineTransparency = 1 })
	Debris:AddItem(h, PING_SHOWS)
end
monster:GetAttributeChangedSignal("Ping"):Connect(function()
	if not gui.Enabled then
		return
	end
	play("electronicpingshort.wav", 0.5, 1.5)
	local wave = make("Part", { Name = "Sonar", Shape = Enum.PartType.Ball, Size = Vector3.one * 4, CFrame = monsterRoot.CFrame, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.ForceField, Color = CYAN }, workspace)
	tween(wave, 1.6, { Size = Vector3.one * 320, Transparency = 1 })
	Debris:AddItem(wave, 1.7)
	if not controlling() then
		glow(monster)
	end
	for _, p in Players:GetPlayers() do
		if p ~= player and p.Character and p:GetAttribute("Playing") and not p:GetAttribute("View") then
			glow(p.Character)
		end
	end
end)

---------------------------------------------------------------- round news
local function news()
	if monster:GetAttribute("Controller") == nil then
		return
	elseif controlling() then
		announce("YOU ARE MURKHIDE", "Catch them all before the time runs out.", 3)
	elseif player:GetAttribute("Playing") then
		announce("MONSTER ROUND", "One of you is Murkhide now. Run and hide.", 3.5)
	end
	play("swordlunge.wav", 0.28, 1.4)
end
monster:GetAttributeChangedSignal("Controller"):Connect(news)
monster:GetAttributeChangedSignal("Result"):Connect(function()
	local result = monster:GetAttribute("Result")
	if result then
		announce(result, "It hunts by itself again.", 3.5)
	end
end)

---------------------------------------------------------------- every frame
local sent = 0
RunService.RenderStepped:Connect(function(dt)
	-- hidden on the title screen and during jumpscares, when the camera is scripted
	gui.Enabled = player:GetAttribute("Playing") == true and camera.CameraType ~= Enum.CameraType.Scriptable
	local t = now()
	local mine = controlling()
	local hideUntil, ends, nextRound = monster:GetAttribute("HideUntil"), monster:GetAttribute("RoundEnds"), monster:GetAttribute("NextRound")
	local hiding = hideUntil ~= nil and t < hideUntil

	blind.Visible = mine and hiding
	pad.Visible = mine and not hiding
	if hiding then
		count.Text = tostring(math.ceil(hideUntil - t))
	end

	if ends then
		local left = monster:GetAttribute("PreyLeft") or 0
		if mine then
			status.Text = left .. " left to catch   " .. clock(ends - t)
		elseif player:GetAttribute("View") == "Caught" then
			status.Text = "Caught. Watching Murkhide   " .. clock(ends - t)
		elseif hiding then
			status.Text = "It wakes up in " .. math.ceil(hideUntil - t)
		else
			status.Text = "Survive   " .. clock(ends - t)
		end
	elseif nextRound then
		status.Text = "Monster round in " .. clock(nextRound - t)
	else
		status.Text = ""
	end

	if mine then
		local wait = (monster:GetAttribute("LungeReady") or 0) - t
		buttons.Lunge.Text = wait > 0 and tostring(math.ceil(wait)) or "Lunge"
		buttons.Lunge.BackgroundTransparency = wait > 0 and 0.6 or 0.15
		sent += dt
		if sent >= SEND_EVERY then
			sent = 0
			-- your own body is put away, but its humanoid still reads keys, thumbstick and gamepad
			local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			control:FireServer("Move", h and h.MoveDirection or Vector3.zero)
		end
	end
end)
