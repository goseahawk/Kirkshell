import QtQuick
import Quickshell
import Quickshell.Io

// The Kirkus bird, in the color of text (its head keeps its own). The
// theme's picture is the light one, for dark backgrounds: it would hardly
// show on a light panel.
KIcon {
    id: root

    // The picture itself: from the theme Kirkshell downloaded, or the one of
    // a Kirkus computer. It marks what is in the color of text as KDE's icons
    // do, with a style.
    readonly property string picture: own.text() || shared.text()

    name: picture === "" ? "kirkus-mark"
        : "data:image/svg+xml," + encodeURIComponent(picture.replace(/(\.ColorScheme-Text\s*\{\s*color:\s*)[^;}]+/, "$1" + Theme.text))
    fallback: "start-here-kde"

    FileView {
        id: own
        path: (Quickshell.env("XDG_DATA_HOME") || (Quickshell.env("HOME") + "/.local/share")) + "/icons/hicolor/scalable/apps/kirkus-mark.svg"
        // (a small file, read before the panel is first drawn)
        blockLoading: true
        printErrors: false
    }

    FileView {
        id: shared
        path: "/usr/share/icons/hicolor/scalable/apps/kirkus-mark.svg"
        blockLoading: true
        printErrors: false
    }
}
