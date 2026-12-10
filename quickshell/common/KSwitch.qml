import QtQuick

// An on/off switch
Item {
    id: root

    property bool checked: false
    signal toggled(bool checked)

    implicitWidth: 36
    implicitHeight: 20

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.accent : Theme.alpha(Theme.text, 0.2)
        Behavior on color { ColorAnimation { duration: Theme.shortAnim } }

        Rectangle {
            width: parent.height - 4
            height: width
            radius: width / 2
            y: 2
            x: root.checked ? parent.width - width - 2 : 2
            color: root.checked ? Theme.accentText : Theme.text
            Behavior on x { NumberAnimation { duration: Theme.shortAnim; easing.type: Easing.OutCubic } }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.toggled(!root.checked)
    }
}
