-- Plasma-style window actions (minimize, show desktop, virtual desktops) and
-- session startup. The functions live in the global "kirkshell" table so the
-- panel can call them, e.g.  hyprctl dispatch 'kirkshell.show_desktop()'

local kde = require("kirkshell.kde")

kirkshell = kirkshell or {}
local K = kirkshell

-- Folder Kirkshell is installed in (this file is <dir>/hypr/kirkshell/session.lua)
local here = debug.getinfo(1, "S").source:gsub("^@", "")
K.dir = here:match("^(.*)/hypr/kirkshell/[^/]*$") or ((os.getenv("HOME") or "") .. "/.local/share/kirkshell")

-- Number of virtual desktops shown in the pager (settings.json "desktops").
K.desktops = math.max(1, math.min(20, kde.setting_number("desktops", 4)))

local MINIMIZED = "special:minimized"
local DESKTOP = "special:desktop"
local noop = hl.dsp.no_op

local function shell_quote(s)
    return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

local function window_by_address(address)
    if address == nil then return hl.get_active_window() end
    address = tostring(address)
    if not address:match("^0x") then address = "0x" .. address end
    return hl.get_window("address:" .. address)
end

local function is_on(win, name)
    return win and win.workspace and win.workspace.name == name
end

local function current_workspace()
    local ws = hl.get_active_workspace()
    if ws and not ws.special then return ws.id end
    return 1
end

-- Minimize: park the window on a hidden workspace; the panel shows it.
function K.minimize(address)
    local win = window_by_address(address)
    if win and not is_on(win, MINIMIZED) then
        hl.dispatch(hl.dsp.window.move({ window = win, workspace = MINIMIZED, follow = false }))
    end
    return noop()
end

-- Bring a window back (from minimized or "show desktop") and focus it.
function K.activate(address)
    local win = window_by_address(address)
    if not win then return noop() end
    if is_on(win, MINIMIZED) or is_on(win, DESKTOP) then
        hl.dispatch(hl.dsp.window.move({ window = win, workspace = current_workspace(), follow = false }))
    end
    hl.dispatch(hl.dsp.focus({ window = win }))
    if win.floating then
        hl.dispatch(hl.dsp.window.alter_zorder({ window = win, mode = "top" }))
    end
    return noop()
end

-- A click on the app on the panel: focus it, or minimize it if it is
-- already focused.
function K.toggle(address)
    local win = window_by_address(address)
    if not win then return noop() end
    local active = hl.get_active_window()
    if active and active.address == win.address and not is_on(win, MINIMIZED) and not is_on(win, DESKTOP) then
        return K.minimize(address)
    end
    return K.activate(address)
end

function K.toggle_maximize(address)
    local win = window_by_address(address)
    if win then
        hl.dispatch(hl.dsp.window.fullscreen({ window = win, mode = "maximized", action = "toggle" }))
    end
    return noop()
end

function K.close(address)
    local win = window_by_address(address)
    if win then hl.dispatch(hl.dsp.window.close({ window = win })) end
    return noop()
end

function K.move_to_desktop(address, desktop)
    local win = window_by_address(address)
    if win then
        hl.dispatch(hl.dsp.window.move({ window = win, workspace = tonumber(desktop) or desktop, follow = false }))
    end
    return noop()
end

-- Apps asking to be minimized: from their own title-bar buttons (passed on
-- by the kirkshell-minimize plugin, as Hyprland drops these requests) or
-- from other taskbars. Asking to come back only restores a hidden window,
-- so an app can't use it to take focus.
hl.on("window.minimize", function(win, minimize)
    if not win then return end
    if minimize then
        K.minimize(win.address)
    elseif is_on(win, MINIMIZED) or is_on(win, DESKTOP) then
        K.activate(win.address)
    end
end)

-- Load that plugin, if it was built for the Hyprland that is running (one
-- built for another version would not load). `kirkshell titlebars` builds
-- it, with the title bars.
do
    local state = os.getenv("XDG_STATE_HOME")
    if not state or state == "" then state = (os.getenv("HOME") or "") .. "/.local/state" end
    local dir = state .. "/kirkshell/plugins"
    local f = io.open(dir .. "/minimize.version", "r")
    local built_for = f and f:read("l")
    if f then f:close() end
    local so = io.open(dir .. "/minimize.so", "r")
    if so then so:close() end
    if so and built_for == hl.version() then
        hl.plugin.load(dir .. "/minimize.so")
    end
end

-- Show desktop (Meta+D): hide every window on this desktop, again to bring them back.
local hidden = {}

function K.show_desktop()
    local ws = current_workspace()
    local back = hidden[ws]
    if back then
        hidden[ws] = nil
        for _, address in ipairs(back) do
            local win = window_by_address(address)
            if win and is_on(win, DESKTOP) then
                hl.dispatch(hl.dsp.window.move({ window = win, workspace = ws, follow = false }))
            end
        end
        return noop()
    end
    local list = {}
    for _, win in ipairs(hl.get_windows({ workspace = ws })) do
        table.insert(list, win.address)
    end
    if #list == 0 then return noop() end
    hidden[ws] = list
    for _, address in ipairs(list) do
        hl.dispatch(hl.dsp.window.move({ window = window_by_address(address), workspace = DESKTOP, follow = false }))
    end
    return noop()
end

-- Leaving a desktop with hidden windows brings them back, like Plasma does.
hl.on("workspace.active", function(ws)
    for id, list in pairs(hidden) do
        if not ws or ws.id ~= id then
            hidden[id] = nil
            for _, address in ipairs(list) do
                local win = window_by_address(address)
                if win and is_on(win, DESKTOP) then
                    hl.dispatch(hl.dsp.window.move({ window = win, workspace = id, follow = false }))
                end
            end
        end
    end
end)

-- Next/previous virtual desktop, wrapping around like Plasma's pager.
function K.desktop_step(delta, take_window)
    local count = K.desktops
    local cur = current_workspace()
    for _, ws in ipairs(hl.get_workspaces()) do
        if not ws.special and ws.id and ws.id > count and ws.windows > 0 then count = math.max(count, ws.id) end
    end
    local target = ((cur - 1 + delta) % count) + 1
    if take_window then
        hl.dispatch(hl.dsp.window.move({ workspace = target, follow = true }))
    else
        hl.dispatch(hl.dsp.focus({ workspace = target }))
    end
    return noop()
end

-- Run a Kirkshell helper from bin/
function K.run(cmd)
    hl.exec_cmd(shell_quote(K.dir .. "/bin/kirkshell") .. " " .. cmd)
    return noop()
end

-- Start the rest of the desktop once Hyprland is up.
hl.on("hyprland.start", function()
    hl.exec_cmd(shell_quote(K.dir .. "/bin/kirkshell-session-start"))
end)
