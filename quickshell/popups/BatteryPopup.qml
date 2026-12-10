import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.common
import qs.services

// Power and Battery: charge, power profile, brightness, and blocking
// sleep, like Plasma's battery widget
PanelPopup {
    id: root

    popupName: "battery"
    popupWidth: 380
    popupHeight: col.implicitHeight + 24

    onOpened: Brightness.refresh()

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 10

        PopupHeader {
            title: Power.hasBattery ? "Power and Battery" : "Brightness"
            IconButton {
                icon: "configure"
                iconSize: 16
                tooltip: "Configure Energy Saving…"
                onClicked: { Ui.close(); Quickshell.execDetached(["systemsettings", "kcm_powerdevilprofilesconfig"]); }
            }
        }

        // Battery
        RowLayout {
            visible: Power.hasBattery
            Layout.fillWidth: true
            spacing: 12

            KIcon {
                name: Power.icon
                fallback: "battery-good"
                implicitSize: 32
            }
            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true
                KText {
                    text: "Battery " + Power.percent + "%"
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                }
                KText {
                    text: Power.status
                    color: Theme.textMuted
                    Layout.fillWidth: true
                }
            }
        }

        // Power profile
        ColumnLayout {
            visible: Power.hasProfiles
            Layout.fillWidth: true
            spacing: 6

            KText { text: "Power Profile"; color: Theme.textMuted }

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Repeater {
                    model: [
                        { name: "Power Save", value: PowerProfile.PowerSaver, icon: "battery-profile-powersave" },
                        { name: "Balanced", value: PowerProfile.Balanced, icon: "battery-profile-balanced" },
                        { name: "Performance", value: PowerProfile.Performance, icon: "battery-profile-performance" }
                    ]

                    IconButton {
                        required property var modelData
                        visible: modelData.value !== PowerProfile.Performance || Power.hasPerformance
                        Layout.fillWidth: true
                        flat: false
                        icon: modelData.icon
                        fallbackIcon: "speedometer"
                        iconSize: 16
                        text: modelData.name
                        checked: Power.profile === modelData.value
                        onClicked: Power.setProfile(modelData.value)
                    }
                }
            }
        }

        // Screen brightness
        ColumnLayout {
            visible: Brightness.available
            Layout.fillWidth: true
            spacing: 2

            KText { text: "Display Brightness"; color: Theme.textMuted }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                KIcon { name: "video-display-brightness"; fallback: "brightness-high"; implicitSize: 18 }
                KSlider {
                    Layout.fillWidth: true
                    value: Brightness.value
                    from: 0.01
                    step: 0.01
                    onMoved: v => Brightness.set(v)
                }
                KText {
                    text: Math.round(Brightness.value * 100) + "%"
                    horizontalAlignment: Text.AlignRight
                    Layout.preferredWidth: 40
                }
            }
        }

        // Keyboard backlight
        ColumnLayout {
            visible: Brightness.keyboardAvailable
            Layout.fillWidth: true
            spacing: 2

            KText { text: "Keyboard Brightness"; color: Theme.textMuted }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                KIcon { name: "input-keyboard-brightness"; fallback: "input-keyboard"; implicitSize: 18 }
                KSlider {
                    Layout.fillWidth: true
                    value: Brightness.keyboard
                    step: 0.05
                    onMoved: v => Brightness.setKeyboard(v)
                }
                KText {
                    text: Math.round(Brightness.keyboard * 100) + "%"
                    horizontalAlignment: Text.AlignRight
                    Layout.preferredWidth: 40
                }
            }
        }

        // Keep the computer awake (for presentations, long downloads...)
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true
                KText { text: "Block sleep and screen locking"; Layout.fillWidth: true }
                KText {
                    text: inhibitor.running ? "Your computer will stay awake" : "Sleep and locking happen as usual"
                    color: Theme.textMuted
                    font.pointSize: Theme.smallFontSize
                    Layout.fillWidth: true
                }
            }
            KSwitch {
                checked: inhibitor.running
                onToggled: on => inhibitor.running = on
            }
        }
    }

    // Lives in the shell, not the pop-up, so it lasts after closing it
    property Process inhibitor: Inhibitor.process
}
