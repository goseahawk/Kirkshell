pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// Installed applications: the launcher's list, search, favourites and
// starting apps.
Singleton {
    id: root

    // Desktop entry ids hidden because they are meant for other desktops
    property var showIn: ({})
    property string browserId: ""
    property string fileManagerId: ""
    property int revision: 0

    // We run KDE apps and Hyprland, so entries for either are shown
    readonly property var desktops: ["KDE", "Hyprland"]

    readonly property var all: {
        revision;
        const list = DesktopEntries.applications.values.filter(e => root.visible(e));
        list.sort((a, b) => a.name.localeCompare(b.name));
        return list;
    }

    function visible(entry) {
        if (!entry) return false;
        const rule = showIn[entry.id];
        if (!rule) return true;
        if (rule.only && !rule.only.some(d => desktops.includes(d))) return false;
        if (rule.not && rule.not.some(d => desktops.includes(d))) return false;
        return true;
    }

    // "preferred://browser" and friends, or a desktop file name, to an entry
    function resolve(id) {
        if (!id) return null;
        if (id === "preferred://browser") id = browserId || "firefox.desktop";
        else if (id === "preferred://filemanager") id = fileManagerId || "org.kde.dolphin.desktop";
        const bare = id.replace(/\.desktop$/, "");
        return DesktopEntries.byId(bare) || DesktopEntries.byId(id) || null;
    }

    function idOf(entry) {
        return entry ? entry.id.replace(/\.desktop$/, "") + ".desktop" : "";
    }

    function launch(entry) {
        if (!entry) return;
        if (entry.runInTerminal) {
            Quickshell.execDetached(["konsole", "-e"].concat(entry.command));
        } else {
            entry.execute();
        }
        const counts = Object.assign({}, Settings.launchCounts);
        counts[entry.id] = (counts[entry.id] || 0) + 1;
        Settings.launchCounts = counts;
    }

    function launchAction(action) {
        if (action) action.execute();
    }

    function launchId(id) {
        const e = resolve(id);
        if (e) launch(e);
    }

    function isFavorite(entry) {
        return Settings.favorites.some(f => { const r = resolve(f); return r && r.id === entry.id; });
    }

    function toggleFavorite(entry) {
        const list = Settings.favorites.filter(f => { const r = resolve(f); return !(r && r.id === entry.id); });
        if (list.length === Settings.favorites.length) list.push(idOf(entry));
        Settings.favorites = list;
    }

    function isPinned(entry) {
        return Settings.pinned.some(f => { const r = resolve(f); return r && r.id === entry.id; });
    }

    function togglePinned(entry) {
        const list = Settings.pinned.filter(f => { const r = resolve(f); return !(r && r.id === entry.id); });
        if (list.length === Settings.pinned.length) list.push(idOf(entry));
        Settings.pinned = list;
    }

    // Plasma's application categories
    readonly property var categories: [
        { name: "Development", icon: "applications-development", match: ["Development"] },
        { name: "Education", icon: "applications-education", match: ["Education"] },
        { name: "Games", icon: "applications-games", match: ["Game"] },
        { name: "Graphics", icon: "applications-graphics", match: ["Graphics"] },
        { name: "Internet", icon: "applications-internet", match: ["Network"] },
        { name: "Multimedia", icon: "applications-multimedia", match: ["AudioVideo", "Audio", "Video"] },
        { name: "Office", icon: "applications-office", match: ["Office"] },
        { name: "Science & Math", icon: "applications-science", match: ["Science"] },
        { name: "Settings", icon: "preferences-system", match: ["Settings"] },
        { name: "System", icon: "applications-system", match: ["System"] },
        { name: "Utilities", icon: "applications-utilities", match: ["Utility"] }
    ]

    function categoryOf(entry) {
        const cats = entry.categories || [];
        for (let i = 0; i < categories.length; i++)
            if (categories[i].match.some(m => cats.includes(m))) return categories[i].name;
        return "Lost & Found";
    }

    function inCategory(name) {
        return all.filter(e => categoryOf(e) === name);
    }

    // Search like KRunner: name first, then generic name, keywords, comment
    function search(text) {
        const q = text.trim().toLowerCase();
        if (q === "") return [];
        const words = q.split(/\s+/);
        const scored = [];
        for (const e of all) {
            const name = (e.name || "").toLowerCase();
            const generic = (e.genericName || "").toLowerCase();
            const keys = (e.keywords || []).join(" ").toLowerCase();
            const comment = (e.comment || "").toLowerCase();
            const exec = (e.execString || "").toLowerCase().split(" ")[0].split("/").pop();
            let score = 0;
            let ok = true;
            for (const w of words) {
                let s = 0;
                if (name.startsWith(w)) s = 100;
                else if (name.split(/[\s\-_.]+/).some(p => p.startsWith(w))) s = 80;
                else if (name.includes(w)) s = 60;
                else if (exec.startsWith(w)) s = 50;
                else if (generic.includes(w)) s = 40;
                else if (keys.includes(w)) s = 30;
                else if (comment.includes(w)) s = 10;
                if (s === 0) { ok = false; break; }
                score += s;
            }
            if (!ok) continue;
            score += Math.min(40, (Settings.launchCounts[e.id] || 0) * 4);
            scored.push({ entry: e, score: score });
        }
        scored.sort((a, b) => b.score - a.score || a.entry.name.localeCompare(b.entry.name));
        return scored.slice(0, 40).map(s => s.entry);
    }

    function parseShowIn(text) {
        const map = {};
        for (const line of text.split("\n")) {
            const tab = line.indexOf("\t");
            if (tab < 0) continue;
            const id = line.slice(0, tab).replace(/\.desktop$/, "");
            const kv = line.slice(tab + 1);
            const eq = kv.indexOf("=");
            const key = kv.slice(0, eq);
            const vals = kv.slice(eq + 1).split(";").map(s => s.trim()).filter(s => s !== "");
            if (!map[id]) map[id] = {};
            if (key === "OnlyShowIn" && !map[id].only) map[id].only = vals;
            if (key === "NotShowIn" && !map[id].not) map[id].not = vals;
        }
        showIn = map;
        revision++;
    }

    Process {
        id: scan
        running: true
        command: ["sh", "-c", `
            IFS=:
            for d in "\${XDG_DATA_HOME:-$HOME/.local/share}" \${XDG_DATA_DIRS:-/usr/local/share:/usr/share}; do
                a="$d/applications"
                [ -d "$a" ] || continue
                grep -rsE '^(OnlyShowIn|NotShowIn)=' --include='*.desktop' "$a" | while IFS= read -r line; do
                    f=\${line%%.desktop:*}.desktop
                    kv=\${line#*.desktop:}
                    id=\${f#"$a"/}
                    printf '%s\\t%s\\n' "$(printf %s "$id" | tr / -)" "$kv"
                done
            done`]
        stdout: StdioCollector {
            onStreamFinished: root.parseShowIn(text)
        }
    }

    Process {
        id: preferred
        running: true
        command: ["sh", "-c", "printf '%s\\n%s\\n' \"$(xdg-mime query default x-scheme-handler/https 2>/dev/null)\" \"$(xdg-mime query default inode/directory 2>/dev/null)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                root.browserId = (lines[0] || "").trim();
                root.fileManagerId = (lines[1] || "").trim();
                root.revision++;
            }
        }
    }

    // Look again when apps are installed or removed
    Connections {
        target: DesktopEntries
        function onApplicationsChanged() {
            scanLater.restart();
        }
    }

    Timer {
        id: scanLater
        interval: 2000
        onTriggered: scan.running = true
    }
}
