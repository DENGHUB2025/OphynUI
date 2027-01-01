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
    Logo = "rbxassetid://111673746737789",
    Theme = "Plant-Dark",
    Folder = "MyHub",
    FolderGame = "MyGame",

    getkey = true,
    Intro = "true",
    startintro_size = 80,
    squareintro_time = 1.2,
    squarecontorn = "true",

    Changelogocolor = true,
    Changeiconscolor = true,
    ChangeTheme = "true",

    discord_link = "https://discord.gg/yourserver",
    website_link = "https://yourwebsite.com",
    Discord = "true",
    Website = "false",
    Informations = "true",

    Keyless = {
        enabled = true,
        disabletextbox = true,
        disablegetkey = true,
        showcard = true,
        autoconfirm = false,
        countdown = 3,
    },

    NotifStyle = "1",
    TabsStyle = "1",
    SupportedGames = {},

    Callback = function(key)
        local MainUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/DENGHUB2025/OphynUI/main/dist/main.lua"))()
        local win = MainUI.new({
            Title = "My Hub",
            Subtitle = "Hub Panel",
            Version = "1.0.0",
            Folder = "MyHub",
    FolderGame = "MyGame",
            Width = 600,
            Height = 400,
            Keybind = Enum.KeyCode.LeftControl,
            Logo = "rbxassetid://1234567890",
            ToggleIcon = "rbxassetid://1234567890",
            FloatingToggle = true,
        })

        win:Notify("Loaded!", "MainUI ready", 5)

        local tab = win:Tab({ Title = "Main", Icon = "house" })
        tab:Search({ Placeholder = "Search options..." })
        tab:StatCard({ Title = "Status", Value = "Running" })
        tab:Image({ Title = "Banner", Image = "rbxassetid://1234567890", Height = 80 })
        local bar = tab:ProgressBar({ Title = "Progress", Default = 25, Max = 100 })
        bar:Set(75)

        tab:Divider()
        tab:Section("Controls")
        local status = tab:Label({ Text = "Ready" })
        tab:Paragraph({ Title = "Live Stats", Desc = "Running..." })
        tab:Button({ Title = "Action", Callback = function() status:SetText("Clicked!") end })
        tab:Button({
            Title = "Confirm Dialog",
            Callback = function()
                win:Dialog({
                    Title = "Confirm",
                    Desc = "Run this action?",
                    ConfirmText = "Yes",
                    CancelText = "No",
                    OnConfirm = function() status:SetText("Confirmed!") end,
                })
            end,
        })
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
        tab:Keybind({ Title = "Action Key", Flag = "action_key", Default = Enum.KeyCode.E, Callback = function(key) print("Rebound to", key.Name) end })
        tab:ColorPicker({ Title = "ESP Color", Flag = "esp_color", Default = Color3.fromRGB(16, 185, 129), Callback = function(c) print(c) end })

        local grp = tab:Group("Advanced", false)
        grp:Add(tab:Button({ Title = "Switch to Ocean-Dark", Callback = function() win:SetTheme("Ocean-Dark") end }))
        grp:Add(tab:Button({ Title = "Go to Settings", Callback = function() win:SelectTab("Settings") end }))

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
| `tab:Keybind(p)` | `Get()`, `Set(kc)`, `SetVisible(v)`, `Destroy()`. `Callback(key)` fires when the key is **changed**, not when it is pressed: compare `input.KeyCode` with `Get()` in your own `InputBegan` |
| `tab:ColorPicker(p)` | `Get()`, `Set(c)`, `SetVisible(v)`, `Destroy()` |
| `tab:Group(title, defaultOpen)` | `Add(item)`, `SetOpen(v)`, `SetVisible(v)`, `Destroy()` |
| `tab:SubTab(props)` | Horizontal sub-tab inside a tab (`{ Title }`); supports all tab components + `Select()`, `Clear()` |
| `tab:ProgressBar(p)` | `Get()`, `Set(v)`, `SetTitle(s)`, `SetVisible(v)`, `Destroy()` |
| `tab:StatCard(p)` | `SetValue(v)`, `SetTitle(s)`, `SetVisible(v)`, `Destroy()` |
| `tab:Image(p)` | `SetImage(id)`, `SetTitle(s)`, `SetVisible(v)`, `Destroy()` |
| `tab:Search(p)` | `SetVisible(v)`, `Destroy()` |
| `tab:Clear()` / `tab:Destroy()` | Clear elements in tab or remove tab |

### Config Manager (`src/utilities/config.lua`)
Default path: `<Folder>/configs/<Username>.json` (or `<Folder>/<FolderGame>/configs/<Username>.json` when `FolderGame` is set)
- `Config:Get(key, default)`
- `Config:Set(key, value, immediate)` — debounced (`0.25s`) unless `immediate = true`
- `Config:Save(immediate)` / `Config:Load()`
- `Config:Delete(key)` / `Config:Reset()`
- `Config:List()` — list saved `.json` profiles
- `Config:SaveProfile(name)` / `Config:LoadProfile(name)` / `Config:DeleteProfile(name)`

---

## Options & Customization

### `MainUI.new(options)`
| Option | Type | Default | Description |
|---|---|---|---|
| `Title` | `string` | `"Ophyn Main UI"` | Main window header title |
| `Subtitle` | `string` | `nil` | Optional subtitle next to title |
| `Version` | `string` | `nil` | Optional version badge |
| `Folder` | `string` | `"OphynUI"` | Config folder (`<Folder>/configs/<Username>.json`) |
| `FolderGame` | `string` | `""` | Optional game subfolder (`<Folder>/<FolderGame>/configs/<Username>.json`) |
| `Name` | `string` | `"OphynMainUI"` | `ScreenGui` name |
| `Width` | `number` | `600` | Initial width (`460`–`760`) |
| `Height` | `number` | `400` | Initial height (`280`–`520`) |
| `Keybind` | `Enum.KeyCode` | `LeftControl` | Key to hide/show the UI |
| `Logo` | `string` / `number` | `env.__OphynLogo` | UI / Floating toggle logo (`rbxassetid://...` or asset ID) |
| `ToggleIcon` | `string` / `number` | `options.Logo` | Override icon specifically for the Floating Toggle button |
| `FloatingToggle` | `boolean` | `true` (saved in config) | Enable/disable Floating Toggle button (shown when main UI is hidden) |

### `KeySystem.new(options)` (from `src/variables.lua`)
| Option | Type | Default | Description |
|---|---|---|---|
| `Title` | `string` | `"Ophyn"` | Key System window title |
| `Description` | `string` | `"Key System"` | Subtitle / description |
| `Logo` | `string` / `number` | `"rbxassetid://111673746737789"` | Key System logo (also saved to `getgenv().__OphynLogo`) |
| `Theme` | `string` | `"Plant-Dark"` | Any of the 13 theme presets |
| `Folder` | `string` | `"Ophyn-KSY"` | Save folder for key & theme |
| `getkey` | `boolean` | `true` | Show/hide "Get a key" button |
| `Intro` | `"true"` / `"false"` | `"true"` | Intro animation (`"false"` = fade-in/out) |
| `startintro_size` | `number` | `80` | Initial intro square size |
| `squareintro_time` | `number` | `1.2` | Intro duration (seconds) |
| `squarecontorn` | `"true"` / `"false"` | `"true"` | Show outline around intro square |
| `Changelogocolor` | `boolean` | `true` | Tint logo with theme accent |
| `Changeiconscolor` | `boolean` | `true` | Tint icons with theme accent |
| `ChangeTheme` | `"true"` / `"false"` | `"true"` | Enable Moon theme switcher |
| `discord_link` | `string` | `""` | Discord invite URL |
| `website_link` | `string` | `""` | Website URL |
| `Discord` | `"true"` / `"false"` | `"true"` | Show Discord card |
| `Website` | `"true"` / `"false"` | `"false"` | Show Website card |
| `Informations` | `"true"` / `"false"` | `"true"` | Show Informations card |
| `Keyless` | `table` | `{ enabled = false, disabletextbox = true, disablegetkey = true, showcard = true, autoconfirm = false, countdown = 3 }` | Keyless mode config (`countdown` seconds when `autoconfirm = true`) |
| `NotifStyle` | `string` | `"1"` | Notification style |
| `TabsStyle` | `string` | `"1"` | `"1"` = left column, `"2"` = top row |
| `SupportedGames` | `table` | `{}` | List of supported games |
| `Callback` | `function(key)` | — | Called after key validation |

### Icons (`src/utilities/lucide.lua`)
OphynUI supports **Lucide icons** (loaded automatically from mirrors and cached to `Ophyn-LucidePack.lua`) and **Roblox Asset IDs**:
- **Asset ID**: `"rbxassetid://1234567890"` (or numeric ID)
- **Lucide name**: e.g. `"house"`, `"settings"`, `"triangle-alert"`, `"circle-check"`, `"loader-circle"`, `"square-pen"`, `"trash-2"`
- **Legacy aliases supported**: `home` → `house`, `cog` → `settings`, `alert-triangle` → `triangle-alert`, `check-circle` → `circle-check`, `x-circle` → `circle-x`, `loader` → `loader-circle`, `edit` → `square-pen`, `trash` → `trash-2`
- **Where used**: `tab({ Title = "Main", Icon = "house" })`, `tab:Image({ Title = "Banner", Image = "rbxassetid://1234567890", Height = 80 })`, and KeySystem icon methods (`api:SetGetkeyIcon(icon)`).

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
