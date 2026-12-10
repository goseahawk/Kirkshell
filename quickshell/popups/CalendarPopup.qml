import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common

// The digital clock's pop-up: today's date and a month calendar
PanelPopup {
    id: root

    popupName: "calendar"
    popupWidth: 360
    popupHeight: 400

    property date shown_: new Date()
    readonly property int year: shown_.getFullYear()
    readonly property int month: shown_.getMonth()

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    onOpened: shown_ = new Date()

    function shiftMonth(n) {
        shown_ = new Date(year, month + n, 1);
    }

    // The 42 days shown, starting on the locale's first day of the week
    readonly property var days: {
        const first = new Date(year, month, 1);
        const start = Qt.locale().firstDayOfWeek % 7;
        const offset = (first.getDay() - start + 7) % 7;
        const list = [];
        for (let i = 0; i < 42; i++) list.push(new Date(year, month, 1 - offset + i));
        return list;
    }

    function sameDay(a, b) {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        ColumnLayout {
            spacing: 0
            Layout.fillWidth: true

            KText {
                text: Qt.formatDate(clock.date, "dddd")
                font.pointSize: Theme.fontSize + 6
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }
            KText {
                text: Qt.formatDate(clock.date, Qt.locale().dateFormat(Locale.LongFormat))
                color: Theme.textMuted
                Layout.fillWidth: true
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            KText {
                text: Qt.locale().standaloneMonthName(root.month) + " " + root.year
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }
            IconButton { icon: "go-previous"; iconSize: 16; tooltip: "Previous month"; onClicked: root.shiftMonth(-1) }
            IconButton { icon: "go-jump-today"; fallbackIcon: "view-calendar"; iconSize: 16; tooltip: "Today"; onClicked: root.shown_ = new Date() }
            IconButton { icon: "go-next"; iconSize: 16; tooltip: "Next month"; onClicked: root.shiftMonth(1) }
        }

        GridLayout {
            columns: 7
            rowSpacing: 2
            columnSpacing: 2
            Layout.fillWidth: true
            Layout.fillHeight: true

            Repeater {
                model: 7
                KText {
                    required property int index
                    text: Qt.locale().dayName((Qt.locale().firstDayOfWeek + index) % 7, Locale.ShortFormat)
                    color: Theme.textMuted
                    font.pointSize: Theme.smallFontSize
                    horizontalAlignment: Text.AlignHCenter
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                }
            }

            Repeater {
                model: root.days

                Item {
                    id: day
                    required property var modelData
                    readonly property bool today: root.sameDay(modelData, clock.date)
                    readonly property bool inMonth: modelData.getMonth() === root.month

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 1

                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height) - 2
                        height: width
                        radius: width / 2
                        color: day.today ? Theme.accent : dayMouse.containsMouse ? Theme.hover : "transparent"
                    }

                    KText {
                        anchors.centerIn: parent
                        text: day.modelData.getDate()
                        color: day.today ? Theme.accentText : Theme.text
                        opacity: day.inMonth ? 1 : 0.4
                        font.weight: day.today ? Font.Bold : Font.Normal
                    }

                    MouseArea {
                        id: dayMouse
                        anchors.fill: parent
                        hoverEnabled: true
                    }
                }
            }
        }
    }

    // Scroll to change month
    WheelHandler {
        onWheel: event => root.shiftMonth(event.angleDelta.y > 0 ? -1 : 1)
    }
}
