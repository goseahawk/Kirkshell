import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import qs.common
import qs.services

// Networks: Wi-Fi on/off and the networks around you, like Plasma's
// network widget. Click a network to connect.
PanelPopup {
    id: root

    popupName: "network"
    wantsKeyboard: true
    popupWidth: 400
    popupHeight: 520

    // The network whose details (connect button, password) are open
    property var expanded: null

    onOpened: {
        expanded = null;
        if (Net.wifi) Net.wifi.scannerEnabled = true;
    }
    onShownChanged: if (!shown && Net.wifi) Net.wifi.scannerEnabled = false

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 6

        PopupHeader {
            title: "Networks"
            KSwitch {
                anchors.verticalCenter: parent.verticalCenter
                visible: Net.wifi !== null
                checked: Networking.wifiEnabled
                onToggled: on => Networking.wifiEnabled = on
            }
            IconButton {
                icon: "configure"
                iconSize: 16
                tooltip: "Configure Network Connections…"
                onClicked: { Ui.close(); Quickshell.execDetached(["systemsettings", "kcm_networkmanagement"]); }
            }
        }

        // Wired connection
        Item {
            visible: Net.wired !== null
            Layout.fillWidth: true
            implicitHeight: 48

            HoverRect {
                anchors.fill: parent
                checked: Net.wiredConnected
            }

            RowLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 10

                KIcon {
                    name: Net.wiredConnected ? "network-wired-activated" : "network-wired-disconnected"
                    fallback: "network-wired"
                    implicitSize: 22
                }
                ColumnLayout {
                    spacing: 0
                    Layout.fillWidth: true
                    KText { text: "Wired Connection"; Layout.fillWidth: true }
                    KText {
                        text: {
                            const w = Net.wired;
                            if (!w) return "";
                            if (w.connected) return "Connected" + (w.linkSpeed > 0 ? ", " + w.linkSpeed + " Mbit/s" : "");
                            return w.hasLink === false ? "Cable unplugged" : "Not connected";
                        }
                        color: Theme.textMuted
                        font.pointSize: Theme.smallFontSize
                        Layout.fillWidth: true
                    }
                }
            }
        }

        KText {
            visible: !Net.available
            text: "NetworkManager is not running"
            color: Theme.textMuted
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 20
        }

        KText {
            visible: Net.wifi !== null && !Networking.wifiEnabled
            text: Networking.wifiHardwareEnabled ? "Wi-Fi is off" : "Wi-Fi is switched off on this computer"
            color: Theme.textMuted
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 20
        }

        ListView {
            id: list
            visible: Net.wifi !== null && Networking.wifiEnabled
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 2
            model: Net.networks
            boundsBehavior: Flickable.StopAtBounds

            delegate: NetworkRow {
                required property var modelData
                network: modelData
                width: list.width
            }
        }

        Item {
            visible: !list.visible
            Layout.fillHeight: true
        }
    }

    component NetworkRow: Item {
        id: row

        property var network: null
        readonly property bool open: root.expanded === network
        readonly property bool busy: network && network.stateChanging
        property string error: ""

        implicitHeight: open ? details.y + details.implicitHeight + 10 : 48

        HoverRect {
            anchors.fill: parent
            hovered: rowMouse.containsMouse
            checked: row.network && row.network.connected
        }

        MouseArea {
            id: rowMouse
            width: parent.width
            height: 48
            hoverEnabled: true
            onClicked: {
                row.error = "";
                root.expanded = row.open ? null : row.network;
                if (root.expanded && Net.needsPassword(row.network)) password.forceFocus();
            }
        }

        RowLayout {
            x: 10
            width: parent.width - 20
            height: 48
            spacing: 10

            KIcon {
                name: Net.signalIcon(row.network ? row.network.signalStrength : 0)
                implicitSize: 22
            }
            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true
                KText {
                    text: row.network ? row.network.name : ""
                    Layout.fillWidth: true
                }
                KText {
                    text: {
                        const n = row.network;
                        if (!n) return "";
                        if (row.error !== "") return row.error;
                        if (n.connected) return "Connected";
                        if (row.busy) return "Connecting…";
                        if (n.known) return "Saved";
                        return Net.secured(n) ? "Secured" : "Open";
                    }
                    color: row.error !== "" ? Theme.negative : Theme.textMuted
                    font.pointSize: Theme.smallFontSize
                    Layout.fillWidth: true
                }
            }
            KIcon {
                visible: row.network && Net.secured(row.network)
                name: "object-locked"
                fallback: "lock"
                implicitSize: 16
                opacity: 0.7
            }
        }

        // Connect / disconnect, and the password when one is needed
        ColumnLayout {
            id: details
            visible: row.open
            x: 10
            y: 52
            width: parent.width - 20
            spacing: 8

            KTextField {
                id: password
                visible: row.network && !row.network.connected && Net.needsPassword(row.network)
                Layout.fillWidth: true
                password: true
                placeholder: "Password"
                onAccepted: connectButton.clicked()
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                KButton {
                    visible: row.network && row.network.known && !row.network.connected
                    text: "Forget"
                    onClicked: { row.network.forget(); root.expanded = null; }
                }
                Item { Layout.fillWidth: true }
                KButton {
                    id: connectButton
                    primary: !(row.network && row.network.connected)
                    enabled: !row.busy
                    text: row.network && row.network.connected ? "Disconnect" : "Connect"
                    onClicked: {
                        const n = row.network;
                        if (!n) return;
                        row.error = "";
                        if (n.connected) {
                            n.disconnect();
                        } else if (password.visible) {
                            if (password.text === "") { password.forceFocus(); return; }
                            n.connectWithPsk(password.text);
                        } else {
                            n.connect();
                        }
                    }
                }
            }
        }

        Connections {
            target: row.network
            function onConnectionFailed(reason) {
                row.error = reason === ConnectionFailReason.NoSecrets ? "Wrong password" : "Could not connect";
                root.expanded = row.network;
            }
            function onConnectedChanged() {
                if (row.network.connected && root.expanded === row.network) root.expanded = null;
            }
        }
    }
}
