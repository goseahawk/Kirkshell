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

-- Screens are set up in Kirkshell Settings (Meta+P). Settings saved there
-- win over a screen rule here.

-- No title bar for an app that draws its own (its name is in: hyprctl clients):
-- kirkshell.no_title_bar("^(com.example.App)$")

-- Gaps between windows (when you tile them):
-- hl.config({ general = { gaps_in = 4, gaps_out = 8 } })
