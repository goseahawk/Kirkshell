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

-- Mouse and touchpad settings saved in System Settings > Mouse & Touchpad.
for _, device in ipairs(kde.pointer_devices()) do
    hl.device(device)
end

-- Swipe three or four fingers sideways to change virtual desktop.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" })
