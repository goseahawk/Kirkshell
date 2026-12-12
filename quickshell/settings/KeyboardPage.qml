import QtQuick
import QtQuick.Layouts
import qs.common

// Whether a USB keyboard wakes the computer from sleep. The part that does
// it (share/kirkshell-keyboard-wake) runs as the computer goes to sleep and
// reads the setting from settings.json then, so changes apply straight away.
SettingsPage {
    id: page

    title: "Keyboard"
    description: "Keyboard layouts and typing speed are set in System Settings."

    Form {
        FormLabel { text: "Wake from sleep:" }
        SwitchRow {
            text: "Press a key on a USB keyboard to wake the computer"
            note: "Even with the lid closed. If the computer wakes up again right after going to sleep, turn this off."
            checked: Settings.keyboardWake
            onToggled: c => Settings.keyboardWake = c
        }
    }
}
