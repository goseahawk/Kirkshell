-- Keyboard, mouse and touchpad: taken from your Plasma settings when it has
-- them, so the keyboard layout and touchpad behave the same in both sessions.

local kde = require("kirkshell.kde")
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

-- Touchpads -----------------------------------------------------------------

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

-- Touchpads the kernel knows about: { name, vendor, product } (numbers as
-- four hex digits). A touchpad tracks fingers (BTN_TOOL_FINGER) and is not a
-- touch screen (INPUT_PROP_DIRECT).
local function touchpads()
    local list = {}
    local f = io.open("/proc/bus/input/devices", "r")
    if not f then return list end
    local dev = {}
    local function finish()
        if dev.name and dev.key and has_bit(dev.key, 0x145) and not has_bit(dev.prop or "0", 1) then
            table.insert(list, dev)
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
        dev.prop = line:match("^B: PROP=(.*)$") or dev.prop
    end
    finish()
    f:close()
    return list
end

-- Touchpads whose physical clicks Kirkus ignores (System Settings > Touchpad >
-- "Physical clicks: Ignore", for a click that is stuck or broken). Libinput
-- drops those clicks in every session, Kirkshell too, so tapping is the only
-- way to click: keep it on for them.
local function ignored_clicks()
    local ids, all = {}, false
    local f = io.open("/etc/libinput/local-overrides.quirks", "r")
    if not f then return ids, all end
    for line in f:lines() do
        if line:match("^# >>> kirkus: ignore physical touchpad clicks") then all = true end
        local id = line:match("^# >>> kirkus: ignore the physical clicks of touchpad (%x+:%x+)%s*$")
        if id then ids[id:lower()] = true end
    end
    f:close()
    return ids, all
end

-- Mouse and touchpad settings saved in Plasma (System Settings > Mouse &
-- Touchpad), plus what Plasma does without being told:
--  * Apple touchpads: click with two fingers for a right click (libinput's
--    own choice for them; Hyprland would use the bottom corner instead).
--  * touchpads with ignored physical clicks: tap to click stays on.
function kirkshell.apply_input_devices()
    local devices = {}
    for _, d in ipairs(kde.pointer_devices()) do devices[d.name] = d end

    local ignored, ignore_all = ignored_clicks()
    for _, pad in ipairs(touchpads()) do
        local name = kde.device_name(pad.name)
        local d = devices[name] or { name = name }
        devices[name] = d
        if d.clickfinger_behavior == nil and (pad.vendor == "05ac" or pad.vendor == "004c") then
            d.clickfinger_behavior = true
        end
        if ignore_all or ignored[(pad.vendor or "") .. ":" .. (pad.product or "")] then
            d.tap_to_click = true
        end
    end

    for _, d in pairs(devices) do
        local count = 0
        for key in pairs(d) do
            if key ~= "name" then count = count + 1 end
        end
        if count > 0 then hl.device(d) end
    end
    return hl.dsp.no_op()
end

kirkshell.apply_input_devices()

-- Swipe three or four fingers sideways to change virtual desktop.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" })
