import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.common

// The wallpaper, the panel and its clock. These apply straight away.
SettingsPage {
    id: page

    title: "Desktop"
    description: "The wallpaper, the panel and its clock."

    property string message: ""

    function fileName(path) {
        const parts = String(path).replace(/\/+$/, "").split("/");
        return parts[parts.length - 1] || path;
    }

    Form {
        FormLabel { text: "Wallpaper:" }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            KText {
                Layout.fillWidth: true
                Layout.topMargin: 6
                text: Settings.wallpaper === "" ? "The same as on Plasma's desktop" : page.fileName(Settings.wallpaper)
            }

            RowLayout {
                spacing: 8

                KButton {
                    text: "Choose a picture…"
                    icon: "document-open"
                    enabled: !chooser.running
                    onClicked: {
                        page.message = "";
                        const w = Settings.wallpaper;
                        chooser.startAt = w !== "" ? w : Quickshell.env("HOME") + "/Pictures";
                        chooser.running = true;
                    }
                }

                KButton {
                    text: "Use Plasma's"
                    visible: Settings.wallpaper !== ""
                    onClicked: Settings.wallpaper = ""
                }
            }

            Note {
                visible: page.message !== ""
                text: page.message
            }
        }

        FormLabel { text: "Panel:" }
        SwitchRow {
            text: "Floating (a little away from the screen edge)"
            checked: Settings.floatingPanel
            onToggled: c => Settings.floatingPanel = c
        }

        FormLabel { text: "Panel height:" }
        SliderRow {
            from: 32
            to: 72
            step: 2
            value: Settings.panelHeight
            valueText: Math.round(value) + " px"
            lowText: "Thinner"
            highText: "Thicker"
            onMoved: v => Settings.panelHeight = Math.round(v)
        }

        FormLabel { text: "Clock:" }
        KComboBox {
            Layout.preferredWidth: 320
            popupLayer: page.popupLayer
            options: [
                { text: "As your language shows the time", value: "" },
                { text: "24-hour (13:45)", value: "24h" },
                { text: "12-hour (1:45 PM)", value: "12h" }
            ]
            value: Settings.clockFormat
            onActivated: v => Settings.clockFormat = v
        }

        FormLabel {}
        SwitchRow {
            text: "Show the date"
            checked: Settings.showDate
            onToggled: c => Settings.showDate = c
        }

        FormLabel {}
        SwitchRow {
            text: "Show seconds"
            checked: Settings.showSeconds
            onToggled: c => Settings.showSeconds = c
        }
    }

    // A file chooser in its own window: KDE's if kdialog is installed
    Process {
        id: chooser

        property string startAt: ""

        command: ["sh", "-c",
            'if command -v kdialog >/dev/null 2>&1; then ' +
            'exec kdialog --title "Choose a wallpaper" --getopenfilename "$1" "image/png image/jpeg image/webp image/avif image/bmp image/gif"; ' +
            'elif command -v zenity >/dev/null 2>&1; then ' +
            'exec zenity --file-selection --title="Choose a wallpaper" --filename="$1" --file-filter="Pictures | *.png *.jpg *.jpeg *.webp *.avif *.bmp *.gif"; ' +
            'else exit 127; fi', "sh", startAt]
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                if (path !== "") Settings.wallpaper = path;
            }
        }
        onExited: code => {
            if (code === 127) page.message = "Choosing a picture needs kdialog (sudo pacman -S kdialog).";
        }
    }
}
