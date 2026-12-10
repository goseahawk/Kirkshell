import QtQuick
import qs.common

// The application launcher button, with the Kirkus mark
Item {
    id: root

    required property var panel
    readonly property bool open: Ui.popup === "launcher" && Ui.popupScreen === panel.screen

    implicitWidth: panel.thickness
    implicitHeight: panel.thickness

    HoverRect {
        anchors.fill: parent
        anchors.margins: 3
        hovered: mouse.containsMouse
        pressed: mouse.pressed
        checked: root.open
    }

    KIcon {
        anchors.centerIn: parent
        name: "kirkus-mark"
        fallback: "start-here-kde"
        implicitSize: Math.round(root.panel.thickness * 0.62)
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
        text: "Application Launcher"
        subtext: "Launch applications"
    }
}
