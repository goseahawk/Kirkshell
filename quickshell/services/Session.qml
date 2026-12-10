pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.common

// Lock, sleep, log out, restart and shut down. Logging out or shutting
// down first asks every app to close (so they can ask to save your work),
// like Plasma does.
Singleton {
    id: root

    property bool locked: false
    // What the log out screen is about to do: "logout", "reboot", "shutdown"
    property string pending: ""
    property bool closingApps: false
    readonly property var remaining: closingApps ? Hyprland.toplevels.values : []
    readonly property string kirkshell: Quickshell.shellDir + "/../bin/kirkshell"

    // A file that says the screen is locked, so that if the shell restarts
    // while locked it locks again straight away
    readonly property string lockMarker: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/kirkshell-locked"

    function lock() {
        if (locked) return;
        Ui.close();
        Ui.logoutVisible = false;
        locked = true;
        Quickshell.execDetached(["touch", lockMarker]);
    }

    function unlock() {
        locked = false;
        Quickshell.execDetached(["rm", "-f", lockMarker]);
    }

    FileView {
        path: root.lockMarker
        printErrors: false
        onLoaded: root.locked = true
    }

    function suspend() {
        Quickshell.execDetached(["systemctl", "suspend"]);
    }

    function showLogout(action) {
        if (locked) return;
        Ui.close();
        logoutDefault = action || "logout";
        Ui.logoutScreen = Ui.focusedScreen();
        Ui.logoutVisible = true;
    }
    property string logoutDefault: "logout"

    // Close all windows, then carry out the action
    function leave(action) {
        pending = action;
        const list = Hyprland.toplevels.values;
        if (list.length === 0) {
            finish();
            return;
        }
        closingApps = true;
        for (const t of list) Tasks.close(t);
        waitTimer.restart();
    }

    function cancel() {
        closingApps = false;
        pending = "";
        waitTimer.stop();
    }

    function finish() {
        const action = pending;
        closingApps = false;
        pending = "";
        Ui.logoutVisible = false;
        if (action === "shutdown") Quickshell.execDetached(["systemctl", "poweroff"]);
        else if (action === "reboot") Quickshell.execDetached(["systemctl", "reboot"]);
        else if (action === "logout") Quickshell.execDetached([root.kirkshell, "exit"]);
    }

    // Done as soon as the last window is gone
    Connections {
        target: Hyprland.toplevels
        function onValuesChanged() {
            if (root.closingApps && Hyprland.toplevels.values.length === 0) root.finish();
        }
    }

    // Keep asking stragglers; the log out screen shows who is left
    Timer {
        id: waitTimer
        interval: 4000
        repeat: true
        onTriggered: {
            if (!root.closingApps) { stop(); return; }
            if (Hyprland.toplevels.values.length === 0) root.finish();
        }
    }
}
