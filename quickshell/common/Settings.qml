pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Kirkshell's own settings, kept in ~/.config/kirkshell/settings.json.
// Changes made from the panel are saved there; edits to the file apply live.
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/kirkshell"

    // Apps pinned to the task manager, in order. "preferred://browser" and
    // "preferred://filemanager" mean your default browser and file manager.
    property alias pinned: adapter.pinned
    // Favourites in the application launcher
    property alias favorites: adapter.favorites
    // How often each app was started from the launcher (sorts search results)
    property alias launchCounts: adapter.launchCounts
    // Number of virtual desktops in the pager
    property alias desktops: adapter.desktops
    property alias panelHeight: adapter.panelHeight
    property alias floatingPanel: adapter.floatingPanel
    // Clock: "" follows your language, "24h" or "12h" to choose
    property alias clockFormat: adapter.clockFormat
    property alias showDate: adapter.showDate
    property alias showSeconds: adapter.showSeconds
    // Picture behind the windows; empty for the Kirkus wallpaper
    property alias wallpaper: adapter.wallpaper
    property alias doNotDisturb: adapter.doNotDisturb
    // Tray icons to keep in the "show hidden icons" popup / always show
    property alias hiddenTrayItems: adapter.hiddenTrayItems
    property alias shownTrayItems: adapter.shownTrayItems
    // Windows (read by Hyprland; run "kirkshell reload" after changing):
    // tile them instead of floating, and title bars on floating windows
    property alias tiling: adapter.tiling
    property alias titleBars: adapter.titleBars

    function save() {
        file.writeAdapter();
    }

    FileView {
        id: file

        path: root.dir + "/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                Quickshell.execDetached(["mkdir", "-p", root.dir]);
                saveLater.restart();
            }
        }

        JsonAdapter {
            id: adapter

            property list<string> pinned: ["systemsettings.desktop", "org.kde.discover.desktop", "preferred://filemanager", "preferred://browser"]
            property list<string> favorites: ["preferred://browser", "systemsettings.desktop", "preferred://filemanager", "org.kde.konsole.desktop", "org.kde.discover.desktop", "org.kde.kate.desktop"]
            property var launchCounts: ({})
            property int desktops: 4
            property int panelHeight: 44
            property bool floatingPanel: true
            property string clockFormat: ""
            property bool showDate: true
            property bool showSeconds: false
            property string wallpaper: ""
            property bool doNotDisturb: false
            property list<string> hiddenTrayItems: []
            property list<string> shownTrayItems: []
            property bool tiling: false
            property bool titleBars: true
        }
    }

    Timer {
        id: saveLater
        interval: 500
        onTriggered: file.writeAdapter()
    }
}
