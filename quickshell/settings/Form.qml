import QtQuick
import QtQuick.Layouts

// Settings laid out like Plasma's: labels on the left, lined up on their
// right edge, and what they set on the right.
GridLayout {
    Layout.fillWidth: true
    columns: 2
    columnSpacing: 14
    rowSpacing: 10
}
