import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common

// Kirkshell Settings: everything there is to set, from the screens to the
// people who use the computer (one page each, in the order of `pages` and
// of the StackLayout below).
FloatingWindow {
    id: win

    title: "Kirkshell Settings"
    color: Theme.window
    implicitWidth: 960
    implicitHeight: 760
    minimumSize: Qt.size(760, 560)

    readonly property var pages: [
        { id: "displays", name: "Displays", icon: "preferences-desktop-display" },
        { id: "sound", name: "Sound", icon: "audio-volume-high" },
        { id: "network", name: "Network", icon: "preferences-system-network" },
        { id: "bluetooth", name: "Bluetooth", icon: "preferences-system-bluetooth" },
        { id: "printers", name: "Printers", icon: "preferences-devices-printer" },
        { id: "power", name: "Power", icon: "preferences-system-power-management" },
        { id: "notifications", name: "Notifications", icon: "preferences-desktop-notification-bell" },
        { id: "appearance", name: "Appearance", icon: "preferences-desktop-theme-global" },
        { id: "touchpad", name: "Touchpad", icon: "input-touchpad" },
        { id: "mouse", name: "Mouse", icon: "input-mouse" },
        { id: "keyboard", name: "Keyboard", icon: "input-keyboard" },
        { id: "desktop", name: "Desktop", icon: "preferences-desktop-wallpaper" },
        { id: "windows", name: "Windows", icon: "preferences-system-windows" },
        { id: "apps", name: "Default Apps", icon: "preferences-desktop-default-applications" },
        { id: "startup", name: "Startup Apps", icon: "preferences-system-login" },
        { id: "users", name: "Users", icon: "preferences-system-users" },
        { id: "region", name: "Region & Language", icon: "preferences-desktop-locale" },
        { id: "datetime", name: "Date & Time", icon: "preferences-system-time" },
        { id: "about", name: "About", icon: "help-about" }
    ]
    readonly property int current: Math.max(0, pages.findIndex(p => p.id === Ui.settingsPage))

    // (a list left open belongs to the page before)
    onCurrentChanged: dropLayer.close()

    onClosed: {
        displaysPage.closing();
        Ui.settingsOpen = false;
    }

    Item {
        anchors.fill: parent

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // The list of pages
            Rectangle {
                Layout.fillHeight: true
                Layout.preferredWidth: 220
                color: Theme.viewAlt

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 2

                    KText {
                        Layout.fillWidth: true
                        Layout.leftMargin: 8
                        Layout.topMargin: 8
                        Layout.bottomMargin: 10
                        text: "Kirkshell Settings"
                        font.pointSize: Theme.fontSize + 2
                        font.weight: Font.DemiBold
                    }

                    ListView {
                        id: sidebar
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 1
                        boundsBehavior: Flickable.StopAtBounds
                        model: win.pages
                        currentIndex: win.current

                        delegate: Item {
                            id: entry

                            required property var modelData
                            required property int index

                            width: ListView.view.width
                            implicitHeight: 34

                            HoverRect {
                                anchors.fill: parent
                                hovered: entryMouse.containsMouse
                                pressed: entryMouse.pressed
                                checked: win.current === entry.index
                            }

                            KIcon {
                                id: entryIcon
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                name: entry.modelData.icon
                                fallback: "preferences-system"
                                implicitSize: 22
                            }

                            KText {
                                anchors.left: entryIcon.right
                                anchors.leftMargin: 10
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: entry.modelData.name
                            }

                            MouseArea {
                                id: entryMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: Ui.settingsPage = entry.modelData.id
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                color: Theme.line
            }

            // The page
            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: win.current

                DisplaysPage {
                    id: displaysPage
                    popupLayer: dropLayer
                }
                SoundPage {
                    popupLayer: dropLayer
                }
                NetworkPage {
                    popupLayer: dropLayer
                }
                BluetoothPage {
                    popupLayer: dropLayer
                }
                PrintersPage {
                    popupLayer: dropLayer
                }
                PowerPage {
                    popupLayer: dropLayer
                }
                NotificationsPage {
                    popupLayer: dropLayer
                }
                AppearancePage {
                    popupLayer: dropLayer
                }
                PointerPage {
                    kind: "touchpad"
                    popupLayer: dropLayer
                }
                PointerPage {
                    kind: "mouse"
                    popupLayer: dropLayer
                }
                KeyboardPage {
                    popupLayer: dropLayer
                }
                DesktopPage {
                    popupLayer: dropLayer
                }
                WindowsPage {
                    popupLayer: dropLayer
                }
                DefaultAppsPage {
                    popupLayer: dropLayer
                }
                StartupPage {
                    popupLayer: dropLayer
                }
                UsersPage {
                    popupLayer: dropLayer
                }
                RegionPage {
                    popupLayer: dropLayer
                }
                DateTimePage {
                    popupLayer: dropLayer
                }
                AboutPage {
                    popupLayer: dropLayer
                }
            }
        }

        // After Apply on the Displays page: keep the new settings? (on any page)
        Rectangle {
            anchors.fill: parent
            visible: displaysPage.confirming
            color: Theme.alpha(Theme.window, 0.6)

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onWheel: w => w.accepted = true
            }

            Frame {
                anchors.centerIn: parent
                width: 420
                height: confirmCol.implicitHeight + 40

                ColumnLayout {
                    id: confirmCol
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 12

                    KText {
                        Layout.fillWidth: true
                        text: "Keep these display settings?"
                        font.pointSize: Theme.fontSize + 2
                        font.weight: Font.DemiBold
                    }

                    KText {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        elide: Text.ElideNone
                        text: `The previous settings come back in ${displaysPage.countdown} second${displaysPage.countdown === 1 ? "" : "s"}.`
                        color: Theme.textMuted
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        spacing: 8

                        Item { Layout.fillWidth: true }

                        KButton {
                            text: "Revert"
                            onClicked: displaysPage.revert()
                        }

                        KButton {
                            text: "Keep"
                            primary: true
                            onClicked: displaysPage.keep()
                        }
                    }
                }
            }
        }

        DropDownLayer {
            id: dropLayer
        }
    }
}
