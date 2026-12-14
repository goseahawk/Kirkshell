import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.services

// Notification pop-ups, in the corner chosen in Kirkshell Settings (the
// bottom-right one, above the panel, at first). The newest is nearest the
// corner; hover one to keep it open.
PanelWindow {
    id: root

    readonly property string position: Settings.notificationPosition
    readonly property bool atTop: position.startsWith("top")
    readonly property bool atLeft: position.endsWith("left")

    screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
    visible: Notifs.popups.length > 0 && !Session.locked && !Ui.logoutVisible
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "kirkshell-notifications"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: root.atTop
        bottom: !root.atTop
        left: root.atLeft
        right: !root.atLeft
    }

    margins {
        top: 8
        bottom: 8
        left: 8
        right: 8
    }

    implicitWidth: 400
    implicitHeight: Math.min(list.contentHeight + 24, screen ? screen.height * 0.8 : 800)

    ListView {
        id: list
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10
        interactive: false
        verticalLayoutDirection: root.atTop ? ListView.TopToBottom : ListView.BottomToTop

        model: ScriptModel {
            values: Notifs.popups
        }

        delegate: Item {
            id: toast
            required property var modelData
            width: list.width
            height: card.implicitHeight

            Frame {
                anchors.fill: parent
                color: Theme.alpha(Theme.window, 0.97)
            }

            NotificationCard {
                id: card
                anchors.fill: parent
                entry: toast.modelData
            }
        }

        add: Transition {
            NumberAnimation { property: "x"; from: root.atLeft ? -420 : 420; to: 0; duration: Theme.longAnim; easing.type: Easing.OutCubic }
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.longAnim }
        }
        remove: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: Theme.shortAnim }
        }
        displaced: Transition {
            NumberAnimation { property: "y"; duration: Theme.longAnim; easing.type: Easing.OutCubic }
        }
    }
}
