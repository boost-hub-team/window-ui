--[[
	WindowUI FULL example  -  LocalScript

	Loads the library from GitHub first (works where HttpGet/loadstring is
	allowed). If that fails, it falls back to a ModuleScript named "WindowUI"
	placed next to this script.
]]

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

----------------------------------------------------------------------
-- Load library
----------------------------------------------------------------------
local URL = "https://raw.githubusercontent.com/boost-hub-team/window-ui/refs/heads/main/loader.lua"

local function loadLibrary()
	local ok, lib = pcall(function()
		return loadstring(game:HttpGet(URL))()
	end)
	if ok and lib then
		return lib
	end
	return require(script.Parent:WaitForChild("WindowUI"))
end

local WindowUI = loadLibrary()

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local function getHumanoid()
	local char = player.Character or player.CharacterAdded:Wait()
	return char:WaitForChild("Humanoid")
end

local function getRoot()
	local char = player.Character or player.CharacterAdded:Wait()
	return char:WaitForChild("HumanoidRootPart")
end

local original = {
	Brightness = Lighting.Brightness,
	ClockTime = Lighting.ClockTime,
	GlobalShadows = Lighting.GlobalShadows,
	Ambient = Lighting.Ambient,
	FOV = camera.FieldOfView,
	Gravity = workspace.Gravity,
}

----------------------------------------------------------------------
-- Window
----------------------------------------------------------------------
local Window = WindowUI.WindowCreate({
	Title = "WindowUI - Full Example",
	Size = UDim2.fromOffset(480, 360),

	-- KEY SYSTEM: set KeySystem = true to require a key before the window opens
	KeySystem = false,
	KeyLink = "examplekey.com/keysystem",
	Key = { "Key example luau", "system LUAU" },
	SaveKey = true,
	-- PandaAuth (online check, sends your HWID). Uncomment and use your service name:
	-- PandaAuth = { Service = "your-service-name" },
})

----------------------------------------------------------------------
-- Tab 1: Player
----------------------------------------------------------------------
local PlayerTab = Window:CreateTab("Player")

PlayerTab:CreateLabel("Character stats")
PlayerTab:CreateDivider()

PlayerTab:CreateSlider("WalkSpeed", 0, 200, 16, function(v)
	getHumanoid().WalkSpeed = v
end)

PlayerTab:CreateSlider("JumpPower", 0, 300, 50, function(v)
	local hum = getHumanoid()
	hum.UseJumpPower = true
	hum.JumpPower = v
end)

local infiniteJump = false
PlayerTab:CreateToggle("Infinite Jump", false, function(state)
	infiniteJump = state
end)

UserInputService.JumpRequest:Connect(function()
	if infiniteJump then
		getHumanoid():ChangeState(Enum.HumanoidStateType.Jumping)
	end
end)

PlayerTab:CreateDivider()

PlayerTab:CreateButton("Reset stats", function()
	local hum = getHumanoid()
	hum.WalkSpeed = 16
	hum.UseJumpPower = true
	hum.JumpPower = 50
end)

PlayerTab:CreateButton("Respawn", function()
	getHumanoid().Health = 0
end)

----------------------------------------------------------------------
-- Tab 2: World
----------------------------------------------------------------------
local WorldTab = Window:CreateTab("World")

WorldTab:CreateLabel("Camera and environment")
WorldTab:CreateDivider()

WorldTab:CreateSlider("Field of View", 30, 120, math.floor(camera.FieldOfView), function(v)
	camera.FieldOfView = v
end)

WorldTab:CreateSlider("Gravity", 0, 400, math.floor(workspace.Gravity), function(v)
	workspace.Gravity = v
end)

WorldTab:CreateSlider("Time of day", 0, 24, math.floor(Lighting.ClockTime), function(v)
	Lighting.ClockTime = v
end)

WorldTab:CreateToggle("Fullbright", false, function(state)
	if state then
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.GlobalShadows = false
		Lighting.Ambient = Color3.new(1, 1, 1)
	else
		Lighting.Brightness = original.Brightness
		Lighting.ClockTime = original.ClockTime
		Lighting.GlobalShadows = original.GlobalShadows
		Lighting.Ambient = original.Ambient
	end
end)

WorldTab:CreateButton("Reset world", function()
	camera.FieldOfView = original.FOV
	workspace.Gravity = original.Gravity
	Lighting.Brightness = original.Brightness
	Lighting.ClockTime = original.ClockTime
	Lighting.GlobalShadows = original.GlobalShadows
	Lighting.Ambient = original.Ambient
end)

----------------------------------------------------------------------
-- Tab 3: Teleport
----------------------------------------------------------------------
local TeleportTab = Window:CreateTab("Teleport")

local status = TeleportTab:CreateLabel("Pick an option below.")

TeleportTab:CreateButton("To spawn", function()
	local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	if spawn then
		getRoot().CFrame = spawn.CFrame + Vector3.new(0, 4, 0)
		status:SetText("Teleported to spawn.")
	else
		WindowUI.MessageBox({
			Title = "Error",
			Text = "No SpawnLocation was found in this place.",
			Icon = "Error",
		})
	end
end)

TeleportTab:CreateButton("Print position", function()
	local p = getRoot().Position
	local text = string.format("%.1f, %.1f, %.1f", p.X, p.Y, p.Z)
	print("Position:", text)
	status:SetText("Position: " .. text)
end)

TeleportTab:CreateDivider()

local targetName = ""
TeleportTab:CreateTextBox("Teleport to player", "player name, then Enter", function(text)
	targetName = text
end)

TeleportTab:CreateButton("Go to player", function()
	local target
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and plr.Name:lower():sub(1, #targetName) == targetName:lower() and targetName ~= "" then
			target = plr
			break
		end
	end
	local hrp = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
	if hrp then
		getRoot().CFrame = hrp.CFrame + Vector3.new(0, 3, 0)
		status:SetText("Teleported to " .. target.Name)
	else
		WindowUI.MessageBox({
			Title = "Error",
			Text = "Player not found: " .. (targetName ~= "" and targetName or "(empty)"),
			Icon = "Error",
		})
	end
end)

----------------------------------------------------------------------
-- Tab 4: Popups
----------------------------------------------------------------------
local PopupTab = Window:CreateTab("Popups")
local popupStatus = PopupTab:CreateLabel("Click a button to open a popup.")

PopupTab:CreateButton("Error", function()
	WindowUI.MessageBox({
		Title = "Error",
		Text = "Something went wrong. This is an example error message.",
		Icon = "Error",
	})
end)

PopupTab:CreateButton("Warning", function()
	WindowUI.MessageBox({
		Title = "Warning",
		Text = "This action may have side effects. Continue?",
		Icon = "Warning",
		Buttons = { "Continue", "Cancel" },
		Callback = function(choice)
			popupStatus:SetText("You chose: " .. choice)
		end,
	})
end)

PopupTab:CreateButton("Information", function()
	WindowUI.MessageBox({
		Title = "Information",
		Text = "WindowUI is working correctly.",
		Icon = "Info",
	})
end)

PopupTab:CreateButton("Question", function()
	WindowUI.MessageBox({
		Title = "Question",
		Text = "Do you like this Windows 7 style?",
		Icon = "Info",
		Buttons = { "Yes", "No", "Maybe" },
		Callback = function(choice)
			popupStatus:SetText("You answered: " .. choice)
		end,
	})
end)

----------------------------------------------------------------------
-- Tab 5: Settings
----------------------------------------------------------------------
local SettingsTab = Window:CreateTab("Settings")

SettingsTab:CreateSection("Theme")

SettingsTab:CreateDropdown("Built-in theme", { "Windows7", "Dark", "Emerald", "Sunset" }, "Windows7", function(name)
	WindowUI.SetTheme(name)
end)

-- custom theme: register your own colors, then use it by name
WindowUI.CreateTheme("Cherry", {
	Glass = Color3.fromRGB(220, 110, 140),
	GlassDark = Color3.fromRGB(150, 50, 85),
	Border = Color3.fromRGB(70, 15, 35),
	Accent = Color3.fromRGB(200, 40, 90),
	AccentLight = Color3.fromRGB(255, 160, 190),
	TabHover = Color3.fromRGB(255, 235, 241),
	ButtonHoverTop = Color3.fromRGB(255, 235, 241),
	ButtonHoverBot = Color3.fromRGB(250, 190, 210),
	Caption = Color3.fromRGB(205, 100, 130),
	CaptionHover = Color3.fromRGB(235, 140, 170),
})

SettingsTab:CreateButton("Apply custom theme (Cherry)", function()
	WindowUI.SetTheme("Cherry")
end, 210)

SettingsTab:CreateSection("Window")

SettingsTab:CreateTextBox("Window title", "new title, then Enter", function(text)
	if text ~= "" then
		Window:SetTitle(text)
	end
end)

SettingsTab:CreateButton("Show notification", function()
	WindowUI.Notify({ Title = "WindowUI", Text = "This is a toast notification. Click it to dismiss.", Icon = "Info" })
end, 170)

SettingsTab:CreateButton("Center window", function()
	Window:Center()
end)

SettingsTab:CreateDivider()

SettingsTab:CreateButton("Minimize", function()
	Window:Minimize()
end)

SettingsTab:CreateButton("Maximize / restore", function()
	Window:ToggleMaximize()
end)

SettingsTab:CreateButton("Close window", function()
	Window:Close()
end)

----------------------------------------------------------------------
-- Tab 6: About
----------------------------------------------------------------------
local About = Window:CreateTab("About")
About:CreateLabel("WindowUI - Windows 7 style UI library for Roblox.")
About:CreateLabel("Commands used: WindowCreate, CreateTab, CreateLabel, CreateButton, CreateToggle, CreateSlider, CreateTextBox, CreateDivider, MessageBox.")
About:CreateLabel("Drag the title bar to move the window.")
