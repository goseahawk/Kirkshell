import QtQuick
import QtQuick.Layouts
import qs.common

// A page of Kirkshell Settings: its title, then its settings, which scroll
// when the window is too small to show them all.
Item {
    id: page

    property string title: ""
    property string description: ""
    // The window's DropDownLayer, for the choice boxes
    property Item popupLayer: null
    default property alias content: body.data

    // When the page comes into view, also when the window opens on it (for
    // pages that read things afresh then)
    signal shown()
    onVisibleChanged: if (visible) shown()
    Component.onCompleted: Qt.callLater(() => {
        if (page.visible) page.shown();
    })

    Flickable {
        id: flick
        anchors.fill: parent
        contentWidth: width
        contentHeight: column.implicitHeight + 56
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: column
            x: 32
            y: 24
            width: flick.width - 64
            spacing: 4

            KText {
                Layout.fillWidth: true
                text: page.title
                font.pointSize: Theme.fontSize + 6
                font.weight: Font.DemiBold
            }

            KText {
                Layout.fillWidth: true
                visible: page.description !== ""
                text: page.description
                color: Theme.textMuted
                wrapMode: Text.WordWrap
                elide: Text.ElideNone
            }

            ColumnLayout {
                id: body
                Layout.fillWidth: true
                Layout.topMargin: 14
                spacing: 18
            }
        }
    }

    // Where on a long page you are
    Rectangle {
        visible: flick.contentHeight > flick.height
        anchors.right: parent.right
        anchors.rightMargin: 3
        y: 4 + (flick.height - 8 - height) * (flick.contentY / Math.max(1, flick.contentHeight - flick.height))
        width: 4
        height: Math.max(30, (flick.height - 8) * flick.height / Math.max(1, flick.contentHeight))
        radius: 2
        color: Theme.alpha(Theme.text, 0.25)
    }
}
