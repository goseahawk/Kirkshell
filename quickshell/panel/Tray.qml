import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.SystemTray
import qs.common
import qs.services

// The system tray: app icons, then Kirkshell's own status icons, then the
// arrow that shows hidden icons, like Plasma's system tray.
Row {
    id: root

    required property var panel

    function trayId(item) {
        return item.id || item.title || "";
    }

    function isHidden(item) {
        const id = trayId(item);
        if (Settings.shownTrayItems.includes(id)) return false;
        if (Settings.hiddenTrayItems.includes(id)) return true;
        return item.status === Status.Passive;
    }

    readonly property var items: SystemTray.items.values
    readonly property var shownItems: items.filter(i => !isHidden(i))
    readonly property var hiddenItems: items.filter(i => isHidden(i))
    readonly property var adapter: Bluetooth.defaultAdapter

    height: panel.thickness
    spacing: 0

    // Apps' tray icons
    Repeater {
        model: ScriptModel {
            values: root.shownItems
        }

        TrayItem {
            required property var modelData
            item: modelData
            panel: root.panel
        }
    }

    TrayButton {
        panel: root.panel
        visible: Media.active
        icon: Media.playing ? "media-playback-playing" : "media-playback-paused"
        fallbackIcon: "media-playback-start"
        popupName: "media"
        tooltip: Media.title(Media.player)
        subtext: Media.artist(Media.player)
        onClicked: m => { if (m.button === Qt.MiddleButton) Media.playPause(); }
    }

    // The keyboard layout, with more than one: click for the next one
    TrayButton {
        panel: root.panel
        visible: Keyboard.activeLayouts.length > 1
        label: Keyboard.activeLabel
        tooltip: "Keyboard Layout"
        subtext: Keyboard.activeName
        onClicked: m => {
            if (m.button === Qt.LeftButton) Keyboard.next();
            else if (m.button === Qt.RightButton) Ui.openSettings("keyboard");
        }
        onWheel: d => {
            if (d > 0) Keyboard.previous();
            else Keyboard.next();
        }
    }

    TrayButton {
        panel: root.panel
        icon: "klipper-symbolic"
        fallbackIcon: "edit-paste"
        popupName: "clipboard"
        tooltip: "Clipboard"
        subtext: "Clipboard history"
    }

    TrayButton {
        panel: root.panel
        visible: root.adapter !== null
        readonly property var connectedDevices: Bluetooth.devices.values.filter(d => d.connected)
        icon: root.adapter && root.adapter.enabled
              ? (connectedDevices.length > 0 ? "network-bluetooth-activated" : "network-bluetooth")
              : "network-bluetooth"
        dimmed: !root.adapter || !root.adapter.enabled
        popupName: "bluetooth"
        tooltip: "Bluetooth"
        subtext: {
            if (!root.adapter || !root.adapter.enabled) return "Bluetooth is off";
            if (connectedDevices.length === 0) return "No devices connected";
            return "Connected to " + connectedDevices.map(d => d.name || d.deviceName).join(", ");
        }
        onClicked: m => {
            if (m.button === Qt.MiddleButton && root.adapter) root.adapter.enabled = !root.adapter.enabled;
        }
    }

    TrayButton {
        panel: root.panel
        icon: Net.icon
        fallbackIcon: "network-wired"
        popupName: "network"
        tooltip: "Networks"
        subtext: Net.status
    }

    TrayButton {
        panel: root.panel
        visible: Audio.ready
        icon: Audio.volumeIcon(Audio.volume, Audio.muted)
        popupName: "volume"
        tooltip: "Audio Volume"
        subtext: Audio.muted ? "Muted" : "Volume at " + Math.round(Audio.volume * 100) + "%"
        onClicked: m => {
            if (m.button === Qt.MiddleButton) {
                Audio.toggleMute();
                Osd.showVolume();
            }
        }
        onWheel: d => {
            Audio.setVolume(Audio.volume + (d > 0 ? 0.05 : -0.05));
            Osd.showVolume();
        }
    }

    TrayButton {
        panel: root.panel
        visible: Power.hasBattery || Brightness.available
        icon: Power.hasBattery ? Power.icon : "video-display-brightness"
        fallbackIcon: "battery-good"
        popupName: "battery"
        tooltip: Power.hasBattery ? "Battery at " + Power.percent + "%" : "Brightness"
        subtext: Power.hasBattery ? Power.status : "Screen brightness " + Math.round(Brightness.value * 100) + "%"
        onWheel: d => {
            if (!Brightness.available) return;
            Brightness.set(Brightness.value + (d > 0 ? 0.05 : -0.05));
            Osd.show("brightness", Brightness.value);
        }
    }

    TrayButton {
        panel: root.panel
        icon: Notifs.dnd ? "notifications-disabled" : "notifications"
        popupName: "notifications"
        badge: Notifs.dnd ? 0 : Notifs.unread
        tooltip: "Notifications"
        subtext: Notifs.dnd ? "Do not disturb" : Notifs.count === 0 ? "No unread notifications"
                 : Notifs.count === 1 ? "1 notification" : Notifs.count + " notifications"
        onClicked: m => { if (m.button === Qt.MiddleButton) Notifs.setDnd(!Notifs.dnd); }
    }

    // Hidden icons
    TrayButton {
        panel: root.panel
        visible: root.hiddenItems.length > 0
        icon: "arrow-up"
        fallbackIcon: "go-up"
        popupName: "tray-hidden"
        tooltip: "Show hidden icons"
    }
}
