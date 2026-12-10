import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.common

// Bluetooth on/off and your devices, like Plasma's Bluetooth widget
PanelPopup {
    id: root

    popupName: "bluetooth"
    popupWidth: 380
    popupHeight: 440

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter !== null && adapter.enabled
    readonly property var devices: {
        const list = Bluetooth.devices.values.filter(d => d.paired || d.connected || (adapter && adapter.discovering && d.name));
        list.sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || (a.name || "").localeCompare(b.name || ""));
        return list;
    }

    onShownChanged: if (!shown && adapter && adapter.discovering) adapter.discovering = false

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 6

        PopupHeader {
            title: "Bluetooth"
            KSwitch {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.adapter !== null
                checked: root.on
                onToggled: on => { if (root.adapter) root.adapter.enabled = on; }
            }
            IconButton {
                icon: "configure"
                iconSize: 16
                tooltip: "Configure Bluetooth…"
                onClicked: { Ui.close(); Quickshell.execDetached(["systemsettings", "kcm_bluetooth"]); }
            }
        }

        KText {
            visible: root.adapter === null
            text: "No Bluetooth adapter found"
            color: Theme.textMuted
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 20
        }

        KText {
            visible: root.adapter !== null && !root.on
            text: "Bluetooth is off"
            color: Theme.textMuted
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 20
        }

        ListView {
            id: list
            visible: root.on
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 2
            model: root.devices
            boundsBehavior: Flickable.StopAtBounds

            delegate: Item {
                id: row
                required property var modelData
                readonly property bool busy: modelData.state === BluetoothDeviceState.Connecting
                                             || modelData.state === BluetoothDeviceState.Disconnecting

                width: list.width
                height: 52

                HoverRect {
                    anchors.fill: parent
                    hovered: rowMouse.containsMouse
                    checked: row.modelData.connected
                }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        const d = row.modelData;
                        if (d.connected) d.disconnect();
                        else if (d.paired) d.connect();
                        else d.pair();
                    }
                }

                // Newly paired devices are trusted and connected, like
                // Plasma's pairing wizard does
                Connections {
                    target: row.modelData
                    function onPairedChanged() {
                        if (!row.modelData.paired) return;
                        row.modelData.trusted = true;
                        row.modelData.connect();
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 10

                    KIcon {
                        name: row.modelData.icon || "preferences-system-bluetooth"
                        fallback: "preferences-system-bluetooth"
                        implicitSize: 24
                    }
                    ColumnLayout {
                        spacing: 0
                        Layout.fillWidth: true
                        KText {
                            text: row.modelData.name || row.modelData.deviceName || row.modelData.address
                            Layout.fillWidth: true
                        }
                        KText {
                            text: {
                                const d = row.modelData;
                                if (d.state === BluetoothDeviceState.Connecting) return "Connecting…";
                                if (d.state === BluetoothDeviceState.Disconnecting) return "Disconnecting…";
                                if (d.connected) return "Connected" + (d.batteryAvailable ? " · Battery " + Math.round(d.battery * 100) + "%" : "");
                                return d.paired ? "Not connected" : "Click to pair";
                            }
                            color: Theme.textMuted
                            font.pointSize: Theme.smallFontSize
                            Layout.fillWidth: true
                        }
                    }
                }
            }

            KText {
                anchors.centerIn: parent
                visible: list.count === 0
                text: "No devices"
                color: Theme.textMuted
            }
        }

        Item {
            visible: !list.visible
            Layout.fillHeight: true
        }

        RowLayout {
            visible: root.on
            Layout.fillWidth: true

            Item { Layout.fillWidth: true }
            KButton {
                text: root.adapter && root.adapter.discovering ? "Searching…" : "Add New Device…"
                icon: "list-add"
                onClicked: if (root.adapter) root.adapter.discovering = !root.adapter.discovering
            }
        }
    }
}
