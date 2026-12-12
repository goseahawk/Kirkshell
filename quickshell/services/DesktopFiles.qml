pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// The files on the desktop, which are the ones in the Desktop folder: what
// kind of file each one is and its icon (from the shared MIME database, as
// Dolphin finds them), the apps that open it, where its icon sits, and what
// you can do with it. Opening, copying, moving and the trash go through
// KDE's own tools, so they work as they do in Plasma.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME") || ""
    // The Desktop folder (xdg-user-dir DESKTOP)
    readonly property string dir: String(User.dirs.DESKTOP || (home + "/Desktop")).replace(/(.)\/+$/, "$1")
    readonly property string dirUrl: fileUrl(dir)

    // The screen the icons are on: the one chosen in Kirkshell Settings, or
    // else the top-left one
    readonly property var screen: {
        const list = Quickshell.screens;
        if (list.length === 0) return null;
        const want = Settings.desktopIconsScreen;
        for (let i = 0; i < list.length; i++)
            if (want !== "" && (screenKey(list[i]) === want || list[i].name === want)) return list[i];
        let best = list[0];
        for (let i = 1; i < list.length; i++) {
            const s = list[i];
            if (s.x < best.x || (s.x === best.x && s.y < best.y)) best = s;
        }
        return best;
    }

    // What a screen is saved as: its model and serial number, which stay
    // the same whichever port it is plugged into (with the port added when
    // two connected screens share them)
    function screenKey(s) {
        if (!s) return "";
        const base = screenBase(s);
        for (const o of Quickshell.screens)
            if (o.name !== s.name && screenBase(o) === base) return base + " (" + s.name + ")";
        return base;
    }

    function screenBase(s) {
        return s.model !== "" ? [s.model, s.serialNumber].filter(x => x !== "").join(" ") : s.name;
    }

    // Files copied (in Dolphin, or here) that can be pasted
    property bool canPaste: false

    function fileUrl(path) {
        return "file://" + String(path).split("/").map(p => encodeURIComponent(p)).join("/");
    }

    // A file:// URL's path ("" for other URLs)
    function pathOf(url) {
        let s = String(url);
        if (s.startsWith("file://localhost/")) s = "file://" + s.slice(16);
        if (!s.startsWith("file:///")) return "";
        try {
            return decodeURIComponent(s.slice(7));
        } catch (e) {
            return "";
        }
    }

    function baseName(path) {
        const parts = String(path).replace(/(.)\/+$/, "$1").split("/");
        return parts[parts.length - 1];
    }

    // "New Folder", or "New Folder (2)" if that is taken, ...
    function uniqueName(name, taken) {
        if (taken.indexOf(name) < 0) return name;
        const dot = name.lastIndexOf(".");
        const stem = dot > 0 ? name.slice(0, dot) : name;
        const ext = dot > 0 ? name.slice(dot) : "";
        for (let n = 2; ; n++) {
            const candidate = stem + " (" + n + ")" + ext;
            if (taken.indexOf(candidate) < 0) return candidate;
        }
    }

    // Where the icons sit ----------------------------------------------------

    property bool positionsLoaded: false
    // file name → [column, row]
    readonly property var positions: positionsAdapter.positions

    function setPositions(map) {
        positionsAdapter.positions = map;
    }

    FileView {
        path: Settings.dir + "/desktop-icons.json"
        printErrors: false
        onAdapterUpdated: writeAdapter()
        onLoaded: root.positionsLoaded = true
        // (none saved yet)
        onLoadFailed: root.positionsLoaded = true

        JsonAdapter {
            id: positionsAdapter
            property var positions: ({})
        }
    }

    // Kinds of files -----------------------------------------------------------

    // The MIME database's file name patterns: "*.png" and the like by the
    // part after the dot, whole names ("makefile"), and the rest as regular
    // expressions. Each { weight, mime, len }.
    property var globs: ({ suffix: {}, suffixCs: {}, name: {}, nameCs: {}, other: [] })
    property var iconNames: ({})
    property var genericIcons: ({})
    property var parentTypes: ({})
    property var iconCache: ({})
    // (goes up each time the database has been read)
    property int mimeRevision: 0

    // The database's files (each has `ok` once read)
    FileView {
        id: systemGlobs
        property bool ok: false
        path: "/usr/share/mime/globs2"
        printErrors: false
        onLoaded: { ok = true; parseMimeLater.restart(); }
        onLoadFailed: { ok = false; parseMimeLater.restart(); }
    }
    FileView {
        id: userGlobs
        property bool ok: false
        path: root.home + "/.local/share/mime/globs2"
        printErrors: false
        onLoaded: { ok = true; parseMimeLater.restart(); }
        onLoadFailed: { ok = false; parseMimeLater.restart(); }
    }
    FileView {
        id: systemIcons
        property bool ok: false
        path: "/usr/share/mime/icons"
        printErrors: false
        onLoaded: { ok = true; parseMimeLater.restart(); }
        onLoadFailed: { ok = false; parseMimeLater.restart(); }
    }
    FileView {
        id: systemGenericIcons
        property bool ok: false
        path: "/usr/share/mime/generic-icons"
        printErrors: false
        onLoaded: { ok = true; parseMimeLater.restart(); }
        onLoadFailed: { ok = false; parseMimeLater.restart(); }
    }
    FileView {
        id: systemSubclasses
        property bool ok: false
        path: "/usr/share/mime/subclasses"
        printErrors: false
        onLoaded: { ok = true; parseMimeLater.restart(); }
        onLoadFailed: { ok = false; parseMimeLater.restart(); }
    }

    Timer {
        id: parseMimeLater
        interval: 50
        onTriggered: root.parseMime()
    }

    function globRegex(glob, cs) {
        let re = "";
        for (let i = 0; i < glob.length; i++) {
            const c = glob[i];
            if (c === "*") re += ".*";
            else if (c === "?") re += ".";
            else if (c === "[") {
                const end = glob.indexOf("]", i + 1);
                if (end < 0) { re += "\\["; continue; }
                let set = glob.slice(i + 1, end);
                if (set.startsWith("!")) set = "^" + set.slice(1);
                re += "[" + set.replace(/\\/g, "\\\\") + "]";
                i = end;
            } else re += c.replace(/[.+^${}()|\\\]]/g, "\\$&");
        }
        return new RegExp("^" + re + "$", cs ? "" : "i");
    }

    function parseMime() {
        const g = { suffix: {}, suffixCs: {}, name: {}, nameCs: {}, other: [] };
        const put = (map, key, entry) => {
            const old = map[key];
            if (!old || entry.weight > old.weight || (entry.weight === old.weight && entry.len > old.len))
                map[key] = entry;
        };
        for (const f of [systemGlobs, userGlobs]) {
            if (!f.ok) continue;
            for (const line of f.text().split("\n")) {
                if (line === "" || line[0] === "#") continue;
                const parts = line.split(":");
                if (parts.length < 3 || parts[2] === "__NOGLOBS__") continue;
                const entry = { weight: parseInt(parts[0]) || 50, mime: parts[1], len: parts[2].length };
                const glob = parts[2];
                const cs = parts.length > 3 && parts[3].split(",").indexOf("cs") >= 0;
                if (/^\*\.[^*?\[]+$/.test(glob)) {
                    const suffix = glob.slice(1);
                    if (cs) put(g.suffixCs, suffix, entry);
                    else put(g.suffix, suffix.toLowerCase(), entry);
                } else if (!/[*?\[]/.test(glob)) {
                    if (cs) put(g.nameCs, glob, entry);
                    else put(g.name, glob.toLowerCase(), entry);
                } else {
                    entry.re = globRegex(glob, cs);
                    g.other.push(entry);
                }
            }
        }
        globs = g;

        const pairs = (file, into, many) => {
            if (!file.ok) return;
            for (const line of file.text().split("\n")) {
                const m = line.match(/^([^\s:]+)[\s:]+(\S+)/);
                if (!m) continue;
                if (many) (into[m[1]] = into[m[1]] || []).push(m[2]);
                else into[m[1]] = m[2];
            }
        };
        const icons = {}, generic = {}, parents = {};
        pairs(systemIcons, icons, false);
        pairs(systemGenericIcons, generic, false);
        pairs(systemSubclasses, parents, true);
        iconNames = icons;
        genericIcons = generic;
        parentTypes = parents;
        iconCache = {};
        mimeRevision++;
    }

    // The MIME type of a file, from its name
    function mimeOf(name, isDir) {
        if (isDir) return "inode/directory";
        const g = globs;
        let best = null;
        const take = c => {
            if (c && (!best || c.weight > best.weight || (c.weight === best.weight && c.len > best.len))) best = c;
        };
        const lower = name.toLowerCase();
        take(g.nameCs[name]);
        take(g.name[lower]);
        for (let i = name.indexOf("."); i >= 0; i = name.indexOf(".", i + 1)) {
            take(g.suffixCs[name.slice(i)]);
            take(g.suffix[lower.slice(i)]);
        }
        for (const o of g.other)
            if (o.re.test(name)) take(o);
        return best ? best.mime : "application/octet-stream";
    }

    // The icon for a MIME type: its own, else the generic one for its kind
    function iconOf(mime) {
        if (mime === "inode/directory") return "folder";
        const cached = iconCache[mime];
        if (cached !== undefined) return cached;
        const names = [iconNames[mime], mime.replace("/", "-"), genericIcons[mime], mime.split("/")[0] + "-x-generic", "unknown"];
        let found = "unknown";
        for (const n of names) {
            if (n && Quickshell.iconPath(n, true) !== "") {
                found = n;
                break;
            }
        }
        iconCache[mime] = found;
        return found;
    }

    // Pictures shown as themselves instead of an icon
    readonly property var previewTypes: ["image/png", "image/jpeg", "image/gif", "image/webp", "image/bmp", "image/svg+xml",
        "image/tiff", "image/x-icon", "image/vnd.microsoft.icon", "image/avif"]

    function canPreview(mime) {
        return previewTypes.indexOf(mime) >= 0;
    }

    function parentsOf(mime) {
        const list = (parentTypes[mime] || []).slice();
        // (every kind of text is also plain text)
        if (mime.startsWith("text/") && mime !== "text/plain" && list.indexOf("text/plain") < 0) list.push("text/plain");
        return list;
    }

    // Apps that open a kind of file ----------------------------------------

    // mimeapps.list and mimeinfo.cache: MIME type → desktop file names
    property var associations: ({ defaults: {}, added: {}, removed: {}, cache: {} })

    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (home + "/.config")

    // (most important first; each has `ok` once read)
    FileView {
        id: userApps
        property bool ok: false
        path: root.configHome + "/mimeapps.list"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { ok = true; parseAppsLater.restart(); }
        onLoadFailed: { ok = false; parseAppsLater.restart(); }
    }
    FileView {
        id: systemApps
        property bool ok: false
        path: "/usr/share/applications/mimeapps.list"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { ok = true; parseAppsLater.restart(); }
        onLoadFailed: { ok = false; parseAppsLater.restart(); }
    }
    FileView {
        id: userCache
        property bool ok: false
        path: root.home + "/.local/share/applications/mimeinfo.cache"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { ok = true; parseAppsLater.restart(); }
        onLoadFailed: { ok = false; parseAppsLater.restart(); }
    }
    FileView {
        id: systemCache
        property bool ok: false
        path: "/usr/share/applications/mimeinfo.cache"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { ok = true; parseAppsLater.restart(); }
        onLoadFailed: { ok = false; parseAppsLater.restart(); }
    }

    Timer {
        id: parseAppsLater
        interval: 50
        onTriggered: root.parseAssociations()
    }

    function parseAssociations() {
        const a = { defaults: {}, added: {}, removed: {}, cache: {} };
        const groups = {
            "Default Applications": "defaults",
            "Added Associations": "added",
            "Removed Associations": "removed",
            "MIME Cache": "cache"
        };
        for (const f of [userApps, systemApps, userCache, systemCache]) {
            if (!f.ok) continue;
            let into = null;
            for (const raw of f.text().split("\n")) {
                const line = raw.trim();
                const g = line.match(/^\[(.*)\]$/);
                if (g) {
                    into = groups[g[1]] ? a[groups[g[1]]] : null;
                    continue;
                }
                const eq = line.indexOf("=");
                if (!into || eq <= 0) continue;
                const mime = line.slice(0, eq).trim();
                const ids = line.slice(eq + 1).split(";").map(s => s.trim()).filter(s => s !== "");
                into[mime] = (into[mime] || []).concat(ids);
            }
        }
        associations = a;
    }

    // The apps that can open a kind of file, the default one first
    function appsFor(mime) {
        const a = associations;
        const ids = [];
        const seen = {};
        const removed = {};
        const visit = (m, depth) => {
            if (!m || depth > 6) return;
            for (const id of (a.removed[m] || [])) removed[id] = true;
            for (const list of [a.defaults[m] || [], a.added[m] || [], a.cache[m] || []]) {
                for (const id of list) {
                    if (seen[id] || removed[id]) continue;
                    seen[id] = true;
                    ids.push(id);
                }
            }
            for (const p of parentsOf(m)) visit(p, depth + 1);
        };
        visit(mime, 0);
        const apps = [];
        for (const id of ids) {
            const e = DesktopEntries.byId(id.replace(/\.desktop$/, "")) || DesktopEntries.byId(id);
            if (e && !e.noDisplay && Apps.visible(e) && apps.indexOf(e) < 0) apps.push(e);
        }
        return apps;
    }

    // What you can do with files ---------------------------------------------

    // Open with the app KDE opens them with (a folder in Dolphin, a
    // .desktop file is started)
    function open(paths) {
        for (const p of paths) Quickshell.execDetached(["kioclient", "exec", p]);
    }

    // Open with a chosen app
    function openWith(entry, paths) {
        if (!entry || paths.length === 0) return;
        const id = String(entry.id).replace(/\.desktop$/, "");
        Quickshell.execDetached(["sh", "-c", `
            id=$1; shift
            IFS=:
            for d in "\${XDG_DATA_HOME:-$HOME/.local/share}" \${XDG_DATA_DIRS:-/usr/local/share:/usr/share}; do
                if [ -f "$d/applications/$id.desktop" ] && command -v gio >/dev/null 2>&1; then
                    exec gio launch "$d/applications/$id.desktop" "$@"
                fi
            done
            for u; do kstart --application "$id" --url "$u"; done`, "sh", id].concat(paths.map(p => fileUrl(p))));
    }

    function openFolder() {
        Quickshell.execDetached(["kioclient", "exec", dir]);
    }

    function properties(path) {
        Quickshell.execDetached(["kioclient", "openProperties", path]);
    }

    function trash(paths) {
        if (paths.length > 0) Quickshell.execDetached(["kioclient", "move"].concat(paths, ["trash:/"]));
    }

    // Copy to the clipboard, for pasting in Dolphin and the like
    function copy(paths) {
        if (paths.length === 0) return;
        const list = paths.map(p => fileUrl(p)).join("\r\n") + "\r\n";
        Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | wl-copy --type text/uri-list', "sh", list]);
        canPaste = true;
    }

    function checkPaste() {
        pasteCheck.running = false;
        pasteCheck.running = true;
    }

    Process {
        id: pasteCheck
        command: ["wl-paste", "--list-types"]
        stdout: StdioCollector {
            onStreamFinished: root.canPaste = /^text\/uri-list$/m.test(text)
        }
    }

    // The files on the clipboard: done({ urls: [...], cut: bool })
    function readClipboard(done) {
        run(["sh", "-c", `
            types=$(wl-paste --list-types 2>/dev/null) || exit 0
            printf '%s\\n' "$types" | grep -qx 'text/uri-list' || exit 0
            if [ "$(wl-paste --type application/x-kde-cutselection 2>/dev/null)" = 1 ]; then echo cut; fi
            wl-paste --no-newline --type text/uri-list`], (code, out) => {
            const urls = [];
            let cut = false;
            for (const raw of out.split("\n")) {
                const line = raw.replace(/\r$/, "").trim();
                if (line === "cut" && urls.length === 0 && !cut) { cut = true; continue; }
                if (line === "" || line.startsWith("#")) continue;
                urls.push(line);
            }
            done({ urls: urls, cut: cut });
        });
    }

    // Copy, move or link files (URLs) into a folder; KDE asks what to do
    // when a name is taken
    function transfer(how, urls, dest) {
        if (urls.length === 0) return;
        if (how === "link") {
            Quickshell.execDetached(["sh", "-c", 'dest=$1; shift; mkdir -p -- "$dest" && cd -- "$dest" && ln -s -- "$@" .', "sh", dest]
                .concat(urls.map(u => pathOf(u) || u)));
        } else {
            Quickshell.execDetached(["sh", "-c", 'dest=$1; shift; mkdir -p -- "$dest" && exec kioclient "$0" "$@" "$dest"',
                how === "move" ? "move" : "copy", dest].concat(urls));
        }
    }

    // Rename a file: done("") when it worked, else done(why not)
    function rename(path, newName, done) {
        run(["sh", "-c", `
            cd -- "$(dirname -- "$1")" || exit 1
            if [ -e "$2" ] || [ -L "$2" ]; then exit 3; fi
            mv -n -T -- "$1" "$2"`, "sh", path, newName], (code, out, err) => done(why(code, err)));
    }

    function makeFolder(name, done) {
        run(["sh", "-c", `
            mkdir -p -- "$1" || exit 1
            if [ -e "$1/$2" ] || [ -L "$1/$2" ]; then exit 3; fi
            mkdir -- "$1/$2"`, "sh", dir, name], (code, out, err) => done(why(code, err)));
    }

    function makeFile(name, done) {
        run(["sh", "-c", `
            mkdir -p -- "$1" || exit 1
            if [ -e "$1/$2" ] || [ -L "$1/$2" ]; then exit 3; fi
            set -C
            : > "$1/$2"`, "sh", dir, name], (code, out, err) => done(why(code, err)));
    }

    function why(code, err) {
        if (code === 0) return "";
        if (code === 3) return "There is already a file with that name.";
        const msg = String(err || "").trim().split("\n").pop();
        return msg !== "" ? msg.replace(/^[^:]*: /, "") : "That did not work.";
    }

    // Run a command, then done(exit code, output, errors)
    function run(command, done) {
        const p = runner.createObject(root, { command: command, done: done });
        p.running = true;
    }

    Component {
        id: runner

        Process {
            id: proc

            property var done: null
            property int code: -1
            property int waiting: 3

            function step() {
                if (--waiting > 0) return;
                if (done) done(code, out.text, err.text);
                proc.destroy();
            }

            stdout: StdioCollector { id: out; onStreamFinished: proc.step() }
            stderr: StdioCollector { id: err; onStreamFinished: proc.step() }
            onExited: exitCode => {
                code = exitCode;
                step();
            }
        }
    }
}
