import QtQuick

// Rounded background for things you can hover and click
Rectangle {
    id: root

    property bool hovered: false
    property bool pressed: false
    property bool checked: false
    property color idleColor: "transparent"

    radius: Theme.radius
    color: checked ? Theme.accentSoft : pressed ? Theme.pressed : hovered ? Theme.hover : idleColor
    border.width: checked ? 1 : 0
    border.color: Theme.alpha(Theme.accent, 0.6)

    Behavior on color {
        ColorAnimation { duration: Theme.shortAnim }
    }
}
