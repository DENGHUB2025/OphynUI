-- Built-in Settings tab template for MainUI (Anti AFK, White/Black Screen, UI Controls)
return function(window, ctx, sopts)
	sopts = type(sopts) == "table" and sopts or {}
	local RunService = game:GetService("RunService")
	local VirtualUser = game:GetService("VirtualUser")
	local LocalPlayer = game:GetService("Players").LocalPlayer

	local tab = window:Tab({
		Title = sopts.Title or "Settings",
		Icon = sopts.Icon,
	})

	tab:Section("UI Controls")
		local autoHide = ctx.cfg:Get("__autoHideAfterExec", false) == true
		tab:Toggle({
			Title = "Auto Hide UI After Exec",
			Flag = "__autoHideAfterExec",
			Default = autoHide,
			Callback = function(v)
				autoHide = v == true
				ctx.cfg:Set("__autoHideAfterExec", autoHide)
			end,
		})
		if autoHide then
			task.defer(function()
				if not window.Unloaded then
					window:SetVisible(false)
				end
			end)
		end
	tab:Toggle({
		Title = "Floating Toggle Button",
		Flag = "__floatingToggle",
		Default = window:GetFloatingToggle(),
		Callback = function(v)
			window:SetFloatingToggle(v)
		end,
	})
	tab:Keybind({
		Title = "Hide / Show UI",
		Flag = "__toggleKey",
		Default = ctx.toggleKey,
		IsToggleKey = true,
	})
	tab:Button({
		Title = "Unload UI",
		Callback = function()
			window:Unload()
		end,
	})

	tab:Section("Performance & AFK")
	local afkEnabled = ctx.cfg:Get("__antiAfk", false) == true
	local function sendAntiAfk()
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end
	if LocalPlayer then
		ctx.track(LocalPlayer.Idled:Connect(function()
			if afkEnabled and not window.Unloaded then
				sendAntiAfk()
			end
		end))
	end
	task.spawn(function()
		while not window.Unloaded do
			task.wait(60)
			if afkEnabled and not window.Unloaded then
				sendAntiAfk()
			end
		end
	end)
	tab:Toggle({
		Title = "Anti AFK",
		Flag = "__antiAfk",
		Default = afkEnabled,
		Callback = function(v)
			afkEnabled = v == true
			ctx.cfg:Set("__antiAfk", afkEnabled)
		end,
	})

	local blackGui
	local function setBlackScreen(on)
		if on then
			if not blackGui then
				blackGui = ctx.make("ScreenGui", {
					Name = "OphynBlackScreen",
					IgnoreGuiInset = true,
					ResetOnSpawn = false,
					DisplayOrder = -100,
				}, LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui") or ctx.CoreGui)
				ctx.make("Frame", {
					Size = UDim2.new(1, 0, 1, 0),
					BackgroundColor3 = Color3.fromRGB(0, 0, 0),
					BorderSizePixel = 0,
				}, blackGui)
			end
			blackGui.Enabled = true
			pcall(function() RunService:Set3dRenderingEnabled(false) end)
		else
			if blackGui then blackGui.Enabled = false end
			pcall(function() RunService:Set3dRenderingEnabled(true) end)
		end
	end

	local whiteOn = ctx.cfg:Get("__whiteScreen", false) == true
	local blackOn = ctx.cfg:Get("__blackScreen", false) == true
	tab:Toggle({
		Title = "White Screen (3D Off)",
		Flag = "__whiteScreen",
		Default = false,
		Callback = function(v)
			whiteOn = v == true
			if whiteOn then
				if blackGui then blackGui.Enabled = false end
				pcall(function() RunService:Set3dRenderingEnabled(false) end)
			elseif not blackOn then
				pcall(function() RunService:Set3dRenderingEnabled(true) end)
			end
		end,
	})
	tab:Toggle({
		Title = "Black Screen (3D Off)",
		Flag = "__blackScreen",
		Default = false,
		Callback = function(v)
			blackOn = v == true
			setBlackScreen(blackOn)
			if not blackOn and whiteOn then
				pcall(function() RunService:Set3dRenderingEnabled(false) end)
			end
		end,
	})

	-- Toggles restore their saved state without firing Callback
	if blackOn then
		setBlackScreen(true)
	elseif whiteOn then
		pcall(function() RunService:Set3dRenderingEnabled(false) end)
	end

	window:OnUnload(function()
		afkEnabled = false
		if blackGui then
			pcall(function() blackGui:Destroy() end)
			blackGui = nil
		end
		pcall(function() RunService:Set3dRenderingEnabled(true) end)
	end)

	return tab
end
