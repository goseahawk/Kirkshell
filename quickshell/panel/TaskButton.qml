import QtQuick
import Quickshell
import qs.common
import qs.services

// One entry in the task manager: an app with its windows
Item {
    id: root

    required property var group
    required property var panel
    required property var manager
    property int position: 0

    readonly property var windows: group.windows
    readonly property bool running: windows.length > 0
    readonly property bool active: windows.some(t => t.activated)
    readonly property bool urgent: windows.some(t => t.urgent)
    readonly property bool allMinimized: running && windows.every(t => Tasks.isMinimized(t))
    readonly property bool hovered: mouse.containsMouse

    width: Math.round(panel.thickness * 1.15)
    height: panel.thickness

    onHoveredChanged: {
        if (hovered) manager.hoverStart(root);
        else manager.hoverEnd(root);
    }

    // Background: hovered, active or asking for attention
    Rectangle {
        id: background
        anchors.fill: parent
        anchors.topMargin: 3
        anchors.bottomMargin: 3
        radius: Theme.radius
        color: root.urgent ? Theme.alpha(Theme.neutral, 0.35)
             : mouse.pressed ? Theme.pressed
             : root.active ? Theme.alpha(Theme.text, root.hovered ? 0.16 : 0.12)
             : root.hovered ? Theme.hover : "transparent"
        border.width: root.active ? 1 : 0
        border.color: Theme.alpha(Theme.text, 0.10)

        Behavior on color { ColorAnimation { duration: Theme.shortAnim } }

        // Pulse a few times when an app asks for attention
        SequentialAnimation on opacity {
            running: root.urgent && !root.active
            loops: 6
            NumberAnimation { from: 1; to: 0.5; duration: 500 }
            NumberAnimation { from: 0.5; to: 1; duration: 500 }
            onRunningChanged: if (!running) background.opacity = 1
        }
    }

    KIcon {
        id: icon
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -1
        name: Tasks.iconOf(root.group)
        fallback: "application-x-executable"
        implicitSize: Math.round(root.panel.thickness * 0.6)
        opacity: root.allMinimized ? 0.6 : 1
        scale: mouse.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: 80 } }
    }

    // Open-window marks along the bottom edge: one per window, up to three
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        spacing: 3
        visible: root.running

        Repeater {
            model: Math.min(3, root.windows.length)

            Rectangle {
                width: root.windows.length === 1 ? Math.round(root.width * 0.4) : Math.round(root.width * 0.16)
                height: 3
                radius: 1.5
                color: root.active ? Theme.accent : Theme.alpha(Theme.text, root.allMinimized ? 0.35 : 0.6)
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: m => {
            root.manager.hidePreview();
            if (m.button === Qt.LeftButton) {
                Tasks.activateGroup(root.group);
            } else if (m.button === Qt.MiddleButton) {
                if (root.group.entry) Apps.launch(root.group.entry);
            } else {
                root.manager.showMenu(root, root.group);
            }
        }
    }
}
