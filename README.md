# OphynUI

Roblox Key System + Hub UI Library (forked from [snowdevlol/OphynUI](https://github.com/snowdevlol/OphynUI)).

## Features
- Key System (Keyless, Panda, Platoboost, Junkie, LuaProtect)
- Draggable topbar window (mouse & touch)
- Toggle UI visibility keybind (default `RightShift`, configurable via `options.Keybind`)
- Tabs, Sections, `Label`, `Paragraph`, `Button`, `Toggle`, `Dropdown`, `Slider`, `Textbox`
- Per-account Auto-Save & Auto-Load JSON config (`OphynUI/configs/<UserId>.json`)

## Quick Start
```lua
local KeySystem = loadstring(game:HttpGet("https://raw.githubusercontent.com/DENGHUB2025/OphynUI/main/dist/main.lua"))()

local win = KeySystem.new({
    Title = "My Hub",
    Description = "Key System + Menu",
    Keybind = Enum.KeyCode.RightShift,
    Keyless = { enabled = true, showcard = true },
    Callback = function(key)
        print("Passed:", key)
    end,
})

local tab = win:Tab({ Title = "Main" })
local status = tab:Label({ Text = "Status: Idle" })
local info = tab:Paragraph({ Title = "Live Stats", Desc = "Ready" })

tab:Button({ Title = "Test Action", Callback = function() print("Clicked") end })
tab:Toggle({ Title = "Auto Farm", Default = false, Callback = function(v) status:SetText("Auto Farm: " .. tostring(v)) end })
tab:Dropdown({ Title = "Mode", Values = { "Fast", "Safe" }, Default = "Safe", Callback = function(v) print(v) end })
tab:Slider({ Title = "Speed", Min = 16, Max = 100, Default = 16, Callback = function(v) print(v) end })
tab:Textbox({ Title = "Note", Placeholder = "Type...", Callback = function(v) print(v) end })
```

## Build
```bash
python build.py
```

## License
MIT (see [LICENSE](LICENSE)).
