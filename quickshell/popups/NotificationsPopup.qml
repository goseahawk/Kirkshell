import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.services
import qs.notifications

// Notification history and Do Not Disturb, like Plasma's notifications
// widget in the system tray
PanelPopup {
    id: root

    popupName: "notifications"
    popupWidth: 420
    popupHeight: 540

    onOpened: Notifs.markRead()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        PopupHeader {
            title: "Notifications"
            IconButton {
                icon: "edit-clear-history"
                iconSize: 16
                text: "Clear All"
                visible: Notifs.count > 0
                onClicked: Notifs.clearAll()
            }
            IconButton {
                icon: "configure"
                iconSize: 16
                tooltip: "Configure Notifications…"
                onClicked: { Ui.close(); Quickshell.execDetached(["systemsettings", "kcm_notifications"]); }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            KIcon { name: "notifications-disabled"; implicitSize: 18 }
            KText { text: "Do not disturb"; Layout.fillWidth: true }
            KSwitch {
                checked: Notifs.dnd
                onToggled: on => Notifs.setDnd(on)
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.line
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: Notifs.entries
            boundsBehavior: Flickable.StopAtBounds

            delegate: NotificationCard {
                required property var modelData
                entry: modelData
                width: list.width
                inHistory: true
            }

            ColumnLayout {
                anchors.centerIn: parent
                visible: list.count === 0
                spacing: 10

                KIcon {
                    Layout.alignment: Qt.AlignHCenter
                    name: "preferences-desktop-notification-bell"
                    fallback: "notifications"
                    implicitSize: 64
                    opacity: 0.5
                }
                KText {
                    Layout.alignment: Qt.AlignHCenter
                    text: "No unread notifications"
                    color: Theme.textMuted
                }
            }
        }
    }
}
