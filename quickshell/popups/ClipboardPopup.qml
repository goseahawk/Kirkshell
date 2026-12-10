import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.services

// Clipboard history, like Plasma's clipboard widget: click an entry to
// copy it again.
PanelPopup {
    id: root

    popupName: "clipboard"
    wantsKeyboard: true
    popupWidth: 400
    popupHeight: 480

    property string filter: ""
    readonly property var entries: {
        const f = filter.toLowerCase();
        if (f === "") return Clipboard.entries;
        return Clipboard.entries.filter(e => e.text.toLowerCase().includes(f));
    }

    onOpened: {
        search.text = "";
        list.currentIndex = 0;
        Clipboard.refresh();
        search.forceFocus();
    }

    function copy(e) {
        Clipboard.copy(e);
        Ui.close();
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        PopupHeader {
            title: "Clipboard"
            IconButton {
                icon: "edit-clear-history"
                iconSize: 16
                tooltip: "Clear History"
                visible: Clipboard.entries.length > 0
                onClicked: Clipboard.clear()
            }
        }

        KTextField {
            id: search
            Layout.fillWidth: true
            icon: "search"
            placeholder: "Search…"
            onTextChanged: { root.filter = text; list.currentIndex = 0; }
            onKeyPressed: event => {
                if (event.key === Qt.Key_Down) { list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1); event.accepted = true; }
                else if (event.key === Qt.Key_Up) { list.currentIndex = Math.max(0, list.currentIndex - 1); event.accepted = true; }
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    const e = root.entries[list.currentIndex];
                    if (e) root.copy(e);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Delete && search.text === "") {
                    const e = root.entries[list.currentIndex];
                    if (e) Clipboard.remove(e);
                    event.accepted = true;
                }
            }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 2
            model: root.entries
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationEnabled: false

            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool selected: list.currentIndex === index

                width: list.width
                height: 40

                HoverRect {
                    anchors.fill: parent
                    hovered: row.selected
                    pressed: rowMouse.pressed
                }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onContainsMouseChanged: if (containsMouse) list.currentIndex = row.index
                    onClicked: root.copy(row.modelData)
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 4
                    spacing: 8

                    KIcon {
                        visible: row.modelData.image
                        name: "image-x-generic"
                        implicitSize: 16
                    }
                    KText {
                        text: row.modelData.image ? "Image" : row.modelData.text.replace(/\s+/g, " ").trim()
                        Layout.fillWidth: true
                    }
                    IconButton {
                        visible: row.selected
                        icon: "edit-delete"
                        iconSize: 16
                        tooltip: "Remove from history"
                        onClicked: Clipboard.remove(row.modelData)
                    }
                }
            }

            KText {
                anchors.centerIn: parent
                visible: list.count === 0
                text: Clipboard.entries.length === 0 ? "Clipboard is empty" : "No matches"
                color: Theme.textMuted
            }
        }
    }
}
