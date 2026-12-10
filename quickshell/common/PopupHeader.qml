import QtQuick
import QtQuick.Layouts

// Title row at the top of a pop-up, with room for buttons on the right
RowLayout {
    id: root

    property string title: ""
    default property alias buttons: extra.data

    Layout.fillWidth: true
    Layout.preferredHeight: 40
    spacing: 6

    KText {
        text: root.title
        font.pointSize: Theme.fontSize + 2
        font.weight: Font.DemiBold
        Layout.fillWidth: true
        Layout.leftMargin: 4
    }

    Row {
        id: extra
        spacing: 4
        Layout.alignment: Qt.AlignVCenter
    }
}
