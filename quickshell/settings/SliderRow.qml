import QtQuick
import QtQuick.Layouts
import qs.common

// A slider with words at its ends ("Slower", "Faster") and its value
Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 1
    property real step: 0.05
    property string lowText: ""
    property string highText: ""
    property string valueText: ""
    signal moved(real value)

    Layout.fillWidth: true
    Layout.maximumWidth: 420
    implicitHeight: 46
    opacity: enabled ? 1 : 0.5

    KSlider {
        id: slider
        anchors.left: parent.left
        anchors.right: shown.left
        anchors.rightMargin: 12
        anchors.top: parent.top
        anchors.topMargin: 4
        value: root.value
        from: root.from
        to: root.to
        step: root.step
        onMoved: v => root.moved(v)
    }

    KText {
        id: shown
        anchors.right: parent.right
        anchors.verticalCenter: slider.verticalCenter
        width: root.valueText !== "" ? 52 : 0
        horizontalAlignment: Text.AlignRight
        text: root.valueText
        color: Theme.textMuted
    }

    KText {
        anchors.left: slider.left
        anchors.top: slider.bottom
        text: root.lowText
        color: Theme.textMuted
        font.pointSize: Theme.smallFontSize
    }

    KText {
        anchors.right: slider.right
        anchors.top: slider.bottom
        text: root.highText
        color: Theme.textMuted
        font.pointSize: Theme.smallFontSize
    }
}
