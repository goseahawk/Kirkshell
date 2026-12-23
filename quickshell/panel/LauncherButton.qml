import QtQuick
import qs.common

// The application launcher button: the Kirkus bird on a soft tile (a dark one
// in light mode: the bird is light)
Item {
    id: root

    required property var panel
    readonly property bool open: Ui.popup === "launcher" && Ui.popupScreen === panel.screen

    implicitWidth: panel.thickness
    implicitHeight: panel.thickness

    Rectangle {
        anchors.centerIn: parent
        width: root.panel.thickness - 10
        height: width
        radius: Theme.radius + 2
        color: !Theme.dark ? Theme.mix(Theme.ink, Theme.accent, root.open ? 0.4 : mouse.pressed ? 0.3 : mouse.containsMouse ? 0.18 : 0)
             : root.open ? Theme.accentSoft
             : mouse.pressed ? Theme.alpha(Theme.text, 0.16)
             : mouse.containsMouse ? Theme.alpha(Theme.text, 0.12) : Theme.alpha(Theme.text, 0.06)
        Behavior on color { ColorAnimation { duration: Theme.shortAnim } }
    }

    KIcon {
        anchors.centerIn: parent
        name: "kirkus-mark"
        fallback: "start-here-kde"
        implicitSize: Math.round(root.panel.thickness * 0.5)
        scale: mouse.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: 80 } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            Ui.launcherSearch = false;
            Ui.toggle("launcher", root.panel.screen, root.panel.centerOf(root));
        }
    }

    Tooltip {
        target: root
        show: mouse.containsMouse && !root.open
        text: "Apps"
        subtext: "Search and start apps (Meta)"
    }
}
