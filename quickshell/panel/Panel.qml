import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.services
import qs.popups

// The panel along the bottom of each screen, laid out like Plasma's default
// panel: launcher, pager, apps, system tray, clock, show desktop.
PanelWindow {
    id: panel

    required property var modelData

    readonly property bool floating: Settings.floatingPanel
    readonly property int gap: floating ? 8 : 0
    readonly property int thickness: Math.max(32, Settings.panelHeight)
    readonly property int iconSize: thickness >= 40 ? 22 : 16

    screen: modelData
    color: "transparent"
    implicitHeight: thickness
    WlrLayershell.namespace: "kirkshell-panel"
    WlrLayershell.layer: WlrLayer.Top

    anchors {
        bottom: true
        left: true
        right: true
    }

    margins {
        left: gap
        right: gap
        bottom: gap
    }

    // Where a button is, for placing its pop-up (screen coordinates)
    function centerOf(item) {
        return item.mapToItem(null, item.width / 2, 0).x + gap;
    }

    // Where an item is on the screen (a rect in screen coordinates)
    function rectOf(item) {
        const p = item.mapToItem(null, 0, 0);
        return Qt.rect(gap + p.x, screen.height - gap - height + p.y, item.width, item.height);
    }

    function togglePopup(name, item, data) {
        Ui.toggle(name, panel.screen, centerOf(item), data);
    }

    // Kirkshell sizes maximized windows to reach up to the panel, so it is
    // told when the panel's size changes (once Hyprland has the new size).
    onThicknessChanged: refitMaximized.restart()
    onGapChanged: refitMaximized.restart()
    Timer {
        id: refitMaximized
        interval: 250
        onTriggered: Ui.hypr("kirkshell.refit_maximized()")
    }

    Rectangle {
        id: background
        anchors.fill: parent
        radius: panel.floating ? Theme.bigRadius : 0
        color: Theme.alpha(Theme.window, 0.94)
        border.width: panel.floating ? 1 : 0
        border.color: Theme.alpha(Theme.text, 0.10)

        Rectangle {
            visible: !panel.floating
            anchors.top: parent.top
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.text, 0.10)
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 4
        anchors.rightMargin: 4
        spacing: 2

        LauncherButton {
            panel: panel
            Layout.fillHeight: true
        }

        Pager {
            panel: panel
            Layout.fillHeight: true
            Layout.topMargin: 5
            Layout.bottomMargin: 5
            visible: Settings.desktops > 1
        }

        PanelApps {
            panel: panel
            Layout.fillWidth: true
            Layout.fillHeight: true
        }

        Tray {
            panel: panel
            Layout.fillHeight: true
        }

        Clock {
            panel: panel
            Layout.fillHeight: true
        }

        ShowDesktop {
            panel: panel
            Layout.fillHeight: true
        }
    }

    // Pop-ups of this panel
    Launcher {
        targetScreen: panel.screen
        panelWindow: panel
    }

    LazyLoader {
        active: Ui.popupScreen === panel.screen && Ui.popup === "calendar"
        CalendarPopup { targetScreen: panel.screen; panelWindow: panel }
    }

    LazyLoader {
        active: Ui.popupScreen === panel.screen && Ui.popup === "volume"
        VolumePopup { targetScreen: panel.screen; panelWindow: panel }
    }

    LazyLoader {
        active: Ui.popupScreen === panel.screen && Ui.popup === "network"
        NetworkPopup { targetScreen: panel.screen; panelWindow: panel }
    }

    LazyLoader {
        active: Ui.popupScreen === panel.screen && Ui.popup === "bluetooth"
        BluetoothPopup { targetScreen: panel.screen; panelWindow: panel }
    }

    LazyLoader {
        active: Ui.popupScreen === panel.screen && Ui.popup === "battery"
        BatteryPopup { targetScreen: panel.screen; panelWindow: panel }
    }

    LazyLoader {
        active: Ui.popupScreen === panel.screen && Ui.popup === "media"
        MediaPopup { targetScreen: panel.screen; panelWindow: panel }
    }

    LazyLoader {
        active: Ui.popupScreen === panel.screen && Ui.popup === "clipboard"
        ClipboardPopup { targetScreen: panel.screen; panelWindow: panel }
    }

    LazyLoader {
        active: Ui.popupScreen === panel.screen && Ui.popup === "notifications"
        NotificationsPopup { targetScreen: panel.screen; panelWindow: panel }
    }

    LazyLoader {
        active: Ui.popupScreen === panel.screen && Ui.popup === "tray-hidden"
        HiddenTrayPopup { targetScreen: panel.screen; panelWindow: panel }
    }

    LazyLoader {
        active: Ui.popupScreen === panel.screen && Ui.popup === "task-menu"
        TaskMenu { targetScreen: panel.screen; panelWindow: panel }
    }
}
