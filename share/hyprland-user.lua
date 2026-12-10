-- Your own Kirkshell settings for Hyprland.
--
-- This file is loaded after Kirkshell's own settings, so anything here wins,
-- and Kirkshell updates never change it. After editing, log out and back in
-- (or run: kirkshell reload). Keyboard layout, mouse and touchpad settings
-- come from System Settings, as in Plasma.
--
-- Hyprland's documentation: https://wiki.hypr.land/Configuring/
--
-- Examples: remove the "--" in front of a line to use it.

-- Open Kate with Meta+K:
-- hl.bind("SUPER + K", hl.dsp.exec_cmd("kate"))

-- Set up one screen by hand (its name is in: hyprctl monitors):
-- hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = 1.5 })

-- Gaps between windows:
-- hl.config({ general = { gaps_in = 4, gaps_out = 8 } })
