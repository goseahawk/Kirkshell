-- Keyboard, mouse and touchpad: taken from your Plasma settings when it has
-- them, so the keyboard layout and touchpad behave the same in both sessions.

local kde = require("kirkshell.kde")
local K = kirkshell
local kb = kde.keyboard()

hl.config({
    input = {
        kb_layout = kb.layout or "us",
        kb_variant = kb.variant or "",
        kb_model = kb.model or "",
        kb_options = kb.options or "",
        repeat_delay = kb.repeat_delay or 600,
        repeat_rate = kb.repeat_rate or 25,
        numlock_by_default = kb.numlock or false,

        -- Like Plasma: click a window to focus it, scrolling works on the
        -- window under the pointer without focusing it.
        follow_mouse = 2,
        float_switch_override_focus = 0,

        touchpad = {
            tap_to_click = true,
            natural_scroll = false,
            disable_while_typing = true,
            clickfinger_behavior = false,
            middle_button_emulation = false,
        },
    },

    gestures = {
        workspace_swipe_distance = 300,
        workspace_swipe_cancel_ratio = 0.3,
        workspace_swipe_create_new = false,
    },

    cursor = {
        sync_gsettings_theme = true,
        hide_on_key_press = false,
        no_warps = true,
    },

    binds = {
        scroll_event_delay = 150,
    },

    misc = {
        middle_click_paste = true,
        focus_on_activate = true,
        mouse_move_enables_dpms = true,
        key_press_enables_dpms = true,
    },
})

-- Touchpads and mice ---------------------------------------------------------
-- Their settings live where Plasma keeps them (kcminputrc), so both sessions
-- share them: Kirkshell Settings saves them there, and so does Plasma's own
-- System Settings. What Kirkshell does when nothing is saved:

-- (the same as the touchpad settings above and Hyprland's own defaults)
K.touchpad_defaults = {
    enabled = true,
    tap_to_click = true,
    tap_and_drag = true,
    drag_lock = 0,
    tap_button_map = "lrm",
    clickfinger_behavior = false,
    natural_scroll = false,
    scroll_method = "2fg",
    scroll_factor = 1,
    sensitivity = 0,
    accel_profile = "adaptive",
    disable_while_typing = true,
    left_handed = false,
    middle_button_emulation = false,
}

K.mouse_defaults = {
    enabled = true,
    natural_scroll = false,
    scroll_factor = 1,
    sensitivity = 0,
    accel_profile = "adaptive",
    left_handed = false,
    middle_button_emulation = false,
}

-- Is bit number `bit` set in a bitmap from /proc/bus/input/devices, such as
-- "e520 10000 0 0 0 0" (64-bit words, the highest first)?
local function has_bit(bitmap, bit)
    local words = {}
    for w in tostring(bitmap):gmatch("%x+") do table.insert(words, w) end
    local word = words[#words - bit // 64]
    if not word then return false end
    local digit_at = #word - (bit % 64) // 4
    if digit_at < 1 then return false end
    local digit = tonumber(word:sub(digit_at, digit_at), 16)
    return (digit & (1 << (bit % 4))) ~= 0
end

K.input_devices_file = "/proc/bus/input/devices"

-- Touchpads and mice the kernel knows about: { name, vendor, product (four
-- hex digits), kind = "touchpad" or "mouse", clickpad }.
--  * a touchpad tracks fingers (BTN_TOOL_FINGER) and is not a touch screen
--    (INPUT_PROP_DIRECT); a clickpad is one you press down to click
--    (INPUT_PROP_BUTTONPAD), like a MacBook's
--  * a mouse moves (REL_X and REL_Y) and has a left button (BTN_LEFT)
local function pointer_devices()
    local list = {}
    local f = io.open(K.input_devices_file, "r")
    if not f then return list end
    local dev = {}
    local function finish()
        if dev.name and dev.key then
            local prop = dev.prop or "0"
            if has_bit(dev.key, 0x145) and not has_bit(prop, 1) then
                dev.kind = "touchpad"
                dev.clickpad = has_bit(prop, 2)
            elseif dev.rel and has_bit(dev.rel, 0) and has_bit(dev.rel, 1) and has_bit(dev.key, 0x110) then
                dev.kind = "mouse"
            end
            if dev.kind then table.insert(list, dev) end
        end
        dev = {}
    end
    for line in f:lines() do
        if line:match("^%s*$") then finish() end
        local vendor, product = line:match("^I:.*Vendor=(%x+) Product=(%x+)")
        if vendor then
            dev.vendor = string.format("%04x", tonumber(vendor, 16))
            dev.product = string.format("%04x", tonumber(product, 16))
        end
        dev.name = line:match('^N: Name="(.*)"%s*$') or dev.name
        dev.key = line:match("^B: KEY=(.*)$") or dev.key
        dev.rel = line:match("^B: REL=(.*)$") or dev.rel
        dev.prop = line:match("^B: PROP=(.*)$") or dev.prop
    end
    finish()
    f:close()
    return list
end

-- Kirkus's "Physical clicks: Ignore" (for a touchpad click that is stuck or
-- broken) tells libinput to drop the touchpad's clicks, in every session,
-- Kirkshell too: tapping is the only way to click then, so it stays on.
K.libinput_quirks_file = "/etc/libinput/local-overrides.quirks"
K.kirkus_clicks_tool = "/usr/local/bin/kirk-touchpad-clicks-apply"

local function ignored_clicks()
    local ids, all = {}, false
    local f = io.open(K.libinput_quirks_file, "r")
    if not f then return ids, all end
    for line in f:lines() do
        if line:match("^# >>> kirkus: ignore physical touchpad clicks") then all = true end
        local id = line:match("^# >>> kirkus: ignore the physical clicks of touchpad (%x+:%x+)%s*$")
        if id then ids[id:lower()] = true end
    end
    f:close()
    return ids, all
end

local function exists(path)
    local f = io.open(path, "r")
    if f then f:close() end
    return f ~= nil
end

-- Where Kirkshell Settings finds the touchpads and mice and their settings
local runtime = os.getenv("XDG_RUNTIME_DIR")
if not runtime or runtime == "" then runtime = "/tmp" end
K.input_state_file = runtime .. "/kirkshell-input.json"

-- Apply the saved mouse and touchpad settings, plus what Plasma does without
-- being told: Apple touchpads click with two fingers for a right click
-- (libinput's own choice for them; Hyprland would use the bottom corner
-- instead). Runs when Hyprland starts and whenever Kirkshell Settings
-- changes something; also writes down what each device is set to.
function kirkshell.apply_input_devices()
    local json = require("kirkshell.json")
    -- Saved settings by Hyprland's device name. Several can have the same
    -- name (another model with the same name, an old one): a device that is
    -- plugged in gets the ones saved for its own vendor and product, like
    -- in Plasma.
    local devices, exact = {}, {}
    for _, e in ipairs(kde.pointer_devices()) do
        local name = e.settings.name
        devices[name] = devices[name] or e.settings
        exact[(e.vendor or "") .. ":" .. (e.product or "") .. ":" .. name] = e.settings
    end

    local ignored, ignore_all = ignored_clicks()
    local report = json.array()
    for _, dev in ipairs(pointer_devices()) do
        local name = kde.device_name(dev.name)
        local numbers = (tonumber(dev.vendor, 16) or "") .. ":" .. (tonumber(dev.product, 16) or "") .. ":"
        local saved = exact[numbers .. name] or devices[name] or { name = name }
        local d = {}
        for k, v in pairs(saved) do d[k] = v end
        devices[name] = d
        local id = (dev.vendor or "") .. ":" .. (dev.product or "")
        local clicks_ignored = false
        if dev.kind == "touchpad" then
            if d.clickfinger_behavior == nil and (dev.vendor == "05ac" or dev.vendor == "004c") then
                d.clickfinger_behavior = true
            end
            clicks_ignored = ignore_all or ignored[id] == true
            if clicks_ignored then d.tap_to_click = true end
        end
        local defaults = dev.kind == "touchpad" and K.touchpad_defaults or K.mouse_defaults
        local now = {}
        for k, v in pairs(defaults) do
            if d[k] ~= nil then now[k] = d[k] else now[k] = v end
        end
        if type(now.drag_lock) == "number" then now.drag_lock = now.drag_lock ~= 0 end
        local saved_keys = json.array()
        for k in pairs(saved) do
            if k ~= "name" then table.insert(saved_keys, k) end
        end
        table.sort(saved_keys)
        table.insert(report, {
            name = dev.name,
            id = name,
            kind = dev.kind,
            vendor = tonumber(dev.vendor, 16) or 0,
            product = tonumber(dev.product, 16) or 0,
            clickpad = dev.clickpad == true,
            clicks_ignored = clicks_ignored,
            settings = now,
            saved = saved_keys,
        })
    end

    for _, d in pairs(devices) do
        local count = 0
        for key in pairs(d) do
            if key ~= "name" then count = count + 1 end
        end
        if count > 0 then hl.device(d) end
    end

    json.write(K.input_state_file, {
        devices = report,
        kirkus_clicks = exists(K.kirkus_clicks_tool),
    })
    return hl.dsp.no_op()
end

kirkshell.apply_input_devices()

-- Swipe three or four fingers sideways to change virtual desktop.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" })
