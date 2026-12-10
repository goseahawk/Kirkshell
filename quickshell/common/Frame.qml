import QtQuick

// Background of pop-ups and dialogs: the window colour with a thin border
// and a soft shadow, like Plasma's Breeze pop-ups.
Item {
    id: root

    property real radius: Theme.bigRadius
    property color color: Theme.window
    property bool shadow: true

    Shadow {
        anchors.fill: parent
        radius: root.radius
        visible: root.shadow
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.color
        border.width: 1
        border.color: Theme.alpha(Theme.text, Theme.dark ? 0.12 : 0.18)
    }
}
