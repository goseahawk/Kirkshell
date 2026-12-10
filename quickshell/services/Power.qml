pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

// Battery and power profile (UPower and power-profiles-daemon)
Singleton {
    id: root

    readonly property var battery: {
        const d = UPower.displayDevice;
        if (d && d.ready && d.isPresent && d.isLaptopBattery) return d;
        return UPower.devices.values.find(x => x.isLaptopBattery && x.isPresent) || null;
    }
    readonly property bool hasBattery: battery !== null
    readonly property real percent: hasBattery ? Math.round(battery.percentage * 100) : 0
    readonly property bool charging: hasBattery && (battery.state === UPowerDeviceState.Charging || battery.state === UPowerDeviceState.PendingCharge)
    readonly property bool full: hasBattery && battery.state === UPowerDeviceState.FullyCharged
    readonly property bool pluggedIn: !UPower.onBattery

    readonly property string icon: {
        if (!hasBattery) return "battery-missing";
        const level = Math.min(100, Math.round(percent / 10) * 10);
        const name = "battery-" + String(level).padStart(3, "0");
        return charging || (full && pluggedIn) ? name + "-charging" : name;
    }

    readonly property string status: {
        if (!hasBattery) return "";
        if (full) return "Fully charged";
        if (charging) {
            const t = battery.timeToFull;
            return "Charging" + (t > 0 ? ", " + duration(t) + " until full" : "");
        }
        if (pluggedIn) return "Plugged in, not charging";
        const t = battery.timeToEmpty;
        return t > 0 ? duration(t) + " remaining" : "Discharging";
    }

    function duration(secs) {
        const h = Math.floor(secs / 3600);
        const m = Math.round((secs % 3600) / 60);
        if (h <= 0) return m + " min";
        return h + ":" + String(m).padStart(2, "0");
    }

    // Power profiles, when power-profiles-daemon is running
    property bool hasProfiles: false
    readonly property int profile: PowerProfiles.profile
    readonly property bool hasPerformance: PowerProfiles.hasPerformanceProfile

    function setProfile(p) {
        PowerProfiles.profile = p;
    }

    Process {
        running: true
        command: ["sh", "-c", "busctl --system list --no-pager --no-legend 2>/dev/null | grep -qE '^(net.hadess.PowerProfiles|org.freedesktop.UPower.PowerProfiles) '"]
        onExited: code => root.hasProfiles = code === 0
    }
}
