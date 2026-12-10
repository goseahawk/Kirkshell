import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import qs.common
import qs.services

// One notification: app, title, text, picture and buttons. Used for the
// pop-ups and in the history.
Item {
    id: root

    required property var entry
    property bool inHistory: false
    readonly property var n: entry ? entry.notification : null
    readonly property bool critical: n !== null && n.urgency === NotificationUrgency.Critical
    readonly property var actions: n ? n.actions.filter(a => a.identifier !== "default") : []
    readonly property string appIcon: {
        if (!n) return "";
        if (n.appIcon) return n.appIcon;
        const e = n.desktopEntry ? DesktopEntries.heuristicLookup(n.desktopEntry) : null;
        return e ? e.icon : "";
    }
    readonly property bool hovered: hover.hovered

    implicitHeight: col.implicitHeight + 20

    onHoveredChanged: if (entry) entry.hovered = hovered

    HoverHandler {
        id: hover
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.bigRadius
        color: root.inHistory ? (root.hovered ? Theme.hover : Theme.alpha(Theme.text, 0.04)) : "transparent"
    }

    // Critical notifications get a red edge
    Rectangle {
        visible: root.critical
        x: 0
        y: 8
        width: 3
        height: parent.height - 16
        radius: 1.5
        color: Theme.negative
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: m => {
            if (m.button === Qt.MiddleButton) Notifs.dismiss(root.entry);
            else Notifs.activate(root.entry);
        }
    }

    ColumnLayout {
        id: col
        x: 12
        y: 10
        width: parent.width - 24
        spacing: 6

        // App name, time and close button
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            KIcon {
                name: root.appIcon
                fallback: "preferences-desktop-notification-bell"
                implicitSize: 16
            }
            KText {
                text: root.n ? (root.n.appName || "Notification") : ""
                color: Theme.textMuted
                font.pointSize: Theme.smallFontSize
                Layout.fillWidth: true
            }
            KText {
                text: root.entry ? Notifs.timeText(root.entry.time) : ""
                color: Theme.textMuted
                font.pointSize: Theme.smallFontSize
            }
            Item {
                implicitWidth: 20
                implicitHeight: 20

                Rectangle {
                    anchors.fill: parent
                    radius: 10
                    color: closeMouse.containsMouse ? Theme.hover : "transparent"
                }
                KIcon {
                    anchors.centerIn: parent
                    name: "window-close"
                    implicitSize: 14
                }
                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        if (root.inHistory) Notifs.dismiss(root.entry);
                        else Notifs.hidePopup(root.entry);
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                KText {
                    text: root.n ? root.n.summary : ""
                    font.weight: Font.DemiBold
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    Layout.fillWidth: true
                }
                KText {
                    visible: text !== ""
                    text: root.n ? root.n.body : ""
                    textFormat: Text.StyledText
                    wrapMode: Text.Wrap
                    maximumLineCount: root.inHistory ? 4 : 6
                    color: Theme.alpha(Theme.text, 0.85)
                    linkColor: Theme.link
                    Layout.fillWidth: true
                    onLinkActivated: link => Qt.openUrlExternally(link)
                }
            }

            Image {
                visible: status === Image.Ready
                source: root.n && root.n.image ? root.n.image : ""
                fillMode: Image.PreserveAspectFit
                sourceSize: Qt.size(128, 128)
                asynchronous: true
                Layout.preferredWidth: 56
                Layout.preferredHeight: 56
                Layout.alignment: Qt.AlignTop
            }
        }

        // The notification's buttons
        Flow {
            visible: root.actions.length > 0
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: root.actions
                KButton {
                    required property var modelData
                    text: modelData.text
                    onClicked: {
                        modelData.invoke();
                        if (root.n && !root.n.resident) root.n.dismiss();
                    }
                }
            }
        }
    }
}
