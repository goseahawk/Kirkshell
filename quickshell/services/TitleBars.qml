pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// Apps that draw their own minimize, maximize and close buttons (Firefox,
// Chrome and the like) get no second title bar from Kirkshell: the ones in
// share/own-title-bars.txt, less those given their title bar back
// (Settings.withTitleBar), plus those added (Settings.noTitleBar). Hyprland
// reads the same lists (hypr/kirkshell/windows.lua), so a change reloads
// its config.
Singleton {
    id: root

    // the apps in share/own-title-bars.txt, in small letters
    property var listed: []

    FileView {
        path: Quickshell.shellDir + "/../share/own-title-bars.txt"
        onLoaded: {
            const apps = [];
            for (const line of text().split("\n")) {
                const app = line.replace(/#.*$/, "").trim().toLowerCase();
                if (app !== "" && apps.indexOf(app) < 0) apps.push(app);
            }
            root.listed = apps;
        }
    }

    function norm(app) {
        return String(app || "").trim().toLowerCase();
    }
    function inList(list, app) {
        return (list || []).some(x => norm(x) === app);
    }

    // Does this app (window class) go without Kirkshell's title bar?
    function isOwn(app) {
        const a = norm(app);
        if (a === "") return false;
        if (inList(Settings.noTitleBar, a)) return true;
        return listed.indexOf(a) >= 0 && !inList(Settings.withTitleBar, a);
    }

    function setOwn(app, own) {
        const a = norm(app);
        if (a === "" || isOwn(a) === own) return;
        const no = Array.from(Settings.noTitleBar || []).filter(x => norm(x) !== a);
        const back = Array.from(Settings.withTitleBar || []).filter(x => norm(x) !== a);
        if (own && listed.indexOf(a) < 0) no.push(a);
        if (!own && listed.indexOf(a) >= 0) back.push(a);
        Settings.noTitleBar = no;
        Settings.withTitleBar = back;
        reloadTimer.restart();
    }

    // The apps without a title bar worth showing in Kirkshell Settings: the
    // ones added, and the listed ones that are installed or open.
    // [{ app, name, icon }]
    function shown(openApps) {
        const list = [];
        const seen = {};
        const consider = (app, always) => {
            const a = norm(app);
            if (a === "" || seen[a] || !isOwn(a)) return;
            const open = (openApps || []).indexOf(a) >= 0;
            // (guessing an app from its name only for one that's really there)
            const entry = DesktopEntries.byId(a) || (always || open ? DesktopEntries.heuristicLookup(a) : null);
            if (!always && !entry && !open) return;
            seen[a] = true;
            list.push({ app: a, name: entry ? entry.name : app, icon: entry ? entry.icon : "" });
        };
        for (const a of (Settings.noTitleBar || [])) consider(a, true);
        for (const a of listed) consider(a, false);
        list.sort((x, y) => x.name.localeCompare(y.name));
        return list;
    }

    Timer {
        id: reloadTimer
        interval: 800
        onTriggered: Quickshell.execDetached(["hyprctl", "reload"])
    }
}
