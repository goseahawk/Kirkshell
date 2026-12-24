import QtQuick
import QtQuick.Shapes

// One of Kirkshell's own line icons, in any color and size. For the lock,
// login and log out screens, which are dark in light mode too: the icon
// theme's icons would be dark on dark there. (The login screen has a copy.)
Item {
    id: root

    // (drawn in a square of 24 by 24)
    readonly property var paths: ({
        "sleep": "M 20 14.5 A 8 8 0 0 1 9.5 4 A 8 8 0 1 0 20 14.5 Z",
        "restart": "M 20 12 A 8 8 0 1 1 17.7 6.3 M 20 4 V 9 H 15",
        "shutdown": "M 12 3 V 11 M 6.6 6.6 A 8 8 0 1 0 17.4 6.6",
        "logout": "M 15 4 H 18 A 2 2 0 0 1 20 6 V 18 A 2 2 0 0 1 18 20 H 15 M 10 17 L 5 12 L 10 7 M 5 12 H 16",
        "arrow": "M 5 12 H 19 M 13 6 L 19 12 L 13 18",
        "up": "M 6 15 L 12 9 L 18 15",
        "check": "M 5 12.5 L 10 17.5 L 19 7",
        "keyboard": "M 4.5 6 H 19.5 A 2 2 0 0 1 21.5 8 V 16 A 2 2 0 0 1 19.5 18 H 4.5 A 2 2 0 0 1 2.5 16 V 8 A 2 2 0 0 1 4.5 6 Z M 6.6 10.2 H 6.7 M 10.2 10.2 H 10.3 M 13.7 10.2 H 13.8 M 17.3 10.2 H 17.4 M 8.5 14 H 15.5",
        "person": "M 12 12 A 4 4 0 1 0 12 4 A 4 4 0 1 0 12 12 M 4.5 20 A 7.5 6 0 0 1 19.5 20"
    })

    property string name: ""
    property int size: 24
    property color color: Theme.bone
    // How thick its lines are, in that square
    property real thickness: 1.9

    implicitWidth: size
    implicitHeight: size

    // (a Shape takes its own size from what is drawn, so it can't be the
    // icon itself: the icon would be off center)
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.color
            strokeWidth: root.thickness * root.size / 24
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            scale: Qt.size(root.size / 24, root.size / 24)
            PathSvg { path: root.paths[root.name] || "" }
        }
    }
}
