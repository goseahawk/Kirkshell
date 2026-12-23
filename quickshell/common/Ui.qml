pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// Which panel pop-up is open, and on which screen.
Singleton {
    id: root

    // Panel pop-ups: "launcher", "calendar", "volume", "network", ...
    property string popup: ""
    property var popupScreen: null
    // Horizontal center (in screen coordinates) of the button that opened it
    property real popupX: 0
    // Extra data for the pop-up (for example the task a menu is for)
    property var popupData: null

    property bool launcherSearch: false
    // The app being dragged out of the launcher (to drop it on the panel)
    property var draggedApp: null
    property bool logoutVisible: false
    // Screen the log out screen's buttons are shown on
    property var logoutScreen: null

    readonly property bool inHyprland: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")

    // The Kirkshell Settings window, and the page it shows
    property bool settingsOpen: false
    property string settingsPage: "displays"

    // Other names people use for the pages
    readonly property var settingsPageNames: ({
        "display": "displays", "screen": "displays", "screens": "displays",
        "monitor": "displays", "monitors": "displays",
        "trackpad": "touchpad", "keyboards": "keyboard", "layout": "keyboard", "layouts": "keyboard",
        "wallpaper": "desktop", "panel": "desktop",
        "window": "windows", "titlebars": "windows",
        "defaults": "apps", "default-apps": "apps", "defaultapps": "apps", "applications": "apps",
        "energy": "power", "battery": "power", "idle": "power", "sleep": "power",
        "notification": "notifications",
        "audio": "sound", "volume": "sound", "speakers": "sound", "microphone": "sound",
        "wifi": "network", "wi-fi": "network", "internet": "network", "networks": "network",
        "bt": "bluetooth",
        "colors": "appearance", "colors": "appearance", "theme": "appearance", "fonts": "appearance",
        "icons": "appearance", "cursor": "appearance", "look": "appearance",
        "printer": "printers", "printing": "printers", "print": "printers",
        "autostart": "startup", "startup-apps": "startup", "startupapps": "startup",
        "user": "users", "account": "users", "accounts": "users", "password": "users",
        "language": "region", "languages": "region", "locale": "region", "formats": "region",
        "date": "datetime", "time": "datetime", "date-time": "datetime", "clock": "datetime",
        "timezone": "datetime", "time-zone": "datetime",
        "info": "about", "computer": "about", "system": "about", "hostname": "about"
    })

    // Open Kirkshell Settings (at a page: displays, sound, network,
    // bluetooth, printers, power, notifications, appearance, touchpad,
    // mouse, keyboard, desktop, windows, apps, startup, users, region,
    // datetime, about), or bring it to the front if it is open.
    function openSettings(page) {
        if (page) {
            const name = String(page).toLowerCase();
            settingsPage = settingsPageNames[name] || name;
        }
        if (!settingsOpen) {
            settingsOpen = true;
            return;
        }
        const list = Hyprland.toplevels.values;
        for (let i = 0; i < list.length; i++) {
            if (list[i].title === "Kirkshell Settings") {
                hypr("kirkshell.activate('" + list[i].address + "')");
                return;
            }
        }
    }

    function open(name, screen, x, data) {
        popupData = data === undefined ? null : data;
        popupScreen = screen;
        popupX = x;
        popup = name;
    }

    function toggle(name, screen, x, data) {
        if (popup === name && popupScreen === screen) close();
        else open(name, screen, x, data);
    }

    function close() {
        popup = "";
        popupData = null;
    }

    // The screen with keyboard focus (where new pop-ups should appear)
    function focusedScreen() {
        const mon = Hyprland.focusedMonitor;
        const screens = Quickshell.screens;
        if (mon) {
            for (let i = 0; i < screens.length; i++)
                if (screens[i].name === mon.name) return screens[i];
        }
        return screens.length > 0 ? screens[0] : null;
    }

    // Open a pop-up from a keyboard shortcut: at the left or right end of
    // the focused screen's panel.
    function openFromShortcut(name, side) {
        const s = focusedScreen();
        if (!s) return;
        if (popup === name && popupScreen === s) { close(); return; }
        open(name, s, side === "left" ? 0 : s.width, null);
    }

    // Ask Hyprland to run one of the window actions in Kirkshell's config
    function hypr(call) {
        Hyprland.dispatch(call);
    }

    function run(command) {
        Quickshell.execDetached(["sh", "-c", command]);
    }
}
