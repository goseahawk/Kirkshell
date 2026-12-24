import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.services

// One monitor's lock screen: SignIn.qml over the wallpaper, blurred
WlSessionLockSurface {
    id: root

    required property var lock

    color: Theme.ink

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Connections {
        target: root.lock
        function onShakesChanged() { signIn.shake(); }
    }

    // Fade in
    Item {
        anchors.fill: parent
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { NumberAnimation { duration: 250 } }

        Backdrop {
            anchors.fill: parent
            screenName: root.screen ? root.screen.name : ""
        }

        SignIn {
            id: signIn
            anchors.fill: parent

            now: clock.date
            timeFormat: Settings.timeFormat(false)
            dateText: Settings.dateText(clock.date, "dddd, MMMM d")
            name: User.name
            picture: User.avatarUrl
            emblem: BirdIcon {
                body: Theme.bone
                fallback: "user-identity"
                implicitSize: 64
            }

            password: root.lock.password
            busy: root.lock.busy
            error: root.lock.error
            hint: root.lock.capsLock ? "Caps Lock is on" : ""
            onEdited: text => root.lock.password = text
            onSubmitted: root.lock.submit()
            onCapsLockPressed: root.lock.checkCapsLock()

            // The last two would close everything without saving, so they ask
            // for a second click
            powerButtons: [
                { icon: "sleep", text: "Sleep" },
                { icon: "restart", text: "Restart", again: "Click again to restart" },
                { icon: "shutdown", text: "Shut Down", again: "Click again to shut down" }
            ]
            onPowerPressed: icon => Quickshell.execDetached(
                ["systemctl", { sleep: "suspend", restart: "reboot", shutdown: "poweroff" }[icon]])

            // The keyboard layout (click for the next one) and the battery
            SignIn.Pill {
                visible: Keyboard.activeLayouts.length > 1
                width: layoutName.implicitWidth + 28

                SignIn.Words {
                    id: layoutName
                    anchors.centerIn: parent
                    text: Keyboard.activeLabel
                }
                SignIn.Press {
                    onAct: Keyboard.next()
                }
            }
            SignIn.Pill {
                visible: Power.hasBattery
                width: battery.implicitWidth + 28

                Row {
                    id: battery
                    anchors.centerIn: parent
                    spacing: 8

                    // (drawn here: the icon theme's is dark in light mode)
                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 25
                        height: 12

                        Rectangle {
                            width: 22
                            height: 12
                            radius: 3.5
                            color: "transparent"
                            border.width: 1.4
                            border.color: signIn.dimmed

                            Rectangle {
                                x: 3
                                y: 3
                                width: Math.max(2, 16 * Power.percent / 100)
                                height: 6
                                radius: 1.5
                                color: Power.low ? signIn.errorColor : signIn.dimmed
                            }
                        }
                        Rectangle {
                            x: 23
                            y: 4
                            width: 2
                            height: 4
                            radius: 1
                            color: signIn.dimmed
                        }
                    }
                    SignIn.Words {
                        text: Power.percent + "%" + (Power.charging ? ", charging" : "")
                    }
                }
            }
        }
    }
}
