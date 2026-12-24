import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "signin.js" as Look

// The Kirkus bird, with its head in the accent color. The theme's picture has
// an orange head and is light, for dark backgrounds (it would hardly show on
// a light panel), so it is colored as it is shown.
KIcon {
    id: root

    property color body: Theme.text
    property color head: Theme.accent

    // The picture itself: from the theme Kirkshell downloaded, or the one of
    // a Kirkus computer
    readonly property string drawing: own.text() || shared.text()

    name: drawing === "" ? "kirkus-mark" : Look.bird(drawing, body, head)
    // Without the theme: a line icon, white or black to suit the place too
    fallback: "start-here-kde"
    layer.enabled: drawing === ""
    layer.effect: MultiEffect { brightness: root.body.hslLightness > 0.5 ? 1 : -1 }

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
