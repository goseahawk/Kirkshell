import QtQuick
import Quickshell
import qs.common

// Digital clock with the date below it; click for the calendar
Item {
    id: root

    required property var panel
    readonly property bool open: Ui.popup === "calendar" && Ui.popupScreen === panel.screen
    readonly property bool twoLines: Settings.showDate && panel.thickness >= 36

    implicitWidth: Math.max(time.implicitWidth, date.visible ? date.implicitWidth : 0) + 16
    implicitHeight: panel.thickness

    SystemClock {
        id: clock
        precision: Settings.showSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    readonly property string timeFormat: {
        let f;
        if (Settings.clockFormat === "24h") f = "HH:mm";
        else if (Settings.clockFormat === "12h") f = "h:mm AP";
        else f = Qt.locale().timeFormat(Locale.ShortFormat);
        if (Settings.showSeconds && f.indexOf(":ss") < 0) f = f.replace(/mm/, "mm:ss");
        return f;
    }

    HoverRect {
        anchors.fill: parent
        anchors.topMargin: 3
        anchors.bottomMargin: 3
        hovered: mouse.containsMouse
        pressed: mouse.pressed
        checked: root.open
    }

    Column {
        anchors.centerIn: parent
        spacing: -2

        KText {
            id: time
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.date, root.timeFormat)
            font.pointSize: root.twoLines ? Theme.fontSize : Theme.fontSize + 1
            font.features: { "tnum": 1 }
        }

        KText {
            id: date
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.twoLines
            text: Qt.formatDate(clock.date, Qt.locale().dateFormat(Locale.ShortFormat))
            font.pointSize: Theme.smallFontSize
            color: Theme.text
            opacity: 0.85
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.panel.togglePopup("calendar", root)
    }

    Tooltip {
        target: root
        show: mouse.containsMouse && !root.open
        text: Qt.formatDate(clock.date, "dddd")
        subtext: Qt.formatDate(clock.date, Qt.locale().dateFormat(Locale.LongFormat))
    }
}
