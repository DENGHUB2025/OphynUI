# OphynUI

Roblox **Key System** + **Main Hub UI** Library (forked from [snowdevlol/OphynUI](https://github.com/snowdevlol/OphynUI)).

## Bundles
| File | Entry | Purpose |
|---|---|---|
| `dist/keysystem.lua` | `src/components/window/ui.lua` | Locked `460×260` Key System UI (draggable topbar, no arrows, no resize) |
| `dist/main.lua` | `src/components/window/main_ui.lua` | Standalone Main Hub Panel UI (theme sync, resize, unload, auto-save) |

## Features
- **Theme Sync & Auto-Save**: Syncs active theme from `KeySystem` via `__OphynTheme`, corner glow, live Moon switcher (`Plant-Dark`, `Ocean-Dark`, `Rose-Dark`, `Amber-Dark`), auto-saved per account
- **Window Controls**: Draggable topbar, resize grip (`460×280`–`760×520`), `LeftControl` hide/show toggle, Minimize (`-`), Close/Unload (`X`)
- **Full Unload Lifecycle**: `win:Unload()`, `win:OnUnload(fn)`, `win:IsUnloaded()`, auto-unloads previous instance on re-execute
- **Per-Account Config**: Auto-Save & Auto-Load JSON at `<Folder>/configs/<Username>.json`
- **Elements**: `Section`, `Label`, `Paragraph`, `Button`, `Toggle`, `Dropdown` (floating popup + Search + `Multi = true`), `Slider`, `Textbox`, `Keybind`, `ColorPicker`, `Notify`

## Quick Start
```lua
local KeySystem = loadstring(game:HttpGet("https://raw.githubusercontent.com/DENGHUB2025/OphynUI/main/dist/keysystem.lua"))()

KeySystem.new({
    Title = "My Hub",
    Description = "Key System",
    Theme = "Plant-Dark",
    Folder = "MyHub",
    ChangeTheme = "true",
    Keyless = { enabled = true, showcard = true },

    Callback = function(key)
        local MainUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/DENGHUB2025/OphynUI/main/dist/main.lua"))()
        local win = MainUI.new({
            Title = "Pull a Seed",
            Subtitle = "Hub Panel",
            Version = "1.0.0",
            Folder = "MyHub",
            Width = 600,
            Height = 400,
            Keybind = Enum.KeyCode.LeftControl,
        })

        win:Notify("Loaded!", "MainUI ready", 3)

        local tab = win:Tab({ Title = "Main" })
        tab:Section("Status")
        local status = tab:Label({ Text = "Ready" })
        tab:Paragraph({ Title = "Live Stats", Desc = "Running..." })

        tab:Section("Controls")
        tab:Button({ Title = "Action", Callback = function() status:SetText("Clicked!") end })
        tab:Toggle({ Title = "Auto Farm", Flag = "auto_farm", Default = false, Callback = function(v) print(v) end })
        tab:Dropdown({
            Title = "Target Seeds",
            Flag = "seeds",
            Multi = true,
            Values = { "Carrot", "Corn", "Tomato", "Pumpkin" },
            Default = { "Carrot" },
            Callback = function(list) print(table.concat(list, ", ")) end,
        })
        tab:Slider({ Title = "WalkSpeed", Flag = "speed", Min = 16, Max = 100, Default = 16, Callback = function(v) print(v) end })
        tab:Textbox({ Title = "Note", Flag = "note", Placeholder = "Type...", Callback = function(t) print(t) end })

        local settings = win:Tab({ Title = "Settings" })
        settings:Section("Preferences")
        settings:Keybind({ Title = "Toggle UI Key", Flag = "ui_key", Default = Enum.KeyCode.LeftControl, IsToggleKey = true })
        settings:ColorPicker({ Title = "ESP Color", Flag = "esp_color", Callback = function(c) print(c) end })
        settings:Button({ Title = "Unload Script", Callback = function() win:Unload() end })
    end,
})
```

## Build
```bash
python build.py
```

## License
MIT (see [LICENSE](LICENSE)).
