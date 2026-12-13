-- Runs Kirkshell's Hyprland config against a pretend Hyprland and checks
-- what it does: touchpads, title bars, screens and the lid, quick tiling.
--   lua tests/config-test.lua        (Lua 5.5, from the repository folder)

local repo = arg and arg[0] and arg[0]:match("^(.*)/tests/[^/]*$") or "."
local tmp = os.tmpname()
os.remove(tmp)
os.execute("mkdir -p '" .. tmp .. "'")

local failures, checks = 0, 0
local function check(cond, what)
    checks = checks + 1
    if not cond then
        failures = failures + 1
        print("FAIL: " .. what)
    end
end

local function write(path, text)
    os.execute("mkdir -p '" .. path:match("^(.*)/[^/]*$") .. "'")
    local f = assert(io.open(path, "w"))
    f:write(text)
    f:close()
end

-- Files the config reads from the system, redirected to test copies
local fake_files = {}
local real_open = io.open
io.open = function(path, mode)
    if fake_files[path] ~= nil then
        if fake_files[path] == false then return nil, "missing" end
        return real_open(fake_files[path], mode)
    end
    return real_open(path, mode)
end
local real_popen = io.popen
io.popen = function(cmd, mode)
    if cmd:match("/proc/acpi/button/lid") then
        return real_popen("cat '" .. (fake_files["lid"] or "/dev/null") .. "' 2>/dev/null", mode)
    end
    return real_popen(cmd, mode)
end

local env = {
    HOME = tmp .. "/home",
    XDG_CONFIG_HOME = tmp .. "/home/.config",
    XDG_STATE_HOME = tmp .. "/home/.local/state",
    XDG_RUNTIME_DIR = tmp .. "/run",
}
os.execute("mkdir -p '" .. tmp .. "/run'")
local real_getenv = os.getenv
os.getenv = function(name)
    if env[name] ~= nil then return env[name] or nil end
    if name == "XDG_CONFIG_DIRS" then return tmp .. "/etc-xdg" end
    return real_getenv(name)
end

package.path = repo .. "/hypr/?.lua;?.lua;" .. package.path

-- The pretend Hyprland -------------------------------------------------------

local H -- what the config did, reset for each load

local function dispatcher(name)
    return function(args) return { dsp = name, args = args } end
end
local function namespace(prefix)
    return setmetatable({}, {
        __index = function(t, k)
            local v = dispatcher(prefix .. k)
            rawset(t, k, v)
            return v
        end,
    })
end

local function new_hl(state)
    local hl = {}
    hl.version = function() return "0.57.2" end
    hl.config = function(t) table.insert(H.config, t) end
    hl.monitor = function(t) table.insert(H.monitors, t) end
    hl.window_rule = function(t) table.insert(H.window_rules, t); return t end
    hl.layer_rule = function(t) return t end
    hl.workspace_rule = function(t) return t end
    hl.bind = function(keys, fn, opts) H.binds[keys] = { fn = fn, opts = opts } end
    hl.unbind = function() end
    hl.define_submap = function(name, fn) fn() end
    hl.on = function(event, fn)
        H.events[event] = H.events[event] or {}
        table.insert(H.events[event], fn)
    end
    hl.device = function(t) H.devices[t.name] = t end
    hl.timer = function(fn, opts)
        local t = { fn = fn, opts = opts, enabled = true }
        t.set_enabled = function(self, on) self.enabled = on end
        table.insert(H.timers, t)
        return t
    end
    hl.get_layers = function(filter)
        local list = {}
        for _, l in ipairs(state.layers or {}) do
            if not filter or not filter.namespace or l.namespace == filter.namespace then table.insert(list, l) end
        end
        return list
    end
    hl.get_devices = function() return state.devices or {} end
    hl.gesture = function() end
    hl.curve = function() end
    hl.animation = function() end
    hl.exec_cmd = function(cmd) table.insert(H.exec, cmd) end
    hl.dispatch = function(d) table.insert(H.dispatched, d) end
    hl.get_monitors = function() return state.monitors or {} end
    hl.get_active_monitor = function() return (state.monitors or {})[1] end
    hl.get_active_window = function() return state.active_window end
    hl.get_window = function(sel)
        for _, w in ipairs(state.windows or {}) do
            if sel == "address:" .. w.address then return w end
        end
        return state.active_window
    end
    hl.get_windows = function() return {} end
    hl.get_workspaces = function() return {} end
    hl.get_active_workspace = function() return { id = 1, special = false } end
    hl.dsp = namespace("")
    hl.dsp.window = namespace("window.")
    hl.dsp.no_op = function() return { dsp = "no_op" } end
    hl.plugin = {
        load = function(path) table.insert(H.plugins, path) end,
    }
    if state.hyprbars then
        hl.plugin.hyprbars = {
            add_button = function(t) table.insert(H.buttons, t) end,
            set_title = function() end,
        }
    end
    return hl
end

-- Load the whole config the way Hyprland does: a fresh state each time.
local function load_config(state)
    H = { config = {}, monitors = {}, window_rules = {}, binds = {}, events = {}, devices = {},
          exec = {}, dispatched = {}, plugins = {}, buttons = {}, timers = {} }
    for name in pairs(package.loaded) do
        if name:match("^kirkshell") or name:match("hyprland$") then package.loaded[name] = nil end
    end
    _G.hl = new_hl(state or {})
    _G.kirkshell = nil
    local ok, err = pcall(dofile, repo .. "/hypr/hyprland.lua")
    check(ok, "config loads: " .. tostring(err))
    return H
end

local function config_value(path)
    -- last value set for a dotted path such as "general.gaps_out"
    local found
    for _, t in ipairs(H.config) do
        local v = t
        for part in path:gmatch("[^.]+") do
            if type(v) ~= "table" then v = nil break end
            v = v[part]
        end
        if v ~= nil then found = v end
    end
    return found
end

local function rule_named(name)
    for _, r in ipairs(H.window_rules) do
        if r.name == name then return r end
    end
end

local function monitor(name, desc, enabled, extra)
    local m = { name = name, description = desc, enabled = enabled ~= false, x = 0, y = 0,
                width = 1440, height = 900, scale = 1, transform = 0,
                reserved = { top = 0, right = 0, bottom = 44, left = 0 } }
    for k, v in pairs(extra or {}) do m[k] = v end
    return m
end

local function fire(event, ...)
    for _, fn in ipairs(H.events[event] or {}) do fn(...) end
end

local function rules_for(output)
    local list = {}
    for _, r in ipairs(H.monitors) do
        if r.output == output then table.insert(list, r) end
    end
    return list
end
local function last_rule_for(output)
    local list = rules_for(output)
    return list[#list]
end

-- 1. A plain start ------------------------------------------------------------
load_config({})
check(rule_named("kirkshell-float") ~= nil, "windows float by default")
check(config_value("general.float_gaps") == 8, "maximized windows float with the panel's gap round them")
check(rule_named("kirkshell-maximized") == nil, "and keep their round corners")
check(#H.plugins == 0, "no title bar plugin loaded when none is built")
check(H.binds["switch:on:Lid Switch"] ~= nil and H.binds["switch:on:Lid Switch"].opts.locked, "lid close is bound, also when locked")
check(H.binds["switch:off:Lid Switch"] ~= nil, "lid open is bound")
check(H.binds["SUPER + Left"] ~= nil, "Meta+Left is bound")
for _, key in ipairs({ "SUPER + Super_L", "SUPER + Super_R" }) do
    local b = H.binds[key]
    check(b and b.opts.release and b.fn.dsp == "global" and b.fn.args == "kirkshell:launcher-key",
          key .. ": Meta on its own opens the launcher when let go")
end
check(H.binds["SUPER + P"] and H.binds["SUPER + P"].fn.args == "kirkshell:display-settings"
      and not H.binds["SUPER + P"].opts.release, "Meta+P opens the Displays page of Kirkshell Settings")
-- the file manager and terminal chosen in Kirkshell Settings
for key, cmd in pairs({ ["SUPER + E"] = "files", ["CTRL + ALT + T"] = "terminal" }) do
    local b = H.binds[key]
    local ran = b and type(b.fn) == "function" and (b.fn() or true) and H.exec[#H.exec]
    check(ran and ran:match("/bin/kirkshell' " .. cmd .. "$"), key .. " opens the chosen " .. cmd)
end

-- 2. Tiling instead ------------------------------------------------------------
write(env.XDG_CONFIG_HOME .. "/kirkshell/settings.json", '{ "tiling": true, "desktops": 3 }')
load_config({})
check(rule_named("kirkshell-float") == nil, "tiling setting: windows do not all float")
check(rule_named("kirkshell-no-maximize-requests") ~= nil, "tiling setting: maximize requests ignored")
check(kirkshell.desktops == 3, "desktops setting read")
H.dispatched = {}
H.binds["CTRL + F3"].fn()
check(#H.dispatched == 1 and H.dispatched[1].dsp == "focus" and H.dispatched[1].args.workspace == 3,
      "Ctrl+F3 goes to desktop 3 of 3")
H.dispatched = {}
H.binds["CTRL + F4"].fn()
H.binds["SUPER + SHIFT + 4"].fn()
check(#H.dispatched == 0, "Ctrl+F4 and Meta+Shift+4 do nothing with 3 desktops")
H.binds["SUPER + SHIFT + 2"].fn()
check(#H.dispatched == 1 and H.dispatched[1].dsp == "window.move" and H.dispatched[1].args.workspace == 2,
      "Meta+Shift+2 takes the window to desktop 2")
os.remove(env.XDG_CONFIG_HOME .. "/kirkshell/settings.json")
-- one desktop unless you choose more; the old default of 4 counts as unchosen
for _, t in ipairs({ { '{}', 1 }, { '{ "desktops": 4, "settingsVersion": 1 }', 1 },
                     { '{ "desktops": 4 }', 1 }, { '{ "desktops": 4, "settingsVersion": 2 }', 4 },
                     { '{ "desktops": 2, "settingsVersion": 1 }', 2 } }) do
    write(env.XDG_CONFIG_HOME .. "/kirkshell/settings.json", t[1])
    load_config({})
    check(kirkshell.desktops == t[2], t[1] .. ": " .. t[2] .. " desktop(s)")
end
os.remove(env.XDG_CONFIG_HOME .. "/kirkshell/settings.json")

-- Maximized windows edge to edge instead
write(env.XDG_CONFIG_HOME .. "/kirkshell/settings.json", '{ "floatingMaximized": false }')
load_config({})
check(config_value("general.float_gaps") == 0 and config_value("general.gaps_out") == 0,
      "floatingMaximized off: no gaps round maximized windows")
check(rule_named("kirkshell-maximized") ~= nil, "floatingMaximized off: square corners when maximized")
os.remove(env.XDG_CONFIG_HOME .. "/kirkshell/settings.json")

-- 3. Touchpads -------------------------------------------------------------------
write(tmp .. "/proc-input", [[
I: Bus=0003 Vendor=05ac Product=0291 Version=0111
N: Name="Apple Inc. Apple Internal Keyboard / Trackpad"
P: Phys=usb-0000:00:14.0-5/input0
H: Handlers=sysrq kbd leds event4
B: PROP=0
B: EV=120013
B: KEY=10000 0 0 0 1007b00011007 ff9f207ac14057ff febeffdfffefffff fffffffffffffffe

I: Bus=0003 Vendor=05ac Product=0291 Version=0111
N: Name="bcm5974"
P: Phys=usb-0000:00:14.0-5/input2
H: Handlers=event7 mouse0
B: PROP=5
B: EV=b
B: KEY=e520 10000 0 0 0 0
B: ABS=663800013000003

I: Bus=0011 Vendor=0002 Product=0007 Version=01b1
N: Name="SynPS/2 Synaptics TouchPad"
H: Handlers=mouse1 event8
B: PROP=5
B: EV=b
B: KEY=e520 10000 0 0 0 0
B: ABS=660800011000003

I: Bus=0018 Vendor=04f3 Product=2a1c Version=0100
N: Name="ELAN, Inc. Touchscreen"
H: Handlers=event9
B: PROP=2
B: EV=b
B: KEY=400 0 0 0 0 0
B: ABS=3273800000000003

I: Bus=0003 Vendor=046d Product=c52b Version=0111
N: Name="Logitech USB Receiver"
H: Handlers=sysrq kbd leds event5
B: PROP=0
B: EV=12001f
B: KEY=3f000303ff 0 0 483ffff17aff32d bfd4444600000000 1 130ff38b17c007 ffff7bfad9415fff ffbeffdfffefffff fffffffffffffffe
B: REL=1040

I: Bus=0003 Vendor=046d Product=4082 Version=0111
N: Name="Logitech MX Master 3"
H: Handlers=event6 mouse2
B: PROP=0
B: EV=17
B: KEY=ffff0000 0 0 0 0
B: REL=1943

I: Bus=0019 Vendor=0000 Product=0005 Version=0000
N: Name="Lid Switch"
H: Handlers=event0
B: PROP=0
B: EV=21
B: SW=1

I: Bus=0003 Vendor=05ac Product=0324 Version=0110
N: Name="Apple Inc. Magic Trackpad"
P: Phys=usb-0000:00:14.0-2/input0
H: Handlers=event11 mouse4
B: PROP=0
B: EV=17
B: KEY=70000 0 0 0 0
B: REL=103

I: Bus=0003 Vendor=05ac Product=0324 Version=0110
N: Name="Apple Inc. Magic Trackpad"
P: Phys=usb-0000:00:14.0-2/input1
H: Handlers=event10 mouse3
B: PROP=5
B: EV=1b
B: KEY=e520 10000 0 0 0 0
B: ABS=663800013000003

I: Bus=0018 Vendor=1234 Product=5678 Version=0100
N: Name="Buttonless Touchpad"
H: Handlers=event12 mouse5
B: PROP=1
B: EV=b
B: KEY=e420 0 0 0 0 0
B: ABS=660800011000003
]])
write(tmp .. "/quirks", [[
# >>> kirkus: ignore the physical clicks of touchpad 05ac:0291
[kirkus ignore clicks 05ac:0291]
MatchUdevType=touchpad
MatchVendor=0x05AC
MatchProduct=0x0291
AttrEventCode=-BTN_LEFT;-BTN_RIGHT;-BTN_MIDDLE;
# <<< kirkus
]])
write(env.XDG_CONFIG_HOME .. "/kcminputrc", [[
[Libinput][1452][627][bcm5974]
NaturalScroll=false
LeftHanded=true
PointerAcceleration=-0.900

[Libinput][1452][657][bcm5974]
NaturalScroll=true
TapToClick=false
PointerAcceleration=0.400
ScrollMethod=1

[Libinput][1267][10780][ELAN, Inc. Touchpad]
TapToClick=true
TapDragLock=true
]])
fake_files["/proc/bus/input/devices"] = tmp .. "/proc-input"
fake_files["/etc/libinput/local-overrides.quirks"] = tmp .. "/quirks"
local hypr_devices = {
    { type = "keyboard", name = "apple-inc.-apple-internal-keyboard-/-trackpad" },
    { type = "pointer", name = "bcm5974" },
    { type = "pointer", name = "apple-inc.-magic-trackpad" },
    { type = "pointer", name = "apple-inc.-magic-trackpad-1" },
    { type = "switch", name = "Lid Switch" },
}
load_config({ devices = hypr_devices })
local pad = H.devices["bcm5974"]
check(pad ~= nil, "MacBook touchpad gets settings")
if pad then
    check(pad.tap_to_click == true, "ignored physical clicks keep tap to click on")
    check(pad.natural_scroll == true, "Plasma's natural scrolling carried over")
    check(pad.clickfinger_behavior == true, "Apple touchpad: two-finger click is a right click")
    check(math.abs((pad.sensitivity or 0) - 0.4) < 1e-9, "pointer speed carried over")
    check(pad.scroll_method == "2fg", "scroll method carried over")
    check(pad.left_handed == nil, "settings saved for another touchpad of the same name are left out")
end
check(H.devices["synps/2-synaptics-touchpad"] == nil, "other touchpads keep the defaults")
check(config_value("input.touchpad.tap_to_click") == false, "like Plasma, touchpads with a button don't tap unless told to")
local magic = H.devices["apple-inc.-magic-trackpad"]
check(magic and magic.clickfinger_behavior == true and magic.tap_to_click == nil,
      "Magic Trackpad with nothing saved: two-finger right click, no tapping")
local magic1 = H.devices["apple-inc.-magic-trackpad-1"]
check(magic1 and magic1.clickfinger_behavior == true, "the same settings for the name Hyprland added a number to")
check(H.devices["apple-inc.-magic-trackpad-2"] == nil and H.devices["bcm5974-1"] == nil, "no settings for names Hyprland doesn't use")
check(H.devices["buttonless-touchpad"] and H.devices["buttonless-touchpad"].tap_to_click == true,
      "a touchpad without a button taps to click")
check(H.devices["elan--inc.-touchscreen"] == nil, "touch screens are not touchpads")
local elan = H.devices["elan--inc.-touchpad"]
check(elan ~= nil and elan.tap_to_click == true and elan.drag_lock == 1, "names with commas match Hyprland's")
check(H.devices["apple-inc.-apple-internal-keyboard-/-trackpad"] == nil, "keyboards are left alone")
check(H.devices["logitech-mx-master-3"] == nil, "a mouse without saved settings keeps Hyprland's defaults")

-- what Kirkshell Settings is told about them
local json = require("kirkshell.json")
local state = json.read(env.XDG_RUNTIME_DIR .. "/kirkshell-input.json")
check(type(state) == "table" and type(state.devices) == "table", "touchpads and mice written down for Kirkshell Settings")
local by_name = {}
for _, d in ipairs(state and state.devices or {}) do by_name[d.name] = d end
local b = by_name["bcm5974"]
check(b and b.kind == "touchpad" and b.vendor == 1452 and b.product == 657 and b.clickpad == true,
    "the MacBook touchpad, with the numbers Plasma saves it under")
check(b and b.clicks_ignored == true and b.settings.tap_to_click == true, "its ignored clicks are reported")
check(b and b.settings.natural_scroll == true and b.settings.clickfinger_behavior == true
    and b.settings.disable_while_typing == true and b.settings.scroll_method == "2fg",
    "its settings: saved ones, Apple's two-finger click and Kirkshell's defaults")
check(b and table.concat(b.saved, ",") == "natural_scroll,scroll_method,sensitivity,tap_to_click", "which of them were saved")
local syn = by_name["SynPS/2 Synaptics TouchPad"]
check(syn and syn.kind == "touchpad" and syn.settings.tap_to_click == false and syn.settings.clickfinger_behavior == false
    and syn.settings.drag_lock == false and #syn.saved == 0, "a touchpad with nothing saved shows Plasma's defaults")
local mt = by_name["Apple Inc. Magic Trackpad"]
check(mt and mt.kind == "touchpad" and mt.vendor == 1452 and mt.product == 804 and mt.settings.tap_to_click == false
    and mt.settings.clickfinger_behavior == true, "the Magic Trackpad: no tapping, two-finger right click")
local mt_count = 0
for _, d in ipairs(state and state.devices or {}) do
    if d.name == "Apple Inc. Magic Trackpad" then mt_count = mt_count + 1 end
end
check(mt_count == 1, "a trackpad that also shows up as a mouse is listed once")
check(by_name["Buttonless Touchpad"] and by_name["Buttonless Touchpad"].settings.tap_to_click == true,
      "a touchpad without a button shows tapping on")
local mx = by_name["Logitech MX Master 3"]
check(mx and mx.kind == "mouse" and mx.id == "logitech-mx-master-3" and mx.settings.accel_profile == "adaptive"
    and mx.settings.tap_to_click == nil, "mice are found, with mouse settings only")
check(by_name["Logitech USB Receiver"] == nil, "a keyboard with a scroll wheel is not a mouse")
check(by_name["ELAN, Inc. Touchscreen"] == nil and by_name["Lid Switch"] == nil, "touch screens and switches are left out")
check(state and state.kirkus_clicks == false, "Kirkus's click tool is not there")

-- a mouse with settings saved (in Plasma or in Kirkshell Settings)
write(env.XDG_CONFIG_HOME .. "/kcminputrc", [[
[Libinput][1133][16514][Logitech MX Master 3]
PointerAccelerationProfile=1
PointerAcceleration=-0.250
NaturalScroll=true
ScrollFactor=0.5
]])
fake_files["/usr/local/bin/kirk-touchpad-clicks-apply"] = tmp .. "/proc-input"
load_config({})
local m = H.devices["logitech-mx-master-3"]
check(m and m.accel_profile == "flat" and m.natural_scroll == true and m.scroll_factor == 0.5
    and math.abs(m.sensitivity + 0.25) < 1e-9, "mouse settings applied")
state = json.read(env.XDG_RUNTIME_DIR .. "/kirkshell-input.json")
by_name = {}
for _, d in ipairs(state and state.devices or {}) do by_name[d.name] = d end
mx = by_name["Logitech MX Master 3"]
check(mx and mx.settings.accel_profile == "flat" and mx.settings.scroll_factor == 0.5, "and reported")
check(state and state.kirkus_clicks == true, "Kirkus's click tool found")
fake_files["/usr/local/bin/kirk-touchpad-clicks-apply"] = nil

-- applying again at run time (Kirkshell Settings changed something)
H.devices = {}
kirkshell.apply_input_devices()
check(H.devices["logitech-mx-master-3"] and H.devices["bcm5974"], "applying again sets every device again")

-- the Magic Trackpad with tapping turned off, under the name Hyprland uses
write(env.XDG_CONFIG_HOME .. "/kcminputrc", [[
[Libinput][1452][804][Apple Inc. Magic Trackpad]
TapToClick=false
NaturalScroll=true
]])
load_config({ devices = hypr_devices })
local m1 = H.devices["apple-inc.-magic-trackpad-1"]
check(m1 and m1.tap_to_click == false and m1.natural_scroll == true and m1.clickfinger_behavior == true,
      "its saved settings reach the name Hyprland added a number to")

-- plugged in later
check(#H.timers == 0, "no timer while Hyprland only reads its config (it would crash --verify-config)")
fire("hyprland.start")
check(#H.timers == 1 and H.timers[1].opts.timeout == 2000 and H.timers[1].opts.type == "repeat",
      "once Hyprland runs, looks for touchpads and mice plugged in every two seconds")
H.devices = {}
H.timers[1].fn()
check(next(H.devices) == nil, "nothing plugged in: nothing applied")
local more = {}
for _, d in ipairs(hypr_devices) do table.insert(more, d) end
table.insert(more, { type = "pointer", name = "logitech-mx-master-3" })
_G.hl.get_devices = function() return more end
H.timers[1].fn()
check(H.devices["apple-inc.-magic-trackpad-1"] ~= nil, "something plugged in: settings applied again")
H.devices = {}
H.timers[1].fn()
check(next(H.devices) == nil, "and only once")
H.devices = {}
fire("hyprland.start")
check(H.devices["apple-inc.-magic-trackpad"] ~= nil, "applied again once Hyprland has found the devices")
-- a config reload while Hyprland runs: the timer straight away
load_config({ devices = hypr_devices, monitors = { monitor("eDP-1", "Apple Computer Inc Color LCD") } })
check(#H.timers == 1, "after a config reload the timer starts straight away")

-- the old Kirkus setting (every touchpad)
write(tmp .. "/quirks", "# >>> kirkus: ignore physical touchpad clicks (System Settings > Touchpad Clicks)\n[x]\n# <<< kirkus\n")
load_config({})
check(H.devices["synps/2-synaptics-touchpad"] and H.devices["synps/2-synaptics-touchpad"].tap_to_click == true,
    "old Kirkus setting: every touchpad keeps tap to click")
fake_files["/etc/libinput/local-overrides.quirks"] = false
os.remove(env.XDG_CONFIG_HOME .. "/kcminputrc")

-- 4. Title bars ------------------------------------------------------------------
local plugin_dir = env.XDG_STATE_HOME .. "/kirkshell/plugins"
write(plugin_dir .. "/hyprbars.so", "\127ELF pretend")
write(plugin_dir .. "/hyprbars.version", "0.57.1\nold\n")
load_config({})
check(#H.plugins == 0, "a title bar plugin built for another Hyprland is not loaded")
write(plugin_dir .. "/hyprbars.version", "0.57.2\nkey\n")
load_config({})
check(H.plugins[1] == plugin_dir .. "/hyprbars.so", "the title bar plugin is loaded")
check(#H.buttons == 0, "buttons wait for the plugin")
-- the plugin reloads the config once it is in
load_config({ hyprbars = true })
check(#H.buttons == 3, "three title bar buttons")
if #H.buttons == 3 then
    check(H.buttons[1].action:match("kirkshell%.close%(%)"), "rightmost button closes")
    check(H.buttons[1].bg_color == "rgb(" .. require("kirkshell.kde").colors().accent .. ")", "close button in the accent colour")
    check(H.buttons[2].action:match("kirkshell%.toggle_maximize%(%)"), "middle button maximizes")
    check(H.buttons[3].action:match("kirkshell%.minimize%(%)"), "left button minimizes")
end
check(config_value("plugin.hyprbars.bar_height") == 30, "title bar height set")
check(config_value("plugin.hyprbars.on_double_click"):match("toggle_maximize"), "double click maximizes")
local inactive = rule_named("kirkshell-title-inactive")
check(inactive and inactive.match.focus == false and inactive["hyprbars:title_color"], "background windows get a dim title")
check(kirkshell.frame.top == 31 and kirkshell.frame.side == 1, "frame size known for quick tiling")

-- apps that draw their own buttons: one rule, any capitals, dots matched as dots
local function own_apps()
    local rule = rule_named("kirkshell-own-title-bars")
    local inner = rule and rule["hyprbars:no_bar"] and rule.match.class:match("^%(%?i%)%^%((.*)%)%$$")
    local set = {}
    for alt in (inner or ""):gmatch("[^|]+") do set[(alt:gsub("\\(.)", "%1"))] = alt end
    return set
end
local own = own_apps()
check(own["firefox"] and own["google-chrome"] and own["chromium"] and own["brave-browser"],
      "Firefox and Chrome get no second title bar")
check(own["org.mozilla.firefox"] == "org\\.mozilla\\.firefox", "dots in app names are matched as dots")
check(own["dolphin"] == nil and own[""] == nil, "other apps keep their title bar")
local webapp = rule_named("kirkshell-no-title-2")
check(webapp and ("chrome-fmgjjmmmlfnkbppncabfkddbjimcfncm-Default"):match("^chrome%-.+%-Default$")
      and webapp.match.class:find("chrome|msedge", 1, true), "web apps installed from Chrome get none either")
write(env.XDG_CONFIG_HOME .. "/kirkshell/settings.json",
      '{ "withTitleBar": ["Firefox"], "noTitleBar": ["Code", "my.app (x)", 3] }')
load_config({ hyprbars = true })
own = own_apps()
check(own["firefox"] == nil and own["google-chrome"], "one given its title bar back in Kirkshell Settings")
check(own["code"] and own["my.app (x)"] == "my\\.app \\(x\\)", "apps added in Kirkshell Settings, in small letters")
os.remove(env.XDG_CONFIG_HOME .. "/kirkshell/settings.json")

write(env.XDG_CONFIG_HOME .. "/kirkshell/settings.json", '{ "titleBars": false }')
load_config({})
check(#H.plugins == 0, "titleBars false: no plugin")
os.remove(env.XDG_CONFIG_HOME .. "/kirkshell/settings.json")

-- Apps minimizing themselves: the kirkshell-minimize plugin passes their own
-- minimize button on as "window.minimize"
local function loaded(file)
    for _, p in ipairs(H.plugins) do
        if p == plugin_dir .. "/" .. file then return true end
    end
    return false
end
write(plugin_dir .. "/minimize.so", "\127ELF pretend")
write(plugin_dir .. "/minimize.version", "0.57.1\nold\nsource 1\n")
load_config({})
check(not loaded("minimize.so"), "a minimize plugin built for another Hyprland is not loaded")
write(plugin_dir .. "/minimize.version", "0.57.2\nkey\nsource 1\n")
write(env.XDG_CONFIG_HOME .. "/kirkshell/settings.json", '{ "titleBars": false }')
load_config({})
check(loaded("minimize.so") and not loaded("hyprbars.so"), "the minimize plugin loads with title bars off too")
os.remove(env.XDG_CONFIG_HOME .. "/kirkshell/settings.json")
os.remove(plugin_dir .. "/minimize.so")
os.remove(plugin_dir .. "/minimize.version")

local showing = { address = "0xabc", floating = true, workspace = { id = 1, name = "1" } }
load_config({ active_window = showing })
fire("window.minimize", showing, true)
check(H.dispatched[1] and H.dispatched[1].dsp == "window.move"
      and H.dispatched[1].args.workspace == "special:minimized", "an app's own minimize button minimizes it")
H.dispatched = {}
fire("window.minimize", showing, false)
check(#H.dispatched == 0, "an app can't take focus by asking to come back while showing")
local minimized = { address = "0xabc", floating = true, workspace = { id = -98, name = "special:minimized" } }
load_config({ active_window = minimized })
fire("window.minimize", minimized, false)
check(H.dispatched[1] and H.dispatched[1].dsp == "window.move" and H.dispatched[1].args.workspace == 1,
      "a minimized app can bring itself back")

-- The minimize animation: the panel draws it, and says when the window can go
do
    local mon = monitor("eDP-1", "Apple Computer Inc Color LCD")
    local dolphin = { address = "0xd01", floating = true, class = "org.kde.dolphin", title = "Home", fullscreen = 0,
                      at = { x = 100, y = 140 }, size = { x = 800, y = 600 }, workspace = { id = 1, name = "1" }, monitor = mon }
    local panel = { { namespace = "kirkshell-panel" } }
    local function only(kind)
        local list = {}
        for _, d in ipairs(H.dispatched) do
            if d.dsp == kind then table.insert(list, d) end
        end
        return list
    end
    load_config({ hyprbars = true, monitors = { mon }, active_window = dolphin, windows = { dolphin }, layers = panel })
    kirkshell.minimize()
    local ev = only("event")
    -- the window as seen: 31 of title bar and border on top, 1 at the sides and bottom
    check(#ev == 1 and ev[1].args == "kirkshell-minimize,1,0xd01,99,109,802,632,eDP-1,8",
          "minimizing tells the panel where the window is: " .. tostring(ev[1] and ev[1].args))
    check(#only("window.move") == 0, "and waits for the panel before the window goes")
    local wait = H.timers[#H.timers]
    check(wait and wait.opts.timeout == 800 and wait.opts.type == "oneshot", "but not for ever")
    kirkshell.minimize()
    check(#only("event") == 1, "minimizing again meanwhile does nothing")
    kirkshell.toggle("0xd01")
    check(#only("event") == 1 and #only("window.move") == 0, "nor does a click on the panel")
    H.dispatched = {}
    kirkshell.minimize_now("0xd01", 1, true)
    local props, moves = only("window.set_prop"), only("window.move")
    check(#props == 1 and props[1].args.prop == "no_anim" and props[1].args.value == "1",
          "the window goes without its own fade (the panel draws it going)")
    check(#moves == 1 and moves[1].args.workspace == "special:minimized", "once the panel is ready, the window goes")
    check(not wait.enabled, "and the wait is over")
    local back = H.timers[#H.timers]
    H.dispatched = {}
    back.fn()
    props = only("window.set_prop")
    check(back.opts.timeout == 300 and #props == 1 and props[1].args.value == "unset", "its animations come back after")

    -- the panel doesn't answer
    H.dispatched = {}
    kirkshell.minimize()
    wait = H.timers[#H.timers]
    wait.fn()
    moves = only("window.move")
    check(#moves == 1 and moves[1].args.workspace == "special:minimized" and #only("window.set_prop") == 0,
          "if the panel doesn't answer, the window goes anyway, with its fade")
    -- an answer to an older request
    kirkshell.minimize()
    H.dispatched = {}
    kirkshell.minimize_now("0xd01", 1, true)
    check(#only("window.move") == 0, "an old answer from the panel is ignored")
    kirkshell.minimize_now("0xd01", 3, false)
    check(#only("window.move") == 1 and #only("window.set_prop") == 0, "the panel can say: go, without the animation")

    -- no panel: straight away
    load_config({ hyprbars = true, monitors = { mon }, active_window = dolphin, windows = { dolphin } })
    kirkshell.minimize()
    check(#only("event") == 0 and #only("window.move") == 1, "without the panel, minimizing is at once")

    -- coming back
    local hidden = { address = "0xd02", floating = true, class = "firefox", title = "Firefox", fullscreen = 0,
                     at = { x = 200, y = 100 }, size = { x = 1000, y = 700 },
                     workspace = { id = -98, name = "special:minimized" }, monitor = mon }
    load_config({ hyprbars = true, monitors = { mon }, active_window = dolphin, windows = { dolphin, hidden }, layers = panel })
    kirkshell.activate("0xd02")
    ev = only("event")
    -- Firefox has no title bar from Kirkshell: just the border
    check(#ev == 1 and ev[1].args == "kirkshell-restore,1,0xd02,199,99,1002,702,eDP-1,8",
          "bringing a window back tells the panel first: " .. tostring(ev[1] and ev[1].args))
    check(#only("window.move") == 0 and #only("focus") == 0, "and waits for it")
    kirkshell.restore_now("0xd02", 1, true)
    moves = only("window.move")
    check(#only("window.set_prop") == 1 and #moves == 1 and moves[1].args.workspace == 1 and #only("focus") == 1,
          "then the window comes back, without its own fade, and gets the focus")
    -- onto another screen: the same place on it
    local dell = monitor("HDMI-A-1", "Dell", true, { x = 1440, width = 1920, height = 1080 })
    load_config({ hyprbars = true, monitors = { dell, mon }, active_window = dolphin, windows = { dolphin, hidden }, layers = panel })
    kirkshell.activate("0xd02")
    ev = only("event")
    check(#ev == 1 and ev[1].args == "kirkshell-restore,1,0xd02,1639,99,1002,702,HDMI-A-1,8",
          "coming back on another screen: " .. tostring(ev[1] and ev[1].args))
    -- full screen: no frame, square corners
    local full = { address = "0xd03", floating = false, class = "mpv", title = "film", fullscreen = 2,
                   at = { x = 0, y = 0 }, size = { x = 1440, y = 900 }, workspace = { id = 1, name = "1" }, monitor = mon }
    load_config({ hyprbars = true, monitors = { mon }, active_window = full, windows = { full }, layers = panel })
    kirkshell.minimize()
    ev = only("event")
    check(#ev == 1 and ev[1].args == "kirkshell-minimize,1,0xd03,0,0,1440,900,eDP-1,0", "a full screen window: just itself")
    -- the title bar test agrees with the rules
    check(not kirkshell.has_title_bar({ class = "chrome-abcdef-Default" }) and not kirkshell.has_title_bar({ class = "org.gnome.Nautilus" })
          and not kirkshell.has_title_bar({ class = "Firefox" }) and kirkshell.has_title_bar({ class = "org.kde.kate" })
          and not kirkshell.has_title_bar({ class = "x", title = "Picture-in-Picture" }), "which windows have a title bar")
end

-- 5. Screens and the lid ---------------------------------------------------------
local lid = tmp .. "/lid"
fake_files["/proc/acpi/button/lid/LID0/state"] = lid
fake_files["lid"] = lid
local laptop = monitor("eDP-1", "Apple Computer Inc Color LCD")
local dell = monitor("HDMI-A-1", "Dell Inc. DELL U2419H 7XKJ123", true, { x = 1440, width = 1920, height = 1080 })

-- lid open, both on: nothing to change
write(lid, "state:      open\n")
local state = { monitors = { laptop, dell } }
load_config(state)
check(#H.monitors == 1 and H.monitors[1].output == "", "lid open, nothing saved: only the default screen rule")

-- closing the lid turns the laptop screen off, the Dell stays on
H.binds["switch:on:Lid Switch"].fn()
local r = last_rule_for("eDP-1")
check(r and r.disabled == true, "lid closed with a screen connected: laptop screen off")
check(#rules_for("HDMI-A-1") == 0, "lid closed: the other screen is left as it is")

-- Hyprland then reports the laptop screen gone; nothing changes back
laptop.enabled = false
fire("monitor.removed", laptop)
check(last_rule_for("eDP-1").disabled == true, "laptop screen stays off while the lid is closed")

-- opening the lid brings it back
H.binds["switch:off:Lid Switch"].fn()
r = last_rule_for("eDP-1")
check(r and r.disabled == false and r.position == "auto", "lid opened: laptop screen back on")
laptop.enabled = true

-- unplugging the other screen with the lid closed turns the laptop screen on
write(lid, "state:      closed\n")
load_config({ monitors = { laptop, dell } })
r = last_rule_for("eDP-1")
check(r and r.disabled == true, "config (re)loaded with the lid closed: laptop screen off")
laptop.enabled = false
state = { monitors = { laptop } }
_G.hl.get_monitors = function() return state.monitors end
fire("monitor.removed", dell)
r = last_rule_for("eDP-1")
check(r and r.disabled == false, "lid closed, last other screen unplugged: laptop screen on again")
laptop.enabled = true

-- lid closed without another screen: laptop screen stays on (the computer sleeps)
load_config({ monitors = { laptop } })
check(#rules_for("eDP-1") == 0, "lid closed, no other screen: nothing changes")

-- saved settings: the Dell turned off, so closing the lid keeps the laptop on
write(lid, "state:      open\n")
write(env.XDG_CONFIG_HOME .. "/kirkshell/displays.json", [[{
  "outputs": {
    "Dell Inc. DELL U2419H 7XKJ123": { "name": "HDMI-A-1", "description": "Dell Inc. DELL U2419H 7XKJ123",
      "enabled": false, "mode": "1920x1080@60", "scale": 1.25, "transform": 0 }
  },
  "layouts": {}
}]])
load_config({ monitors = { laptop, dell } })
local startup = H.monitors[2]
check(startup and startup.output == "desc:Dell Inc. DELL U2419H 7XKJ123" and startup.disabled == true and startup.scale == 1.25,
    "saved screen settings are in place before the screens appear")
r = last_rule_for("HDMI-A-1")
check(r and r.disabled == true and r.mode == "1920x1080@60" and r.scale == 1.25, "a screen turned off in Kirkshell Settings stays off")
H.binds["switch:on:Lid Switch"].fn()
check(#rules_for("eDP-1") == 0, "lid closed, the other screen is off: laptop screen stays on")

-- saved layout for the two screens together
write(env.XDG_CONFIG_HOME .. "/kirkshell/displays.json", [[{
  "outputs": {
    "Dell Inc. DELL U2419H 7XKJ123": { "name": "HDMI-A-1", "description": "Dell Inc. DELL U2419H 7XKJ123", "enabled": true },
    "Apple Computer Inc Color LCD": { "name": "eDP-1", "description": "Apple Computer Inc Color LCD", "enabled": true, "scale": 1.5 }
  },
  "layouts": {
    "Apple Computer Inc Color LCD|Dell Inc. DELL U2419H 7XKJ123": {
      "Dell Inc. DELL U2419H 7XKJ123": { "x": 0, "y": 0 },
      "Apple Computer Inc Color LCD": { "x": 1920, "y": 300 }
    }
  }
}]])
load_config({ monitors = { laptop, dell } })
check(last_rule_for("HDMI-A-1").position == "0x0", "saved arrangement: Dell on the left")
check(last_rule_for("eDP-1").position == "1920x300" and last_rule_for("eDP-1").scale == 1.5, "saved arrangement and scale: laptop on the right")
-- with the lid closed the laptop screen is off and the Dell takes its own place
H.binds["switch:on:Lid Switch"].fn()
check(last_rule_for("eDP-1").disabled == true, "saved settings: lid still turns the laptop screen off")
check(last_rule_for("HDMI-A-1").position == "auto", "Dell alone: placed automatically")

-- never every screen off
write(env.XDG_CONFIG_HOME .. "/kirkshell/displays.json", [[{ "outputs": {
  "Dell Inc. DELL U2419H 7XKJ123": { "name": "HDMI-A-1", "enabled": false },
  "Apple Computer Inc Color LCD": { "name": "eDP-1", "enabled": false } } }]])
load_config({ monitors = { laptop, dell } })
check(last_rule_for("eDP-1").disabled == false and last_rule_for("HDMI-A-1").disabled == false, "never turns every screen off")

-- mirroring
write(env.XDG_CONFIG_HOME .. "/kirkshell/displays.json", [[{ "outputs": {
  "Dell Inc. DELL U2419H 7XKJ123": { "name": "HDMI-A-1", "enabled": true, "mirror": "Apple Computer Inc Color LCD" } } }]])
write(lid, "state:      open\n")
load_config({ monitors = { laptop, dell } })
check(last_rule_for("HDMI-A-1").mirror == "eDP-1", "a screen can show the same as another")

-- two screens of the same model without serial numbers
local a = monitor("DP-1", "Acme Display", true)
local b = monitor("DP-2", "Acme Display", true)
local keys = kirkshell.screen_keys({ a, b })
check(keys["DP-1"] == "Acme Display (DP-1)" and keys["DP-2"] == "Acme Display (DP-2)", "same-model screens told apart")
check(kirkshell.layout_key({ "b", "a" }) == "a|b", "layout key sorted")
-- byte order, the same as Kirkshell Settings uses (capitals before small letters)
check(kirkshell.layout_key({ "apple LCD", "Dell U2419H", "Dell" }) == "Dell|Dell U2419H|apple LCD", "layout key sorted byte by byte")
os.remove(env.XDG_CONFIG_HOME .. "/kirkshell/displays.json")

-- 6. Quick tiling ---------------------------------------------------------------
local win = { address = "0xabc", floating = true, fullscreen = 0, at = { x = 100, y = 120 }, size = { x = 800, y = 600 },
              monitor = monitor("eDP-1", "Apple Computer Inc Color LCD") }
load_config({ hyprbars = true, monitors = { win.monitor }, active_window = win })
local function last_geometry()
    local size, pos
    for _, d in ipairs(H.dispatched) do
        if d.dsp == "window.resize" then size = d.args end
        if d.dsp == "window.move" and d.args.x then pos = d.args end
    end
    return pos, size
end
H.binds["SUPER + Left"].fn()
local pos, size = last_geometry()
-- work area 1440 x 856 (panel 44 at the bottom), less the gap of 8 round it:
-- 1424 x 840 at 8, 8; frame: 31 on top, 1 at the sides
check(pos and pos.x == 9 and pos.y == 39 and size.x == 706 and size.y == 808, "Meta+Left: left half, with the gap")
win.at, win.size = { x = pos.x, y = pos.y }, { x = size.x, y = size.y }
H.binds["SUPER + Up"].fn()
pos, size = last_geometry()
check(pos and pos.x == 9 and pos.y == 39 and size.x == 706 and size.y == 384, "then Meta+Up: top left quarter")
win.at, win.size = { x = pos.x, y = pos.y }, { x = size.x, y = size.y }
H.binds["SUPER + Down"].fn()
pos, size = last_geometry()
check(pos and size.y == 808, "then Meta+Down: back to the left half")
win.at, win.size = { x = pos.x, y = pos.y }, { x = size.x, y = size.y }
H.binds["SUPER + Right"].fn()
pos, size = last_geometry()
check(pos and pos.x == 100 and pos.y == 120 and size.x == 800 and size.y == 600, "then Meta+Right: back where it was")
-- edge to edge without the gap
write(env.XDG_CONFIG_HOME .. "/kirkshell/settings.json", '{ "floatingMaximized": false }')
win.at, win.size = { x = 100, y = 120 }, { x = 800, y = 600 }
load_config({ hyprbars = true, monitors = { win.monitor }, active_window = win })
H.binds["SUPER + Right"].fn()
pos, size = last_geometry()
check(pos and pos.x == 721 and pos.y == 31 and size.x == 718 and size.y == 824, "no gap: Meta+Right fills the right half")
os.remove(env.XDG_CONFIG_HOME .. "/kirkshell/settings.json")
-- a window without a title bar (Firefox) goes right up to the top of the tile
local fox = { address = "0xf0", floating = true, class = "firefox", fullscreen = 0, at = { x = 100, y = 120 },
              size = { x = 800, y = 600 }, monitor = win.monitor }
load_config({ hyprbars = true, monitors = { win.monitor }, active_window = fox })
H.binds["SUPER + Left"].fn()
pos, size = last_geometry()
check(pos and pos.x == 9 and pos.y == 9 and size.x == 706 and size.y == 838, "Meta+Left on a window without a title bar")
load_config({ hyprbars = true, monitors = { win.monitor }, active_window = win })
-- a tiled window is moved in the layout instead
win.floating = false
H.dispatched = {}
H.binds["SUPER + Left"].fn()
check(H.dispatched[1] and H.dispatched[1].dsp == "window.move" and H.dispatched[1].args.direction == "left", "tiled window: moved left in the layout")

-- JSON writing --------------------------------------------------------------------
do
    local json = require("kirkshell.json")
    local value = { name = 'a "quoted"\\ name\nwith lines \1 and ü', list = { 1, 2.5, -0.25, true, false },
                    empty = json.array(), nested = { x = 1 } }
    local back = json.decode(json.encode(value))
    check(back and back.name == value.name, "strings survive writing and reading")
    check(back and back.list[2] == 2.5 and back.list[3] == -0.25 and back.list[4] == true, "numbers and lists survive")
    check(json.encode(json.array()) == "[]" and json.encode({}) == "{}", "empty lists and tables")
    check(json.encode({ b = 1, a = 2 }) == '{"a":2,"b":1}', "keys in order")
    local path = tmp .. "/written.json"
    check(json.write(path, value) and json.read(path).nested.x == 1, "json.write saves a file")
end

if tmp:match("^/tmp/lua_") then os.execute("rm -rf '" .. tmp .. "'") end
print(string.format("%d checks, %d failed", checks, failures))
os.exit(failures == 0 and 0 or 1)
