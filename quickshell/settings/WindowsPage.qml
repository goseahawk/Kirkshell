import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.common
import qs.services

// How windows open, their title bars and the virtual desktops. Hyprland
// reads these when its settings load, so it reloads them after a change.
SettingsPage {
    id: page

    title: "Windows"
    description: "How windows open, their title bars and the virtual desktops."

    readonly property string tool: Quickshell.shellDir + "/../bin/kirkshell-titlebars"

    // Apps given a title bar, or none, against what they ask for
    readonly property var exceptions: {
        Settings.noTitleBar; Settings.withTitleBar;
        return TitleBars.exceptions();
    }
    // "": not known yet; "ready", "missing", "building" (by this page),
    // "settingUp" (in the background, after a Hyprland update), "failed"
    property string titleBars: ""
    property string buildOutput: ""

    // Hyprland picks the change up once settings.json is written
    function reloadSoon() {
        reloadTimer.restart();
    }

    Timer {
        id: reloadTimer
        interval: 800
        onTriggered: reloader.running = true
    }

    Process {
        id: reloader
        command: ["hyprctl", "reload"]
    }

    Process {
        id: statusCheck
        command: [page.tool, "status", "titlebars"]
        onExited: code => {
            if (page.titleBars !== "building")
                page.titleBars = code === 0 ? "ready" : code === 3 ? "settingUp" : "missing";
        }
    }

    // Being set up in the background: look again until it's done
    Timer {
        interval: 3000
        repeat: true
        running: page.visible && page.titleBars === "settingUp"
        onTriggered: if (!statusCheck.running) statusCheck.running = true
    }

    Process {
        id: builder
        command: [page.tool, "build", "titlebars"]
        environment: ({ QUIET: "1" })
        stdout: StdioCollector { id: buildOut }
        stderr: StdioCollector { id: buildErr }
        onExited: code => {
            if (code === 0) {
                page.titleBars = "ready";
                page.reloadSoon();
            } else {
                page.titleBars = "failed";
                page.buildOutput = (buildErr.text + "\n" + buildOut.text).trim().split("\n").slice(0, 3).join("\n");
            }
        }
    }

    function buildTitleBars() {
        if (builder.running) return;
        titleBars = "building";
        buildOutput = "";
        builder.running = true;
    }

    onVisibleChanged: if (visible && !builder.running) statusCheck.running = true
    Component.onCompleted: statusCheck.running = true

    Form {
        FormLabel { text: "New windows:" }
        ColumnLayout {
            spacing: 4

            KComboBox {
                Layout.preferredWidth: 320
                popupLayer: page.popupLayer
                options: [
                    { text: "Float, like on Plasma", value: false },
                    { text: "Tile side by side", value: true }
                ]
                value: Settings.tiling
                onActivated: v => {
                    if (v === Settings.tiling) return;
                    Settings.tiling = v;
                    page.reloadSoon();
                }
            }
            Note {
                Layout.maximumWidth: 420
                text: "Windows that are already open stay as they are. Meta+T floats or tiles one window either way."
            }
        }

        FormLabel { text: "Maximized windows:" }
        SwitchRow {
            text: "Float, with a gap round them like the panel"
            checked: Settings.floatingMaximized
            onToggled: c => {
                Settings.floatingMaximized = c;
                page.reloadSoon();
            }
        }

        FormLabel { text: "Minimizing:" }
        SwitchRow {
            text: "Show windows going into their icon on the panel"
            note: "And coming back out of it when you open them again."
            checked: Settings.animateMinimize
            onToggled: c => Settings.animateMinimize = c
        }

        FormLabel { text: "Title bars:" }
        ColumnLayout {
            spacing: 6

            SwitchRow {
                text: "Title bars with minimize, maximize and close buttons"
                checked: Settings.titleBars
                onToggled: c => {
                    Settings.titleBars = c;
                    if (c && page.titleBars !== "ready") page.buildTitleBars();
                    else page.reloadSoon();
                }
            }

            Note {
                Layout.maximumWidth: 420
                visible: Settings.titleBars && page.titleBars !== "" && page.titleBars !== "ready"
                text: page.titleBars === "building" || page.titleBars === "settingUp" ? "Setting up the title bars. This takes a minute or two…"
                      : page.titleBars === "failed" ? "The title bars could not be set up:\n" + page.buildOutput
                      : "The title bars are not set up for the installed version of Hyprland yet."
            }

            KButton {
                visible: Settings.titleBars && (page.titleBars === "missing" || page.titleBars === "failed")
                text: page.titleBars === "failed" ? "Try again" : "Set them up"
                icon: "run-build"
                onClicked: page.buildTitleBars()
            }

            Note {
                Layout.maximumWidth: 420
                visible: Settings.titleBars
                text: "Apps that draw their own title bar, as Firefox and Chrome do, get no second one. To change that for an app, right-click it on the panel and click Show Title Bar."
            }
        }

        FormLabel {
            visible: Settings.titleBars && page.exceptions.length > 0
            text: "Changed for:"
        }
        ColumnLayout {
            visible: Settings.titleBars && page.exceptions.length > 0
            spacing: 6

            Flow {
                Layout.fillWidth: true
                Layout.maximumWidth: 520
                spacing: 6

                Repeater {
                    model: page.exceptions

                    IconButton {
                        required property var modelData

                        flat: false
                        icon: modelData.icon
                        fallbackIcon: "application-x-executable"
                        iconSize: 18
                        text: modelData.name + (modelData.titleBar ? ": title bar" : ": no title bar") + "   ✕"
                        tooltip: "Go back to what " + modelData.name + " asks for"
                        onClicked: TitleBars.clearException(modelData.app)
                    }
                }
            }

            Note {
                Layout.maximumWidth: 420
                text: "Click one to go back to what the app asks for."
            }
        }

        FormLabel { text: "Virtual desktops:" }
        RowLayout {
            spacing: 6

            KButton {
                implicitWidth: 36
                text: "−"
                enabled: Settings.desktops > 1
                onClicked: {
                    Settings.desktops = Math.max(1, Settings.desktops - 1);
                    page.reloadSoon();
                }
            }
            KText {
                Layout.preferredWidth: 28
                horizontalAlignment: Text.AlignHCenter
                text: Settings.desktops
                font.weight: Font.DemiBold
            }
            KButton {
                implicitWidth: 36
                text: "+"
                enabled: Settings.desktops < 20
                onClicked: {
                    Settings.desktops = Math.min(20, Settings.desktops + 1);
                    page.reloadSoon();
                }
            }
        }

        FormLabel {}
        Note {
            Layout.maximumWidth: 420
            text: "Switch with Ctrl+F1 … F4, Ctrl+Meta+arrows, or by swiping three fingers sideways."
        }
    }
}
