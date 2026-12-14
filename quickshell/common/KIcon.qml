import QtQuick
import Quickshell
import Quickshell.Widgets

// An icon from the icon theme (or a file), with a fallback
IconImage {
    id: root

    property string name: ""
    property string fallback: ""

    implicitSize: 22
    asynchronous: true
    source: {
        const n = name || "";
        if (n.startsWith("/")) return "file://" + n;
        if (n.startsWith("file:") || n.startsWith("image:") || n.startsWith("qrc:") || n.startsWith("http"))
            return n;
        // A new address once the icon theme or colours change, so the icon
        // is drawn again. (Quickshell looks in "path" only for an icon the
        // theme doesn't have, and these are ones it has.)
        const again = Theme.iconRevision > 0 ? "?path=/kirkshell-" + Theme.iconRevision : "";
        if (n !== "") {
            const p = Quickshell.iconPath(n, true);
            if (p !== "") return p + again;
        }
        const f = fallback !== "" ? Quickshell.iconPath(fallback, true) : "";
        return f !== "" ? f + again : "";
    }
}
