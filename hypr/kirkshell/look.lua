-- Window look: Kirkus colors, soft Breeze-style shadows, calm animations.

local kde = require("kirkshell.kde")
local c = kde.colors()

-- A thin outline round each window, as in Breeze, and rounded corners
-- (windows.lua needs them too)
kirkshell.border_size = 1
kirkshell.rounding = 8

hl.config({
    general = {
        gaps_in = 4,
        gaps_out = 8,
        border_size = kirkshell.border_size,
        col = {
            active_border = "rgb(" .. c.accent .. ")",
            inactive_border = "rgba(" .. c.muted .. "33)",
        },
        layout = "dwindle",
        resize_on_border = true,
        extend_border_grab_area = 10,
        hover_icon_on_border = true,
        snap = {
            enabled = true,
            window_gap = 10,
            monitor_gap = 10,
        },
    },

    decoration = {
        rounding = kirkshell.rounding,
        rounding_power = 2,
        active_opacity = 1.0,
        inactive_opacity = 1.0,
        dim_modal = true,
        shadow = {
            enabled = true,
            range = 18,
            render_power = 3,
            offset = { 0, 4 },
            color = "rgba(00000066)",
            color_inactive = "rgba(00000033)",
        },
        blur = {
            enabled = true,
            size = 6,
            passes = 2,
            new_optimizations = true,
            vibrancy = 0.1,
            popups = false,
        },
    },

    group = {
        col = {
            border_active = "rgb(" .. c.accent .. ")",
            border_inactive = "rgba(" .. c.muted .. "33)",
        },
        groupbar = {
            font_family = "Google Sans",
            font_size = 10,
            height = 18,
            gradients = true,
            rounding = 4,
            gradient_rounding = 4,
            text_color = "rgb(" .. c.accent_text .. ")",
            text_color_inactive = "rgb(" .. c.text .. ")",
            col = {
                active = "rgb(" .. c.accent .. ")",
                inactive = "rgb(" .. c.window .. ")",
            },
        },
    },

    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        force_default_wallpaper = 0,
        background_color = "rgb(" .. c.view .. ")",
        font_family = "Google Sans",
    },

    animations = {
        enabled = true,
    },
})

-- Short, smooth animations in the spirit of Plasma's defaults.
hl.curve("kirkOut", { type = "bezier", points = { { 0.22, 1 }, { 0.36, 1 } } })
hl.curve("kirkInOut", { type = "bezier", points = { { 0.65, 0 }, { 0.35, 1 } } })
hl.curve("kirkLinear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })

hl.animation({ leaf = "global", enabled = true, speed = 4, bezier = "kirkOut" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.5, bezier = "kirkOut", style = "popin 90%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.8, bezier = "kirkLinear", style = "popin 90%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3, bezier = "kirkOut" })
hl.animation({ leaf = "fade", enabled = true, speed = 2.5, bezier = "kirkOut" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.8, bezier = "kirkLinear" })
hl.animation({ leaf = "border", enabled = true, speed = 3, bezier = "kirkOut" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 2, bezier = "kirkOut", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.5, bezier = "kirkLinear", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.5, bezier = "kirkInOut", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3, bezier = "kirkOut", style = "slidevert" })
