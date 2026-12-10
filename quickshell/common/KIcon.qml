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
        if (n !== "") {
            const p = Quickshell.iconPath(n, true);
            if (p !== "") return p;
        }
        return fallback !== "" ? Quickshell.iconPath(fallback, true) : "";
    }
}
