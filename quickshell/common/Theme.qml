pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Colors and fonts. Taken from the KDE color scheme (kdeglobals), the one
// Kirkshell Settings > Appearance sets, so the shell always matches KDE apps.
// Falls back to the Kirkus palette.
Singleton {
    id: root

    // Kirkus palette
    readonly property color ink: "#16171b"
    readonly property color bone: "#f3efe6"
    readonly property color marigold: "#f2a93b"
    readonly property color graphite: "#2e2f34"

    property var scheme: ({})

    // Goes up when the icon theme or the colors change (Kirkshell Settings >
    // Appearance), once the shell has them, so that icons are drawn again
    property int iconRevision: 0

    readonly property color window: schemeColor("Colors:Window", "BackgroundNormal", "#1f2025")
    readonly property color windowAlt: schemeColor("Colors:Window", "BackgroundAlternate", "#24252a")
    readonly property color view: schemeColor("Colors:View", "BackgroundNormal", "#16171b")
    readonly property color viewAlt: schemeColor("Colors:View", "BackgroundAlternate", "#1c1d22")
    readonly property color button: schemeColor("Colors:Button", "BackgroundNormal", "#292a30")
    readonly property color buttonText: schemeColor("Colors:Button", "ForegroundNormal", "#f3efe6")
    readonly property color text: schemeColor("Colors:Window", "ForegroundNormal", "#f3efe6")
    readonly property color textMuted: schemeColor("Colors:Window", "ForegroundInactive", "#a29e95")
    readonly property color viewText: schemeColor("Colors:View", "ForegroundNormal", "#f3efe6")
    readonly property color accent: generalAccent !== "" ? parseColor(generalAccent, marigold) : schemeColor("Colors:Selection", "BackgroundNormal", "#f2a93b")
    readonly property color accentText: schemeColor("Colors:Selection", "ForegroundNormal", "#16171b")
    readonly property color link: schemeColor("Colors:Window", "ForegroundLink", "#f5ba60")
    readonly property color negative: schemeColor("Colors:Window", "ForegroundNegative", "#f07066")
    readonly property color positive: schemeColor("Colors:Window", "ForegroundPositive", "#78be82")
    readonly property color neutral: schemeColor("Colors:Window", "ForegroundNeutral", "#f2a93b")
    readonly property color tooltip: schemeColor("Colors:Tooltip", "BackgroundNormal", "#1f2025")
    readonly property color tooltipText: schemeColor("Colors:Tooltip", "ForegroundNormal", "#f3efe6")
    readonly property bool dark: (0.299 * window.r + 0.587 * window.g + 0.114 * window.b) < 0.5

    // Lines and hover/press shades on top of the window color
    readonly property color line: Qt.rgba(text.r, text.g, text.b, 0.12)
    readonly property color hover: Qt.rgba(text.r, text.g, text.b, 0.08)
    readonly property color pressed: Qt.rgba(text.r, text.g, text.b, 0.14)
    readonly property color accentSoft: Qt.rgba(accent.r, accent.g, accent.b, 0.22)

    readonly property string generalAccent: value("General", "AccentColor", "")

    // Fonts: the general font from Kirkshell Settings > Appearance; DM Sans
    // for the Kirkus brand screens (lock and log out).
    readonly property var fontParts: value("General", "font", "Google Sans,10").split(",")
    readonly property string fontFamily: fontParts[0] || "Google Sans"
    readonly property real fontSize: Math.max(7, parseFloat(fontParts[1]) || 10)
    readonly property real smallFontSize: Math.max(7, fontSize - 1)
    readonly property string brandFont: "DM Sans"

    // Sizes
    readonly property int radius: 6
    readonly property int bigRadius: 10
    readonly property int spacing: 6
    readonly property int padding: 10
    readonly property real animationFactor: {
        const f = parseFloat(value("KDE", "AnimationDurationFactor", "1"));
        return isNaN(f) ? 1 : Math.max(0, f);
    }
    readonly property int shortAnim: Math.round(120 * animationFactor)
    readonly property int longAnim: Math.round(220 * animationFactor)

    function value(group, key, fallback) {
        const g = scheme[group];
        if (!g || g[key] === undefined || g[key] === "") return fallback;
        return g[key];
    }

    function schemeColor(group, key, fallback) {
        return parseColor(value(group, key, ""), fallback);
    }

    function parseColor(v, fallback) {
        if (!v) return fallback;
        const m = String(v).match(/^\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)(?:\s*,\s*(\d+))?/);
        if (m) return Qt.rgba(m[1] / 255, m[2] / 255, m[3] / 255, m[4] !== undefined ? m[4] / 255 : 1);
        if (/^\s*#[0-9a-fA-F]{6,8}\s*$/.test(v)) return String(v).trim();
        return fallback;
    }

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    function mix(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t);
    }

    function parseIni(text, into) {
        let group = "";
        const lines = (text || "").split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (line.length === 0 || line[0] === "#" || line[0] === ";") continue;
            const g = line.match(/^\[(.*)\]$/);
            if (g) {
                group = g[1];
                if (!into[group]) into[group] = {};
                continue;
            }
            const eq = line.indexOf("=");
            if (eq <= 0 || group === "") continue;
            const key = line.slice(0, eq).trim().replace(/\[\$[a-z]+\]$/, "");
            into[group][key] = line.slice(eq + 1).trim();
        }
        return into;
    }

    function rebuild() {
        const merged = {};
        parseIni(systemFile.ok ? systemFile.text() : "", merged);
        parseIni(userFile.ok ? userFile.text() : "", merged);
        scheme = merged;
    }

    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")

    property FileView systemFile: FileView {
        property bool ok: false
        path: "/etc/xdg/kdeglobals"
        watchChanges: true
        printErrors: false
        onLoaded: { ok = true; root.rebuild(); }
        onLoadFailed: { ok = false; root.rebuild(); }
        onFileChanged: reload()
    }

    property FileView userFile: FileView {
        property bool ok: false
        path: root.configHome + "/kdeglobals"
        watchChanges: true
        printErrors: false
        onLoaded: { ok = true; root.rebuild(); }
        onLoadFailed: { ok = false; root.rebuild(); }
        onFileChanged: reload()
    }
}
