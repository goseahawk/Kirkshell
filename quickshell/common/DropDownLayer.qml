import QtQuick

// The open list of a KComboBox, drawn above everything else in a window.
// Put one in the window (it fills it) and give it to the boxes as `popupLayer`.
Item {
    id: root

    property bool shown: false
    // [{ text, value, icon (optional) }]
    property var options: []
    property var current
    property var pickFn: null

    anchors.fill: parent
    visible: shown
    z: 1000

    // Going to another window closes the list, as it would a menu (not in
    // windows that keep the keyboard to themselves)
    property bool closeWhenInactive: true
    readonly property bool windowActive: Window.active
    onWindowActiveChanged: if (!windowActive && closeWhenInactive) close()

    function same(a, b) {
        return JSON.stringify(a) === JSON.stringify(b);
    }

    function open(box, options, current, pick) {
        root.options = options;
        root.current = current;
        root.pickFn = pick;
        const p = box.mapToItem(root, 0, 0);
        const w = Math.max(box.width, 160);
        const h = Math.min(options.length * 32 + 8, root.height - 16);
        frame.width = w;
        frame.height = h;
        frame.x = Math.max(8, Math.min(root.width - w - 8, p.x));
        // below the box if there is room, else above it, else where it fits
        let y = p.y + box.height + 2;
        if (y + h > root.height - 8) {
            const above = p.y - 2 - h;
            y = above >= 8 ? above : Math.max(8, root.height - 8 - h);
        }
        frame.y = y;
        shown = true;
        let i = -1;
        for (let n = 0; n < options.length; n++)
            if (same(options[n].value, current)) i = n;
        list.currentIndex = i;
        if (i >= 0) list.positionViewAtIndex(i, ListView.Center);
        else list.positionViewAtBeginning();
        list.forceActiveFocus();
    }

    function close() {
        shown = false;
    }

    function pick(i) {
        const o = options[i];
        if (!o) return;
        close();
        if (pickFn) pickFn(o.value);
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: root.close()
        onWheel: w => w.accepted = true
    }

    Frame {
        id: frame
        radius: Theme.radius + 2

        ListView {
            id: list
            anchors.fill: parent
            anchors.margins: 4
            clip: true
            model: root.options
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationEnabled: true
            highlightMoveDuration: 0

            delegate: Item {
                id: entry

                required property var modelData
                required property int index

                width: ListView.view.width
                height: 32

                HoverRect {
                    anchors.fill: parent
                    hovered: mouse.containsMouse || list.currentIndex === entry.index
                    pressed: mouse.pressed
                }

                KIcon {
                    id: entryIcon
                    visible: !!entry.modelData.icon
                    anchors.left: parent.left
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    name: entry.modelData.icon || ""
                    fallback: "application-x-executable"
                    implicitSize: 20
                }

                KText {
                    anchors.fill: parent
                    anchors.leftMargin: entryIcon.visible ? 36 : 10
                    anchors.rightMargin: 30
                    text: entry.modelData.text
                }

                KIcon {
                    visible: root.same(entry.modelData.value, root.current)
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    name: "checkmark"
                    fallback: "dialog-ok"
                    implicitSize: 16
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: list.currentIndex = entry.index
                    onClicked: root.pick(entry.index)
                }
            }

            Keys.onReturnPressed: root.pick(currentIndex)
            Keys.onEnterPressed: root.pick(currentIndex)
            Keys.onEscapePressed: root.close()
        }

        // Where in a long list you are
        Rectangle {
            visible: list.contentHeight > list.height
            anchors.right: parent.right
            anchors.rightMargin: 2
            y: 4 + (list.height - height) * (list.contentY / Math.max(1, list.contentHeight - list.height))
            width: 3
            height: Math.max(24, list.height * list.height / Math.max(1, list.contentHeight))
            radius: 1.5
            color: Theme.alpha(Theme.text, 0.3)
        }
    }
}
