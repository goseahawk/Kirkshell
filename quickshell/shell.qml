//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.common
import qs.services
import qs.panel
import qs.notifications
import qs.osd
import qs.lock
import qs.logout
import qs.switcher
import qs.wallpaper
import qs.displays

// Kirkshell: a Plasma-like desktop shell for Hyprland, in the Kirkus style
ShellRoot {
    id: shell

    Variants {
        model: Quickshell.screens
        Wallpaper {}
    }

    Variants {
        model: Quickshell.screens
        Panel {}
    }

    Variants {
        model: Quickshell.screens
        Logout {}
    }

    Toasts {}
    OsdWindow {}
    SwitcherWindow {}
    Lock {}

    LazyLoader {
        active: Ui.displaysOpen
        DisplaySettings {}
    }

    // Keyboard shortcuts, bound in Kirkshell's Hyprland config
    component Shortcut: GlobalShortcut {
        appid: "kirkshell"
    }

    Shortcut {
        name: "launcher"
        description: "Open the application launcher"
        onPressed: {
            if (Session.locked) return;
            Ui.launcherSearch = false;
            Ui.openFromShortcut("launcher", "left");
        }
    }
    Shortcut {
        name: "search"
        description: "Search apps, files and commands"
        onPressed: {
            if (Session.locked) return;
            Ui.launcherSearch = true;
            Ui.openFromShortcut("launcher", "left");
        }
    }
    Shortcut {
        name: "clipboard"
        description: "Show the clipboard history"
        onPressed: if (!Session.locked) Ui.openFromShortcut("clipboard", "right")
    }
    Shortcut {
        name: "notifications"
        description: "Show notifications"
        onPressed: if (!Session.locked) Ui.openFromShortcut("notifications", "right")
    }
    Shortcut {
        name: "logout"
        description: "Show the log out screen"
        onPressed: if (!Session.locked) Session.showLogout("logout")
    }
    Shortcut { name: "switcher-next"; description: "Switch windows"; onPressed: Switcher.next() }
    Shortcut { name: "switcher-prev"; description: "Switch windows (reverse)"; onPressed: Switcher.previous() }
    Shortcut { name: "switcher-accept"; description: "Switch to the selected window"; onPressed: Switcher.accept() }
    Shortcut { name: "switcher-cancel"; description: "Cancel switching windows"; onPressed: Switcher.cancel() }
    Shortcut { name: "osd-volume"; description: "Show the volume"; onPressed: Osd.showVolume() }
    Shortcut { name: "osd-mic"; description: "Show the microphone volume"; onPressed: Osd.showMic() }
    Shortcut { name: "media-play-pause"; description: "Play or pause media"; onPressed: Media.playPause() }
    Shortcut { name: "media-next"; description: "Next track"; onPressed: Media.next() }
    Shortcut { name: "media-previous"; description: "Previous track"; onPressed: Media.previous() }
    Shortcut { name: "media-stop"; description: "Stop media"; onPressed: Media.stop() }

    // Meta+1 ... Meta+9: the task manager's entries, like Plasma
    Variants {
        model: [1, 2, 3, 4, 5, 6, 7, 8, 9]
        Shortcut {
            required property int modelData
            name: "task-" + modelData
            description: "Activate task manager entry " + modelData
            onPressed: {
                const g = Tasks.groups[modelData - 1];
                if (g) Tasks.activateGroup(g);
            }
        }
    }

    // For the kirkshell command (kirkshell launcher, kirkshell lock, ...)
    IpcHandler {
        target: "shell"
        function launcher(): void { Ui.launcherSearch = false; Ui.openFromShortcut("launcher", "left"); }
        function search(): void { Ui.launcherSearch = true; Ui.openFromShortcut("launcher", "left"); }
        function clipboard(): void { Ui.openFromShortcut("clipboard", "right"); }
        function notifications(): void { Ui.openFromShortcut("notifications", "right"); }
        function closePopups(): void { Ui.close(); }
        // Alt+Tab, for scripts
        function switcher(): void { Switcher.next(); }
        function switcherAccept(): void { Switcher.accept(); }
        // Any panel pop-up by name: launcher, calendar, volume, network,
        // bluetooth, battery, media, clipboard, notifications
        function toggle(name: string): void { Ui.openFromShortcut(name, name === "launcher" ? "left" : "right"); }
    }

    IpcHandler {
        target: "lock"
        function lock(): void { Session.lock(); }
        function unlock(): void { Session.unlock(); }
        function isLocked(): bool { return Session.locked; }
    }

    IpcHandler {
        target: "session"
        function logout(): void { Session.showLogout("logout"); }
        function shutdown(): void { Session.showLogout("shutdown"); }
        function reboot(): void { Session.showLogout("reboot"); }
    }

    // kirkshell displays: the Display Settings window
    IpcHandler {
        target: "displays"
        function open(): void { Ui.openDisplays(); }
        function close(): void { Ui.displaysOpen = false; }
    }

    IpcHandler {
        target: "osd"
        function volume(): void { Osd.showVolume(); }
        function mic(): void { Osd.showMic(); }
        function brightness(percent: int): void {
            Brightness.value = percent / 100;
            Osd.show("brightness", percent / 100, false);
        }
        function keyboard(percent: int): void {
            Brightness.keyboard = percent / 100;
            Osd.show("keyboard", percent / 100, false);
        }
    }
}
