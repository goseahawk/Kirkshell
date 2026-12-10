import QtQuick

// A soft drop shadow drawn with a few rounded rectangles (works everywhere,
// no GPU effects needed). Put it behind the item it belongs to.
Item {
    id: root

    property real radius: Theme.bigRadius
    property real strength: Theme.dark ? 0.32 : 0.16
    property int spread: 10

    Repeater {
        model: 5
        Rectangle {
            required property int index
            readonly property real grow: (index + 1) * root.spread / 5
            x: -grow
            y: -grow + root.spread * 0.25
            width: root.width + grow * 2
            height: root.height + grow * 2
            radius: root.radius + grow
            color: "black"
            opacity: root.strength / 5 * (1 - index / 6)
        }
    }
}
