import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.services

// The apps that open web links, folders and each kind of file, and the
// terminal. The same settings as Plasma's Default Applications page; they
// apply straight away.
SettingsPage {
    id: page

    title: "Default Apps"
    description: "The apps that open web links, folders and files. These are the same settings as Plasma's Default Applications page."

    readonly property string other: "\u0001other"

    // (apps may have been installed since)
    onVisibleChanged: if (visible) DefaultApps.refresh()

    Form {
        Repeater {
            model: DefaultApps.kinds

            RowLayout {
                id: row

                required property var modelData
                // all apps listed, after "Other…"
                property bool everything: false
                readonly property string current: DefaultApps.currentId(modelData.id)

                Layout.columnSpan: 2
                Layout.fillWidth: true
                spacing: 14

                FormLabel { text: row.modelData.name + ":" }

                KComboBox {
                    id: box
                    Layout.preferredWidth: 320
                    popupLayer: page.popupLayer
                    value: row.current
                    options: {
                        const list = DefaultApps.choices(row.modelData.id, row.everything)
                            .map(e => ({ text: e.name, value: DefaultApps.bare(e.id), icon: e.icon }));
                        if (row.current === "") list.unshift({ text: "None", value: "" });
                        if (!row.everything) list.push({ text: "Other…", value: page.other });
                        return list;
                    }
                    onActivated: v => {
                        if (v === page.other) {
                            row.everything = true;
                            Qt.callLater(() => box.openList());
                            return;
                        }
                        row.everything = false;
                        if (v !== "" && v !== row.current) DefaultApps.choose(row.modelData.id, v);
                    }
                }
            }
        }

        Note {
            Layout.columnSpan: 2
            visible: DefaultApps.error !== ""
            text: DefaultApps.error
            color: Theme.negative
        }

        Note {
            Layout.columnSpan: 2
            Layout.topMargin: 6
            text: "Meta+E opens the file manager and Ctrl+Alt+T the terminal. Apps that run in a terminal open in this one too."
        }
    }
}
