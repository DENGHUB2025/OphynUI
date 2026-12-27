local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Config = import("utilities/config")

local MainUI = {}

local function resolveTheme()
	local env = (type(getgenv) == "function" and getgenv()) or _G
	local s = env and env.__OphynTheme
	if type(s) == "table" then
		return {
			bg = s.bg or Color3.fromRGB(11, 14, 12),
			panel = s.bg or Color3.fromRGB(15, 19, 16),
			card = s.card or Color3.fromRGB(19, 25, 20),
			btn = s.btn2 or Color3.fromRGB(25, 33, 27),
			btnHover = s.btn2Hover or Color3.fromRGB(34, 46, 36),
			stroke = s.stroke or Color3.fromRGB(34, 46, 37),
			text = s.text or Color3.fromRGB(240, 245, 241),
			muted = s.muted or Color3.fromRGB(142, 160, 147),
			accent = s.accent or s.btn1 or Color3.fromRGB(34, 197, 94),
		}
	end
	return {
		bg = Color3.fromRGB(11, 14, 12),
		panel = Color3.fromRGB(15, 19, 16),
		card = Color3.fromRGB(19, 25, 20),
		btn = Color3.fromRGB(25, 33, 27),
		btnHover = Color3.fromRGB(34, 46, 36),
		stroke = Color3.fromRGB(34, 46, 37),
		text = Color3.fromRGB(240, 245, 241),
		muted = Color3.fromRGB(142, 160, 147),
		accent = Color3.fromRGB(34, 197, 94),
	}
end
local THEME = resolveTheme()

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
	if strokeColor then
		make("UIStroke", { Color = strokeColor, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, inst)
	end
end

local function tween(inst, t, props)
	local tw = TweenService:Create(inst, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

function MainUI.new(options)
	options = type(options) == "table" and options or {}
	local cfg = Config.new(options.Folder or "OphynUI")
	local toggleKey = options.Keybind or Enum.KeyCode.RightShift
	local winW = math.clamp(tonumber(options.Width) or 580, 460, 760)
	local winH = math.clamp(tonumber(options.Height) or 390, 280, 520)

	local gui = make("ScreenGui", {
		Name = options.Name or "OphynMainUI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, CoreGui)

	local main = make("Frame", {
		Name = "Main",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, winW, 0, winH),
		BackgroundColor3 = THEME.bg,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, gui)
	round(main, 14, THEME.stroke)

	-- Topbar (draggable, transparent so main's rounded corners stay smooth)
	local topbar = make("Frame", {
		Name = "Topbar",
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = true,
	}, main)

	make("TextLabel", {
		Position = UDim2.new(0, 14, 0, 0),
		Size = UDim2.new(1, -100, 1, 0),
		BackgroundTransparency = 1,
		Text = tostring(options.Title or "Ophyn Main UI"),
		TextSize = 15,
		TextColor3 = THEME.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBold,
	}, topbar)

	local closeBtn = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0, 26, 0, 26),
		BackgroundColor3 = THEME.btn,
		Text = "X",
		TextSize = 12,
		TextColor3 = THEME.muted,
		Font = Enum.Font.GothamBold,
		AutoButtonColor = false,
	}, topbar)
	round(closeBtn, 7)

	closeBtn.MouseButton1Click:Connect(function()
		gui:Destroy()
	end)

	-- Top divider (stretches full width)
	make("Frame", {
		Position = UDim2.new(0, 0, 0, 44),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = THEME.stroke,
		BorderSizePixel = 0,
	}, main)

	-- Sidebar
	local SIDE_W = 148
	local sidebar = make("ScrollingFrame", {
		Position = UDim2.new(0, 0, 0, 45),
		Size = UDim2.new(0, SIDE_W, 1, -45),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, main)
	make("UIPadding", {
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
	}, sidebar)
	make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, sidebar)

	-- Vertical divider (stretches full height)
	make("Frame", {
		Position = UDim2.new(0, SIDE_W, 0, 45),
		Size = UDim2.new(0, 1, 1, -45),
		BackgroundColor3 = THEME.stroke,
		BorderSizePixel = 0,
	}, main)

	-- Content area
	local contentArea = make("Frame", {
		Position = UDim2.new(0, SIDE_W + 1, 0, 45),
		Size = UDim2.new(1, -(SIDE_W + 1), 1, -45),
		BackgroundTransparency = 1,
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
	local dragMove = UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - dragStart
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	local dragEnd = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	-- Resizing (locked 460x280 .. 760x520)
	local resizeGrip = make("TextButton", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -2, 1, -2),
		Size = UDim2.new(0, 18, 0, 18),
		BackgroundTransparency = 1,
		Text = "◢",
		TextSize = 11,
		TextColor3 = THEME.muted,
		TextTransparency = 0.4,
		AutoButtonColor = false,
		ZIndex = 10,
	}, main)
	local resizing, rStart, rSize = false, nil, nil
	resizeGrip.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			resizing = true
			rStart = input.Position
			rSize = main.Size
		end
	end)
	local rMove = UserInputService.InputChanged:Connect(function(input)
		if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - rStart
			local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
			local maxW = math.min(760, math.max(460, vp.X - 32))
			local maxH = math.min(520, math.max(280, vp.Y - 32))
			main.Size = UDim2.new(
				0, math.clamp(rSize.X.Offset + d.X, 460, maxW),
				0, math.clamp(rSize.Y.Offset + d.Y, 280, maxH)
			)
		end
	end)
	local rEnd = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			resizing = false
		end
	end)

	-- Keybind toggle visibility
	local keyConn = UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == toggleKey then
			main.Visible = not main.Visible
		end
	end)

	gui.Destroying:Connect(function()
		dragMove:Disconnect()
		dragEnd:Disconnect()
		rMove:Disconnect()
		rEnd:Disconnect()
		keyConn:Disconnect()
	end)

	local tabs = {}
	local activeTab = nil

	local window = { Gui = gui, Config = cfg }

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
			Font = Enum.Font.GothamMedium,
			AutoButtonColor = false,
			LayoutOrder = order,
		}, sidebar)
		round(btn, 7)

		local scroll = make("ScrollingFrame", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = THEME.stroke,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Visible = false,
		}, contentArea)
		make("UIPadding", {
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 12),
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 12),
		}, scroll)
		make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)

		local elemOrder = 0
		local function nextOrder()
			elemOrder = elemOrder + 1
			return elemOrder
		end

		local function select()
			for _, t in ipairs(tabs) do
				t.scroll.Visible = false
				t.btn.BackgroundTransparency = 1
				t.btn.TextColor3 = THEME.muted
			end
			scroll.Visible = true
			btn.BackgroundTransparency = 0
			btn.TextColor3 = THEME.text
			activeTab = scroll
		end

		btn.MouseButton1Click:Connect(select)
		table.insert(tabs, { btn = btn, scroll = scroll })
		if #tabs == 1 then
			select()
		end

		local tab = {}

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
			local obj = { Frame = lbl }
			function obj:SetText(s) lbl.Text = tostring(s) return self end
			obj.Set = obj.SetText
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
			round(card, 8, THEME.stroke)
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
			local obj = { Frame = card }
			function obj:SetTitle(s) tLbl.Text = tostring(s) return self end
			function obj:SetDesc(s) dLbl.Text = tostring(s) return self end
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
			round(btnEl, 8, THEME.stroke)
			btnEl.MouseEnter:Connect(function() tween(btnEl, 0.12, { BackgroundColor3 = THEME.btnHover }) end)
			btnEl.MouseLeave:Connect(function() tween(btnEl, 0.12, { BackgroundColor3 = THEME.card }) end)
			btnEl.MouseButton1Click:Connect(function()
				if type(p.Callback) == "function" then
					task.spawn(p.Callback)
				end
			end)
			local obj = { Frame = btnEl }
			function obj:SetTitle(s) btnEl.Text = tostring(s) return self end
			function obj:Destroy() btnEl:Destroy() end
			return obj
		end

		function tab:Toggle(p)
			p = type(p) == "table" and p or {}
			local flag = (p.Save ~= false) and (p.Flag or p.Title) or nil
			local saved = flag and cfg:Get(flag, nil) or nil
			local val = saved ~= nil and (saved == true) or (p.Default == true)

			local row = make("TextButton", {
				Size = UDim2.new(1, 0, 0, 44),
				BackgroundColor3 = THEME.card,
				Text = "",
				AutoButtonColor = false,
				LayoutOrder = nextOrder(),
			}, scroll)
			round(row, 8, THEME.stroke)

			make("TextLabel", {
				Position = UDim2.new(0, 12, 0, 0),
				Size = UDim2.new(1, -64, 1, 0),
				BackgroundTransparency = 1,
				Text = tostring(p.Title or "Toggle"),
				TextSize = 13,
				TextColor3 = THEME.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamBold,
			}, row)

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
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
			}, sw)
			round(knob, 7)

			local function apply(v, fire)
				val = v == true
				if flag then cfg:Set(flag, val) end
				tween(sw, 0.15, { BackgroundColor3 = val and THEME.accent or THEME.btn })
				tween(knob, 0.15, { Position = val and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) })
				if fire and type(p.Callback) == "function" then
					task.spawn(p.Callback, val)
				end
			end
			row.MouseButton1Click:Connect(function() apply(not val, true) end)
			local obj = { Frame = row }
			function obj:Get() return val end
			function obj:Set(v) apply(v, true) return self end
			function obj:Destroy() row:Destroy() end
			return obj
		end

		function tab:Dropdown(p)
			p = type(p) == "table" and p or {}
			local values = type(p.Values) == "table" and p.Values or {}
			local flag = (p.Save ~= false) and (p.Flag or p.Title) or nil
			local cur = flag and cfg:Get(flag, nil) or nil
			if cur == nil then cur = p.Default or values[1] end
			local open = false

			local holder = make("Frame", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = THEME.card,
				BorderSizePixel = 0,
				ClipsDescendants = true,
				LayoutOrder = nextOrder(),
			}, scroll)
			round(holder, 8, THEME.stroke)
			make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, holder)

			local hdr = make("TextButton", {
				Size = UDim2.new(1, 0, 0, 38),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				LayoutOrder = 1,
			}, holder)
			make("TextLabel", {
				Position = UDim2.new(0, 12, 0, 0),
				Size = UDim2.new(0.5, 0, 1, 0),
				BackgroundTransparency = 1,
				Text = tostring(p.Title or "Dropdown"),
				TextSize = 13,
				TextColor3 = THEME.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamBold,
			}, hdr)
			local valLbl = make("TextLabel", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -26, 0, 0),
				Size = UDim2.new(0.45, 0, 1, 0),
				BackgroundTransparency = 1,
				Text = cur ~= nil and tostring(cur) or "None",
				TextSize = 12,
				TextColor3 = THEME.muted,
				TextXAlignment = Enum.TextXAlignment.Right,
				Font = Enum.Font.Gotham,
			}, hdr)
			local arr = make("TextLabel", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.new(0, 14, 0, 14),
				BackgroundTransparency = 1,
				Text = "v",
				TextSize = 12,
				TextColor3 = THEME.muted,
				Font = Enum.Font.GothamBold,
			}, hdr)

			local list = make("Frame", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Visible = false,
				LayoutOrder = 2,
			}, holder)
			make("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, list)
			make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)

			local function selectVal(v, fire)
				cur = v
				if flag then cfg:Set(flag, cur) end
				valLbl.Text = cur ~= nil and tostring(cur) or "None"
				open = false
				list.Visible = false
				arr.Text = "v"
				if fire and type(p.Callback) == "function" then
					task.spawn(p.Callback, cur)
				end
			end

			local function rebuild(opts)
				values = type(opts) == "table" and opts or {}
				for _, c in ipairs(list:GetChildren()) do
					if c:IsA("TextButton") then c:Destroy() end
				end
				for i, opt in ipairs(values) do
					local b = make("TextButton", {
						Size = UDim2.new(1, 0, 0, 28),
						BackgroundColor3 = THEME.btn,
						Text = "  " .. tostring(opt),
						TextSize = 12,
						TextColor3 = THEME.text,
						TextXAlignment = Enum.TextXAlignment.Left,
						Font = Enum.Font.Gotham,
						AutoButtonColor = false,
						LayoutOrder = i,
					}, list)
					round(b, 6)
					b.MouseButton1Click:Connect(function() selectVal(opt, true) end)
				end
			end
			rebuild(values)

			hdr.MouseButton1Click:Connect(function()
				open = not open
				list.Visible = open
				arr.Text = open and "^" or "v"
			end)

			local obj = { Frame = holder }
			function obj:Get() return cur end
			function obj:Set(v) selectVal(v, true) return self end
			function obj:SetValues(opts) rebuild(opts) return self end
			function obj:Destroy() holder:Destroy() end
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
			round(holder, 8, THEME.stroke)
			make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, holder)

			make("TextLabel", {
				Size = UDim2.new(0.7, 0, 0, 16),
				BackgroundTransparency = 1,
				Text = tostring(p.Title or "Slider"),
				TextSize = 13,
				TextColor3 = THEME.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamBold,
			}, holder)
			local vLbl = make("TextLabel", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, 0, 0, 0),
				Size = UDim2.new(0.3, 0, 0, 16),
				BackgroundTransparency = 1,
				Text = tostring(val),
				TextSize = 12,
				TextColor3 = THEME.muted,
				TextXAlignment = Enum.TextXAlignment.Right,
				Font = Enum.Font.Gotham,
			}, holder)

			local bar = make("Frame", {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 0, 1, -2),
				Size = UDim2.new(1, 0, 0, 8),
				BackgroundColor3 = THEME.btn,
				BorderSizePixel = 0,
				Active = true,
			}, holder)
			round(bar, 4)
			local fill = make("Frame", {
				Size = UDim2.new(maxV > minV and (val - minV) / (maxV - minV) or 0, 0, 1, 0),
				BackgroundColor3 = THEME.accent,
				BorderSizePixel = 0,
			}, bar)
			round(fill, 4)

			local draggingS = false
			local function applyV(v, fire, saveNow)
				local snapped = math.floor(((v - minV) / step) + 0.5) * step + minV
				val = math.clamp(snapped, minV, maxV)
				vLbl.Text = tostring(val)
				fill.Size = UDim2.new(maxV > minV and (val - minV) / (maxV - minV) or 0, 0, 1, 0)
				if saveNow and flag then cfg:Set(flag, val) end
				if fire and type(p.Callback) == "function" then
					task.spawn(p.Callback, val)
				end
			end
			local function fromX(x, saveNow)
				local rel = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
				applyV(minV + rel * (maxV - minV), true, saveNow)
			end
			bar.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					draggingS = true
					fromX(input.Position.X, false)
				end
			end)
			local sMove = UserInputService.InputChanged:Connect(function(input)
				if draggingS and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					fromX(input.Position.X, false)
				end
			end)
			local sEnd = UserInputService.InputEnded:Connect(function(input)
				if draggingS and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
					draggingS = false
					if flag then cfg:Set(flag, val) end
				end
			end)
			holder.Destroying:Connect(function() sMove:Disconnect() sEnd:Disconnect() end)

			local obj = { Frame = holder }
			function obj:Get() return val end
			function obj:Set(v) applyV(tonumber(v) or val, true, true) return self end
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
			round(holder, 8, THEME.stroke)
			make("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, holder)

			make("TextLabel", {
				Size = UDim2.new(1, 0, 0, 16),
				BackgroundTransparency = 1,
				Text = tostring(p.Title or "Input"),
				TextSize = 13,
				TextColor3 = THEME.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamBold,
			}, holder)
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
			round(box, 6, THEME.stroke)
			make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, box)

			box.FocusLost:Connect(function(enter)
				val = box.Text
				if flag then cfg:Set(flag, val) end
				if type(p.Callback) == "function" then
					task.spawn(p.Callback, val, enter)
				end
			end)
			local obj = { Frame = holder }
			function obj:Get() return val end
			function obj:Set(s) val = tostring(s) box.Text = val if flag then cfg:Set(flag, val) end return self end
			function obj:Destroy() holder:Destroy() end
			return obj
		end

		return tab
	end

	return window
end

return MainUI
