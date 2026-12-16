import QtQuick
import QtQuick.Layouts
import qs.common
import qs.services

// The Touchpad and Mouse pages. Their settings are kept where Plasma keeps
// them, so they are the same in Plasma and in Kirkshell, and they apply as
// soon as they change.
SettingsPage {
    id: page

    // "touchpad" or "mouse"
    property string kind: "touchpad"
    readonly property bool pad: kind === "touchpad"

    title: pad ? "Touchpad" : "Mouse"
    description: pad ? "Tapping, clicking, scrolling and pointer speed, for each touchpad."
                : "Buttons, scrolling and pointer speed, for each mouse."

    readonly property var devices: pad ? InputDevices.touchpads : InputDevices.mice
    property string chosen: ""
    readonly property var dev: {
        for (const d of devices)
            if (d.id === chosen) return d;
        return devices.length > 0 ? devices[0] : null;
    }

    function get(key) {
        InputDevices.pending;
        return InputDevices.value(dev, key);
    }
    function put(key, value) {
        InputDevices.set(dev, key, value);
    }

    // Plasma's steps for the scrolling speed
    readonly property var scrollSpeeds: [0.1, 0.3, 0.5, 0.75, 1, 1.5, 2, 3, 5, 10, 20]
    function speedIndex(f) {
        let best = 0;
        for (let i = 0; i < scrollSpeeds.length; i++)
            if (Math.abs(scrollSpeeds[i] - f) < Math.abs(scrollSpeeds[best] - f)) best = i;
        return best;
    }

    onVisibleChanged: if (visible) InputDevices.refresh()
    Component.onCompleted: InputDevices.refresh()

    property string message: ""
    Connections {
        target: InputDevices
        function onFailed(text) { page.message = text; }
    }

    Note {
        visible: page.devices.length === 0
        font.pointSize: Theme.fontSize
        text: !InputDevices.ready ? "Looking for devices…"
              : page.pad ? "No touchpad found." : "No mouse found. Plug one in and it shows up here."
    }

    Form {
        visible: page.devices.length > 1

        FormLabel { text: "Device:" }
        KComboBox {
            Layout.preferredWidth: 320
            popupLayer: page.popupLayer
            // (bcm5974 is the name of a MacBook's own touchpad)
            options: page.devices.map(d => ({ text: d.name === "bcm5974" ? "Built-in touchpad" : d.name, value: d.id }))
            value: page.dev ? page.dev.id : ""
            onActivated: v => page.chosen = v
        }
        Item {}
        Note { text: page.pad ? "Each touchpad has its own settings." : "Each mouse has its own settings." }
    }

    Form {
        visible: page.dev !== null

        FormLabel { text: "General:" }
        SwitchRow {
            visible: page.pad
            text: "Ignore it while typing"
            checked: page.get("disable_while_typing") === true
            onToggled: c => page.put("disable_while_typing", c)
        }

        FormLabel { visible: page.pad }
        SwitchRow {
            text: "Left-handed (swap the buttons)"
            checked: page.get("left_handed") === true
            onToggled: c => page.put("left_handed", c)
        }

        FormLabel { visible: !page.pad }
        SwitchRow {
            visible: !page.pad
            text: "Press left and right buttons together to middle-click"
            checked: page.get("middle_button_emulation") === true
            onToggled: c => page.put("middle_button_emulation", c)
        }

        FormLabel { text: "Pointer speed:" }
        SliderRow {
            from: -1
            to: 1
            step: 0.05
            value: Number(page.get("sensitivity") || 0)
            valueText: (value > 0 ? "+" : "") + value.toFixed(2)
            lowText: "Slower"
            highText: "Faster"
            onMoved: v => page.put("sensitivity", Math.round(v * 100) / 100)
        }

        FormLabel { text: "Acceleration:" }
        KComboBox {
            Layout.preferredWidth: 320
            popupLayer: page.popupLayer
            options: [
                { text: "Standard (moving faster goes further)", value: "adaptive" },
                { text: "None (the same distance at any speed)", value: "flat" }
            ]
            value: page.get("accel_profile") === "flat" ? "flat" : "adaptive"
            onActivated: v => page.put("accel_profile", v)
        }
    }

    // Tapping and clicking: touchpads only
    Form {
        visible: page.pad && page.dev !== null

        FormLabel { text: "Tapping:" }
        SwitchRow {
            text: "Tap to click"
            note: page.dev && page.dev.clicks_ignored ? "Stays on while the touchpad's physical clicks are ignored." : ""
            enabled: !(page.dev && page.dev.clicks_ignored)
            checked: page.get("tap_to_click") === true
            onToggled: c => page.put("tap_to_click", c)
        }

        FormLabel {}
        SwitchRow {
            text: "Tap and drag (tap, then touch again and move)"
            enabled: page.get("tap_to_click") === true
            checked: page.get("tap_and_drag") === true
            onToggled: c => page.put("tap_and_drag", c)
        }

        FormLabel {}
        SwitchRow {
            text: "Drag lock (lifting a finger doesn't let go straight away)"
            enabled: page.get("tap_to_click") === true && page.get("tap_and_drag") === true
            checked: page.get("drag_lock") === true
            onToggled: c => page.put("drag_lock", c)
        }

        FormLabel { text: "Two-finger tap:" }
        KComboBox {
            Layout.preferredWidth: 320
            enabled: page.get("tap_to_click") === true
            popupLayer: page.popupLayer
            options: [
                { text: "Right-click (three fingers: middle-click)", value: "lrm" },
                { text: "Middle-click (three fingers: right-click)", value: "lmr" }
            ]
            value: page.get("tap_button_map") === "lmr" ? "lmr" : "lrm"
            onActivated: v => page.put("tap_button_map", v)
        }

        FormLabel {
            text: "Right-click:"
            visible: !!page.dev && page.dev.clickpad
        }
        KComboBox {
            visible: !!page.dev && page.dev.clickpad
            Layout.preferredWidth: 320
            popupLayer: page.popupLayer
            options: [
                { text: "Press anywhere with two fingers", value: true },
                { text: "Press the bottom-right corner", value: false }
            ]
            value: page.get("clickfinger_behavior") === true
            onActivated: v => page.put("clickfinger_behavior", v)
        }

        FormLabel {
            text: "Physical clicks:"
            visible: InputDevices.kirkusClicks
        }
        ColumnLayout {
            visible: InputDevices.kirkusClicks
            spacing: 4

            KComboBox {
                Layout.preferredWidth: 320
                popupLayer: page.popupLayer
                options: [
                    { text: "Use them", value: false },
                    { text: "Ignore them (for a stuck or broken click)", value: true }
                ]
                value: !!page.dev && page.dev.clicks_ignored
                onActivated: v => {
                    if (v !== (!!page.dev && page.dev.clicks_ignored)) InputDevices.setClicksIgnored(page.dev, v);
                }
            }
            Note {
                Layout.maximumWidth: 420
                text: "Changes from your next login. Asks for your password."
            }
        }
    }

    Form {
        visible: page.dev !== null

        FormLabel { text: "Scrolling:" }
        KComboBox {
            visible: page.pad
            Layout.preferredWidth: 320
            popupLayer: page.popupLayer
            options: [
                { text: "Slide two fingers", value: "2fg" },
                { text: "Slide along the edge", value: "edge" }
            ]
            value: page.get("scroll_method") === "edge" ? "edge" : "2fg"
            onActivated: v => page.put("scroll_method", v)
        }

        FormLabel { visible: page.pad }
        SwitchRow {
            text: "Natural scrolling (the content follows your fingers)"
            checked: page.get("natural_scroll") === true
            onToggled: c => page.put("natural_scroll", c)
        }

        FormLabel { text: "Scrolling speed:" }
        SliderRow {
            from: 0
            to: page.scrollSpeeds.length - 1
            step: 1
            value: page.speedIndex(Number(page.get("scroll_factor") || 1))
            valueText: "×" + page.scrollSpeeds[Math.round(value)]
            lowText: "Slower"
            highText: "Faster"
            onMoved: v => page.put("scroll_factor", page.scrollSpeeds[Math.round(v)])
        }
    }

    Note {
        visible: page.message !== ""
        text: page.message
        color: Theme.negative
    }
}
