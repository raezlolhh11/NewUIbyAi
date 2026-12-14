-- Aurelia-style UI library: sidebar sections, tabs and subtabs, two-column cards.
-- No avatar preview, no logo. Works with executors (gethui/CoreGui) and plain LocalScripts.

local UIS = game:GetService("UserInputService")

local Library = { Flags = {}, Connections = {} }
Library.Palette = {
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(255, 110, 170),
	Color3.fromRGB(255, 190, 60),
	Color3.fromRGB(90, 220, 120),
	Color3.fromRGB(100, 160, 255),
	Color3.fromRGB(180, 120, 255),
}
local Theme = {
	Window = Color3.fromRGB(21, 21, 24),
	Sidebar = Color3.fromRGB(24, 24, 28),
	Card = Color3.fromRGB(28, 28, 33),
	Input = Color3.fromRGB(36, 36, 42),
	Selected = Color3.fromRGB(46, 46, 56),
	Off = Color3.fromRGB(64, 64, 74),
	Accent = Color3.fromRGB(100, 160, 255),
	Text = Color3.fromRGB(235, 235, 240),
	Dim = Color3.fromRGB(140, 140, 152),
}
Library.Theme = Theme

local Window, Section, Tab, Page, Card = {}, {}, {}, {}, {}
Window.__index = Window
Section.__index = Section
Tab.__index = Tab
Page.__index = Page
Card.__index = Card

local function create(class, props)
	local inst = Instance.new(class)
	for k, v in pairs(props) do
		if k ~= "Parent" then
			inst[k] = v
		end
	end
	inst.Parent = props.Parent
	return inst
end

local function round(parent, radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius or 6), Parent = parent })
end

local function connect(signal, fn)
	local conn = signal:Connect(fn)
	table.insert(Library.Connections, conn)
	return conn
end

local function isPointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function isMove(input)
	return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
end

-- Ordering helper so UIListLayout keeps insertion order
local function nextOrder(obj)
	obj._order = (obj._order or 0) + 1
	return obj._order
end

local function setSelected(button, label, on)
	if not button then
		return
	end
	button.BackgroundTransparency = on and 0 or 1
	button.BackgroundColor3 = Theme.Selected
	label.TextColor3 = on and Theme.Text or Theme.Dim
end

local function navButton(parent, text, indent, order)
	local button = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 26),
		BackgroundColor3 = Theme.Selected,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = order,
		Parent = parent,
	})
	round(button, 6)
	local label = create("TextLabel", {
		Size = UDim2.new(1, -(indent + 10), 1, 0),
		Position = UDim2.fromOffset(indent + 8, 0),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = Theme.Dim,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = button,
	})
	return button, label
end

-- ===== Window =====

function Library.new(config)
	config = config or {}

	local parent
	local okCore, core = pcall(function()
		return game:GetService("CoreGui")
	end)
	parent = (gethui and gethui()) or (okCore and core) or game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

	local screen = create("ScreenGui", {
		Name = "AureliaUI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 50,
		Parent = parent,
	})

	local main = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = config.Size or UDim2.fromOffset(658, 548),
		BackgroundColor3 = Theme.Window,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = screen,
	})
	round(main, 10)

	local sidebar = create("Frame", {
		Size = UDim2.new(0, 150, 1, 0),
		BackgroundColor3 = Theme.Sidebar,
		BorderSizePixel = 0,
		Parent = main,
	})
	create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundTransparency = 1,
		Text = config.Title or "Menu",
		TextColor3 = Theme.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		Parent = sidebar,
	})
	local nav = create("Frame", {
		Position = UDim2.fromOffset(0, 44),
		Size = UDim2.new(1, 0, 1, -50),
		BackgroundTransparency = 1,
		Parent = sidebar,
	})
	create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = nav })
	create("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = nav })

	local content = create("Frame", {
		Position = UDim2.new(0, 160, 0, 0),
		Size = UDim2.new(1, -160, 1, 0),
		BackgroundTransparency = 1,
		Parent = main,
	})
	local search = create("TextBox", {
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.new(1, -20, 0, 30),
		BackgroundColor3 = Theme.Input,
		BorderSizePixel = 0,
		PlaceholderText = "Search features...",
		PlaceholderColor3 = Theme.Dim,
		Text = "",
		TextColor3 = Theme.Text,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		Parent = content,
	})
	round(search, 6)
	create("UIPadding", { PaddingLeft = UDim.new(0, 10), Parent = search })

	local pages = create("Frame", {
		Position = UDim2.fromOffset(10, 50),
		Size = UDim2.new(1, -20, 1, -60),
		BackgroundTransparency = 1,
		Parent = content,
	})

	local self = setmetatable({
		Screen = screen,
		Main = main,
		Nav = nav,
		Pages = pages,
		Tabs = {},
		Rows = {},
		Current = nil,
	}, Window)

	connect(search:GetPropertyChangedSignal("Text"), function()
		self:_filter(search.Text)
	end)

	connect(UIS.InputBegan, function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == (config.ToggleKey or Enum.KeyCode.RightShift) then
			self:Toggle()
		end
	end)

	local showMobile = config.MobileToggle
	if showMobile == nil then
		showMobile = UIS.TouchEnabled
	end
	if showMobile then
		self:_mobileButton(config.ToggleText or "Menu")
	end

	return self
end

function Window:Toggle(state)
	if state == nil then
		state = not self.Main.Visible
	end
	self.Main.Visible = state
end

function Window:Section(name)
	create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		Text = string.upper(name),
		TextColor3 = Theme.Dim,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = nextOrder(self),
		Parent = self.Nav,
	})
	return setmetatable({ Window = self, Name = name }, Section)
end

function Window:_select(page)
	for _, t in ipairs(self.Tabs) do
		for _, p in ipairs(t.Pages) do
			local on = p == page
			p.Scroll.Visible = on
			setSelected(p.Button, p.Label, on)
		end
		setSelected(t.Button, t.Label, t == page.Tab)
	end
	page.Tab.Selected = page
	self.Current = page
end

function Window:_filter(query)
	query = string.lower(query)
	for _, row in ipairs(self.Rows) do
		row.Frame.Visible = query == "" or string.find(string.lower(row.Text), query, 1, true) ~= nil
	end
end

function Window:_mobileButton(text)
	local button = create("TextButton", {
		Name = "ToggleButton",
		Size = UDim2.fromOffset(48, 48),
		Position = UDim2.fromOffset(12, 120),
		BackgroundColor3 = Color3.new(0, 0, 0),
		Text = text,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		AutoButtonColor = false,
		Parent = self.Screen,
	})
	round(button, 6)

	local dragging, moved = false, false
	local startInput, startPos
	button.InputBegan:Connect(function(input)
		if not isPointer(input) then
			return
		end
		dragging = true
		moved = false
		startInput = input.Position
		startPos = button.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end)
	connect(UIS.InputChanged, function(input)
		if not dragging or not isMove(input) then
			return
		end
		local delta = input.Position - startInput
		if not moved and delta.Magnitude < 6 then
			return
		end
		moved = true
		local view = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1920, 1080)
		button.Position = UDim2.fromOffset(
			math.clamp(startPos.X.Offset + delta.X, 0, math.max(0, view.X - button.AbsoluteSize.X)),
			math.clamp(startPos.Y.Offset + delta.Y, 0, math.max(0, view.Y - button.AbsoluteSize.Y))
		)
	end)
	button.Activated:Connect(function()
		if moved then
			moved = false
			return
		end
		self:Toggle()
	end)
end

function Window:Destroy()
	for _, conn in ipairs(Library.Connections) do
		conn:Disconnect()
	end
	table.clear(Library.Connections)
	self.Screen:Destroy()
end

-- ===== Sections, tabs, pages =====

function Section:Tab(name)
	local w = self.Window
	local button, label = navButton(w.Nav, name, 0, nextOrder(w))
	local tab = setmetatable({
		Window = w,
		Name = name,
		Button = button,
		Label = label,
		Pages = {},
		Selected = nil,
	}, Tab)
	button.Activated:Connect(function()
		tab:_open()
	end)
	table.insert(w.Tabs, tab)
	return tab
end

function Tab:_open()
	local page = self.Selected or self.Pages[1]
	if page then
		self.Window:_select(page)
	end
end

function Tab:Page(name)
	local w = self.Window
	local button, label = navButton(w.Nav, name, 14, nextOrder(w))
	return self:_newPage(name, button, label)
end

function Tab:_newPage(name, button, label)
	local w = self.Window
	local scroll = create("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
		Parent = w.Pages,
	})
	local left = create("Frame", {
		Size = UDim2.new(0.5, -5, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = scroll,
	})
	local right = create("Frame", {
		Position = UDim2.new(0.5, 5, 0, 0),
		Size = UDim2.new(0.5, -5, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = scroll,
	})
	create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = left })
	create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = right })

	local page = setmetatable({
		Window = w,
		Tab = self,
		Name = name,
		Button = button,
		Label = label,
		Scroll = scroll,
		Left = left,
		Right = right,
	}, Page)
	if button then
		button.Activated:Connect(function()
			w:_select(page)
		end)
	end
	table.insert(self.Pages, page)
	return page
end

-- Tabs without subtabs can add cards directly; a hidden default page is created.
function Tab:_defaultPage()
	if #self.Pages == 0 then
		self:_newPage(self.Name, nil, nil)
	end
	return self.Pages[1]
end

function Tab:Card(side, title)
	return self:_defaultPage():Card(side, title)
end

function Tab:Toggle(opt)
	return self:_defaultPage():Card("Left", self.Name):Toggle(opt)
end

-- ===== Cards and rows =====

function Page:Card(side, title)
	local column = side == "Right" and self.Right or self.Left
	local card = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Card,
		BorderSizePixel = 0,
		LayoutOrder = nextOrder(self),
		Parent = column,
	})
	round(card, 8)
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = card })

	local head = create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		Text = title,
		TextColor3 = Theme.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
		Parent = card,
	})
	create("UIPadding", { PaddingLeft = UDim.new(0, 10), Parent = head })

	local body = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		Parent = card,
	})
	create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })
	create("UIPadding", {
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 8),
		Parent = body,
	})

	return setmetatable({ Window = self.Window, Body = body }, Card)
end

function Card:_row(name, height)
	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, height or 22),
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(self),
		Parent = self.Body,
	})
	create("TextLabel", {
		Size = UDim2.new(0.5, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = name,
		TextColor3 = Theme.Text,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})
	local right = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.new(0.5, 0, 1, 0),
		BackgroundTransparency = 1,
		Parent = row,
	})
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = right,
	})
	table.insert(self.Window.Rows, { Frame = row, Text = name })
	return row, right
end

-- opt: Name, Default, Flag, Callback, Color, ColorCallback, OnSettings
function Card:Toggle(opt)
	local _, right = self:_row(opt.Name)
	local flag = opt.Flag or opt.Name
	local value = opt.Default == true

	if opt.Color then
		local swatch = create("TextButton", {
			Size = UDim2.fromOffset(14, 14),
			BackgroundColor3 = opt.Color,
			Text = "",
			AutoButtonColor = false,
			LayoutOrder = 1,
			Parent = right,
		})
		round(swatch, 3)
		local index = 1
		swatch.Activated:Connect(function()
			index = index % #Library.Palette + 1
			swatch.BackgroundColor3 = Library.Palette[index]
			Library.Flags[flag .. "_Color"] = swatch.BackgroundColor3
			if opt.ColorCallback then
				task.spawn(opt.ColorCallback, swatch.BackgroundColor3)
			end
		end)
	end

	if opt.OnSettings then
		local dots = create("TextButton", {
			Size = UDim2.fromOffset(22, 16),
			BackgroundColor3 = Theme.Input,
			Text = "...",
			TextColor3 = Theme.Dim,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			AutoButtonColor = true,
			LayoutOrder = 2,
			Parent = right,
		})
		round(dots, 4)
		dots.Activated:Connect(function()
			task.spawn(opt.OnSettings)
		end)
	end

	local track = create("TextButton", {
		Size = UDim2.fromOffset(30, 16),
		BackgroundColor3 = value and Theme.Accent or Theme.Off,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = 3,
		Parent = right,
	})
	round(track, 8)
	local knob = create("Frame", {
		Size = UDim2.fromOffset(12, 12),
		Position = value and UDim2.fromOffset(16, 2) or UDim2.fromOffset(2, 2),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = track,
	})
	round(knob, 6)

	local function set(v, silent)
		value = v
		Library.Flags[flag] = v
		track.BackgroundColor3 = v and Theme.Accent or Theme.Off
		knob.Position = v and UDim2.fromOffset(16, 2) or UDim2.fromOffset(2, 2)
		if not silent and opt.Callback then
			task.spawn(opt.Callback, v)
		end
	end
	set(value, true)
	track.Activated:Connect(function()
		set(not value)
	end)

	return { Set = function(v) set(v) end, Get = function() return value end }
end

-- opt: Name, Min, Max, Default, Decimals, Flag, Callback
function Card:Slider(opt)
	local min, max = opt.Min or 0, opt.Max or 100
	local decimals = opt.Decimals or 0
	local flag = opt.Flag or opt.Name
	local value = math.clamp(opt.Default or min, min, max)

	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(self),
		Parent = self.Body,
	})
	local label = create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundTransparency = 1,
		TextColor3 = Theme.Text,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})
	local bar = create("Frame", {
		Position = UDim2.fromOffset(0, 22),
		Size = UDim2.new(1, 0, 0, 6),
		BackgroundColor3 = Theme.Off,
		BorderSizePixel = 0,
		Parent = row,
	})
	round(bar, 3)
	local fill = create("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Parent = bar,
	})
	round(fill, 3)
	-- Taller invisible hit area so touch is easy to land on
	local hit = create("TextButton", {
		Position = UDim2.fromOffset(0, 14),
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		Text = "",
		Parent = row,
	})
	table.insert(self.Window.Rows, { Frame = row, Text = opt.Name })

	local function set(v, silent)
		local m = 10 ^ decimals
		value = math.clamp(math.floor(v * m + 0.5) / m, min, max)
		Library.Flags[flag] = value
		fill.Size = UDim2.new((value - min) / (max - min), 0, 1, 0)
		label.Text = opt.Name .. ": " .. string.format("%." .. decimals .. "f", value)
		if not silent and opt.Callback then
			task.spawn(opt.Callback, value)
		end
	end
	set(value, true)

	local dragging = false
	local function fromInput(input)
		local x = math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		set(min + (max - min) * x)
	end
	hit.InputBegan:Connect(function(input)
		if isPointer(input) then
			dragging = true
			fromInput(input)
		end
	end)
	connect(UIS.InputChanged, function(input)
		if dragging and isMove(input) then
			fromInput(input)
		end
	end)
	connect(UIS.InputEnded, function(input)
		if isPointer(input) then
			dragging = false
		end
	end)

	return { Set = function(v) set(v) end, Get = function() return value end }
end

-- opt: Name, Options, Default, Flag, Callback
function Card:Dropdown(opt)
	local _, right = self:_row(opt.Name)
	local flag = opt.Flag or opt.Name
	local options = opt.Options or {}
	local selected

	local button = create("TextButton", {
		Size = UDim2.fromOffset(120, 20),
		BackgroundColor3 = Theme.Input,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = 1,
		Parent = right,
	})
	round(button, 5)
	local buttonText = create("TextLabel", {
		Size = UDim2.new(1, -10, 1, 0),
		Position = UDim2.fromOffset(8, 0),
		BackgroundTransparency = 1,
		TextColor3 = Theme.Text,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = button,
	})

	local list
	local window = self.Window

	local function closeList()
		if list then
			list:Destroy()
			list = nil
		end
	end

	local function setSelected(v, silent)
		selected = v
		Library.Flags[flag] = v
		buttonText.Text = tostring(v) .. "  \226\150\190"
		if not silent and opt.Callback then
			task.spawn(opt.Callback, v)
		end
	end

	button.Activated:Connect(function()
		if list then
			closeList()
			return
		end
		local origin = window.Main.AbsolutePosition
		list = create("Frame", {
			Position = UDim2.fromOffset(
				button.AbsolutePosition.X - origin.X,
				button.AbsolutePosition.Y - origin.Y + button.AbsoluteSize.Y + 2
			),
			Size = UDim2.fromOffset(120, #options * 22 + 6),
			BackgroundColor3 = Theme.Card,
			BorderSizePixel = 0,
			ZIndex = 50,
			Parent = window.Main,
		})
		round(list, 6)
		create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
		create("UIPadding", {
			PaddingTop = UDim.new(0, 3),
			PaddingLeft = UDim.new(0, 3),
			PaddingRight = UDim.new(0, 3),
			Parent = list,
		})
		for i, option in ipairs(options) do
			local item = create("TextButton", {
				Size = UDim2.new(1, 0, 0, 20),
				BackgroundColor3 = Theme.Input,
				Text = tostring(option),
				TextColor3 = Theme.Text,
				Font = Enum.Font.Gotham,
				TextSize = 12,
				AutoButtonColor = true,
				ZIndex = 51,
				LayoutOrder = i,
				Parent = list,
			})
			round(item, 4)
			item.Activated:Connect(function()
				setSelected(option)
				closeList()
			end)
		end
	end)

	setSelected(opt.Default or options[1], true)
	return { Set = function(v) setSelected(v) end, Get = function() return selected end }
end

-- opt: Name, Callback
function Card:Button(opt)
	local button = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundColor3 = Theme.Input,
		Text = opt.Name,
		TextColor3 = Theme.Text,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		AutoButtonColor = true,
		LayoutOrder = nextOrder(self),
		Parent = self.Body,
	})
	round(button, 5)
	table.insert(self.Window.Rows, { Frame = button, Text = opt.Name })
	button.Activated:Connect(function()
		if opt.Callback then
			task.spawn(opt.Callback)
		end
	end)
	return button
end

return Library
