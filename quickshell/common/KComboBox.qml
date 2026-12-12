import QtQuick

// A box to choose one of a list of options (Breeze style). Needs the
// window's DropDownLayer as `popupLayer`.
Item {
    id: root

    // [{ text, value, icon (optional) }]
    property var options: []
    property var value
    property Item popupLayer: null
    readonly property bool hovered: mouse.containsMouse
    readonly property var currentOption: {
        const v = JSON.stringify(value);
        for (const o of options)
            if (JSON.stringify(o.value) === v) return o;
        return null;
    }
    readonly property string currentText: currentOption ? currentOption.text : ""
    readonly property string currentIcon: currentOption && currentOption.icon ? currentOption.icon : ""

    signal activated(var value)

    implicitWidth: 240
    implicitHeight: 32
    opacity: enabled ? 1 : 0.5
    activeFocusOnTab: true

    function openList() {
        if (popupLayer && options.length > 0)
            popupLayer.open(root, options, value, v => root.activated(v));
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: mouse.pressed ? Theme.pressed : Theme.button
        border.width: 1
        border.color: root.hovered || root.activeFocus ? Theme.accent : Theme.alpha(Theme.text, 0.15)
    }

    KIcon {
        id: optionIcon
        visible: root.currentIcon !== ""
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        name: root.currentIcon
        fallback: "application-x-executable"
        implicitSize: 20
    }

    KText {
        anchors.left: optionIcon.visible ? optionIcon.right : parent.left
        anchors.leftMargin: optionIcon.visible ? 8 : 10
        anchors.right: arrow.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        text: root.currentText
        color: Theme.buttonText
    }

    KIcon {
        id: arrow
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        name: "arrow-down"
        fallback: "go-down"
        implicitSize: 16
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.openList()
    }

    Keys.onSpacePressed: openList()
    Keys.onReturnPressed: openList()
}
