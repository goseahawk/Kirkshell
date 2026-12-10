import QtQuick

// A push button in the Breeze style
Item {
    id: root

    property string text: ""
    property string icon: ""
    property bool primary: false
    readonly property bool hovered: mouse.containsMouse

    signal clicked

    implicitWidth: Math.max(80, row.implicitWidth + 24)
    implicitHeight: Math.max(32, row.implicitHeight + 12)
    opacity: enabled ? 1 : 0.5

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: root.primary ? (mouse.pressed ? Qt.darker(Theme.accent, 1.15) : root.hovered ? Qt.lighter(Theme.accent, 1.08) : Theme.accent)
                            : (mouse.pressed ? Theme.pressed : Theme.button)
        border.width: 1
        border.color: root.hovered || root.activeFocus ? Theme.accent : Theme.alpha(Theme.text, 0.15)
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6

        KIcon {
            anchors.verticalCenter: parent.verticalCenter
            name: root.icon
            implicitSize: 16
            visible: root.icon !== ""
        }

        KText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: root.primary ? Theme.accentText : Theme.buttonText
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }

    Keys.onReturnPressed: clicked()
    Keys.onSpacePressed: clicked()
}
