pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Kirkshell's own settings, kept in ~/.config/kirkshell/settings.json.
// Changes made from the panel are saved there; edits to the file apply live.
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/kirkshell"

    // Apps pinned to the panel, in order. "preferred://browser" and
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
    // maximized windows float with a gap round them, like the panel
    property alias floatingMaximized: adapter.floatingMaximized
    // minimized windows go into their icon on the panel (and come back out)
    property alias animateMinimize: adapter.animateMinimize
    // a key press on a USB keyboard wakes the computer from sleep (read by
    // share/kirkshell-keyboard-wake as the computer goes to sleep)
    property alias keyboardWake: adapter.keyboardWake
    // apps without Kirkshell's title bar because they draw their own
    // buttons: ones added, and ones from share/own-title-bars.txt given it
    // back (see services/TitleBars.qml)
    property alias noTitleBar: adapter.noTitleBar
    property alias withTitleBar: adapter.withTitleBar
    // the files in the Desktop folder as icons on the desktop: their size,
    // and the screen they are on ("": the top-left one)
    property alias desktopIcons: adapter.desktopIcons
    property alias desktopIconSize: adapter.desktopIconSize
    property alias desktopIconsScreen: adapter.desktopIconsScreen

    // Changes to settings saved by older versions, each made once:
    // 1. Kirkshell Settings takes System Settings' place in the panel (System
    //    Settings can't change Kirkshell's screens, touchpad or mouse).
    // 2. One virtual desktop instead of four, unless you chose another number
    //    (4 was the default, so it is taken as not chosen). Hyprland makes
    //    the same change as it reads the settings (hypr/kirkshell/session.lua).
    function upgrade() {
        if (adapter.settingsVersion < 1) upgradeTo1();
        if (adapter.settingsVersion < 2) {
            if (adapter.desktops === 4) adapter.desktops = 1;
            adapter.settingsVersion = 2;
        }
    }

    function upgradeTo1() {
        const pinned = Array.from(adapter.pinned);
        const i = pinned.indexOf("systemsettings.desktop");
        if (pinned.indexOf("kirkshell-settings.desktop") < 0) {
            if (i >= 0) pinned[i] = "kirkshell-settings.desktop";
            else pinned.unshift("kirkshell-settings.desktop");
        }
        adapter.pinned = pinned;
        const favorites = Array.from(adapter.favorites);
        if (favorites.indexOf("kirkshell-settings.desktop") < 0) {
            const j = favorites.indexOf("systemsettings.desktop");
            favorites.splice(j >= 0 ? j : favorites.length, 0, "kirkshell-settings.desktop");
        }
        adapter.favorites = favorites;
        adapter.settingsVersion = 1;
    }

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
        onLoaded: root.upgrade()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                adapter.settingsVersion = 2;
                Quickshell.execDetached(["mkdir", "-p", root.dir]);
                saveLater.restart();
            }
        }

        JsonAdapter {
            id: adapter

            property list<string> pinned: ["kirkshell-settings.desktop", "org.kde.discover.desktop", "preferred://filemanager", "preferred://browser"]
            property list<string> favorites: ["preferred://browser", "kirkshell-settings.desktop", "systemsettings.desktop", "preferred://filemanager", "org.kde.konsole.desktop", "org.kde.discover.desktop", "org.kde.kate.desktop"]
            property var launchCounts: ({})
            property int desktops: 1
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
            property bool floatingMaximized: true
            property bool animateMinimize: true
            property bool keyboardWake: true
            property var noTitleBar: []
            property var withTitleBar: []
            property bool desktopIcons: true
            property int desktopIconSize: 48
            property string desktopIconsScreen: ""
            // Which of the changes in upgrade() are done
            property int settingsVersion: 0
        }
    }

    Timer {
        id: saveLater
        interval: 500
        onTriggered: file.writeAdapter()
    }
}
