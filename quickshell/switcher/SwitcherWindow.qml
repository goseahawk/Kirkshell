import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.services

// The Alt+Tab window list: live thumbnails in a grid, like Plasma's
// "Thumbnail Grid" task switcher
PanelWindow {
    id: root

    screen: Switcher.screen
    visible: Switcher.active && Switcher.screen !== null
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "kirkshell-switcher"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property int columns: Math.min(Switcher.windows.length, 5)
    readonly property int cellWidth: 230
    readonly property int cellHeight: 178

    implicitWidth: Math.max(320, columns * cellWidth + 32)
    implicitHeight: grid.implicitHeight + title.implicitHeight + 52

    Frame {
        anchors.fill: parent
        anchors.margins: 0
        color: Theme.alpha(Theme.window, 0.95)
    }

    GridLayout {
        id: grid
        x: 16
        y: 16
        columns: Math.max(1, root.columns)
        rowSpacing: 0
        columnSpacing: 0

        Repeater {
            model: Switcher.windows

            Item {
                id: cell
                required property var modelData
                required property int index
                readonly property bool selected: Switcher.index === index
                readonly property var entry: Tasks.entryOf(modelData)

                implicitWidth: root.cellWidth
                implicitHeight: root.cellHeight

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 4
                    radius: Theme.bigRadius
                    color: cell.selected ? Theme.accentSoft : cellMouse.containsMouse ? Theme.hover : "transparent"
                    border.width: cell.selected ? 2 : 0
                    border.color: Theme.accent
                }

                Item {
                    id: shot
                    x: 14
                    y: 12
                    width: parent.width - 28
                    height: parent.height - 50

                    ScreencopyView {
                        id: view
                        anchors.centerIn: parent
                        captureSource: root.visible ? cell.modelData.wayland : null
                        live: true
                        constraintSize: Qt.size(shot.width, shot.height)
                        visible: hasContent
                    }

                    KIcon {
                        anchors.centerIn: parent
                        visible: !view.hasContent
                        name: cell.entry ? cell.entry.icon : Tasks.appIdOf(cell.modelData)
                        fallback: "application-x-executable"
                        implicitSize: 64
                    }
                }

                RowLayout {
                    x: 14
                    width: parent.width - 28
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 12
                    spacing: 6

                    KIcon {
                        name: cell.entry ? cell.entry.icon : Tasks.appIdOf(cell.modelData)
                        fallback: "application-x-executable"
                        implicitSize: 20
                    }
                    KText {
                        text: Tasks.titleOf(cell.modelData)
                        Layout.fillWidth: true
                        opacity: Tasks.isMinimized(cell.modelData) ? 0.6 : 1
                    }
                }

                MouseArea {
                    id: cellMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: Switcher.pick(cell.index)
                }
            }
        }
    }

    KText {
        id: title
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 16
        width: parent.width - 40
        horizontalAlignment: Text.AlignHCenter
        text: Switcher.current ? Tasks.titleOf(Switcher.current) : ""
        font.weight: Font.DemiBold
    }
}
