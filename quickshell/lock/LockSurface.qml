import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.services

// One monitor's lock screen, in the Kirkus login screen style: ink
// background, the bird faintly in the middle, a round password box.
WlSessionLockSurface {
    id: root

    required property var lock

    readonly property color muted: "#8f8b83"
    readonly property color placeholderColor: "#77736b"
    readonly property color errorColor: "#ff8a80"

    color: Theme.ink

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // Fade in
    Item {
        id: content
        anchors.fill: parent
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { NumberAnimation { duration: 250 } }

        // Date and time at the top
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 28
            text: Qt.formatDate(clock.date, "dddd, MMMM d") + "     " + Qt.formatTime(clock.date, Qt.locale().timeFormat(Locale.ShortFormat))
            color: root.muted
            font.family: Theme.brandFont
            font.pixelSize: 15
        }

        ColumnLayout {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -20
            spacing: 26

            KIcon {
                Layout.alignment: Qt.AlignHCenter
                name: "kirkus-mark"
                implicitSize: 150
                opacity: 0.3
            }

            // Password box with the round arrow button
            Rectangle {
                id: pill
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 280
                implicitHeight: 42
                radius: 21
                color: "#1f2025"
                border.width: 1
                border.color: input.activeFocus ? Theme.marigold : "#2e2f35"

                transform: Translate { id: shake }

                SequentialAnimation {
                    id: shakeAnim
                    NumberAnimation { target: shake; property: "x"; to: -10; duration: 50 }
                    NumberAnimation { target: shake; property: "x"; to: 10; duration: 70 }
                    NumberAnimation { target: shake; property: "x"; to: -6; duration: 60 }
                    NumberAnimation { target: shake; property: "x"; to: 4; duration: 50 }
                    NumberAnimation { target: shake; property: "x"; to: 0; duration: 40 }
                }

                Connections {
                    target: root.lock
                    function onShakesChanged() { shakeAnim.restart(); }
                }

                TextInput {
                    id: input
                    anchors.left: parent.left
                    anchors.right: go.left
                    anchors.leftMargin: 18
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    focus: true
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    color: Theme.bone
                    selectionColor: Theme.marigold
                    selectedTextColor: Theme.ink
                    font.family: Theme.brandFont
                    font.pixelSize: 15
                    clip: true
                    enabled: !root.lock.busy
                    text: root.lock.password
                    onTextChanged: if (text !== root.lock.password) root.lock.password = text
                    onAccepted: root.lock.submit()
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_CapsLock) capsLater.restart();
                        if (event.key === Qt.Key_Escape) root.lock.password = "";
                    }

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: input.text === ""
                        text: "Password for " + User.name
                        color: root.placeholderColor
                        font: input.font
                        elide: Text.ElideRight
                    }
                }

                Timer {
                    id: capsLater
                    interval: 80
                    onTriggered: root.lock.checkCapsLock()
                }

                Rectangle {
                    id: go
                    anchors.right: parent.right
                    anchors.rightMargin: 5
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32
                    height: 32
                    radius: 16
                    color: goMouse.pressed ? Qt.darker(Theme.marigold, 1.15) : Theme.marigold
                    opacity: root.lock.busy ? 0.6 : 1

                    Text {
                        anchors.centerIn: parent
                        text: "→"
                        color: Theme.ink
                        font.family: Theme.brandFont
                        font.pixelSize: 17
                        font.weight: Font.Bold
                    }

                    MouseArea {
                        id: goMouse
                        anchors.fill: parent
                        onClicked: root.lock.submit()
                    }
                }
            }

            // Messages under the box
            Item {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 360
                implicitHeight: 20

                Text {
                    anchors.centerIn: parent
                    text: root.lock.error !== "" ? root.lock.error
                        : root.lock.capsLock ? "Caps Lock is on" : ""
                    color: root.lock.error !== "" ? root.errorColor : root.muted
                    font.family: Theme.brandFont
                    font.pixelSize: 13
                }
            }
        }

        // Sleep, restart and shut down along the bottom
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 26
            spacing: 34

            Repeater {
                model: [
                    { text: "Sleep", cmd: ["systemctl", "suspend"] },
                    { text: "Restart", cmd: ["systemctl", "reboot"] },
                    { text: "Shut Down", cmd: ["systemctl", "poweroff"] }
                ]

                Text {
                    required property var modelData
                    text: modelData.text
                    color: barMouse.containsMouse ? Theme.bone : root.muted
                    font.family: Theme.brandFont
                    font.pixelSize: 13

                    MouseArea {
                        id: barMouse
                        anchors.fill: parent
                        anchors.margins: -8
                        hoverEnabled: true
                        onClicked: Quickshell.execDetached(parent.modelData.cmd)
                    }
                }
            }
        }
    }

    // Typing anywhere goes to the password box
    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: input.forceActiveFocus()
    }
}
