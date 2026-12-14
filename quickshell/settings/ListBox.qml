import QtQuick
import QtQuick.Layouts
import qs.common

// A framed list on a settings page (apps, devices, networks): put rows of
// the box's width in it, each with a line above it but the first.
Rectangle {
    id: root

    default property alias rows: col.data
    readonly property real rowWidth: col.width

    Layout.fillWidth: true
    Layout.maximumWidth: 600
    implicitHeight: col.implicitHeight + 8
    radius: Theme.radius
    color: Theme.view
    border.width: 1
    border.color: Theme.line

    Column {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 4
    }
}
