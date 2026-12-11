import QtQuick
import QtQuick.Layouts
import qs.common

// An on/off setting with its name next to the switch, and an optional note
// under it.
Item {
    id: root

    property string text: ""
    property string note: ""
    property bool checked: false
    signal toggled(bool checked)

    Layout.fillWidth: true
    implicitWidth: row.implicitWidth
    implicitHeight: col.implicitHeight
    opacity: enabled ? 1 : 0.5

    Column {
        id: col
        width: parent.width
        spacing: 2

        Row {
            id: row
            spacing: 10
            height: 32

            KSwitch {
                id: sw
                anchors.verticalCenter: parent.verticalCenter
                checked: root.checked
                onToggled: c => root.toggled(c)
            }

            KText {
                anchors.verticalCenter: parent.verticalCenter
                text: root.text

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.toggled(!root.checked)
                }
            }
        }

        KText {
            width: parent.width
            leftPadding: sw.width + 10
            visible: root.note !== ""
            text: root.note
            color: Theme.textMuted
            font.pointSize: Theme.smallFontSize
            wrapMode: Text.WordWrap
            elide: Text.ElideNone
        }
    }
}
