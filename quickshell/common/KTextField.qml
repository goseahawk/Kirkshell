import QtQuick

// A one-line text box
Rectangle {
    id: root

    property alias text: input.text
    property alias input: input
    property string placeholder: ""
    property bool password: false
    property string icon: ""
    // What's in it can't be used
    property bool invalid: false

    signal accepted
    // Every key press, before the text box handles it (set
    // event.accepted to stop it)
    signal keyPressed(var event)

    implicitWidth: 240
    implicitHeight: 34
    radius: Theme.radius
    color: Theme.view
    border.width: 1
    border.color: invalid ? Theme.negative : input.activeFocus ? Theme.accent : Theme.alpha(Theme.text, 0.18)

    function forceFocus() {
        input.forceActiveFocus();
    }

    KIcon {
        id: leading
        anchors.left: parent.left
        anchors.leftMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        implicitSize: 16
        visible: root.icon !== ""
    }

    TextInput {
        id: input
        anchors.left: leading.visible ? leading.right : parent.left
        anchors.leftMargin: leading.visible ? 7 : 10
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.viewText
        selectionColor: Theme.accent
        selectedTextColor: Theme.accentText
        font.family: Theme.fontFamily
        font.pointSize: Theme.fontSize
        echoMode: root.password ? TextInput.Password : TextInput.Normal
        clip: true
        onAccepted: root.accepted()
        Keys.onPressed: event => root.keyPressed(event)

        KText {
            anchors.fill: parent
            text: root.placeholder
            color: Theme.textMuted
            visible: input.text === "" && !input.preeditText
        }
    }
}
