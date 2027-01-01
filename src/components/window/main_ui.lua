local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Config = import("utilities/config")
local Images = import("images/images")
local Lucide = import("utilities/lucide")

local MainUI = {}

local Themes = import("utilities/themes")
local SettingsTab = import("components/main/settings_tab")
local PRESETS = Themes.PRESETS

local function getEnv()
	return (type(getgenv) == "function" and getgenv()) or _G
end

local function make(class, props, parent)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function round(inst, r, strokeColor)
	make("UICorner", { CornerRadius = UDim.new(0, r or 8) }, inst)
	local st
	if strokeColor then
		st = make("UIStroke", { Color = strokeColor, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, inst)
	end
	return st
end

local function contrastOn(c)
	return (c.R * 0.299 + c.G * 0.587 + c.B * 0.114) > 0.65
		and Color3.fromRGB(15, 15, 18)
		or Color3.fromRGB(255, 255, 255)
end

local function tween(inst, t, props)
	local tw = TweenService:Create(inst, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

function MainUI.new(options)
	options = type(options) == "table" and options or {}
	local env = getEnv()

	-- Auto-unload previous running instance on re-execute
	if type(env.__OphynMainUI) == "table" and type(env.__OphynMainUI.Unload) == "function" then
		pcall(env.__OphynMainUI.Unload, env.__OphynMainUI)
	end

	local cfg = Config.new(options.Folder or "OphynUI", options.FolderGame)
	local savedToggleKey = cfg:Get("__toggleKey", nil)
	local toggleKey = (type(savedToggleKey) == "string" and Enum.KeyCode[savedToggleKey]) or options.Keybind or Enum.KeyCode.LeftControl
	local winW = math.clamp(tonumber(options.Width) or 600, 460, 760)
	local winH = math.clamp(tonumber(options.Height) or 400, 280, 520)

	-- Pick initial theme (auto-load saved theme per account, else sync from KeySystem __OphynTheme)
	local themeIndex = 1
	local savedThemeName = cfg:Get("__theme", nil)
	local sharedTheme = env.__OphynTheme
	local THEME = {}
	for k, v in pairs(PRESETS[1]) do
		THEME[k] = v
	end
	if type(savedThemeName) == "string" then
		for idx, p in ipairs(PRESETS) do
			if p.name == savedThemeName then
				themeIndex = idx
				for k, v in pairs(p) do THEME[k] = v end
				break
			end
		end
	elseif type(sharedTheme) == "table" then
		THEME.bg = sharedTheme.bg or THEME.bg
		THEME.card = sharedTheme.card or THEME.card
		THEME.btn = sharedTheme.btn2 or THEME.btn
		THEME.btnHover = sharedTheme.btn2Hover or THEME.btnHover
		THEME.stroke = sharedTheme.stroke or THEME.stroke
		THEME.text = sharedTheme.text or THEME.text
		THEME.muted = sharedTheme.muted or THEME.muted
		THEME.accent = sharedTheme.accent or sharedTheme.btn1 or THEME.accent
		THEME.glow = sharedTheme.glowFrom or sharedTheme.accent or THEME.glow
	end

	local bindings = {}
	local themeListeners = {}
	local function bind(inst, prop, role)
		table.insert(bindings, { inst, prop, role })
		inst[prop] = THEME[role]
		return inst
	end
	local function onTheme(inst, fn)
		table.insert(themeListeners, { inst, fn })
		fn()
	end

	local function applyTheme(preset)
		for k, v in pairs(preset) do
			THEME[k] = v
		end
		env.__OphynTheme = {
			bg = THEME.bg,
			card = THEME.card,
			btn2 = THEME.btn,
			btn2Hover = THEME.btnHover,
			stroke = THEME.stroke,
			text = THEME.text,
			muted = THEME.muted,
			accent = THEME.accent,
			btn1 = THEME.accent,
			glowFrom = THEME.glow,
		}
		env.__OphynThemeName = preset.name
		cfg:Set("__theme", preset.name)
		for i = #bindings, 1, -1 do
			local b = bindings[i]
			if b[1] and b[1].Parent then
				tween(b[1], 0.25, { [b[2]] = THEME[b[3]] })
			else
				table.remove(bindings, i)
			end
		end
		for i = #themeListeners, 1, -1 do
			local l = themeListeners[i]
			if l[1] and l[1].Parent then
				l[2]()
			else
				table.remove(themeListeners, i)
			end
		end
	end

	local unloaded = false
	local unloadCallbacks = {}
	local connections = {}
	local function track(conn)
		table.insert(connections, conn)
		return conn
	end
	-- Same, but released as soon as the element goes (Destroy / Clear), not only on Unload
	local function trackFor(inst, conn)
		track(conn)
		inst.Destroying:Connect(function()
			conn:Disconnect()
			local i = table.find(connections, conn)
			if i then table.remove(connections, i) end
		end)
	end

	local gui = make("ScreenGui", {
		Name = options.Name or "OphynMainUI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, CoreGui)

	local function screenSize()
		local a = gui.AbsoluteSize
		return (a.X > 0 and a.Y > 0) and a or Vector2.new(1280, 720)
	end

	-- 460x280 .. 760x520, smaller only when the screen itself is smaller
	local function fitSize(w, h)
		local a = screenSize()
		local maxW, maxH = math.min(760, a.X - 16), math.min(520, a.Y - 16)
		return UDim2.new(0, math.clamp(w, math.min(460, maxW), maxW), 0, math.clamp(h, math.min(280, maxH), maxH))
	end

	local main = make("Frame", {
		Name = "Main",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 120, 0, 120),
		BackgroundColor3 = THEME.bg,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, gui)
	bind(main, "BackgroundColor3", "bg")
	local mainStroke = round(main, 14, THEME.stroke)
	bind(mainStroke, "Color", "stroke")

	-- Offsets are from the screen centre; the topbar always stays reachable
	local function placeMain(x, y)
		local a, s = screenSize(), main.Size
		local halfW, halfH = s.X.Offset / 2, s.Y.Offset / 2
		local limX = a.X / 2 + halfW - 120
		main.Position = UDim2.new(
			0.5, math.clamp(x, -limX, limX),
			0.5, math.clamp(y, halfH - a.Y / 2, a.Y / 2 + halfH - 44)
		)
	end

	-- Smooth loading intro overlay matching KeySystem
	local introOverlay = make("Frame", {
		Name = "IntroOverlay",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = THEME.bg,
		BorderSizePixel = 0,
		ZIndex = 90,
	}, main)
	bind(introOverlay, "BackgroundColor3", "bg")
	local spinRing = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 42, 0, 42),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 91,
	}, introOverlay)
	local spinStroke = make("UIStroke", {
		Color = THEME.accent,
		Thickness = 3,
		Transparency = 0,
	}, spinRing)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, spinRing)
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.65, 0.85),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, spinStroke)
	bind(spinStroke, "Color", "accent")

	task.spawn(function()
		local t0 = os.clock()
		local spinConn
		spinConn = game:GetService("RunService").RenderStepped:Connect(function()
			if not spinRing.Parent then
				if spinConn then spinConn:Disconnect() end
				return
			end
			spinRing.Rotation = ((os.clock() - t0) * 320) % 360
		end)
		task.wait(0.45)
		TweenService:Create(
			main,
			TweenInfo.new(0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{ Size = fitSize(winW, winH) }
		):Play()
		task.wait(0.35)
		TweenService:Create(
			introOverlay,
			TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ BackgroundTransparency = 1 }
		):Play()
		TweenService:Create(
			spinStroke,
			TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Transparency = 1 }
		):Play()
		task.wait(0.32)
		if spinConn then spinConn:Disconnect() end
		if introOverlay.Parent then introOverlay:Destroy() end
		local function refit()
			main.Size = fitSize(winW, winH)
			placeMain(main.Position.X.Offset, main.Position.Y.Offset)
		end
		gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	end)

	-- Soft ambient corner glows matching KeySystem 100%
	local glowTop = make("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.08, 0, 0.05, 0),
		Size = UDim2.new(0, 320, 0, 220),
		BackgroundTransparency = 1,
		Image = Images.GLOW,
		ImageTransparency = 0.78,
		ZIndex = 0,
	}, main)
	bind(glowTop, "ImageColor3", "glow")

	local glowBot = make("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.92, 0, 0.95, 0),
		Size = UDim2.new(0, 340, 0, 220),
		BackgroundTransparency = 1,
		Image = Images.GLOW,
		ImageTransparency = 0.82,
		ZIndex = 0,
	}, main)
	bind(glowBot, "ImageColor3", "glow")

	-- Topbar (Image 4 style: Title + Subtitle + Version pill | Theme + Minimize + Close)
	local topbar = make("Frame", {
		Name = "Topbar",
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 2,
	}, main)

	local titleRow = make("Frame", {
		Position = UDim2.new(0, 14, 0, 0),
		Size = UDim2.new(1, -130, 1, 0),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, topbar)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, titleRow)

	local titleLbl = make("TextLabel", {
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Text = tostring(options.Title or "Ophyn Main UI"),
		TextSize = 14,
		TextColor3 = THEME.text,
		Font = Enum.Font.GothamBold,
		LayoutOrder = 1,
		ZIndex = 2,
	}, titleRow)
	bind(titleLbl, "TextColor3", "text")

	local subLbl = make("TextLabel", {
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Text = tostring(options.Subtitle or ""),
		TextSize = 13,
		TextColor3 = THEME.muted,
		Font = Enum.Font.Gotham,
		LayoutOrder = 2,
		ZIndex = 2,
	}, titleRow)
	subLbl.Visible = subLbl.Text ~= ""
	bind(subLbl, "TextColor3", "muted")

	if options.Version and tostring(options.Version) ~= "" then
		local pill = make("Frame", {
			Size = UDim2.new(0, 0, 0, 20),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = THEME.accent,
			BorderSizePixel = 0,
			LayoutOrder = 3,
			ZIndex = 2,
		}, titleRow)
		bind(pill, "BackgroundColor3", "accent")
		round(pill, 10)
		make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, pill)
		local verLbl = make("TextLabel", {
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Text = tostring(options.Version),
			TextSize = 11,
			TextColor3 = contrastOn(THEME.accent),
			Font = Enum.Font.GothamBold,
			ZIndex = 2,
		}, pill)
		onTheme(verLbl, function() verLbl.TextColor3 = contrastOn(THEME.accent) end)
	end

	-- Right controls: Theme (Moon icon), Minimize (-), Close/Unload (X)
	local controls = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0, 96, 0, 28),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, topbar)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, controls)

	local function topIconBtn(order, text, isMoon)
		local b = make("TextButton", {
			Size = UDim2.new(0, 28, 0, 28),
			BackgroundColor3 = THEME.btn,
			BackgroundTransparency = 1,
			Text = isMoon and "" or text,
			TextSize = 13,
			TextColor3 = THEME.muted,
			Font = Enum.Font.GothamMedium,
			AutoButtonColor = false,
			LayoutOrder = order,
			ZIndex = 3,
		}, controls)
		round(b, 7)
		if isMoon then
			local ic = make("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				Size = UDim2.new(0, 12, 0, 12),
				BackgroundTransparency = 1,
				Image = Images.MOON_ICON,
				ImageColor3 = THEME.muted,
				ZIndex = 4,
			}, b)
			bind(ic, "ImageColor3", "muted")
		else
			bind(b, "TextColor3", "muted")
		end
		b.MouseEnter:Connect(function() tween(b, 0.12, { BackgroundTransparency = 0 }) end)
		b.MouseLeave:Connect(function() tween(b, 0.12, { BackgroundTransparency = 1 }) end)
		bind(b, "BackgroundColor3", "btn")
		return b
	end

	local themeBtn = topIconBtn(1, "", true)
	local minBtn = topIconBtn(2, "-", false)
	local closeBtn = topIconBtn(3, "X", false)

	themeBtn.MouseButton1Click:Connect(function()
		themeIndex = (themeIndex % #PRESETS) + 1
		applyTheme(PRESETS[themeIndex])
	end)
	minBtn.MouseButton1Click:Connect(function()
		main.Visible = false
	end)

	-- Top divider (full width)
	local topDiv = make("Frame", {
		Position = UDim2.new(0, 0, 0, 44),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = THEME.stroke,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, main)
	bind(topDiv, "BackgroundColor3", "stroke")

	-- Sidebar (transparent for smooth corners)
	local SIDE_W = 156
	local sidebar = make("ScrollingFrame", {
		Position = UDim2.new(0, 0, 0, 45),
		Size = UDim2.new(0, SIDE_W, 1, -45),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = THEME.accent,
		ScrollBarImageTransparency = 0.35,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 2,
	}, main)
	bind(sidebar, "ScrollBarImageColor3", "accent")
	make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, sidebar)
	make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, sidebar)

	-- Vertical divider (full height)
	local sideDiv = make("Frame", {
		Position = UDim2.new(0, SIDE_W, 0, 45),
		Size = UDim2.new(0, 1, 1, -45),
		BackgroundColor3 = THEME.stroke,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, main)
	bind(sideDiv, "BackgroundColor3", "stroke")

	local contentArea = make("Frame", {
		Position = UDim2.new(0, SIDE_W + 1, 0, 45),
		Size = UDim2.new(1, -(SIDE_W + 1), 1, -45),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, main)

	-- Dragging
	local dragging, dragStart, startPos = false, nil, nil
	topbar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = main.Position
		end
	end)
	track(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - dragStart
			placeMain(startPos.X.Offset + d.X, startPos.Y.Offset + d.Y)
		end
	end))
	track(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))

	-- Resizing (460x280 .. 760x520)
	local resizeGrip = make("TextButton", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -3, 1, -3),
		Size = UDim2.new(0, 18, 0, 18),
		BackgroundTransparency = 1,
		Text = "◢",
		TextSize = 11,
		TextColor3 = THEME.muted,
		TextTransparency = 0.45,
		AutoButtonColor = false,
		ZIndex = 10,
	}, main)
	bind(resizeGrip, "TextColor3", "muted")
	local resizing, rStart, rSize = false, nil, nil
	resizeGrip.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			resizing = true
			rStart = input.Position
			rSize = main.Size
		end
	end)
	track(UserInputService.InputChanged:Connect(function(input)
		if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - rStart
			main.Size = fitSize(rSize.X.Offset + d.X, rSize.Y.Offset + d.Y)
			winW, winH = main.Size.X.Offset, main.Size.Y.Offset
			placeMain(main.Position.X.Offset, main.Position.Y.Offset)
		end
	end))
	track(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			resizing = false
		end
	end))

	-- Floating Toggle Button (Mobile / Touch friendly, shown when main UI is hidden)
	local rawToggleIcon = options.ToggleIcon or options.Logo or env.__OphynLogo
	local toggleIcon = nil
	if rawToggleIcon and tostring(rawToggleIcon) ~= "" then
		local s = tostring(rawToggleIcon)
		toggleIcon = s:match("^%d+$") and ("rbxassetid://" .. s) or s
	end

	local fab = make("TextButton", {
		Name = "FloatingToggle",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(0, 16, 0.5, -30),
		Size = UDim2.new(0, 60, 0, 60),
		BackgroundColor3 = THEME.card,
		BackgroundTransparency = toggleIcon and 1 or 0,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = toggleIcon and "" or "UI",
		TextSize = 14,
		TextColor3 = THEME.accent,
		FontFace = FONT_BOLD,
		Visible = false,
		ZIndex = 95,
	}, gui)
	if toggleIcon then
		make("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			Image = toggleIcon,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 96,
		}, fab)
	else
		bind(fab, "BackgroundColor3", "card")
		bind(fab, "TextColor3", "accent")
		local fabStroke = round(fab, 28, THEME.accent)
		bind(fabStroke, "Color", "accent")
	end

	local fabDragging, fabMoved = false, false
	local fabStart, fabOrigin
	track(fab.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			fabDragging = true
			fabMoved = false
			fabStart = input.Position
			fabOrigin = fab.Position
		end
	end))
	track(UserInputService.InputChanged:Connect(function(input)
		if fabDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - fabStart
			if delta.Magnitude > 6 then
				fabMoved = true
			end
			local area = gui.AbsoluteSize
			local pad = 5
			local w, h = fab.AbsoluteSize.X, fab.AbsoluteSize.Y
			local newX = math.clamp(fabOrigin.X.Offset + delta.X, pad, math.max(pad, area.X - w - pad))
			local newY = math.clamp((area.Y * fabOrigin.Y.Scale) + fabOrigin.Y.Offset + delta.Y, pad, math.max(pad, area.Y - h - pad))
			fab.Position = UDim2.new(0, newX, 0, newY)
		end
	end))
	track(UserInputService.InputEnded:Connect(function(input)
		if fabDragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			fabDragging = false
			if not fabMoved then
				main.Visible = true
			end
		end
	end))

	local savedFab = cfg:Get("__floatingToggle", nil)
	local fabEnabled
	if type(savedFab) == "boolean" then
		fabEnabled = savedFab
	else
		fabEnabled = options.FloatingToggle ~= false
	end

	local function updateFabVisibility()
		fab.Visible = fabEnabled and not main.Visible
	end

	track(main:GetPropertyChangedSignal("Visible"):Connect(updateFabVisibility))

	-- Hide / Show keybind (default LeftControl)
	track(UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == toggleKey then
			main.Visible = not main.Visible
		end
	end))

	local window = { Gui = gui, Config = cfg, Unloaded = false }

	-- Toast notification stack (uses active MainUI THEME)
	local notifHolder = make("Frame", {
		Name = "Notifications",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.new(0, 270, 0, 300),
		BackgroundTransparency = 1,
		ZIndex = 80,
	}, gui)
	make("UIListLayout", {
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, notifHolder)

	function window:Notify(title, desc, duration)
		local dur = tonumber(duration) or 3
		local toast = make("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = THEME.card,
			BackgroundTransparency = 0.08,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 81,
		}, notifHolder)
		round(toast, 9, THEME.stroke)

		-- Left accent bar
		make("Frame", {
			Position = UDim2.new(0, 6, 0, 8),
			Size = UDim2.new(0, 3, 1, -20),
			BackgroundColor3 = THEME.accent,
			BorderSizePixel = 0,
			ZIndex = 83,
		}, toast)

		local inner = make("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 82,
		}, toast)
		make("UIPadding", {
			PaddingTop = UDim.new(0, 8),
			PaddingBottom = UDim.new(0, 12),
			PaddingLeft = UDim.new(0, 18),
			PaddingRight = UDim.new(0, 12),
		}, inner)
		make("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, inner)
		make("TextLabel", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Text = tostring(title or "Notice"),
			TextSize = 13,
			TextColor3 = THEME.text,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.GothamBold,
			LayoutOrder = 1,
			ZIndex = 82,
		}, inner)
		if desc and tostring(desc) ~= "" then
			make("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Text = tostring(desc),
				TextSize = 12,
				TextColor3 = THEME.muted,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.Gotham,
				LayoutOrder = 2,
				ZIndex = 82,
			}, inner)
		end

		-- Bottom countdown progress bar
		local progTrack = make("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 10, 1, -4),
			Size = UDim2.new(1, -20, 0, 3),
			BackgroundColor3 = THEME.btn,
			BorderSizePixel = 0,
			ZIndex = 82,
		}, toast)
		round(progTrack, 2)
		local progFill = make("Frame", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = THEME.accent,
			BorderSizePixel = 0,
			ZIndex = 83,
		}, progTrack)
		round(progFill, 2)
		TweenService:Create(progFill, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 1, 0) }):Play()

		task.delay(dur, function()
			if toast and toast.Parent then
				toast:Destroy()
			end
		end)
		return toast
	end

	function window:IsUnloaded()
		return unloaded
	end
	function window:OnUnload(fn)
		if type(fn) == "function" then
			table.insert(unloadCallbacks, fn)
		end
		return self
	end
	function window:SetFloatingToggle(enabled)
		fabEnabled = enabled == true
		cfg:Set("__floatingToggle", fabEnabled)
		updateFabVisibility()
		return self
	end

	function window:GetFloatingToggle()
		return fabEnabled
	end

	function window:SetVisible(v)
		main.Visible = v == true
		updateFabVisibility()
		return self
	end

	function window:IsVisible()
		return main.Visible
	end

	function window:Toggle()
		return self:SetVisible(not main.Visible)
	end

	function window:SetTitle(s)
		titleLbl.Text = tostring(s or "")
		return self
	end

	function window:SetSubtitle(s)
		subLbl.Text = tostring(s or "")
		subLbl.Visible = subLbl.Text ~= ""
		return self
	end

	function window:GetTheme()
		return PRESETS[themeIndex] and PRESETS[themeIndex].name or ""
	end

	function window:SetTheme(name)
		local target = tostring(name or ""):lower()
		for idx, p in ipairs(PRESETS) do
			if p.name:lower() == target then
				themeIndex = idx
				applyTheme(p)
				return true
			end
		end
		return false
	end

	function window:Dialog(opts)
		opts = type(opts) == "table" and opts or {}
		local overlay = make("Frame", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			ZIndex = 90,
		}, main)
		local box = make("Frame", {
			Size = UDim2.new(0, 320, 0, 150),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			BackgroundColor3 = THEME.card,
			BorderSizePixel = 0,
			ZIndex = 91,
		}, overlay)
		bind(round(box, 10, THEME.stroke), "Color", "stroke")
		bind(box, "BackgroundColor3", "card")

		local dTitle = make("TextLabel", {
			Size = UDim2.new(1, -28, 0, 26),
			Position = UDim2.new(0, 14, 0, 14),
			BackgroundTransparency = 1,
			Text = tostring(opts.Title or "Confirm"),
			TextSize = 15,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.GothamBold,
			ZIndex = 92,
		}, box)

		bind(dTitle, "TextColor3", "text")

		local dDesc = make("TextLabel", {
			Size = UDim2.new(1, -28, 0, 52),
			Position = UDim2.new(0, 14, 0, 42),
			BackgroundTransparency = 1,
			Text = tostring(opts.Desc or "Are you sure?"),
			TextSize = 12,
			TextColor3 = THEME.muted,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Font = Enum.Font.Gotham,
			ZIndex = 92,
		}, box)

		bind(dDesc, "TextColor3", "muted")

		local cancelBtn = make("TextButton", {
			Size = UDim2.new(0, 138, 0, 32),
			Position = UDim2.new(0, 14, 1, -46),
			BackgroundColor3 = THEME.btn,
			Text = tostring(opts.CancelText or "Cancel"),
			TextSize = 13,
			TextColor3 = THEME.text,
			Font = Enum.Font.GothamMedium,
			AutoButtonColor = false,
			ZIndex = 92,
		}, box)
		round(cancelBtn, 7)
		bind(cancelBtn, "BackgroundColor3", "btn")
		bind(cancelBtn, "TextColor3", "text")

		local confirmBtn = make("TextButton", {
			Size = UDim2.new(0, 138, 0, 32),
			Position = UDim2.new(1, -152, 1, -46),
			BackgroundColor3 = THEME.accent,
			Text = tostring(opts.ConfirmText or "Confirm"),
			TextSize = 13,
			TextColor3 = contrastOn(THEME.accent),
			Font = Enum.Font.GothamBold,
			AutoButtonColor = false,
			ZIndex = 92,
		}, box)
		round(confirmBtn, 7)
		bind(confirmBtn, "BackgroundColor3", "accent")
		onTheme(confirmBtn, function() confirmBtn.TextColor3 = contrastOn(THEME.accent) end)

		local closed = false
		local function close()
			if closed then return end
			closed = true
			if overlay and overlay.Parent then overlay:Destroy() end
		end

		cancelBtn.MouseButton1Click:Connect(function()
			close()
			if type(opts.OnCancel) == "function" then pcall(opts.OnCancel) end
		end)
		confirmBtn.MouseButton1Click:Connect(function()
			close()
			if type(opts.OnConfirm) == "function" then pcall(opts.OnConfirm) end
		end)

		return { Close = close, Frame = overlay }
	end

	function window:Unload()
		if unloaded then
			return
		end
		unloaded = true
		window.Unloaded = true
		for _, fn in ipairs(unloadCallbacks) do
			pcall(fn)
		end
		for _, c in ipairs(connections) do
			pcall(function() c:Disconnect() end)
		end
		if gui and gui.Parent then
			gui:Destroy()
		end
		if env.__OphynMainUI == window then
			env.__OphynMainUI = nil
		end
	end

	closeBtn.MouseButton1Click:Connect(function()
		window:Unload()
	end)

	env.__OphynMainUI = window

	local tabs = {}
	function window:Tab(props)
		props = type(props) == "table" and props or { Title = props }
		local order = #tabs + 1

		local btn = make("TextButton", {
			Size = UDim2.new(1, 0, 0, 32),
			BackgroundColor3 = THEME.btn,
			BackgroundTransparency = 1,
			Text = "  " .. tostring(props.Title or ("Tab " .. order)),
			TextSize = 13,
			TextColor3 = THEME.muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Font = Enum.Font.GothamMedium,
			AutoButtonColor = false,
			LayoutOrder = order,
			ZIndex = 2,
		}, sidebar)
		bind(btn, "BackgroundColor3", "btn")
		round(btn, 7)

		local icon = nil
		local iconValue = tostring(props.Icon or "")
		if iconValue ~= "" then
			btn.Text = tostring(props.Title or ("Tab " .. order))
			make("UIPadding", { PaddingLeft = UDim.new(0, 28) }, btn)
			icon = make("ImageLabel", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, -20, 0.5, 0),
				Size = UDim2.new(0, 14, 0, 14),
				BackgroundTransparency = 1,
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 3,
			}, btn)
			Lucide.apply(icon, iconValue:match("^%d+$") and ("rbxassetid://" .. iconValue) or iconValue)
		end
		local tintIcon = icon ~= nil and Lucide.isName(iconValue)

		local scroll = make("ScrollingFrame", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 8,
			ScrollBarImageColor3 = THEME.accent,
			ScrollBarImageTransparency = 0,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Visible = false,
			ZIndex = 2,
		}, contentArea)
		bind(scroll, "ScrollBarImageColor3", "accent")
		make("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 18) }, scroll)
		make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)

		local elemOrder = 0
		local function nextOrder()
			elemOrder = elemOrder + 1
			return elemOrder
		end

		local function select()
			for _, t in ipairs(tabs) do
				t.scroll.Visible = t.btn == btn
				t.paint()
			end
		end

		btn.MouseButton1Click:Connect(select)
		local tabEntry = { btn = btn, scroll = scroll, title = tostring(props.Title or ("Tab " .. order)), select = select }
		function tabEntry.paint()
			local on = tabEntry.scroll.Visible
			local color = on and THEME.text or THEME.muted
			btn.BackgroundTransparency = on and 0 or 1
			btn.TextColor3 = color
			if tintIcon then icon.ImageColor3 = color end
		end
		onTheme(btn, tabEntry.paint)
		table.insert(tabs, tabEntry)
		if #tabs == 1 then
			select()
		end

		function window:SelectTab(tabOrTitle)
			for _, t in ipairs(tabs) do
				if t == tabOrTitle or t.title:lower() == tostring(tabOrTitle):lower() then
					t.select()
					return true
				end
			end
			return false
		end

		local tab = {}

		-- Popups live outside `main`, so hiding the window, tab, SubTab or element must close them
		local function closeWhenHidden(holder, popup, close)
			for _, inst in ipairs({ main, tabEntry.scroll, scroll, holder }) do
				trackFor(holder, inst:GetPropertyChangedSignal("Visible"):Connect(function()
					if popup.Visible and not inst.Visible then close() end
				end))
			end
		end

		function tab:Label(p)
			p = type(p) == "table" and p or { Text = p }
			local lbl = make("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Text = tostring(p.Text or ""),
				TextSize = tonumber(p.TextSize) or 12,
				TextColor3 = p.Color or THEME.muted,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = p.Bold and Enum.Font.GothamBold or Enum.Font.Gotham,
				LayoutOrder = nextOrder(),
			}, scroll)
			if not p.Color then bind(lbl, "TextColor3", "muted") end
			local obj = { Frame = lbl }
			function obj:SetText(s) lbl.Text = tostring(s) return self end
			obj.Set = obj.SetText
			function obj:SetVisible(v) lbl.Visible = v == true return self end
			function obj:Destroy() lbl:Destroy() end
			return obj
		end

		function tab:Paragraph(p)
			p = type(p) == "table" and p or {}
			local card = make("Frame", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = THEME.card,
				BorderSizePixel = 0,
				LayoutOrder = nextOrder(),
			}, scroll)
			bind(card, "BackgroundColor3", "card")
			local st = round(card, 9, THEME.stroke)
			bind(st, "Color", "stroke")
			make("UIPadding", { PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, card)
			make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, card)

			local tLbl = make("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Text = tostring(p.Title or ""),
				TextSize = 13,
				TextColor3 = THEME.text,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamBold,
				LayoutOrder = 1,
			}, card)
			bind(tLbl, "TextColor3", "text")
			local dLbl = make("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Text = tostring(p.Desc or ""),
				TextSize = 12,
				TextColor3 = THEME.muted,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.Gotham,
				LayoutOrder = 2,
			}, card)
			bind(dLbl, "TextColor3", "muted")
			local obj = { Frame = card }
			function obj:SetTitle(s) tLbl.Text = tostring(s) return self end
			function obj:SetDesc(s) dLbl.Text = tostring(s) return self end
			function obj:SetVisible(v) card.Visible = v == true return self end
			function obj:Destroy() card:Destroy() end
			return obj
		end

		function tab:Button(p)
			p = type(p) == "table" and p or { Title = p }
			local btnEl = make("TextButton", {
				Size = UDim2.new(1, 0, 0, 34),
				BackgroundColor3 = THEME.card,
				Text = tostring(p.Title or "Button"),
				TextSize = 13,
				TextColor3 = THEME.text,
				Font = Enum.Font.GothamBold,
				AutoButtonColor = false,
				LayoutOrder = nextOrder(),
			}, scroll)
			bind(btnEl, "BackgroundColor3", "card")
			bind(btnEl, "TextColor3", "text")
			local st = round(btnEl, 9, THEME.stroke)
			bind(st, "Color", "stroke")
			btnEl.MouseEnter:Connect(function() tween(btnEl, 0.12, { BackgroundColor3 = THEME.btnHover }) end)
			btnEl.MouseLeave:Connect(function() tween(btnEl, 0.12, { BackgroundColor3 = THEME.card }) end)
			btnEl.MouseButton1Click:Connect(function()
				if not unloaded and type(p.Callback) == "function" then
					task.spawn(p.Callback)
				end
			end)
			local obj = { Frame = btnEl }
			function obj:SetTitle(s) btnEl.Text = tostring(s) return self end
			function obj:SetVisible(v) btnEl.Visible = v == true return self end
			function obj:Destroy() btnEl:Destroy() end
			return obj
		end

		function tab:Toggle(p)
			p = type(p) == "table" and p or {}
			local flag = (p.Save ~= false) and (p.Flag or p.Title) or nil
			local saved = nil
			if flag then
				saved = cfg:Get(flag, nil)
			end
			local val
			if type(saved) == "boolean" then
				val = saved
			else
				val = p.Default == true
			end

			local row = make("TextButton", {
				Size = UDim2.new(1, 0, 0, 44),
				BackgroundColor3 = THEME.card,
				Text = "",
				AutoButtonColor = false,
				LayoutOrder = nextOrder(),
			}, scroll)
			bind(row, "BackgroundColor3", "card")
			local st = round(row, 9, THEME.stroke)
			bind(st, "Color", "stroke")

			local tLbl = make("TextLabel", {
				Position = UDim2.new(0, 12, 0, 0),
				Size = UDim2.new(1, -64, 1, 0),
				BackgroundTransparency = 1,
				Text = tostring(p.Title or "Toggle"),
				TextSize = 13,
				TextColor3 = THEME.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamBold,
			}, row)
			bind(tLbl, "TextColor3", "text")

			local sw = make("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.new(0, 38, 0, 20),
				BackgroundColor3 = val and THEME.accent or THEME.btn,
				BorderSizePixel = 0,
			}, row)
			round(sw, 10)
			local knob = make("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = val and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
				Size = UDim2.new(0, 14, 0, 14),
				BackgroundColor3 = val and contrastOn(THEME.accent) or Color3.new(1, 1, 1),
				BorderSizePixel = 0,
			}, sw)
			round(knob, 7)

			local function apply(v, fire)
				val = v == true
				if flag then cfg:Set(flag, val) end
				tween(sw, 0.15, { BackgroundColor3 = val and THEME.accent or THEME.btn })
				tween(knob, 0.15, {
					Position = val and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
					BackgroundColor3 = val and contrastOn(THEME.accent) or Color3.new(1, 1, 1),
				})
				if fire and not unloaded and type(p.Callback) == "function" then
					task.spawn(p.Callback, val)
				end
			end
			onTheme(sw, function()
				tween(sw, 0.25, { BackgroundColor3 = val and THEME.accent or THEME.btn })
				tween(knob, 0.25, { BackgroundColor3 = val and contrastOn(THEME.accent) or Color3.new(1, 1, 1) })
			end)
			row.MouseButton1Click:Connect(function() apply(not val, true) end)
			local obj = { Frame = row }
			function obj:Get() return val end
			function obj:Set(v) apply(v, true) return self end
			function obj:SetVisible(v) row.Visible = v == true return self end
			function obj:Destroy() row:Destroy() end
			return obj
		end

		function tab:Dropdown(p)
			p = type(p) == "table" and p or {}
			local values = type(p.Values) == "table" and p.Values or {}
			local isMulti = p.Multi == true
			local flag = (p.Save ~= false) and (p.Flag or p.Title) or nil
			local saved = flag and cfg:Get(flag, nil) or nil

			local selected = {}
			local cur = nil
			if isMulti then
				local initList = type(saved) == "table" and saved or (type(p.Default) == "table" and p.Default or {})
				for _, v in ipairs(initList) do
					selected[tostring(v)] = true
				end
			else
				cur = saved ~= nil and saved or (p.Default ~= nil and p.Default or values[1])
			end

			local function getSelectedArray()
				local arr = {}
				for _, v in ipairs(values) do
					if selected[tostring(v)] then
						table.insert(arr, v)
					end
				end
				return arr
			end

			local function formatDisplay()
				if isMulti then
					local arr = getSelectedArray()
					if #arr == 0 then return "None" end
					if #arr <= 2 then return table.concat(arr, ", ") end
					return tostring(#arr) .. " selected"
				end
				return cur ~= nil and tostring(cur) or "None"
			end

			local holder = make("Frame", {
				Size = UDim2.new(1, 0, 0, 38),
				BackgroundColor3 = THEME.card,
				BorderSizePixel = 0,
				LayoutOrder = nextOrder(),
			}, scroll)
			bind(holder, "BackgroundColor3", "card")
			local st = round(holder, 9, THEME.stroke)
			bind(st, "Color", "stroke")

			local hdr = make("TextButton", {
				Size = UDim2.new(1, 0, 1, 0),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
			}, holder)
			local tLbl = make("TextLabel", {
				Position = UDim2.new(0, 12, 0, 0),
				Size = UDim2.new(0.48, 0, 1, 0),
				BackgroundTransparency = 1,
				Text = tostring(p.Title or "Dropdown"),
				TextSize = 13,
				TextColor3 = THEME.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamBold,
			}, hdr)
			bind(tLbl, "TextColor3", "text")
			local valLbl = make("TextLabel", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -26, 0, 0),
				Size = UDim2.new(0.46, 0, 1, 0),
				BackgroundTransparency = 1,
				Text = formatDisplay(),
				TextSize = 12,
				TextColor3 = THEME.muted,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Font = Enum.Font.Gotham,
			}, hdr)
			bind(valLbl, "TextColor3", "muted")
			local chevron = make("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.new(0, 12, 0, 12),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
			}, hdr)
			local chevTop = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, -2.5),
				Size = UDim2.new(0, 6, 0, 1.8),
				Rotation = 45,
				BackgroundColor3 = THEME.muted,
				BorderSizePixel = 0,
			}, chevron)
			round(chevTop, 1)
			local chevBot = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, 2.5),
				Size = UDim2.new(0, 6, 0, 1.8),
				Rotation = -45,
				BackgroundColor3 = THEME.muted,
				BorderSizePixel = 0,
			}, chevron)
			round(chevBot, 1)
			onTheme(chevron, function()
				local col = open and THEME.accent or THEME.muted
				tween(chevTop, 0.2, { BackgroundColor3 = col })
				tween(chevBot, 0.2, { BackgroundColor3 = col })
			end)

			-- Floating popup overlay (never stretches parent UI)
			local POP_W, POP_MAX_H = 220, 260
			local popup = make("Frame", {
				Name = "DropdownPopup",
				Size = UDim2.new(0, POP_W, 0, POP_MAX_H),
				BackgroundColor3 = THEME.card,
				BorderSizePixel = 0,
				Visible = false,
				ZIndex = 50,
				ClipsDescendants = true,
			}, gui)
			bind(popup, "BackgroundColor3", "card")
			local pst = round(popup, 10, THEME.stroke)
			bind(pst, "Color", "stroke")

			local searchBox = make("TextBox", {
				Position = UDim2.new(0, 8, 0, 8),
				Size = UDim2.new(1, -16, 0, 28),
				BackgroundColor3 = THEME.btn,
				Text = "",
				PlaceholderText = "Search...",
				TextSize = 12,
				TextColor3 = THEME.text,
				PlaceholderColor3 = THEME.muted,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.Gotham,
				ClearTextOnFocus = false,
				ZIndex = 51,
			}, popup)
			bind(searchBox, "BackgroundColor3", "btn")
			bind(searchBox, "TextColor3", "text")
			bind(searchBox, "PlaceholderColor3", "muted")
			local sbs = round(searchBox, 6, THEME.stroke)
			bind(sbs, "Color", "stroke")
			make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 24) }, searchBox)

			local clearBtn = make("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0, 22),
				Size = UDim2.new(0, 18, 0, 18),
				BackgroundTransparency = 1,
				Text = "×",
				TextSize = 14,
				TextColor3 = THEME.muted,
				Font = Enum.Font.GothamBold,
				Visible = false,
				ZIndex = 52,
			}, popup)
			bind(clearBtn, "TextColor3", "muted")

			local emptyLbl = make("TextLabel", {
				Size = UDim2.new(1, 0, 0, 32),
				BackgroundTransparency = 1,
				Text = "No matches",
				TextSize = 12,
				TextColor3 = THEME.muted,
				Font = Enum.Font.Gotham,
				Visible = false,
				LayoutOrder = 999999,
				ZIndex = 52,
			}, list)
			bind(emptyLbl, "TextColor3", "muted")

			local list = make("ScrollingFrame", {
				Position = UDim2.new(0, 0, 0, 42),
				Size = UDim2.new(1, 0, 1, -46),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ScrollBarThickness = 5,
				ScrollBarImageColor3 = THEME.accent,
				ScrollBarImageTransparency = 0.2,
				CanvasSize = UDim2.new(0, 0, 0, 0),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ZIndex = 51,
			}, popup)
			bind(list, "ScrollBarImageColor3", "accent")
			make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 6) }, list)
			make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)

			local open = false
			local function closePopup()
				open = false
				popup.Visible = false
				tween(chevron, 0.16, { Rotation = 0 })
				tween(chevTop, 0.16, { BackgroundColor3 = THEME.muted })
				tween(chevBot, 0.16, { BackgroundColor3 = THEME.muted })
			end

			local function placePopup()
				local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
				local h = math.min(POP_MAX_H, math.max(96, 48 + #values * 32))
				local x = main.AbsolutePosition.X + main.AbsoluteSize.X + 8
				if x + POP_W > vp.X - 10 then
					x = main.AbsolutePosition.X - POP_W - 8
				end
				if x < 10 then
					x = math.clamp(holder.AbsolutePosition.X, 10, math.max(10, vp.X - POP_W - 10))
				end
				local y = holder.AbsolutePosition.Y
				if y + h > vp.Y - 12 then
					y = holder.AbsolutePosition.Y + holder.AbsoluteSize.Y - h
				end
				y = math.clamp(y, 12, math.max(12, vp.Y - h - 12))
				popup.Size = UDim2.new(0, POP_W, 0, h)
				popup.Position = UDim2.new(0, x, 0, y)
			end

			local function fireCallback()
				if not unloaded and type(p.Callback) == "function" then
					task.spawn(p.Callback, isMulti and getSelectedArray() or cur)
				end
			end

			local function rebuild(opts)
				if opts then values = type(opts) == "table" and opts or {} end
				for _, c in ipairs(list:GetChildren()) do
					if c:IsA("TextButton") then c:Destroy() end
				end
				local query = (searchBox.Text or ""):lower()
				local shown = 0
				local firstSelIdx = nil
				for i, opt in ipairs(values) do
					local label = tostring(opt)
					if query == "" or label:lower():find(query, 1, true) then
						shown += 1
						local isSel = isMulti and selected[label] == true or (not isMulti and tostring(cur) == label)
						if isSel and not firstSelIdx then firstSelIdx = shown end
						local b = make("TextButton", {
							Size = UDim2.new(1, 0, 0, 28),
							BackgroundColor3 = THEME.btn,
							Text = label,
							TextSize = 12,
							TextColor3 = isSel and THEME.accent or THEME.text,
							TextXAlignment = Enum.TextXAlignment.Left,
							Font = isSel and Enum.Font.GothamBold or Enum.Font.Gotham,
							AutoButtonColor = false,
							LayoutOrder = i,
							ZIndex = 52,
						}, list)
						round(b, 6)
						make("UIPadding", { PaddingLeft = UDim.new(0, isMulti and 26 or 12), PaddingRight = UDim.new(0, 8) }, b)
						if isSel then
							local bar = make("Frame", {
								AnchorPoint = Vector2.new(0, 0.5),
								Position = UDim2.new(0, isMulti and -22 or -8, 0.5, 0),
								Size = UDim2.new(0, 3, 0, 14),
								BackgroundColor3 = THEME.accent,
								BorderSizePixel = 0,
								ZIndex = 53,
							}, b)
							round(bar, 2)
						end
						if isMulti then
							local box = make("Frame", {
								AnchorPoint = Vector2.new(0, 0.5),
								Position = UDim2.new(0, -18, 0.5, 0),
								Size = UDim2.new(0, 12, 0, 12),
								BackgroundColor3 = isSel and THEME.accent or THEME.card,
								BorderSizePixel = 0,
								ZIndex = 53,
							}, b)
							round(box, 3, isSel and THEME.accent or THEME.stroke)
						end
						b.MouseButton1Click:Connect(function()
							if isMulti then
								selected[label] = not selected[label]
								if flag then cfg:Set(flag, getSelectedArray()) end
								valLbl.Text = formatDisplay()
								rebuild()
								fireCallback()
							else
								cur = opt
								if flag then cfg:Set(flag, cur) end
								valLbl.Text = formatDisplay()
								closePopup()
								fireCallback()
							end
						end)
					end
				end
				emptyLbl.Visible = (shown == 0)
				if open and firstSelIdx and query == "" then
					list.CanvasPosition = Vector2.new(0, math.max(0, (firstSelIdx - 2) * 32))
				end
			end

			clearBtn.MouseButton1Click:Connect(function()
				searchBox.Text = ""
			end)

			searchBox:GetPropertyChangedSignal("Text"):Connect(function()
				clearBtn.Visible = (searchBox.Text ~= "")
				if open then rebuild() end
			end)

			hdr.MouseButton1Click:Connect(function()
				if open then
					closePopup()
				else
					searchBox.Text = ""
					clearBtn.Visible = false
					placePopup()
					open = true
					popup.Visible = true
					rebuild()
					tween(chevron, 0.16, { Rotation = 90 })
					tween(chevTop, 0.16, { BackgroundColor3 = THEME.accent })
					tween(chevBot, 0.16, { BackgroundColor3 = THEME.accent })
				end
			end)

			closeWhenHidden(holder, popup, closePopup)

			trackFor(holder, UserInputService.InputBegan:Connect(function(input)
				if not open then return end
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					local pos = input.Position
					local inPop = pos.X >= popup.AbsolutePosition.X and pos.X <= popup.AbsolutePosition.X + popup.AbsoluteSize.X
						and pos.Y >= popup.AbsolutePosition.Y and pos.Y <= popup.AbsolutePosition.Y + popup.AbsoluteSize.Y
					local inHdr = pos.X >= hdr.AbsolutePosition.X and pos.X <= hdr.AbsolutePosition.X + hdr.AbsoluteSize.X
						and pos.Y >= hdr.AbsolutePosition.Y and pos.Y <= hdr.AbsolutePosition.Y + hdr.AbsoluteSize.Y
					if not inPop and not inHdr then
						closePopup()
					end
				end
			end))

			holder.Destroying:Connect(function()
				popup:Destroy()
			end)

			local obj = { Frame = holder, Popup = popup }
			function obj:Get()
				return isMulti and getSelectedArray() or cur
			end
			function obj:Set(v)
				if isMulti then
					selected = {}
					if type(v) == "table" then
						for _, item in ipairs(v) do selected[tostring(item)] = true end
					end
					if flag then cfg:Set(flag, getSelectedArray()) end
				else
					cur = v
					if flag then cfg:Set(flag, cur) end
				end
				valLbl.Text = formatDisplay()
				if open then rebuild() end
				fireCallback()
				return self
			end
			function obj:SetValues(opts)
				rebuild(opts)
				return self
			end
			function obj:SetVisible(v)
				holder.Visible = v == true
				return self
			end
			function obj:Destroy()
				popup:Destroy()
				holder:Destroy()
			end
			return obj
		end

		function tab:Slider(p)
			p = type(p) == "table" and p or {}
			local minV, maxV, step = tonumber(p.Min) or 0, tonumber(p.Max) or 100, tonumber(p.Step) or 1
			local flag = (p.Save ~= false) and (p.Flag or p.Title) or nil
			local saved = flag and tonumber(cfg:Get(flag, nil)) or nil
			local val = math.clamp(saved or tonumber(p.Default) or minV, minV, maxV)

			local holder = make("Frame", {
				Size = UDim2.new(1, 0, 0, 52),
				BackgroundColor3 = THEME.card,
				BorderSizePixel = 0,
				LayoutOrder = nextOrder(),
			}, scroll)
			bind(holder, "BackgroundColor3", "card")
			local st = round(holder, 9, THEME.stroke)
			bind(st, "Color", "stroke")
			make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, holder)

			local tLbl = make("TextLabel", {
				Size = UDim2.new(0.7, 0, 0, 16),
				BackgroundTransparency = 1,
				Text = tostring(p.Title or "Slider"),
				TextSize = 13,
				TextColor3 = THEME.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamBold,
			}, holder)
			bind(tLbl, "TextColor3", "text")
			local vBox = make("TextBox", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, 0, 0, -2),
				Size = UDim2.new(0, 56, 0, 20),
				BackgroundColor3 = THEME.btn,
				Text = tostring(val),
				TextSize = 12,
				TextColor3 = THEME.text,
				TextXAlignment = Enum.TextXAlignment.Center,
				Font = Enum.Font.GothamMedium,
				ClearTextOnFocus = false,
			}, holder)
			bind(vBox, "BackgroundColor3", "btn")
			bind(vBox, "TextColor3", "text")
			bind(round(vBox, 5, THEME.stroke), "Color", "stroke")

			local bar = make("Frame", {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 0, 1, -4),
				Size = UDim2.new(1, 0, 0, 8),
				BackgroundColor3 = THEME.btn,
				BorderSizePixel = 0,
				Active = true,
			}, holder)
			bind(bar, "BackgroundColor3", "btn")
			round(bar, 4)
			local initPct = maxV > minV and (val - minV) / (maxV - minV) or 0
			local fill = make("Frame", {
				Size = UDim2.new(initPct, 0, 1, 0),
				BackgroundColor3 = THEME.accent,
				BorderSizePixel = 0,
			}, bar)
			bind(fill, "BackgroundColor3", "accent")
			round(fill, 4)

			local knob = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(initPct, 0, 0.5, 0),
				Size = UDim2.new(0, 14, 0, 14),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				ZIndex = 3,
			}, bar)
			bind(round(knob, 7, THEME.accent), "Color", "accent")

			local draggingS = false
			local dragStartValue
			local function applyV(v, fire, saveNow)
				local num = tonumber(v) or val
				local snapped = math.floor(((num - minV) / step) + 0.5) * step + minV
				val = math.clamp(snapped, minV, maxV)
				vBox.Text = tostring(val)
				local pct = maxV > minV and (val - minV) / (maxV - minV) or 0
				fill.Size = UDim2.new(pct, 0, 1, 0)
				knob.Position = UDim2.new(pct, 0, 0.5, 0)
				if saveNow and flag then cfg:Set(flag, val) end
				if fire and not unloaded and type(p.Callback) == "function" then
					task.spawn(p.Callback, val)
				end
			end

			vBox.FocusLost:Connect(function()
				applyV(vBox.Text, true, true)
			end)
			local function fromX(x, saveNow)
				local rel = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
				applyV(minV + rel * (maxV - minV), false, saveNow)
			end
			bar.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragStartValue = val
					draggingS = true
					fromX(input.Position.X, false)
				end
			end)
			trackFor(holder, UserInputService.InputChanged:Connect(function(input)
				if draggingS and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					fromX(input.Position.X, false)
				end
			end))
			trackFor(holder, UserInputService.InputEnded:Connect(function(input)
				if draggingS and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
					draggingS = false
					if val ~= dragStartValue then applyV(val, true, true) end
				end
			end))

			local obj = { Frame = holder }
			function obj:Get() return val end
			function obj:Set(v) applyV(tonumber(v) or val, true, true) return self end
			function obj:SetVisible(v) holder.Visible = v == true return self end
			function obj:Destroy() holder:Destroy() end
			return obj
		end

		function tab:Textbox(p)
			p = type(p) == "table" and p or {}
			local flag = (p.Save ~= false) and (p.Flag or p.Title) or nil
			local saved = flag and cfg:Get(flag, nil) or nil
			local val = saved ~= nil and tostring(saved) or tostring(p.Default or "")

			local holder = make("Frame", {
				Size = UDim2.new(1, 0, 0, 56),
				BackgroundColor3 = THEME.card,
				BorderSizePixel = 0,
				LayoutOrder = nextOrder(),
			}, scroll)
			bind(holder, "BackgroundColor3", "card")
			local st = round(holder, 9, THEME.stroke)
			bind(st, "Color", "stroke")
			make("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, holder)

			local tLbl = make("TextLabel", {
				Size = UDim2.new(1, 0, 0, 16),
				BackgroundTransparency = 1,
				Text = tostring(p.Title or "Input"),
				TextSize = 13,
				TextColor3 = THEME.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamBold,
			}, holder)
			bind(tLbl, "TextColor3", "text")
			local box = make("TextBox", {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 0, 1, 0),
				Size = UDim2.new(1, 0, 0, 24),
				BackgroundColor3 = THEME.btn,
				Text = val,
				PlaceholderText = tostring(p.Placeholder or "Type here..."),
				TextSize = 12,
				TextColor3 = THEME.text,
				PlaceholderColor3 = THEME.muted,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.Gotham,
				ClearTextOnFocus = false,
			}, holder)
			bind(box, "BackgroundColor3", "btn")
			bind(box, "TextColor3", "text")
			bind(box, "PlaceholderColor3", "muted")
			local bst = round(box, 6, THEME.stroke)
			bind(bst, "Color", "stroke")
			make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, box)

			box.FocusLost:Connect(function(enter)
				val = box.Text
				if flag then cfg:Set(flag, val) end
				if not unloaded and type(p.Callback) == "function" then
					task.spawn(p.Callback, val, enter)
				end
			end)
			local obj = { Frame = holder }
			function obj:Get() return val end
			function obj:Set(s) val = tostring(s) box.Text = val if flag then cfg:Set(flag, val) end return self end
			function obj:SetVisible(v) holder.Visible = v == true return self end
			function obj:Destroy() holder:Destroy() end
			return obj
		end

		function tab:Section(title)
			local wrap = make("Frame", {
				Name = "Section",
				Size = UDim2.new(1, 0, 0, 22),
				BackgroundTransparency = 1,
				LayoutOrder = nextOrder(),
			}, scroll)
			local lbl = make("TextLabel", {
				Size = UDim2.new(0, 0, 1, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				Text = tostring(title or "Section"),
				TextSize = 12,
				TextColor3 = THEME.accent,
				Font = Enum.Font.GothamBold,
				TextXAlignment = Enum.TextXAlignment.Left,
			}, wrap)
			bind(lbl, "TextColor3", "accent")
			local div = make("Frame", {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 0, 1, 0),
				Size = UDim2.new(1, 0, 0, 1),
				BackgroundColor3 = THEME.stroke,
				BorderSizePixel = 0,
			}, wrap)
			bind(div, "BackgroundColor3", "stroke")
			local obj = { Frame = wrap }
			function obj:SetTitle(s) lbl.Text = tostring(s) return self end
			function obj:SetVisible(v) wrap.Visible = v == true return self end
			function obj:Destroy() wrap:Destroy() end
			return obj
		end

		function tab:Keybind(p)
			p = type(p) == "table" and p or {}
			local flag = (p.Save ~= false) and (p.Flag or p.Title) or nil
			local savedName = flag and cfg:Get(flag, nil) or nil
			local currentKey = (savedName and Enum.KeyCode[savedName]) or p.Default or toggleKey
			if p.IsToggleKey then
				toggleKey = currentKey
			end
			local listening = false

			local row = make("Frame", {
				Size = UDim2.new(1, 0, 0, 40),
				BackgroundColor3 = THEME.card,
				BorderSizePixel = 0,
				LayoutOrder = nextOrder(),
			}, scroll)
			bind(row, "BackgroundColor3", "card")
			local st = round(row, 9, THEME.stroke)
			bind(st, "Color", "stroke")

			local tLbl = make("TextLabel", {
				Position = UDim2.new(0, 12, 0, 0),
				Size = UDim2.new(0.6, 0, 1, 0),
				BackgroundTransparency = 1,
				Text = tostring(p.Title or "Keybind"),
				TextSize = 13,
				TextColor3 = THEME.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamBold,
			}, row)
			bind(tLbl, "TextColor3", "text")

			local keyBtn = make("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.new(0, 96, 0, 26),
				BackgroundColor3 = THEME.btn,
				Text = currentKey.Name,
				TextSize = 12,
				TextColor3 = THEME.text,
				Font = Enum.Font.GothamMedium,
				AutoButtonColor = false,
			}, row)
			bind(keyBtn, "BackgroundColor3", "btn")
			bind(keyBtn, "TextColor3", "text")
			bind(round(keyBtn, 6, THEME.stroke), "Color", "stroke")

			keyBtn.MouseButton1Click:Connect(function()
				listening = true
				keyBtn.Text = "Press key..."
			end)

			trackFor(row, UserInputService.InputBegan:Connect(function(input, gp)
				if listening and not gp and input.UserInputType == Enum.UserInputType.Keyboard then
					listening = false
					currentKey = input.KeyCode
					keyBtn.Text = currentKey.Name
					if flag then cfg:Set(flag, currentKey.Name) end
					if p.IsToggleKey then
						toggleKey = currentKey
					end
					if not unloaded and type(p.Callback) == "function" then
						task.spawn(p.Callback, currentKey)
					end
				end
			end))

			local obj = { Frame = row }
			function obj:Get() return currentKey end
			function obj:Set(kc)
				if typeof(kc) == "EnumItem" then
					currentKey = kc
					keyBtn.Text = kc.Name
					if p.IsToggleKey then
						toggleKey = kc
					end
					if flag then cfg:Set(flag, kc.Name) end
				end
				return self
			end
			function obj:SetVisible(v) row.Visible = v == true return self end
			function obj:Destroy() row:Destroy() end
			return obj
		end

		function tab:ColorPicker(p)
			p = type(p) == "table" and p or {}
			local flag = (p.Save ~= false) and (p.Flag or p.Title) or nil
			local saved = flag and cfg:Get(flag, nil) or nil
			local color = typeof(p.Default) == "Color3" and p.Default or THEME.accent
			if type(saved) == "table" and saved.r and saved.g and saved.b then
				color = Color3.fromRGB(saved.r, saved.g, saved.b)
			end
			local SWATCHES = {
				Color3.fromRGB(239, 68, 68),
				Color3.fromRGB(249, 115, 22),
				Color3.fromRGB(245, 158, 11),
				Color3.fromRGB(234, 179, 8),
				Color3.fromRGB(34, 197, 94),
				Color3.fromRGB(20, 184, 166),
				Color3.fromRGB(14, 165, 233),
				Color3.fromRGB(59, 130, 246),
				Color3.fromRGB(168, 85, 247),
				Color3.fromRGB(236, 72, 153),
				Color3.fromRGB(244, 244, 245),
				Color3.fromRGB(113, 113, 122),
			}
			local idx = 1

			local row = make("Frame", {
				Size = UDim2.new(1, 0, 0, 40),
				BackgroundColor3 = THEME.card,
				BorderSizePixel = 0,
				LayoutOrder = nextOrder(),
			}, scroll)
			bind(row, "BackgroundColor3", "card")
			local st = round(row, 9, THEME.stroke)
			bind(st, "Color", "stroke")

			local tLbl = make("TextLabel", {
				Position = UDim2.new(0, 12, 0, 0),
				Size = UDim2.new(0.65, 0, 1, 0),
				BackgroundTransparency = 1,
				Text = tostring(p.Title or "Color"),
				TextSize = 13,
				TextColor3 = THEME.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamBold,
			}, row)
			bind(tLbl, "TextColor3", "text")

			local swatch = make("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.new(0, 48, 0, 24),
				BackgroundColor3 = color,
				Text = "",
				AutoButtonColor = false,
			}, row)
			bind(round(swatch, 6, THEME.stroke), "Color", "stroke")

			-- Floating standard HSV ColorPicker popup (2D SV box + Hue rainbow + Hex + circle swatches)
			local cpOpen = false
			local cpPop = make("Frame", {
				Name = "ColorPickerPopup",
				Size = UDim2.new(0, 232, 0, 248),
				BackgroundColor3 = THEME.card,
				BorderSizePixel = 0,
				Visible = false,
				ZIndex = 60,
			}, gui)
			bind(cpPop, "BackgroundColor3", "card")
			local cpSt = round(cpPop, 12, THEME.stroke)
			bind(cpSt, "Color", "stroke")

			local curH, curS, curV = color:ToHSV()

			-- 2D SV gradient canvas
			local svBox = make("Frame", {
				Position = UDim2.new(0, 10, 0, 10),
				Size = UDim2.new(1, -20, 0, 120),
				BackgroundColor3 = Color3.fromHSV(curH, 1, 1),
				BorderSizePixel = 0,
				Active = true,
				ClipsDescendants = true,
				ZIndex = 61,
			}, cpPop)
			round(svBox, 8)
			local whiteLayer = make("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 62 }, svBox)
			make("UIGradient", {
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
			}, whiteLayer)
			local blackLayer = make("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 63 }, svBox)
			make("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }),
			}, blackLayer)
			local svKnob = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(curS, 0, 1 - curV, 0),
				Size = UDim2.new(0, 14, 0, 14),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = 64,
			}, svBox)
			round(svKnob, 7, Color3.new(1, 1, 1))

			-- Rainbow Hue bar
			local hueBar = make("Frame", {
				Position = UDim2.new(0, 10, 0, 138),
				Size = UDim2.new(1, -20, 0, 12),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				Active = true,
				ZIndex = 61,
			}, cpPop)
			round(hueBar, 6)
			make("UIGradient", {
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
					ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
					ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
					ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
					ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
					ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
					ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
				}),
			}, hueBar)
			local hueKnob = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(curH, 0, 0.5, 0),
				Size = UDim2.new(0, 16, 0, 16),
				BackgroundColor3 = Color3.fromHSV(curH, 1, 1),
				BorderSizePixel = 0,
				ZIndex = 62,
			}, hueBar)
			round(hueKnob, 8, Color3.new(1, 1, 1))

			local hexLbl = make("TextBox", {
				Position = UDim2.new(0, 10, 0, 158),
				Size = UDim2.new(1, -20, 0, 24),
				BackgroundColor3 = THEME.btn,
				Text = string.format("#%02X%02X%02X", math.floor(color.R * 255 + 0.5), math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5)),
				PlaceholderText = "#RRGGBB",
				TextSize = 12,
				TextColor3 = THEME.text,
				TextXAlignment = Enum.TextXAlignment.Center,
				Font = Enum.Font.GothamBold,
				ClearTextOnFocus = false,
				ZIndex = 61,
			}, cpPop)
			bind(hexLbl, "BackgroundColor3", "btn")
			bind(hexLbl, "TextColor3", "text")
			bind(round(hexLbl, 6, THEME.stroke), "Color", "stroke")

			local function applyColor(c)
				color = c
				curH, curS, curV = c:ToHSV()
				svBox.BackgroundColor3 = Color3.fromHSV(curH, 1, 1)
				svKnob.Position = UDim2.new(curS, 0, 1 - curV, 0)
				hueKnob.Position = UDim2.new(curH, 0, 0.5, 0)
				hueKnob.BackgroundColor3 = Color3.fromHSV(curH, 1, 1)
				swatch.BackgroundColor3 = color
				local rV = math.floor(c.R * 255 + 0.5)
				local gV = math.floor(c.G * 255 + 0.5)
				local bV = math.floor(c.B * 255 + 0.5)
				hexLbl.Text = string.format("#%02X%02X%02X", rV, gV, bV)
				if flag then
					cfg:Set(flag, { r = rV, g = gV, b = bV })
				end
				if not unloaded and type(p.Callback) == "function" then
					task.spawn(p.Callback, color)
				end
			end

			hexLbl.FocusLost:Connect(function()
				local h = hexLbl.Text:gsub("#", ""):match("^(%x%x%x%x%x%x)$")
				if h then
					applyColor(Color3.fromRGB(tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16)))
				else
					hexLbl.Text = string.format("#%02X%02X%02X", math.floor(color.R * 255 + 0.5), math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5))
				end
			end)

			local dragSV, dragHue = false, false
			local function updSV(pos)
				curS = math.clamp((pos.X - svBox.AbsolutePosition.X) / math.max(svBox.AbsoluteSize.X, 1), 0, 1)
				curV = 1 - math.clamp((pos.Y - svBox.AbsolutePosition.Y) / math.max(svBox.AbsoluteSize.Y, 1), 0, 1)
				applyColor(Color3.fromHSV(curH, curS, curV))
			end
			local function updHue(pos)
				curH = math.clamp((pos.X - hueBar.AbsolutePosition.X) / math.max(hueBar.AbsoluteSize.X, 1), 0, 1)
				applyColor(Color3.fromHSV(curH, curS, curV))
			end

			svBox.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragSV = true
					updSV(input.Position)
				end
			end)
			hueBar.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragHue = true
					updHue(input.Position)
				end
			end)
			trackFor(row, UserInputService.InputChanged:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
					if dragSV then updSV(input.Position) elseif dragHue then updHue(input.Position) end
				end
			end))
			trackFor(row, UserInputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragSV, dragHue = false, false
				end
			end))

			local swatchRow = make("Frame", {
				Position = UDim2.new(0, 10, 0, 190),
				Size = UDim2.new(1, -20, 0, 48),
				BackgroundTransparency = 1,
				ZIndex = 61,
			}, cpPop)
			make("UIGridLayout", {
				CellSize = UDim2.new(0, 22, 0, 22),
				CellPadding = UDim2.new(0, 12, 0, 6),
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
			}, swatchRow)
			for _, sc in ipairs(SWATCHES) do
				local sb = make("TextButton", {
					Size = UDim2.new(0, 22, 0, 22),
					BackgroundColor3 = sc,
					Text = "",
					AutoButtonColor = false,
					ZIndex = 62,
				}, swatchRow)
				round(sb, 11)
				sb.MouseButton1Click:Connect(function()
					applyColor(sc)
				end)
			end

			swatch.MouseButton1Click:Connect(function()
				cpOpen = not cpOpen
				if cpOpen then
					local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
					local x = math.clamp(swatch.AbsolutePosition.X + swatch.AbsoluteSize.X + 8, 10, math.max(10, vp.X - 242))
					local y = math.clamp(swatch.AbsolutePosition.Y - 40, 10, math.max(10, vp.Y - 258))
					cpPop.Position = UDim2.new(0, x, 0, y)
				end
				cpPop.Visible = cpOpen
			end)

			trackFor(row, UserInputService.InputBegan:Connect(function(input)
				if not cpOpen then return end
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					local pos = input.Position
					local inP = pos.X >= cpPop.AbsolutePosition.X and pos.X <= cpPop.AbsolutePosition.X + cpPop.AbsoluteSize.X
						and pos.Y >= cpPop.AbsolutePosition.Y and pos.Y <= cpPop.AbsolutePosition.Y + cpPop.AbsoluteSize.Y
					local inS = pos.X >= swatch.AbsolutePosition.X and pos.X <= swatch.AbsolutePosition.X + swatch.AbsoluteSize.X
						and pos.Y >= swatch.AbsolutePosition.Y and pos.Y <= swatch.AbsolutePosition.Y + swatch.AbsoluteSize.Y
					if not inP and not inS then
						cpOpen = false
						cpPop.Visible = false
					end
				end
			end))

			closeWhenHidden(row, cpPop, function()
				cpOpen = false
				cpPop.Visible = false
			end)
			row.Destroying:Connect(function() cpPop:Destroy() end)

			local obj = { Frame = row, Popup = cpPop }
			function obj:Get() return color end
			function obj:Set(c) if typeof(c) == "Color3" then applyColor(c) end return self end
			function obj:SetVisible(v)
				row.Visible = v == true
				return self
			end
			function obj:Destroy() cpPop:Destroy() row:Destroy() end
			return obj
		end

		function tab:Group(title, defaultOpen)
			local isOpen = defaultOpen ~= false
			local card = make("Frame", {
				Name = "Group",
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = THEME.card,
				BorderSizePixel = 0,
				ClipsDescendants = true,
				LayoutOrder = nextOrder(),
			}, scroll)
			bind(card, "BackgroundColor3", "card")
			local st = round(card, 9, THEME.stroke)
			bind(st, "Color", "stroke")
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, card)

			local hdr = make("TextButton", {
				Size = UDim2.new(1, 0, 0, 36),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				LayoutOrder = 1,
			}, card)
			local tLbl = make("TextLabel", {
				Position = UDim2.new(0, 12, 0, 0),
				Size = UDim2.new(1, -36, 1, 0),
				BackgroundTransparency = 1,
				Text = tostring(title or "Group"),
				TextSize = 13,
				TextColor3 = THEME.accent,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamBold,
			}, hdr)
			bind(tLbl, "TextColor3", "accent")
			local arr = make("TextLabel", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.new(0, 14, 0, 14),
				BackgroundTransparency = 1,
				Text = isOpen and "v" or ">",
				TextSize = 12,
				TextColor3 = THEME.muted,
				Font = Enum.Font.GothamBold,
			}, hdr)
			bind(arr, "TextColor3", "muted")

			local body = make("Frame", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Visible = isOpen,
				LayoutOrder = 2,
			}, card)
			make("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, body)
			make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, body)

			hdr.MouseButton1Click:Connect(function()
				isOpen = not isOpen
				body.Visible = isOpen
				arr.Text = isOpen and "v" or ">"
			end)

			local grp = { Frame = card, Container = body }
			function grp:Add(item)
				if type(item) == "table" and item.Frame then
					item.Frame.Parent = body
				end
				return item
			end
			function grp:SetOpen(v)
				isOpen = v == true
				body.Visible = isOpen
				arr.Text = isOpen and "v" or ">"
				return self
			end
			function grp:SetVisible(v) card.Visible = v == true return self end
			function grp:Destroy() card:Destroy() end
			return grp
		end

		function tab:Divider()
			local line = make("Frame", {
				Size = UDim2.new(1, 0, 0, 1),
				BackgroundColor3 = THEME.stroke,
				BorderSizePixel = 0,
				LayoutOrder = nextOrder(),
			}, scroll)
			bind(line, "BackgroundColor3", "stroke")
			local obj = { Frame = line }
			function obj:SetVisible(v) line.Visible = v == true return self end
			function obj:Destroy() line:Destroy() end
			return obj
		end

		function tab:ProgressBar(p)
			p = type(p) == "table" and p or { Title = p }
			local maxVal = tonumber(p.Max) or 100
			if maxVal <= 0 then maxVal = 100 end
			local curVal = math.clamp(tonumber(p.Default or p.Value) or 0, 0, maxVal)

			local card = make("Frame", {
				Size = UDim2.new(1, 0, 0, 44),
				BackgroundColor3 = THEME.card,
				BorderSizePixel = 0,
				LayoutOrder = nextOrder(),
			}, scroll)
			bind(card, "BackgroundColor3", "card")
			bind(round(card, 8, THEME.stroke), "Color", "stroke")

			local tLbl = make("TextLabel", {
				Size = UDim2.new(1, -66, 0, 18),
				Position = UDim2.new(0, 12, 0, 6),
				BackgroundTransparency = 1,
				Text = tostring(p.Title or "Progress"),
				TextSize = 12,
				TextColor3 = THEME.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamMedium,
			}, card)
			bind(tLbl, "TextColor3", "text")

			local vLbl = make("TextLabel", {
				Size = UDim2.new(0, 50, 0, 18),
				Position = UDim2.new(1, -62, 0, 6),
				BackgroundTransparency = 1,
				Text = math.floor((curVal / maxVal) * 100 + 0.5) .. "%",
				TextSize = 12,
				TextColor3 = THEME.muted,
				TextXAlignment = Enum.TextXAlignment.Right,
				Font = Enum.Font.GothamMedium,
			}, card)
			bind(vLbl, "TextColor3", "muted")

			local track = make("Frame", {
				Size = UDim2.new(1, -24, 0, 8),
				Position = UDim2.new(0, 12, 0, 28),
				BackgroundColor3 = THEME.btn,
				BorderSizePixel = 0,
			}, card)
			bind(track, "BackgroundColor3", "btn")
			round(track, 4)

			local fill = make("Frame", {
				Size = UDim2.new(curVal / maxVal, 0, 1, 0),
				BackgroundColor3 = THEME.accent,
				BorderSizePixel = 0,
			}, track)
			bind(fill, "BackgroundColor3", "accent")
			round(fill, 4)

			local obj = { Frame = card }
			function obj:Get() return curVal end
			function obj:Set(v)
				curVal = math.clamp(tonumber(v) or curVal, 0, maxVal)
				local ratio = curVal / maxVal
				tween(fill, 0.15, { Size = UDim2.new(ratio, 0, 1, 0) })
				vLbl.Text = math.floor(ratio * 100 + 0.5) .. "%"
				return self
			end
			function obj:SetTitle(s) tLbl.Text = tostring(s or "") return self end
			function obj:SetVisible(v) card.Visible = v == true return self end
			function obj:SetVisible(v) card.Visible = v == true return self end
			function obj:Destroy() card:Destroy() end
			return obj
		end

		function tab:StatCard(p)
			p = type(p) == "table" and p or { Title = p }
			local card = make("Frame", {
				Size = UDim2.new(1, 0, 0, 52),
				BackgroundColor3 = THEME.card,
				BorderSizePixel = 0,
				LayoutOrder = nextOrder(),
			}, scroll)
			bind(card, "BackgroundColor3", "card")
			bind(round(card, 8, THEME.stroke), "Color", "stroke")

			local tLbl = make("TextLabel", {
				Size = UDim2.new(1, -24, 0, 16),
				Position = UDim2.new(0, 12, 0, 8),
				BackgroundTransparency = 1,
				Text = tostring(p.Title or "Stat"),
				TextSize = 11,
				TextColor3 = THEME.muted,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.Gotham,
			}, card)
			bind(tLbl, "TextColor3", "muted")

			local vLbl = make("TextLabel", {
				Size = UDim2.new(1, -24, 0, 22),
				Position = UDim2.new(0, 12, 0, 24),
				BackgroundTransparency = 1,
				Text = tostring(p.Value or "0"),
				TextSize = 16,
				TextColor3 = THEME.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamBold,
			}, card)
			bind(vLbl, "TextColor3", "text")

			local obj = { Frame = card }
			function obj:SetValue(v) vLbl.Text = tostring(v or "") return self end
			function obj:SetTitle(s) tLbl.Text = tostring(s or "") return self end
			function obj:SetVisible(v) card.Visible = v == true return self end
			function obj:SetVisible(v) card.Visible = v == true return self end
			function obj:Destroy() card:Destroy() end
			return obj
		end

		function tab:Image(p)
			p = type(p) == "table" and p or { Image = p }
			local h = math.max(tonumber(p.Height) or 100, 24)
			local card = make("Frame", {
				Size = UDim2.new(1, 0, 0, h + (p.Title and 24 or 0)),
				BackgroundColor3 = THEME.card,
				BorderSizePixel = 0,
				LayoutOrder = nextOrder(),
			}, scroll)
			bind(card, "BackgroundColor3", "card")
			bind(round(card, 8, THEME.stroke), "Color", "stroke")

			local tLbl
			if p.Title then
				tLbl = make("TextLabel", {
					Size = UDim2.new(1, -20, 0, 18),
					Position = UDim2.new(0, 10, 0, 4),
					BackgroundTransparency = 1,
					Text = tostring(p.Title),
					TextSize = 12,
					TextColor3 = THEME.text,
					TextXAlignment = Enum.TextXAlignment.Left,
					Font = Enum.Font.GothamMedium,
				}, card)
				bind(tLbl, "TextColor3", "text")
			end

			local img = make("ImageLabel", {
				Size = UDim2.new(1, -12, 0, h - 8),
				Position = UDim2.new(0, 6, 0, p.Title and 24 or 4),
				BackgroundTransparency = 1,
				Image = tostring(p.Image or ""),
				ScaleType = p.ScaleType or Enum.ScaleType.Fit,
			}, card)
			round(img, 6)

			local obj = { Frame = card, ImageLabel = img }
			function obj:SetImage(id) img.Image = tostring(id or "") return self end
			function obj:SetTitle(s) if tLbl then tLbl.Text = tostring(s or "") end return self end
			function obj:SetVisible(v) card.Visible = v == true return self end
			function obj:SetVisible(v) card.Visible = v == true return self end
			function obj:Destroy() card:Destroy() end
			return obj
		end

		local subBar = nil
		local subBarScroll = nil
		local subTabs = {}

		function tab:Search(p)
			p = type(p) == "table" and p or { Placeholder = p }
			local box = make("TextBox", {
				Size = UDim2.new(1, 0, 0, 32),
				BackgroundColor3 = THEME.btn,
				Text = "",
				PlaceholderText = tostring(p.Placeholder or "Search..."),
				PlaceholderColor3 = THEME.muted,
				TextSize = 13,
				TextColor3 = THEME.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				ClearTextOnFocus = false,
				Font = Enum.Font.Gotham,
				LayoutOrder = nextOrder(),
			}, scroll)
			bind(box, "BackgroundColor3", "btn")
			bind(box, "TextColor3", "text")
			bind(box, "PlaceholderColor3", "muted")
			bind(round(box, 7, THEME.stroke), "Color", "stroke")
			make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, box)

			local host = scroll -- SubTab swaps `scroll` while it builds
			local hidden = {} -- only what this search hid itself

			local function matches(inst, q)
				return (inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox"))
					and inst.Text:lower():find(q, 1, true) ~= nil
			end
			local function filter(container, skip, q)
				for _, child in ipairs(container:GetChildren()) do
					if child:IsA("GuiObject") and not skip[child] and (child.Visible or hidden[child]) then
						local hit = q == "" or matches(child, q)
						if not hit then
							for _, desc in ipairs(child:GetDescendants()) do
								if matches(desc, q) then
									hit = true
									break
								end
							end
						end
						child.Visible = hit
						hidden[child] = not hit or nil
					end
				end
			end

			box:GetPropertyChangedSignal("Text"):Connect(function()
				local q = box.Text:lower()
				local skip = { [box] = true }
				if host == scroll then
					-- SubTab frames are shown/hidden by their own buttons: filter inside them
					if subBar then skip[subBar] = true end
					for _, st in ipairs(subTabs) do
						skip[st.frame] = true
						filter(st.frame, skip, q)
					end
				end
				filter(host, skip, q)
			end)

			local obj = { Frame = box }
			function obj:SetVisible(v) box.Visible = v == true return self end
			function obj:Destroy() box:Destroy() end
			return obj
		end

		local function ensureSubBar()
			if subBar then return end
			subBar = make("Frame", {
				Name = "SubTabBar",
				Size = UDim2.new(1, 0, 0, 34),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				LayoutOrder = -1,
			}, scroll)
			subBarScroll = make("ScrollingFrame", {
				Size = UDim2.new(1, 0, 1, -2),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ScrollBarThickness = 0,
				ScrollingDirection = Enum.ScrollingDirection.X,
				CanvasSize = UDim2.new(0, 0, 0, 0),
				AutomaticCanvasSize = Enum.AutomaticSize.X,
			}, subBar)
			make("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 6),
				SortOrder = Enum.SortOrder.LayoutOrder,
				VerticalAlignment = Enum.VerticalAlignment.Center,
			}, subBarScroll)
			local div = make("Frame", {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 0, 1, 0),
				Size = UDim2.new(1, 0, 0, 1),
				BackgroundColor3 = THEME.stroke,
				BorderSizePixel = 0,
			}, subBar)
			bind(div, "BackgroundColor3", "stroke")
		end

		function tab:SubTab(subProps)
			subProps = type(subProps) == "table" and subProps or { Title = subProps }
			ensureSubBar()
			local sOrder = #subTabs + 1
			local sTitle = tostring(subProps.Title or ("Sub " .. sOrder))

			local sBtn = make("TextButton", {
				Size = UDim2.new(0, 0, 0, 26),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundColor3 = THEME.card,
				BackgroundTransparency = 1,
				Text = sTitle,
				TextSize = 12,
				TextColor3 = THEME.muted,
				Font = Enum.Font.GothamMedium,
				AutoButtonColor = false,
				LayoutOrder = sOrder,
			}, subBarScroll)
			make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, sBtn)
			round(sBtn, 7)

			local sLine = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, 0),
				Size = UDim2.new(0.6, 0, 0, 2),
				BackgroundColor3 = THEME.accent,
				BorderSizePixel = 0,
				Visible = false,
			}, sBtn)
			round(sLine, 1)
			bind(sLine, "BackgroundColor3", "accent")

			local sFrame = make("Frame", {
				Name = "SubTab_" .. sTitle,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Visible = false,
				LayoutOrder = 1,
			}, scroll)
			make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, sFrame)

			local sEntry = { btn = sBtn, line = sLine, frame = sFrame, title = sTitle }
			local function selectSub()
				for _, st in ipairs(subTabs) do
					st.frame.Visible = false
					st.btn.BackgroundTransparency = 1
					st.btn.TextColor3 = THEME.muted
					st.btn.Font = Enum.Font.GothamMedium
					st.line.Visible = false
				end
				sFrame.Visible = true
				sBtn.BackgroundTransparency = 0
				sBtn.BackgroundColor3 = THEME.card
				sBtn.TextColor3 = THEME.text
				sBtn.Font = Enum.Font.GothamBold
				sLine.Visible = true
			end
			sEntry.select = selectSub
			sBtn.MouseButton1Click:Connect(selectSub)
			onTheme(sBtn, function()
				if sFrame.Visible then
					tween(sBtn, 0.2, { BackgroundColor3 = THEME.card, TextColor3 = THEME.text })
				else
					tween(sBtn, 0.2, { TextColor3 = THEME.muted })
				end
			end)
			table.insert(subTabs, sEntry)
			if #subTabs == 1 then
				selectSub()
			end

			local sub = { Frame = sFrame, Select = selectSub }
			local origMethods = {}
			setmetatable(sub, {
				__index = function(_, key)
					local m = tab[key]
					if type(m) ~= "function" or key == "SubTab" or key == "Destroy" or key == "Clear" then
						return m
					end
					if not origMethods[key] then
						origMethods[key] = function(_, ...)
							local prevScroll = scroll
							scroll = sFrame
							local res = m(tab, ...)
							scroll = prevScroll
							return res
						end
					end
					return origMethods[key]
				end
			})

			function sub:Clear()
				for _, child in ipairs(sFrame:GetChildren()) do
					if child:IsA("GuiObject") then child:Destroy() end
				end
				return self
			end

			return sub
		end

		function tab:Clear()
			for _, child in ipairs(scroll:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
			elemOrder = 0
			return self
		end

		function tab:Destroy()
			for i, t in ipairs(tabs) do
				if t == tabEntry then
					table.remove(tabs, i)
					break
				end
			end
			if btn and btn.Parent then btn:Destroy() end
			if scroll and scroll.Parent then scroll:Destroy() end
		end

		return tab
	end

	function window:AddSettingsTab(sopts)
		return SettingsTab(window, {
			toggleKey = toggleKey,
			cfg = cfg,
			make = make,
			track = track,
			CoreGui = CoreGui,
		}, sopts)
	end

	return window
end

return MainUI
