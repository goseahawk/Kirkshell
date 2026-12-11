import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.common

// How windows open, their title bars and the virtual desktops. Hyprland
// reads these when its settings load, so it reloads them after a change.
SettingsPage {
    id: page

    title: "Windows"
    description: "How windows open, their title bars and the virtual desktops."

    readonly property string tool: Quickshell.shellDir + "/../bin/kirkshell-titlebars"
    // "": not known yet; "ready", "missing", "building", "failed"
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
        command: [page.tool, "status"]
        onExited: code => {
            if (page.titleBars !== "building") page.titleBars = code === 0 ? "ready" : "missing";
        }
    }

    Process {
        id: builder
        command: [page.tool, "build"]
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
                text: "Windows that are already open stay as they are. Meta+F floats or tiles one window either way."
            }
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
                text: page.titleBars === "building" ? "Setting up the title bars for this version of Hyprland. This takes a minute or two…"
                      : page.titleBars === "failed" ? "The title bars could not be set up:\n" + page.buildOutput
                      : "The title bars are not set up for this version of Hyprland yet."
            }

            KButton {
                visible: Settings.titleBars && (page.titleBars === "missing" || page.titleBars === "failed")
                text: page.titleBars === "failed" ? "Try again" : "Set them up"
                icon: "run-build"
                onClicked: page.buildTitleBars()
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
