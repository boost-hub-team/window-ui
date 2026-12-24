--[[
	WindowUI  -  Windows 7 (Aero) style UI library for Roblox
	---------------------------------------------------------
	Put in a ModuleScript (or loadstring it) and require it.

	local WindowUI = require(path.to.WindowUI)

	local Window = WindowUI.WindowCreate({
		Title = "My Window",
		Size = UDim2.fromOffset(460, 340),
	})

	local Main = Window:CreateTab("Main")
	Main:CreateLabel("Hello from WindowUI!")
	Main:CreateButton("Click me", function() print("clicked") end)
	Main:CreateToggle("Enable thing", false, function(v) print(v) end)
	Main:CreateSlider("Speed", 0, 100, 16, function(v) print(v) end)
	Main:CreateTextBox("Name", "type here...", function(text) print(text) end)

	WindowUI.MessageBox({ Title = "Error", Text = "Something went wrong", Icon = "Error" })

	ASSETS: fill WindowUI.Assets with your rbxassetid strings. Anything left
	empty falls back to a simple text glyph (X, -, o, !).
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local WindowUI = {}

----------------------------------------------------------------------
-- Assets (put your rbxassetid://... here)
----------------------------------------------------------------------
WindowUI.Assets = {
	Close    = "", -- red X on the title bar
	Minimize = "",
	Maximize = "",
	Restore  = "",
	Error    = "", -- error popup icon (red circle with X)
	Warning  = "",
	Info     = "",
	Check    = "", -- checkbox tick
}

----------------------------------------------------------------------
-- Theme (Windows 7 Aero-like)
----------------------------------------------------------------------
WindowUI.Theme = {
	Glass          = Color3.fromRGB(116, 164, 214),
	GlassDark      = Color3.fromRGB(74, 120, 176),
	Border         = Color3.fromRGB(30, 50, 80),
	Client         = Color3.fromRGB(240, 240, 240),
	TabIdle        = Color3.fromRGB(226, 226, 226),
	TabHover       = Color3.fromRGB(234, 246, 253),
	TabSelected    = Color3.fromRGB(255, 255, 255),
	TabBorder      = Color3.fromRGB(137, 140, 149),
	Body           = Color3.fromRGB(255, 255, 255),
	Text           = Color3.fromRGB(0, 0, 0),
	TextDim        = Color3.fromRGB(90, 90, 90),
	ButtonTop      = Color3.fromRGB(242, 242, 242),
	ButtonBottom   = Color3.fromRGB(207, 207, 207),
	ButtonHoverTop = Color3.fromRGB(234, 246, 253),
	ButtonHoverBot = Color3.fromRGB(190, 230, 253),
	ButtonBorder   = Color3.fromRGB(112, 112, 112),
	Accent         = Color3.fromRGB(60, 127, 177),
	CloseRed       = Color3.fromRGB(199, 80, 80),
	CloseRedHover  = Color3.fromRGB(232, 17, 35),
	Font           = Enum.Font.SourceSans,
	FontBold       = Enum.Font.SourceSansBold,
	TextSize       = 16,
}

local T = WindowUI.Theme

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local function create(class, props, children)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		if k ~= "Parent" then
			inst[k] = v
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function corner(radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius) })
end

local function stroke(color, thickness, transparency)
	return create("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function gradient(top, bottom)
	return create("UIGradient", {
		Color = ColorSequence.new(top, bottom),
		Rotation = 90,
	})
end

local function getGuiParent()
	local ok, hui = pcall(function()
		return gethui and gethui()
	end)
	if ok and hui then
		return hui
	end
	local player = Players.LocalPlayer
	if player then
		local pg = player:FindFirstChildOfClass("PlayerGui")
		if pg then
			return pg
		end
	end
	return game:GetService("CoreGui")
end

local rootGui
local function getRoot()
	if rootGui and rootGui.Parent then
		return rootGui
	end
	rootGui = create("ScreenGui", {
		Name = "WindowUI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 100,
		IgnoreGuiInset = true,
		Parent = getGuiParent(),
	})
	return rootGui
end

-- Icon: uses asset if set, otherwise a text glyph fallback
local function makeIcon(parent, assetKey, glyph, size, textColor)
	local id = WindowUI.Assets[assetKey]
	if id and id ~= "" then
		return create("ImageLabel", {
			BackgroundTransparency = 1,
			Image = id,
			Size = size,
			Parent = parent,
		})
	end
	return create("TextLabel", {
		BackgroundTransparency = 1,
		Text = glyph,
		Font = T.FontBold,
		TextSize = 14,
		TextColor3 = textColor or Color3.new(1, 1, 1),
		Size = size,
		Parent = parent,
	})
end

local function styleButton(btn)
	local grad = gradient(T.ButtonTop, T.ButtonBottom)
	grad.Parent = btn
	create("UIStroke", {
		Color = T.ButtonBorder,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = btn,
	})
	corner(3).Parent = btn
	btn.MouseEnter:Connect(function()
		grad.Color = ColorSequence.new(T.ButtonHoverTop, T.ButtonHoverBot)
	end)
	btn.MouseLeave:Connect(function()
		grad.Color = ColorSequence.new(T.ButtonTop, T.ButtonBottom)
	end)
	btn.MouseButton1Down:Connect(function()
		grad.Color = ColorSequence.new(T.ButtonHoverBot, T.ButtonHoverTop)
	end)
	btn.MouseButton1Up:Connect(function()
		grad.Color = ColorSequence.new(T.ButtonHoverTop, T.ButtonHoverBot)
	end)
end

local function makeDraggable(handle, target)
	local dragging, dragStart, startPos
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = target.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - dragStart
			target.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + d.X,
				startPos.Y.Scale, startPos.Y.Offset + d.Y
			)
		end
	end)
end

----------------------------------------------------------------------
-- Tab
----------------------------------------------------------------------
local Tab = {}
Tab.__index = Tab

local function newRow(tab, height)
	return create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, height or 26),
		LayoutOrder = #tab.Content:GetChildren(),
		Parent = tab.Content,
	})
end

function Tab:CreateLabel(text)
	local lbl = create("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 20),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = text or "",
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Font = T.Font,
		TextSize = T.TextSize,
		TextColor3 = T.Text,
		LayoutOrder = #self.Content:GetChildren(),
		Parent = self.Content,
	})
	return {
		Instance = lbl,
		SetText = function(_, t) lbl.Text = t end,
	}
end

function Tab:CreateDivider()
	create("Frame", {
		BackgroundColor3 = Color3.fromRGB(215, 215, 215),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 1),
		LayoutOrder = #self.Content:GetChildren(),
		Parent = self.Content,
	})
end

function Tab:CreateButton(text, callback)
	local btn = create("TextButton", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false,
		Size = UDim2.new(0, 140, 0, 26),
		Text = text or "Button",
		Font = T.Font,
		TextSize = T.TextSize,
		TextColor3 = T.Text,
		LayoutOrder = #self.Content:GetChildren(),
		Parent = self.Content,
	})
	styleButton(btn)
	btn.MouseButton1Click:Connect(function()
		if callback then
			task.spawn(callback)
		end
	end)
	return {
		Instance = btn,
		SetText = function(_, t) btn.Text = t end,
	}
end

function Tab:CreateToggle(text, default, callback)
	local state = default and true or false
	local row = newRow(self, 22)

	local box = create("TextButton", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false,
		Text = "",
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.new(0, 0, 0.5, -8),
		Parent = row,
	})
	stroke(T.ButtonBorder, 1).Parent = box
	corner(2).Parent = box

	local tickId = WindowUI.Assets.Check
	local tick
	if tickId ~= "" then
		tick = create("ImageLabel", {
			BackgroundTransparency = 1, Image = tickId,
			Size = UDim2.fromScale(1, 1), Parent = box,
		})
	else
		tick = create("TextLabel", {
			BackgroundTransparency = 1, Text = "✓", Font = T.FontBold,
			TextSize = 16, TextColor3 = Color3.fromRGB(30, 130, 40),
			Size = UDim2.fromScale(1, 1), Parent = box,
		})
	end

	create("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(24, 0),
		Size = UDim2.new(1, -24, 1, 0),
		Text = text or "Toggle",
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = T.Font, TextSize = T.TextSize, TextColor3 = T.Text,
		Parent = row,
	})

	local function refresh()
		tick.Visible = state
	end
	refresh()

	local function set(v, silent)
		state = v and true or false
		refresh()
		if callback and not silent then
			task.spawn(callback, state)
		end
	end
	box.MouseButton1Click:Connect(function() set(not state) end)

	return {
		Instance = row,
		Set = function(_, v) set(v) end,
		Get = function() return state end,
	}
end

function Tab:CreateSlider(text, min, max, default, callback)
	min, max = min or 0, max or 100
	local value = math.clamp(default or min, min, max)
	local row = newRow(self, 40)

	local label = create("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 18),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = T.Font, TextSize = T.TextSize, TextColor3 = T.Text,
		Parent = row,
	})
	local track = create("TextButton", {
		BackgroundColor3 = Color3.fromRGB(225, 225, 225),
		AutoButtonColor = false, Text = "",
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.new(1, -4, 0, 8),
		Parent = row,
	})
	stroke(T.ButtonBorder, 1).Parent = track
	corner(4).Parent = track
	local fill = create("Frame", {
		BackgroundColor3 = T.Accent, BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1), Parent = track,
	})
	corner(4).Parent = fill
	gradient(Color3.fromRGB(140, 200, 245), T.Accent).Parent = fill

	local function render()
		local a = (value - min) / math.max(max - min, 1e-9)
		fill.Size = UDim2.fromScale(a, 1)
		label.Text = string.format("%s: %s", text or "Slider", tostring(value))
	end
	render()

	local function setFromX(x)
		local a = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		local v = math.floor(min + (max - min) * a + 0.5)
		if v ~= value then
			value = v
			render()
			if callback then task.spawn(callback, value) end
		end
	end

	local dragging = false
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	return {
		Instance = row,
		Set = function(_, v) value = math.clamp(v, min, max); render() end,
		Get = function() return value end,
	}
end

function Tab:CreateTextBox(text, placeholder, callback)
	local row = newRow(self, 44)
	create("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 18),
		Text = text or "Input",
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = T.Font, TextSize = T.TextSize, TextColor3 = T.Text,
		Parent = row,
	})
	local box = create("TextBox", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Position = UDim2.fromOffset(0, 20),
		Size = UDim2.new(1, -4, 0, 22),
		ClearTextOnFocus = false,
		Text = "",
		PlaceholderText = placeholder or "",
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = T.Font, TextSize = T.TextSize, TextColor3 = T.Text,
		Parent = row,
	})
	stroke(T.ButtonBorder, 1).Parent = box
	create("UIPadding", { PaddingLeft = UDim.new(0, 4), Parent = box })
	box.FocusLost:Connect(function(enter)
		if callback then task.spawn(callback, box.Text, enter) end
	end)
	return {
		Instance = box,
		Get = function() return box.Text end,
		Set = function(_, t) box.Text = t end,
	}
end

----------------------------------------------------------------------
-- Window
----------------------------------------------------------------------
local Window = {}
Window.__index = Window

function Window:CreateTab(name, icon)
	local tab = setmetatable({ Name = name, Window = self }, Tab)

	local button = create("TextButton", {
		BackgroundColor3 = T.TabIdle,
		AutoButtonColor = false,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 24),
		Text = "",
		LayoutOrder = #self.Tabs,
		Parent = self.TabBar,
	})
	corner(3).Parent = button
	stroke(T.TabBorder, 1).Parent = button
	create("UIPadding", {
		PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
		Parent = button,
	})
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 5),
		Parent = button,
	})
	if icon and icon ~= "" then
		create("ImageLabel", {
			BackgroundTransparency = 1, Image = icon,
			Size = UDim2.fromOffset(16, 16), Parent = button,
		})
	end
	create("TextLabel", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 22),
		Text = name or "Tab",
		Font = T.Font, TextSize = T.TextSize, TextColor3 = T.Text,
		Parent = button,
	})

	local content = create("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		Visible = false,
		Parent = self.Body,
	})
	create("UIPadding", {
		PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
		Parent = content,
	})
	create("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
		Parent = content,
	})

	tab.Button = button
	tab.Content = content
	table.insert(self.Tabs, tab)

	button.MouseEnter:Connect(function()
		if self.ActiveTab ~= tab then button.BackgroundColor3 = T.TabHover end
	end)
	button.MouseLeave:Connect(function()
		if self.ActiveTab ~= tab then button.BackgroundColor3 = T.TabIdle end
	end)
	button.MouseButton1Click:Connect(function()
		self:SelectTab(tab)
	end)

	if not self.ActiveTab then
		self:SelectTab(tab)
	end
	return tab
end

function Window:SelectTab(tab)
	for _, t in ipairs(self.Tabs) do
		local active = t == tab
		t.Content.Visible = active
		t.Button.BackgroundColor3 = active and T.TabSelected or T.TabIdle
		t.Button.Size = UDim2.fromOffset(0, active and 26 or 24)
	end
	self.ActiveTab = tab
end

function Window:SetTitle(text)
	self.TitleLabel.Text = text
end

function Window:Minimize()
	self.Minimized = not self.Minimized
	self.Client.Visible = not self.Minimized
	if self.Minimized then
		self.RestoreSize = self.Frame.Size
		self.Frame.Size = UDim2.new(self.Frame.Size.X.Scale, self.Frame.Size.X.Offset, 0, 30)
	else
		self.Frame.Size = self.RestoreSize
	end
end

function Window:ToggleMaximize()
	self.Maximized = not self.Maximized
	if self.Maximized then
		self.PrevSize, self.PrevPos = self.Frame.Size, self.Frame.Position
		self.Frame.Position = UDim2.fromScale(0, 0)
		self.Frame.Size = UDim2.fromScale(1, 1)
	else
		self.Frame.Size, self.Frame.Position = self.PrevSize, self.PrevPos
	end
end

function Window:Close()
	if self.Closed then return end
	self.Closed = true
	local tween = TweenService:Create(self.Frame, TweenInfo.new(0.15), {
		Size = UDim2.new(self.Frame.Size.X.Scale, self.Frame.Size.X.Offset * 0.95,
			self.Frame.Size.Y.Scale, self.Frame.Size.Y.Offset * 0.95),
	})
	tween:Play()
	tween.Completed:Wait()
	self.Frame:Destroy()
	if self.OnClose then self.OnClose() end
end

Window.Destroy = Window.Close

function WindowUI.WindowCreate(a, b)
	-- supports both WindowUI.WindowCreate({...}) and WindowUI:WindowCreate({...})
	local opts = (a == WindowUI) and b or a
	opts = opts or {}

	local self = setmetatable({
		Tabs = {}, Minimized = false, Maximized = false, Closed = false,
		OnClose = opts.OnClose,
	}, Window)

	local size = opts.Size or UDim2.fromOffset(460, 340)
	local frame = create("Frame", {
		Name = "Window_" .. (opts.Title or "Window"),
		BackgroundColor3 = T.Glass,
		BackgroundTransparency = 0.12,
		Size = size,
		Position = opts.Position or UDim2.new(0.5, -size.X.Offset / 2, 0.5, -size.Y.Offset / 2),
		Parent = getRoot(),
	})
	corner(7).Parent = frame
	stroke(T.Border, 1, 0.1).Parent = frame
	create("UIStroke", { -- inner light edge
		Color = Color3.new(1, 1, 1), Thickness = 2, Transparency = 0.55,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		Parent = frame,
	})
	create("UIGradient", {
		Color = ColorSequence.new(T.Glass, T.GlassDark),
		Rotation = 90, Parent = frame,
	})

	-- Title bar
	local titleBar = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 30),
		Parent = frame,
	})
	if opts.Icon and opts.Icon ~= "" then
		create("ImageLabel", {
			BackgroundTransparency = 1, Image = opts.Icon,
			Position = UDim2.fromOffset(8, 7), Size = UDim2.fromOffset(16, 16),
			Parent = titleBar,
		})
	end
	local titleLabel = create("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset((opts.Icon and opts.Icon ~= "") and 30 or 10, 0),
		Size = UDim2.new(1, -130, 1, 0),
		Text = opts.Title or "Window",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Font = T.Font, TextSize = 17, TextColor3 = Color3.new(0, 0, 0),
		Parent = titleBar,
	})
	-- white glow under text like Aero
	titleLabel.TextStrokeColor3 = Color3.new(1, 1, 1)
	titleLabel.TextStrokeTransparency = 0.6

	local btnHolder = create("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -6, 0, 1),
		Size = UDim2.fromOffset(100, 20),
		Parent = titleBar,
	})
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 1),
		Parent = btnHolder,
	})

	local function captionButton(width, color, hoverColor, assetKey, glyph, order, onClick)
		local b = create("TextButton", {
			BackgroundColor3 = color, AutoButtonColor = false,
			Size = UDim2.fromOffset(width, 19), Text = "",
			LayoutOrder = order, Parent = btnHolder,
		})
		corner(3).Parent = b
		stroke(Color3.fromRGB(40, 60, 90), 1, 0.2).Parent = b
		gradient(color:Lerp(Color3.new(1, 1, 1), 0.35), color).Parent = b
		makeIcon(b, assetKey, glyph, UDim2.fromScale(1, 1))
		b.MouseEnter:Connect(function() b.BackgroundColor3 = hoverColor end)
		b.MouseLeave:Connect(function() b.BackgroundColor3 = color end)
		b.MouseButton1Click:Connect(onClick)
		return b
	end

	local blue = Color3.fromRGB(110, 150, 200)
	captionButton(27, blue, Color3.fromRGB(140, 185, 235), "Minimize", "–", 1, function() self:Minimize() end)
	captionButton(27, blue, Color3.fromRGB(140, 185, 235), "Maximize", "▢", 2, function() self:ToggleMaximize() end)
	captionButton(47, T.CloseRed, T.CloseRedHover, "Close", "X", 3, function() self:Close() end)

	makeDraggable(titleBar, frame)

	-- Client area
	local client = create("Frame", {
		BackgroundColor3 = T.Client,
		Position = UDim2.fromOffset(8, 30),
		Size = UDim2.new(1, -16, 1, -38),
		Parent = frame,
	})
	stroke(T.Border, 1, 0.3).Parent = client

	local tabBar = create("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.new(1, -12, 0, 26),
		Parent = client,
	})
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 2),
		Parent = tabBar,
	})

	local body = create("Frame", {
		BackgroundColor3 = T.Body,
		Position = UDim2.fromOffset(6, 31),
		Size = UDim2.new(1, -12, 1, -37),
		ClipsDescendants = true,
		Parent = client,
	})
	stroke(T.TabBorder, 1).Parent = body

	self.Frame, self.TitleLabel, self.Client = frame, titleLabel, client
	self.TabBar, self.Body = tabBar, body
	return self
end

-- Alias so both naming styles work
WindowUI.CreateWindow = WindowUI.WindowCreate

----------------------------------------------------------------------
-- MessageBox (error popup etc.)
----------------------------------------------------------------------
-- WindowUI.MessageBox({ Title, Text, Icon = "Error"|"Warning"|"Info", Buttons = {"OK"}, Callback = function(btnText) end })
function WindowUI.MessageBox(opts)
	opts = opts or {}
	local iconKind = opts.Icon or "Info"
	local glyphs = { Error = "X", Warning = "!", Info = "i" }
	local colors = {
		Error = Color3.fromRGB(205, 50, 50),
		Warning = Color3.fromRGB(230, 170, 20),
		Info = Color3.fromRGB(50, 120, 200),
	}

	local win = WindowUI.WindowCreate({
		Title = opts.Title or iconKind,
		Size = UDim2.fromOffset(360, 160),
	})
	-- strip tab UI, use client as a simple dialog
	win.TabBar.Visible = false
	win.Body.Position = UDim2.fromOffset(0, 0)
	win.Body.Size = UDim2.fromScale(1, 1)
	win.Body.BackgroundColor3 = T.Client
	win.Body:FindFirstChildOfClass("UIStroke"):Destroy()
	win.Client.BackgroundColor3 = T.Client

	local top = create("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.new(1, 0, 1, -44),
		BorderSizePixel = 0,
		Parent = win.Body,
	})
	local iconHolder = create("Frame", {
		BackgroundColor3 = colors[iconKind] or colors.Info,
		Position = UDim2.fromOffset(16, 20),
		Size = UDim2.fromOffset(40, 40),
		Parent = top,
	})
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = iconHolder })
	if WindowUI.Assets[iconKind] and WindowUI.Assets[iconKind] ~= "" then
		iconHolder.BackgroundTransparency = 1
	end
	local ic = makeIcon(iconHolder, iconKind, glyphs[iconKind] or "i", UDim2.fromScale(1, 1))
	if ic:IsA("TextLabel") then ic.TextSize = 26 end

	create("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(68, 14),
		Size = UDim2.new(1, -80, 1, -20),
		Text = opts.Text or "",
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Font = T.Font, TextSize = T.TextSize, TextColor3 = T.Text,
		Parent = top,
	})

	local bottom = create("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 44),
		Parent = win.Body,
	})
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8),
		Parent = bottom,
	})
	create("UIPadding", { PaddingRight = UDim.new(0, 12), Parent = bottom })

	for _, label in ipairs(opts.Buttons or { "OK" }) do
		local b = create("TextButton", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			AutoButtonColor = false,
			Size = UDim2.fromOffset(80, 24),
			Text = label,
			Font = T.Font, TextSize = T.TextSize, TextColor3 = T.Text,
			Parent = bottom,
		})
		styleButton(b)
		b.MouseButton1Click:Connect(function()
			if opts.Callback then task.spawn(opts.Callback, label) end
			win:Close()
		end)
	end
	return win
end

return WindowUI
