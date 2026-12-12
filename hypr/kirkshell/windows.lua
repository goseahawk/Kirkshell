-- Windows float and get title bars with minimize, maximize and close
-- buttons, like on Plasma. Meta+arrow keys snap a window to half or a
-- quarter of the screen (Plasma's quick tiling).
--
-- settings.json: "tiling": true tiles windows instead of floating them
-- (Meta+F floats or tiles a single window either way), "titleBars": false
-- turns the title bars off, and "floatingMaximized": false makes maximized
-- windows fill the screen edge to edge, as in Plasma (by default they float
-- with a gap round them, like the panel).

local kde = require("kirkshell.kde")
local K = kirkshell
local noop = hl.dsp.no_op

K.tiling = kde.setting_bool("tiling", false)
local want_title_bars = kde.setting_bool("titleBars", true)
K.floating_maximized = kde.setting_bool("floatingMaximized", true)
-- The gap round maximized and quick-tiled windows: the same as the panel's
-- (quickshell/panel/Panel.qml).
K.window_gap = K.floating_maximized and 8 or 0

if K.tiling then
    -- Apps asking to be maximized on start would cover the tiling layout.
    hl.window_rule({
        name = "kirkshell-no-maximize-requests",
        match = { class = ".*" },
        suppress_event = "maximize",
    })
else
    hl.window_rule({
        name = "kirkshell-float",
        match = { class = ".*" },
        float = true,
    })
    if not K.floating_maximized then
        -- No gaps round maximized (and tiled) windows
        hl.config({ general = { gaps_in = 0, gaps_out = 0 } })
    end
end

-- Maximized windows keep this gap from the screen's edges and the panel (and
-- new windows are placed inside it).
hl.config({ general = { float_gaps = K.window_gap } })

if not K.floating_maximized then
    -- Maximized windows fill the screen edge to edge, as in Plasma.
    hl.window_rule({
        name = "kirkshell-maximized",
        match = { fullscreen_state_internal = 1 },
        rounding = 0,
        border_size = 0,
    })
end

-- Title bars ----------------------------------------------------------------
-- They come from Hyprland's own title bar plugin (hyprbars), which has to be
-- built for the Hyprland version installed: `kirkshell titlebars` does that
-- (the installer runs it, and it runs again after Hyprland updates).

local state_home = os.getenv("XDG_STATE_HOME")
if not state_home or state_home == "" then state_home = (os.getenv("HOME") or "") .. "/.local/state" end
local plugin_dir = state_home .. "/kirkshell/plugins"
local plugin = plugin_dir .. "/hyprbars.so"

local function first_line(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local line = f:read("l")
    f:close()
    return line
end

-- Load it only if it was built for the Hyprland that is running: a plugin
-- built for another version would not load.
if want_title_bars and first_line(plugin_dir .. "/hyprbars.version") == hl.version() and first_line(plugin) ~= nil then
    hl.plugin.load(plugin)
end

local border = K.border_size or 1
-- How far a window's frame reaches past its contents: the title bar on top,
-- the border all round. Quick tiling uses it to line windows up.
K.frame = { top = border, side = border }

-- Window classes that get no title bar from Kirkshell: the pattern for
-- Hyprland, and the same test in Lua (for K.has_title_bar)
local function web_app(class)
    for _, browser in ipairs({ "chrome", "msedge", "brave", "vivaldi" }) do
        local rest = class:match("^" .. browser .. "%-(.+)$")
        if rest and (rest:match("^.+%-Default$") or rest:match("^.+%-Profile_%d+$")) then return true end
    end
    return false
end
local no_bar_classes = {
    { "^(org\\.gnome\\..*)$", function(c) return c:match("^org%.gnome%.") ~= nil end },
    { "^((chrome|msedge|brave|vivaldi)-.+-(Default|Profile_[0-9]+))$", web_app },
    { "^(org\\.kde\\.plasma\\.emojier)$", function(c) return c == "org.kde.plasma.emojier" end },
    { "^(hyprland-share-picker|hyprland-dialog)$", function(c) return c == "hyprland-share-picker" or c == "hyprland-dialog" end },
}
-- the apps in own_title_bar_apps(), filled in below
local own_apps = {}

local function font_px(spec)
    -- KDE fonts read "Family,points,pixels,..." (points -1 when pixels are set)
    local pt, px = spec:match("^[^,]*,([%-%d.]+),([%-%d]+)")
    pt, px = tonumber(pt), tonumber(px)
    if pt and pt > 0 then return math.floor(pt * 96 / 72 + 0.5) end
    if px and px > 0 then return px end
    return 13
end

-- Apps that draw their own minimize, maximize and close buttons, in small
-- letters: the ones in share/own-title-bars.txt, less those Kirkshell
-- Settings gave a title bar back ("withTitleBar" in settings.json), plus
-- those it took it away from ("noTitleBar").
function K.own_title_bar_apps()
    local list, seen, keep = {}, {}, {}
    for _, app in ipairs(kde.setting_list("withTitleBar")) do keep[app:lower()] = true end
    local function add(app, listed)
        app = app:lower()
        if app == "" or seen[app] or (listed and keep[app]) then return end
        seen[app] = true
        table.insert(list, app)
    end
    local f = io.open((K.dir or "") .. "/share/own-title-bars.txt", "r")
    if f then
        for line in f:lines() do
            add(line:gsub("#.*$", ""):match("^%s*(.-)%s*$"), true)
        end
        f:close()
    end
    for _, app in ipairs(kde.setting_list("noTitleBar")) do add(app, false) end
    return list
end

if hl.plugin.hyprbars ~= nil then
    local g = kde.read("kdeglobals")
    local c = kde.colors()
    local bar = kde.hex(kde.get(g, "WM", "activeBackground")) or c.window
    local text = kde.hex(kde.get(g, "WM", "activeForeground")) or c.text
    local bar_inactive = kde.hex(kde.get(g, "WM", "inactiveBackground")) or bar
    local text_inactive = kde.hex(kde.get(g, "WM", "inactiveForeground")) or c.muted
    -- the close button in the accent colour, its cross in the colour text
    -- has on the accent (as on selected items)
    local close = c.accent
    local close_glyph = c.accent_text

    local font = kde.get(g, "WM", "activeFont") or kde.get(g, "General", "font") or "Noto Sans,10"
    local family = font:match("^([^,]+)") or "Noto Sans"
    local weight = tonumber(font:match("^[^,]*,[^,]*,[^,]*,[^,]*,(%d+)") or "")
    -- Qt 6 weights run 100-900, Qt 5 ones 0-99 (75 = bold)
    local bold = weight and ((weight > 100 and weight >= 600) or (weight <= 100 and weight >= 63))

    local height = 30
    hl.config({
        plugin = {
            hyprbars = {
                enabled = true,
                bar_height = height,
                bar_color = "rgb(" .. bar .. ")",
                col = { text = "rgb(" .. text .. ")" },
                bar_text_font = family,
                bar_text_size = font_px(font),
                bar_text_weight = bold and "bold" or "normal",
                bar_text_align = "center",
                bar_title_enabled = true,
                bar_buttons_alignment = "right",
                bar_part_of_window = true,
                bar_precedence_over_border = true,
                bar_padding = 10,
                bar_button_padding = 9,
                inactive_button_color = "rgba(" .. text_inactive .. "1a)",
                on_double_click = "hyprctl dispatch 'kirkshell.toggle_maximize()'",
            },
        },
    })

    -- Buttons are laid out from the right edge: close, maximize, minimize.
    -- A click focuses the window first, so they act on the active window.
    local function button(icon, color, glyph, action)
        hl.plugin.hyprbars.add_button({
            bg_color = color,
            fg_color = "rgb(" .. glyph .. ")",
            size = 18,
            icon = icon,
            action = "hyprctl dispatch '" .. action .. "'",
        })
    end
    button("✕", "rgb(" .. close .. ")", close_glyph, "kirkshell.close()")
    button("□", "rgba(" .. text .. "1f)", text, "kirkshell.toggle_maximize()")
    button("−", "rgba(" .. text .. "1f)", text, "kirkshell.minimize()")

    -- Windows in the background: dimmer title bar, like Breeze.
    hl.window_rule({
        name = "kirkshell-title-inactive",
        match = { focus = false },
        ["hyprbars:bar_color"] = "rgb(" .. bar_inactive .. ")",
        ["hyprbars:title_color"] = "rgb(" .. text_inactive .. ")",
    })

    -- Apps that draw their own title bar (GNOME's apps, web apps installed
    -- from a browser) and small helper windows get no second one.
    for i, rule in ipairs(no_bar_classes) do
        hl.window_rule({ name = "kirkshell-no-title-" .. i, match = { class = rule[1] }, ["hyprbars:no_bar"] = true })
    end
    -- and so do the browsers and other apps listed (see own_title_bar_apps)
    local own = {}
    for _, app in ipairs(K.own_title_bar_apps()) do
        own_apps[app] = true
        table.insert(own, (app:gsub("[%^%$%(%)%.%[%]%*%+%?{}|\\]", "\\%0")))
    end
    if #own > 0 then
        hl.window_rule({
            name = "kirkshell-own-title-bars",
            match = { class = "(?i)^(" .. table.concat(own, "|") .. ")$" },
            ["hyprbars:no_bar"] = true,
        })
    end
    hl.window_rule({
        name = "kirkshell-no-title-pip",
        match = { title = "^(Picture-in-Picture|Picture in picture)$" },
        ["hyprbars:no_bar"] = true,
    })

    K.frame.top = border + height
    K.title_bar_height = height
end

-- Does this window have Kirkshell's title bar? The same rules as above (but
-- not ones added with kirkshell.no_title_bar() below).
function K.has_title_bar(win)
    if not K.title_bar_height or not win then return false end
    local class, title = win.class or "", win.title or ""
    if own_apps[class:lower()] then return false end
    for _, rule in ipairs(no_bar_classes) do
        if rule[2](class) then return false end
    end
    return title ~= "Picture-in-Picture" and title ~= "Picture in picture"
end

-- How far this window's frame reaches past its contents (title bar, border),
-- and how round its corners are
function K.frame_of(win)
    local fs = win and win.fullscreen or 0
    if fs & 2 ~= 0 then return { top = 0, side = 0, radius = 0 } end
    local edge_to_edge = fs & 1 ~= 0 and not K.floating_maximized
    local side = edge_to_edge and 0 or border
    local top = side + (K.has_title_bar(win) and K.title_bar_height or 0)
    return { top = top, side = side, radius = edge_to_edge and 0 or (K.rounding or 0) }
end

-- No title bar for windows matching a class pattern, for your own
-- hyprland.lua: kirkshell.no_title_bar("^(com\\.example\\..*)$")
function K.no_title_bar(class_pattern)
    if hl.plugin.hyprbars == nil then return end
    K.no_title_count = (K.no_title_count or 0) + 1
    hl.window_rule({
        name = "kirkshell-user-no-title-" .. K.no_title_count,
        match = { class = class_pattern },
        ["hyprbars:no_bar"] = true,
    })
end

-- Quick tiling ----------------------------------------------------------------
-- Meta+Left/Right: left or right half. Meta+Up/Down: top or bottom half.
-- Combine them for a quarter (Meta+Left then Meta+Up: top left). The
-- opposite key goes back one step, and back to where the window was.

local tiles = {}

-- The part of a monitor windows may use (without the panel), in layout
-- coordinates.
function K.work_area(mon)
    local w, h = mon.width / mon.scale, mon.height / mon.scale
    if mon.transform % 2 == 1 then w, h = h, w end
    local r = mon.reserved or {}
    local left, top, right, bottom = r.left or 0, r.top or 0, r.right or 0, r.bottom or 0
    return { x = mon.x + left, y = mon.y + top, w = w - left - right, h = h - top - bottom }
end

local function same_box(a, b)
    return a and b and math.abs(a.x - b.x) <= 2 and math.abs(a.y - b.y) <= 2
        and math.abs(a.w - b.w) <= 2 and math.abs(a.h - b.h) <= 2
end

local function place(win, box)
    hl.dispatch(hl.dsp.window.resize({ x = math.floor(box.w), y = math.floor(box.h), window = win }))
    hl.dispatch(hl.dsp.window.move({ x = math.floor(box.x), y = math.floor(box.y), window = win }))
end

-- The window's contents box for a tile: the frame (title bar, border) must
-- fit inside the tile too, and so must the gap round maximized windows (half
-- of it between two tiles).
local function tile_box(area, h, v, f)
    local g = K.window_gap or 0
    area = { x = area.x + g, y = area.y + g, w = area.w - 2 * g, h = area.h - 2 * g }
    local x, w = area.x, area.w
    if h == "left" then
        w = area.w / 2 - g / 2
    elseif h == "right" then
        x, w = area.x + area.w / 2 + g / 2, area.w / 2 - g / 2
    end
    local y, ht = area.y, area.h
    if v == "top" then
        ht = area.h / 2 - g / 2
    elseif v == "bottom" then
        y, ht = area.y + area.h / 2 + g / 2, area.h / 2 - g / 2
    end
    f = f or K.frame
    return { x = x + f.side, y = y + f.top, w = w - 2 * f.side, h = ht - f.top - f.side }
end

function K.quick_tile(dir)
    local win = hl.get_active_window()
    if not win then return noop() end
    if not win.floating then
        -- a tiled window: swap it with its neighbour, as before
        hl.dispatch(hl.dsp.window.move({ direction = dir }))
        return noop()
    end
    local mon = win.monitor or hl.get_active_monitor()
    if not mon then return noop() end
    if (win.fullscreen or 0) ~= 0 then
        hl.dispatch(hl.dsp.window.fullscreen({ window = win, mode = "maximized", action = "unset" }))
    end

    local now = { x = win.at.x, y = win.at.y, w = win.size.x, h = win.size.y }
    local t = tiles[win.address]
    -- moved or resized by hand since: start over from where it is now
    if t and not same_box(t.box, now) then t = nil end
    t = t or { restore = now }

    -- the opposite direction undoes a half, the same one sets it
    local opposite = { left = "right", right = "left", top = "bottom", bottom = "top" }
    local function step(current, want)
        if current == opposite[want] then return nil end
        return want
    end
    if dir == "left" or dir == "right" then
        t.h = step(t.h, dir)
    elseif dir == "up" then
        t.v = step(t.v, "top")
    elseif dir == "down" then
        t.v = step(t.v, "bottom")
    end

    if t.h == nil and t.v == nil then
        tiles[win.address] = nil
        place(win, t.restore)
        return noop()
    end
    -- (a window without a title bar goes right up to the top of its tile)
    local frame = { side = K.frame.side, top = K.frame.side + (K.has_title_bar(win) and K.title_bar_height or 0) }
    t.box = tile_box(K.work_area(mon), t.h, t.v, frame)
    tiles[win.address] = t
    place(win, t.box)
    return noop()
end

hl.on("window.close", function(win)
    if win then tiles[win.address] = nil end
end)
