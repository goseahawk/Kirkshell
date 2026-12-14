import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.common
import qs.services

// The wallpaper, the desktop's icons, the panel and its clock. These apply
// straight away.
SettingsPage {
    id: page

    title: "Desktop"
    description: "The wallpaper, the icons on the desktop, the panel and its clock."

    // The screens the icons can be on (and the one chosen, if it is not
    // connected now)
    readonly property var screenOptions: {
        const list = [{ text: "The top-left one", value: "" }];
        let found = Settings.desktopIconsScreen === "";
        for (const s of Quickshell.screens) {
            const key = DesktopFiles.screenKey(s);
            if (key === Settings.desktopIconsScreen || s.name === Settings.desktopIconsScreen) found = true;
            list.push({ text: (s.model !== "" ? s.model + " (" + s.name + ")" : s.name), value: key });
        }
        if (!found) list.push({ text: Settings.desktopIconsScreen + " (not connected)", value: Settings.desktopIconsScreen });
        return list;
    }

    // (a screen saved by its port name shows as the screen)
    readonly property string screenValue: {
        for (const s of Quickshell.screens)
            if (s.name === Settings.desktopIconsScreen) return DesktopFiles.screenKey(s);
        return Settings.desktopIconsScreen;
    }

    readonly property var sizeOptions: {
        const list = [
            { text: "Small", value: 32 },
            { text: "Medium", value: 48 },
            { text: "Large", value: 64 },
            { text: "Huge", value: 96 }
        ];
        if (!list.some(o => o.value === Settings.desktopIconSize))
            list.push({ text: Settings.desktopIconSize + " px", value: Settings.desktopIconSize });
        return list;
    }

    property string message: ""

    // Saved where KDE apps read it (kdeglobals), and they are told
    function setSingleClick(on) {
        Quickshell.execDetached(["sh", "-c",
            'kwriteconfig6 --file kdeglobals --group KDE --key SingleClick --type bool --notify "$1" && ' +
            'dbus-send --session --type=signal /KGlobalSettings org.kde.KGlobalSettings.notifyChange int32:3 int32:0',
            "sh", on ? "true" : "false"]);
    }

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

        FormLabel { text: "Desktop icons:" }
        SwitchRow {
            text: "Show the files in your Desktop folder"
            checked: Settings.desktopIcons
            onToggled: c => Settings.desktopIcons = c
        }

        FormLabel {
            text: "Icon size:"
            visible: Settings.desktopIcons
        }
        KComboBox {
            Layout.preferredWidth: 320
            visible: Settings.desktopIcons
            popupLayer: page.popupLayer
            options: page.sizeOptions
            value: Settings.desktopIconSize
            onActivated: v => Settings.desktopIconSize = v
        }

        FormLabel {
            text: "Show them on:"
            visible: Settings.desktopIcons && page.screenOptions.length > 2
        }
        KComboBox {
            Layout.preferredWidth: 320
            visible: Settings.desktopIcons && page.screenOptions.length > 2
            popupLayer: page.popupLayer
            options: page.screenOptions
            value: page.screenValue
            onActivated: v => Settings.desktopIconsScreen = v
        }

        FormLabel { text: "Clicking a file:" }
        ColumnLayout {
            spacing: 4

            KComboBox {
                Layout.preferredWidth: 320
                popupLayer: page.popupLayer
                options: [
                    { text: "Selects it (double-click to open it)", value: false },
                    { text: "Opens it", value: true }
                ]
                value: Theme.value("KDE", "SingleClick", "false") === "true"
                onActivated: v => page.setSingleClick(v)
            }

            Note {
                text: AppLook.qt6ct ? "On the desktop. Dolphin and other KDE apps open files with a double-click when Plasma isn't installed."
                                    : "On the desktop, in Dolphin and in other KDE apps."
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
