import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.services

// Volume and brightness display at the bottom of the screen, like
// Plasma's on-screen display
PanelWindow {
    id: root

    screen: Osd.screen
    visible: Osd.visible && Osd.screen !== null
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "kirkshell-osd"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors.bottom: true
    margins.bottom: 40
    implicitWidth: 360
    implicitHeight: 76

    // Clicks go through to what is below
    mask: Region {}

    Frame {
        anchors.fill: parent
        anchors.margins: 10
        radius: height / 2
        color: Theme.alpha(Theme.window, 0.96)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            spacing: 14

            KIcon {
                name: Osd.icon
                implicitSize: 24
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 6
                radius: 3
                color: Theme.alpha(Theme.text, 0.15)

                Rectangle {
                    width: parent.width * Math.min(1, Osd.value)
                    height: parent.height
                    radius: 3
                    color: Osd.muted ? Theme.textMuted : Theme.accent
                    Behavior on width { NumberAnimation { duration: 90 } }
                }
            }

            KText {
                text: Osd.label
                horizontalAlignment: Text.AlignRight
                Layout.preferredWidth: 48
                font.features: { "tnum": 1 }
            }
        }
    }
}
