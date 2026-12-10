import QtQuick

// A horizontal slider from 0 to 1 (Breeze style: a groove filled with the
// accent colour and a round handle)
Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 1
    property real step: 0.05
    property bool muted: false
    readonly property bool dragging: mouse.pressed

    // Emitted while the user moves the slider
    signal moved(real value)

    implicitWidth: 200
    implicitHeight: 24

    readonly property real fraction: Math.max(0, Math.min(1, (value - from) / (to - from)))

    function setFromX(x) {
        const f = Math.max(0, Math.min(1, (x - handle.width / 2) / (width - handle.width)));
        let v = from + f * (to - from);
        if (step > 0) v = Math.round(v / step) * step;
        root.moved(Math.max(from, Math.min(to, v)));
    }

    Rectangle {
        id: groove
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Theme.alpha(Theme.text, 0.15)

        Rectangle {
            width: handle.x + handle.width / 2
            height: parent.height
            radius: 3
            color: root.muted ? Theme.textMuted : Theme.accent
        }
    }

    Rectangle {
        id: handle
        anchors.verticalCenter: parent.verticalCenter
        x: root.fraction * (root.width - width)
        width: 18
        height: 18
        radius: 9
        color: Theme.button
        border.width: 1
        border.color: mouse.containsMouse || mouse.pressed ? Theme.accent : Theme.alpha(Theme.text, 0.3)
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        onPressed: m => root.setFromX(m.x)
        onPositionChanged: m => { if (pressed) root.setFromX(m.x); }
        onWheel: w => {
            const d = w.angleDelta.y > 0 ? root.step : -root.step;
            root.moved(Math.max(root.from, Math.min(root.to, root.value + d)));
        }
    }
}
