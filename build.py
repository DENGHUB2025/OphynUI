#!/usr/bin/env python3 

from pathlib import Path

ROOT = Path(__file__).parent
SRC = ROOT / "src"
OUT_KEYSYSTEM = ROOT / "dist" / "keysystem.lua"
OUT_MAIN = ROOT / "dist" / "main.lua"

ENTRY_KEYSYSTEM = "components/window/ui"
ENTRY_MAIN = "components/window/main_ui"

HEADER = """\
local __modules = {}
local __cache = {}

local function import(path)
	local cached = __cache[path]
	if cached ~= nil then
		return cached
	end
	local loader = __modules[path]
	if not loader then
		error("module not found: " .. tostring(path))
	end
	local value = loader()
	__cache[path] = value
	return value
end
"""

FOOTER = """
local KeySystem = {}

function KeySystem.new(options)
\treturn import("__ENTRY__").new(options)
end

-- Works as KeySystem:SetGetkeyTitle("...") or KeySystem.SetGetkeyTitle("...")
local function firstArg(a, b)
\tif a == KeySystem then
\t\treturn b
\tend
\treturn a
end

function KeySystem.SetGetkeyTitle(a, b)
\timport("__ENTRY__").SetGetkeyTitle(firstArg(a, b))
\treturn KeySystem
end

function KeySystem.SetGetkeyIcon(a, b)
\timport("__ENTRY__").SetGetkeyIcon(firstArg(a, b))
\treturn KeySystem
end

-- Works as KeySystem:SetNotifStyle("3") / KeySystem:NotifStyle("3")
function KeySystem.SetNotifStyle(a, b)
\timport("__ENTRY__").SetNotifStyle(firstArg(a, b))
\treturn KeySystem
end

KeySystem.NotifStyle = KeySystem.SetNotifStyle

-- Works as KeySystem:SetTabsStyle("2") / KeySystem.SetTabsStyle("2") ("1": Tabs on the left,
-- "2": Tabs in a row under the topbar), before or after KeySystem.new(...).
function KeySystem.SetTabsStyle(a, b)
\timport("__ENTRY__").SetTabsStyle(firstArg(a, b))
\treturn KeySystem
end

KeySystem.TabsStyle = KeySystem.SetTabsStyle

-- Works as KeySystem:GetMethod({...}) / KeySystem.GetMethod({...}), same as the
-- other Set* helpers above: usable standalone, before KeySystem.new(...) exists.
function KeySystem.GetMethod(a, b)
\treturn import("__ENTRY__").GetMethod(firstArg(a, b))
end

-- Works as KeySystem:SetUIFont("...") / KeySystem.SetUIFont("...")
function KeySystem.SetUIFont(a, b)
\timport("__ENTRY__").SetUIFont(firstArg(a, b))
\treturn KeySystem
end

-- Works as KeySystem:SetTitleFont("...") / KeySystem.SetTitleFont("...")
function KeySystem.SetTitleFont(a, b)
\timport("__ENTRY__").SetTitleFont(firstArg(a, b))
\treturn KeySystem
end

KeySystem.Jnkie = import("utilities/jnkie")

return KeySystem
"""


def build_modules():
    parts = [HEADER]
    for file in sorted(SRC.rglob("*.lua")):
        name = file.relative_to(SRC).with_suffix("").as_posix()
        source = file.read_text(encoding="utf-8").rstrip() + "\n"
        parts.append(f'\n__modules["{name}"] = function()\n{source}end\n')
    return "".join(parts)


def main():
    body = build_modules()
    OUT_KEYSYSTEM.parent.mkdir(exist_ok=True)

    # 1. KeySystem bundle
    OUT_KEYSYSTEM.write_text(body + FOOTER.replace("__ENTRY__", ENTRY_KEYSYSTEM), encoding="utf-8")
    print(f"ok -> {OUT_KEYSYSTEM.relative_to(ROOT)} ({OUT_KEYSYSTEM.stat().st_size} bytes)")

    # 2. Standalone Main UI bundle
    main_footer = f'\nreturn import("{ENTRY_MAIN}")\n'
    OUT_MAIN.write_text(body + main_footer, encoding="utf-8")
    print(f"ok -> {OUT_MAIN.relative_to(ROOT)} ({OUT_MAIN.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
