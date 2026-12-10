import QtQuick
import QtQuick.Layouts

// A list of menu entries, like a context menu's contents.
// entries: [{ text, icon, enabled, checked, separator, header, run: function }]
Item {
    id: root

    property var entries: []
    property int menuWidth: 240
    // Index of the entry under the keyboard selection
    property int current: -1

    signal triggered

    implicitWidth: menuWidth
    implicitHeight: col.implicitHeight + 8

    function activate(i) {
        const e = entries[i];
        if (!e || e.separator || e.header || e.enabled === false) return;
        root.triggered();
        if (e.run) e.run();
    }

    function move(step) {
        if (entries.length === 0) return;
        let i = current;
        for (let n = 0; n < entries.length; n++) {
            i = (i + step + entries.length) % entries.length;
            const e = entries[i];
            if (!e.separator && !e.header && e.enabled !== false) { current = i; return; }
        }
    }

    Keys.onUpPressed: move(-1)
    Keys.onDownPressed: move(1)
    Keys.onReturnPressed: activate(current)
    Keys.onEnterPressed: activate(current)

    ColumnLayout {
        id: col
        x: 4
        y: 4
        width: root.width - 8
        spacing: 0

        Repeater {
            model: root.entries

            Item {
                id: entry

                required property var modelData
                required property int index
                readonly property bool isSeparator: !!modelData.separator
                readonly property bool isHeader: !!modelData.header
                readonly property bool usable: !isSeparator && !isHeader && modelData.enabled !== false

                Layout.fillWidth: true
                implicitHeight: isSeparator ? 9 : isHeader ? 28 : 32

                Rectangle {
                    visible: entry.isSeparator
                    anchors.verticalCenter: parent.verticalCenter
                    x: 8
                    width: parent.width - 16
                    height: 1
                    color: Theme.line
                }

                HoverRect {
                    anchors.fill: parent
                    visible: entry.usable
                    hovered: mouse.containsMouse || root.current === entry.index
                    pressed: mouse.pressed
                }

                RowLayout {
                    visible: !entry.isSeparator
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 8

                    KIcon {
                        name: entry.modelData.icon || ""
                        implicitSize: 16
                        visible: !entry.isHeader
                        opacity: entry.usable || entry.isHeader ? 1 : 0.5
                        Layout.preferredWidth: 16
                    }

                    KText {
                        text: entry.modelData.text || ""
                        Layout.fillWidth: true
                        opacity: entry.usable || entry.isHeader ? 1 : 0.5
                        font.weight: entry.isHeader ? Font.DemiBold : Font.Normal
                        color: entry.isHeader ? Theme.textMuted : Theme.text
                    }

                    // Check mark for options that are on
                    KIcon {
                        visible: entry.modelData.checked === true
                        name: "checkmark"
                        fallback: "dialog-ok"
                        implicitSize: 16
                    }
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    enabled: entry.usable
                    hoverEnabled: true
                    onEntered: root.current = entry.index
                    onClicked: root.activate(entry.index)
                }
            }
        }
    }
}
