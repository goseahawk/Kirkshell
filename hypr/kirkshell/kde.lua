-- Reads the settings Plasma already keeps, so Kirkshell looks and behaves
-- the same way: colours (kdeglobals), keyboard layout (kxkbrc) and mouse,
-- touchpad and cursor settings (kcminputrc).

local M = {}

local home = os.getenv("HOME") or ""
local config_home = os.getenv("XDG_CONFIG_HOME")
if not config_home or config_home == "" then config_home = home .. "/.config" end
M.config_home = config_home

local function config_dirs()
    local dirs = { config_home }
    local xdg = os.getenv("XDG_CONFIG_DIRS")
    if not xdg or xdg == "" then xdg = "/etc/xdg" end
    for dir in xdg:gmatch("[^:]+") do table.insert(dirs, dir) end
    return dirs
end

-- Parse one KConfig (INI) file into { ["Group"] = { key = value } }.
-- Nested groups such as [Libinput][1267][12868][Touchpad] keep their
-- brackets joined, e.g. "Libinput][1267][12868][Touchpad".
local function parse(path, into)
    local f = io.open(path, "r")
    if not f then return into end
    local group = nil
    for raw in f:lines() do
        local line = raw:gsub("\r$", "")
        local g = line:match("^%[(.*)%]%s*$")
        if g then
            group = g
            into[group] = into[group] or {}
        elseif group and not line:match("^%s*[#;]") then
            local k, v = line:match("^([^=]+)=(.*)$")
            if k then
                k = k:gsub("%s+$", ""):gsub("%[%$[ie]+%]$", "")
                -- user files win: only set if a more important file has not
                if into[group][k] == nil then into[group][k] = v end
            end
        end
    end
    f:close()
    return into
end

-- Read a KDE config file the way KDE apps do: the user's copy first, then
-- the system-wide defaults (for example the ones Kirkus installs in /etc/xdg).
function M.read(name)
    local data = {}
    for _, dir in ipairs(config_dirs()) do parse(dir .. "/" .. name, data) end
    return data
end

function M.get(data, group, key, default)
    local g = data[group]
    if g == nil or g[key] == nil or g[key] == "" then return default end
    return g[key]
end

function M.bool(value, default)
    if value == nil then return default end
    value = tostring(value):lower()
    if value == "true" or value == "1" or value == "yes" or value == "on" then return true end
    if value == "false" or value == "0" or value == "no" or value == "off" then return false end
    return default
end

-- "242,169,59" or "#f2a93b" -> "f2a93b" (nil if it cannot be read)
function M.hex(value)
    if not value then return nil end
    local r, g, b = value:match("^%s*(%d+)%s*,%s*(%d+)%s*,%s*(%d+)")
    if r then
        return string.format("%02x%02x%02x", tonumber(r) % 256, tonumber(g) % 256, tonumber(b) % 256)
    end
    local h = value:match("^%s*#(%x%x%x%x%x%x)")
    if h then return h:lower() end
    return nil
end

-- Kirkus palette, used when the colour scheme does not say otherwise.
M.kirkus = {
    ink = "16171b",
    bone = "f3efe6",
    marigold = "f2a93b",
    graphite = "2e2f34",
    window = "1f2025",
    muted = "a29e95",
}

-- Colours for window borders and the like, from the active colour scheme.
function M.colors()
    local g = M.read("kdeglobals")
    local k = M.kirkus
    local accent = M.hex(M.get(g, "General", "AccentColor"))
        or M.hex(M.get(g, "Colors:Selection", "BackgroundNormal"))
        or k.marigold
    return {
        accent = accent,
        window = M.hex(M.get(g, "Colors:Window", "BackgroundNormal")) or k.window,
        view = M.hex(M.get(g, "Colors:View", "BackgroundNormal")) or k.ink,
        text = M.hex(M.get(g, "Colors:Window", "ForegroundNormal")) or k.bone,
        muted = M.hex(M.get(g, "Colors:Window", "ForegroundInactive")) or k.muted,
        accent_text = M.hex(M.get(g, "Colors:Selection", "ForegroundNormal")) or k.ink,
    }
end

-- Keyboard layout from Plasma's keyboard settings (kxkbrc).
function M.keyboard()
    local x = M.read("kxkbrc")
    local i = M.read("kcminputrc")
    local kb = {}
    if M.bool(M.get(x, "Layout", "Use"), false) then
        kb.layout = M.get(x, "Layout", "LayoutList")
        kb.variant = M.get(x, "Layout", "VariantList")
        kb.model = M.get(x, "Layout", "Model")
    end
    local reset = M.bool(M.get(x, "Layout", "ResetOldOptions"), false)
    if reset then kb.options = M.get(x, "Layout", "Options") end
    kb.repeat_delay = tonumber(M.get(i, "Keyboard", "RepeatDelay", ""))
    kb.repeat_rate = tonumber(M.get(i, "Keyboard", "RepeatRate", ""))
    -- Plasma: 0 = turn NumLock on, 1 = off, 2 = leave unchanged
    local numlock = M.get(i, "Keyboard", "NumLock")
    if numlock == "0" then kb.numlock = true elseif numlock == "1" then kb.numlock = false end
    return kb
end

-- Per-device mouse and touchpad settings Plasma saved, as Hyprland device
-- settings. Hyprland names devices in lower case with dashes for spaces.
function M.pointer_devices()
    local i = M.read("kcminputrc")
    local devices = {}
    for group, keys in pairs(i) do
        local parts = {}
        for part in (group .. "]["):gmatch("(.-)%]%[") do table.insert(parts, part) end
        if parts[1] == "Libinput" and #parts >= 4 then
            local name = table.concat(parts, "][", 4):lower():gsub("[ \n]", "-")
            local d = { name = name }
            local function flag(key, field)
                local v = M.bool(keys[key], nil)
                if v ~= nil then d[field] = v end
            end
            flag("TapToClick", "tap_to_click")
            flag("NaturalScroll", "natural_scroll")
            flag("DisableWhileTyping", "disable_while_typing")
            flag("LeftHanded", "left_handed")
            flag("MiddleButtonEmulation", "middle_button_emulation")
            flag("TapAndDrag", "tap_and_drag")
            flag("TapDragLock", "drag_lock")
            flag("Enabled", "enabled")
            local accel = tonumber(keys["PointerAcceleration"] or "")
            if accel then d.sensitivity = math.max(-1, math.min(1, accel)) end
            local profile = keys["PointerAccelerationProfile"]
            if profile == "1" then d.accel_profile = "flat" elseif profile == "2" then d.accel_profile = "adaptive" end
            local scroll = tonumber(keys["ScrollFactor"] or "")
            if scroll then d.scroll_factor = scroll end
            local click = keys["ClickMethod"]
            if click == "2" then d.clickfinger_behavior = true elseif click == "1" then d.clickfinger_behavior = false end
            if keys["LmrTapButtonMap"] ~= nil then
                d.tap_button_map = M.bool(keys["LmrTapButtonMap"], false) and "lmr" or "lrm"
            end
            local count = 0
            for _ in pairs(d) do count = count + 1 end
            if count > 1 then table.insert(devices, d) end
        end
    end
    return devices
end

-- Small helper: the first number found under "key" in Kirkshell's
-- settings.json (Kirkshell keeps this file simple, so this is enough).
function M.setting_number(key, default)
    local f = io.open(config_home .. "/kirkshell/settings.json", "r")
    if not f then return default end
    local text = f:read("a") or ""
    f:close()
    local n = text:match('"' .. key .. '"%s*:%s*(%-?%d+)')
    return tonumber(n) or default
end

return M
