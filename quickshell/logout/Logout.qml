import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.services

// The log out screen (Ctrl+Alt+Del, the power button, or Leave in the
// launcher), like Plasma's: pick an action, or wait 30 seconds for the
// highlighted one. Apps are asked to close first.
PanelWindow {
    id: root

    required property var modelData
    readonly property bool main: Ui.logoutScreen === null ? modelData === Quickshell.screens[0] : modelData === Ui.logoutScreen
    property int countdown: 30
    property string selected: Session.logoutDefault

    screen: modelData
    visible: Ui.logoutVisible && !Session.locked
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "kirkshell-logout"
    WlrLayershell.keyboardFocus: main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    readonly property var actions: [
        { key: "suspend", text: "Sleep", icon: "system-suspend" },
        { key: "reboot", text: "Restart", icon: "system-reboot" },
        { key: "shutdown", text: "Shut Down", icon: "system-shutdown" },
        { key: "logout", text: "Log Out", icon: "system-log-out" }
    ]

    function run(key) {
        if (key === "suspend") {
            Ui.logoutVisible = false;
            Session.suspend();
        } else {
            Session.leave(key);
        }
    }

    function cancel() {
        Session.cancel();
        Ui.logoutVisible = false;
    }

    onVisibleChanged: {
        if (!visible) return;
        countdown = 30;
        selected = Session.logoutDefault;
        focusScope.forceActiveFocus();
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.visible && root.main && !Session.closingApps
        onTriggered: {
            root.countdown--;
            if (root.countdown <= 0) {
                stop();
                root.run(root.selected);
            }
        }
    }

    Rectangle {
        id: dim
        anchors.fill: parent
        color: Theme.alpha(Theme.ink, 0.78)
        opacity: root.visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.longAnim } }

        MouseArea {
            anchors.fill: parent
            onClicked: if (!Session.closingApps) root.cancel()
        }
    }

    FocusScope {
        id: focusScope
        anchors.fill: parent
        visible: root.main
        focus: true

        Keys.onEscapePressed: root.cancel()
        Keys.onLeftPressed: move(-1)
        Keys.onRightPressed: move(1)
        Keys.onTabPressed: move(1)
        Keys.onReturnPressed: root.run(root.selected)
        Keys.onEnterPressed: root.run(root.selected)

        function move(step) {
            if (Session.closingApps) return;
            const keys = root.actions.map(a => a.key);
            const i = keys.indexOf(root.selected);
            root.selected = keys[(i + step + keys.length) % keys.length];
            root.countdown = 30;
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 28

            // The choices
            Row {
                visible: !Session.closingApps
                Layout.alignment: Qt.AlignHCenter
                spacing: 28

                Repeater {
                    model: root.actions

                    Item {
                        id: choice
                        required property var modelData
                        readonly property bool isSelected: root.selected === modelData.key
                        width: 110
                        height: 130

                        Rectangle {
                            id: circle
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 84
                            height: 84
                            radius: 42
                            color: choiceMouse.pressed ? Theme.alpha(Theme.bone, 0.22)
                                 : choiceMouse.containsMouse || choice.isSelected ? Theme.alpha(Theme.bone, 0.14)
                                 : Theme.alpha(Theme.bone, 0.06)
                            border.width: choice.isSelected ? 2 : 1
                            border.color: choice.isSelected ? Theme.marigold : Theme.alpha(Theme.bone, 0.15)

                            KIcon {
                                anchors.centerIn: parent
                                name: choice.modelData.icon
                                implicitSize: 40
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: circle.bottom
                            anchors.topMargin: 12
                            text: choice.modelData.text
                            color: Theme.bone
                            font.family: Theme.brandFont
                            font.pixelSize: 15
                        }

                        MouseArea {
                            id: choiceMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onContainsMouseChanged: if (containsMouse) root.countdown = 30
                            onClicked: root.run(choice.modelData.key)
                        }
                    }
                }
            }

            Text {
                visible: !Session.closingApps
                Layout.alignment: Qt.AlignHCenter
                color: "#a29e95"
                font.family: Theme.brandFont
                font.pixelSize: 14
                text: {
                    const n = root.countdown;
                    const s = n === 1 ? " second" : " seconds";
                    if (root.selected === "reboot") return "Restarting in " + n + s;
                    if (root.selected === "shutdown") return "Shutting down in " + n + s;
                    if (root.selected === "suspend") return "Sleeping in " + n + s;
                    return "Logging out in " + n + s;
                }
            }

            // Waiting for apps to close (they may be asking to save)
            ColumnLayout {
                visible: Session.closingApps
                Layout.alignment: Qt.AlignHCenter
                spacing: 10

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Waiting for apps to close…"
                    color: Theme.bone
                    font.family: Theme.brandFont
                    font.pixelSize: 18
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.maximumWidth: 520
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: Session.remaining.map(t => Tasks.titleOf(t) || Tasks.appIdOf(t)).slice(0, 6).join("\n")
                    color: "#a29e95"
                    font.family: Theme.brandFont
                    font.pixelSize: 14
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 10
                    spacing: 10

                    KButton {
                        text: "Cancel"
                        onClicked: root.cancel()
                    }
                    KButton {
                        primary: true
                        text: Session.pending === "reboot" ? "Restart Anyway"
                            : Session.pending === "shutdown" ? "Shut Down Anyway" : "Log Out Anyway"
                        onClicked: Session.finish()
                    }
                }
            }

            KButton {
                visible: !Session.closingApps
                Layout.alignment: Qt.AlignHCenter
                text: "Cancel"
                onClicked: root.cancel()
            }
        }
    }
}
