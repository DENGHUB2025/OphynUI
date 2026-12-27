# OphynUI

Roblox **Key System** + **Main Hub UI** Library (forked & extended from [snowdevlol/OphynUI](https://github.com/snowdevlol/OphynUI)).

## Bundles
| File | Entry | Purpose |
|---|---|---|
| `dist/keysystem.lua` | `src/components/window/ui.lua` | Locked `460×260` Key System UI (draggable topbar, no arrows, no resize) |
| `dist/main.lua` | `src/components/window/main_ui.lua` | Standalone Main Hub Panel UI (theme sync, resize, unload, auto-save, extended components) |

---

## Comparison: Original vs This Fork

| Feature / Component | Original (`snowdevlol/OphynUI`) | This Fork (`DENGHUB2025/OphynUI`) |
|---|---|---|
| Key System UI (`460×260`) | ✅ | ✅ (locked layout, draggable topbar) |
| Standalone Main Hub UI (`dist/main.lua`) | ❌ | ✅ |
| Theme Sync (`__OphynTheme`) + Live Moon Switcher | Basic | ✅ Auto-sync + auto-save per account (13 themes) |
| Window Resize Grip (`460×280`–`760×520`) | ❌ | ✅ |
| Full Unload Lifecycle (`Unload`, `OnUnload`, `IsUnloaded`) | ❌ | ✅ Auto-unloads previous instance on re-execute |
| Floating Toggle Button (`SetFloatingToggle`, `GetFloatingToggle`) | ❌ | ✅ |
| Built-in Settings Tab (`AddSettingsTab`) | ❌ | ✅ Anti-AFK, White/Black Screen (3D Off), UI Controls |
| Config Manager (`src/utilities/config.lua`) | Basic | ✅ Debounced auto-save (`0.25s`), `Delete`, `Reset`, `List`, `SaveProfile`, `LoadProfile`, `DeleteProfile` |
| Window API (`SetVisible`, `IsVisible`, `Toggle`, `SelectTab`, `SetTitle`, `SetSubtitle`, `SetTheme`, `GetTheme`, `Dialog`) | ❌ | ✅ |
| Base Elements (`Section`, `Label`, `Paragraph`, `Button`, `Toggle`, `Dropdown`, `Slider`, `Textbox`, `Keybind`, `ColorPicker`, `Group`) | Basic | ✅ + `SetVisible(bool)` on all elements (auto-hides `Dropdown`/`ColorPicker` popups) |
| Added Elements (`Divider`, `ProgressBar`, `StatCard`, `Image`, `Search`) | ❌ | ✅ |
| Tab Controls (`tab:Clear()`, `tab:Destroy()`) | ❌ | ✅ |

---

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
            Title = "My Hub",
            Subtitle = "Hub Panel",
            Version = "1.0.0",
            Folder = "MyHub",
            Width = 600,
            Height = 400,
            Keybind = Enum.KeyCode.LeftControl,
        })

        win:Notify("Loaded!", "MainUI ready", 3)

        local tab = win:Tab({ Title = "Main" })
        tab:Search({ Placeholder = "Search options..." })
        tab:StatCard({ Title = "Status", Value = "Running" })
        local bar = tab:ProgressBar({ Title = "Progress", Default = 25, Max = 100 })
        bar:Set(75)

        tab:Divider()
        tab:Section("Controls")
        local status = tab:Label({ Text = "Ready" })
        tab:Paragraph({ Title = "Live Stats", Desc = "Running..." })
        tab:Button({ Title = "Action", Callback = function() status:SetText("Clicked!") end })
        local t = tab:Toggle({ Title = "Auto Farm", Flag = "auto_farm", Default = false, Callback = function(v) print(v) end })
        t:SetVisible(true)

        tab:Dropdown({
            Title = "Target Seeds",
            Flag = "seeds",
            Multi = true,
            Values = { "Carrot", "Corn", "Tomato", "Pumpkin" },
            Default = { "Carrot" },
            Callback = function(list) print(table.concat(list, ", ")) end,
        })
        tab:Slider({ Title = "WalkSpeed", Flag = "speed", Min = 16, Max = 100, Default = 16, Callback = function(v) print(v) end })
        tab:Textbox({ Title = "Note", Flag = "note", Placeholder = "Type...", Callback = function(text) print(text) end })

        win:AddSettingsTab({ Title = "Settings" })
    end,
})
```

---

## API Reference

### Window Methods
| Method | Description |
|---|---|
| `window:Notify(title, desc, duration)` | Show toast notification |
| `window:Tab(props)` | Create a new tab (`{ Title, Icon }`) |
| `window:SelectTab(tabOrTitle)` | Switch active tab by reference or title |
| `window:SetVisible(bool)` / `window:IsVisible()` / `window:Toggle()` | Show / hide / toggle main window |
| `window:SetTitle(str)` / `window:SetSubtitle(str)` | Update header title / subtitle |
| `window:SetTheme(name)` / `window:GetTheme()` | Switch or get active theme preset |
| `window:SetFloatingToggle(bool)` / `window:GetFloatingToggle()` | Show/hide floating toggle button |
| `window:Dialog(opts)` | Modal confirm dialog (`{ Title, Desc, ConfirmText, CancelText, OnConfirm, OnCancel }`) |
| `window:AddSettingsTab(opts)` | Add built-in Settings tab (UI Controls, Anti-AFK, White/Black Screen) |
| `window:OnUnload(fn)` / `window:Unload()` / `window:IsUnloaded()` | Unload lifecycle hooks |

### Tab Methods & Components
| Component | Key Methods |
|---|---|
| `tab:Section(title)` | `SetTitle(s)`, `SetVisible(v)`, `Destroy()` |
| `tab:Divider()` | `SetVisible(v)`, `Destroy()` |
| `tab:Label(p)` | `SetText(s)`, `SetVisible(v)`, `Destroy()` |
| `tab:Paragraph(p)` | `SetTitle(s)`, `SetDesc(s)`, `SetVisible(v)`, `Destroy()` |
| `tab:Button(p)` | `SetTitle(s)`, `SetVisible(v)`, `Destroy()` |
| `tab:Toggle(p)` | `Get()`, `Set(v)`, `SetVisible(v)`, `Destroy()` |
| `tab:Dropdown(p)` | `Get()`, `Set(v)`, `SetValues(opts)`, `SetVisible(v)`, `Destroy()` |
| `tab:Slider(p)` | `Get()`, `Set(v)`, `SetVisible(v)`, `Destroy()` |
| `tab:Textbox(p)` | `Get()`, `Set(s)`, `SetVisible(v)`, `Destroy()` |
| `tab:Keybind(p)` | `Get()`, `Set(kc)`, `SetVisible(v)`, `Destroy()` |
| `tab:ColorPicker(p)` | `Get()`, `Set(c)`, `SetVisible(v)`, `Destroy()` |
| `tab:Group(title, defaultOpen)` | `Add(item)`, `SetOpen(v)`, `SetVisible(v)`, `Destroy()` |
| `tab:ProgressBar(p)` | `Get()`, `Set(v)`, `SetTitle(s)`, `SetVisible(v)`, `Destroy()` |
| `tab:StatCard(p)` | `SetValue(v)`, `SetTitle(s)`, `SetVisible(v)`, `Destroy()` |
| `tab:Image(p)` | `SetImage(id)`, `SetTitle(s)`, `SetVisible(v)`, `Destroy()` |
| `tab:Search(p)` | `SetVisible(v)`, `Destroy()` |
| `tab:Clear()` / `tab:Destroy()` | Clear elements in tab or remove tab |

### Config Manager (`src/utilities/config.lua`)
Default path: `<Folder>/configs/<Username>.json`
- `Config:Get(key, default)`
- `Config:Set(key, value, immediate)` — debounced (`0.25s`) unless `immediate = true`
- `Config:Save(immediate)` / `Config:Load()`
- `Config:Delete(key)` / `Config:Reset()`
- `Config:List()` — list saved `.json` profiles
- `Config:SaveProfile(name)` / `Config:LoadProfile(name)` / `Config:DeleteProfile(name)`

---

## Themes (13 Presets)
Shared between KeySystem and MainUI (`src/utilities/themes.lua`):
`Plant-Dark`, `Ocean-Dark`, `Rose-Dark`, `Amber-Dark`, `Carmim`, `Plant`, `Dark`, `Light`, `Violet`, `Midnight`, `Amber`, `Indigo`, `Amethyst`

## Key System Providers
Built-in modules in `src/utilities/`:
- `platoboost.lua` (Platoboost)
- `panda.lua` (Panda Development)
- `jnkie.lua` (Junkie)
- `luaprotect.lua` (LuaProtect)

## Project Structure
```text
OphynUI/
├── build.py                      # Bundles src/ -> dist/
├── dist/
│   ├── keysystem.lua             # Key System bundle
│   └── main.lua                  # Main Hub UI bundle
├── docs/
│   └── index.html                # GitHub Pages docs
└── src/
    ├── components/
    │   ├── main/settings_tab.lua # Built-in Settings tab
    │   └── window/               # main_ui.lua, ui.lua, pages.lua, dialog.lua, notification.lua
    └── utilities/                # config.lua, themes.lua, http.lua, lucide.lua, key providers
```

## Build
```bash
python build.py
```

## License
MIT (see [LICENSE](LICENSE)).
