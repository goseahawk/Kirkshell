import QtQuick
import Quickshell.Services.Notifications

// One notification in the list, with the timer that hides its pop-up
QtObject {
    id: root

    required property var notification
    property date time: new Date()
    property bool popup: true
    property bool hovered: false

    readonly property int timeout: {
        const n = notification;
        if (!n) return 5000;
        if (n.urgency === NotificationUrgency.Critical) return 0;
        if (n.expireTimeout > 0) return Math.max(2000, n.expireTimeout);
        return 5000 + Math.min(5000, (n.body || "").length * 25);
    }

    signal hide

    property Timer timer: Timer {
        interval: root.timeout
        running: root.popup && root.timeout > 0 && !root.hovered
        onTriggered: root.hide()
    }
}
