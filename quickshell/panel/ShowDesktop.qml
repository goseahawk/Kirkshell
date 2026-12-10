import QtQuick
import qs.common

// "Peek at Desktop": hides all windows; click again to bring them back
Item {
    id: root

    required property var panel

    implicitWidth: panel.iconSize + 14
    implicitHeight: panel.thickness

    HoverRect {
        anchors.fill: parent
        anchors.topMargin: 3
        anchors.bottomMargin: 3
        hovered: mouse.containsMouse
        pressed: mouse.pressed
    }

    KIcon {
        anchors.centerIn: parent
        name: "user-desktop"
        fallback: "desktop"
        implicitSize: root.panel.iconSize
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: Ui.hypr("kirkshell.show_desktop()")
    }

    Tooltip {
        target: root
        show: mouse.containsMouse
        text: "Peek at Desktop"
        subtext: "Temporarily shows the desktop"
    }
}
