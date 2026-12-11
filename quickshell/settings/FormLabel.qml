import QtQuick
import QtQuick.Layouts
import qs.common

// The label in front of a setting ("Pointer speed:"); empty for the rows
// that follow the first one of a group.
KText {
    Layout.preferredWidth: 190
    Layout.maximumWidth: 190
    Layout.alignment: Qt.AlignRight | Qt.AlignTop
    Layout.topMargin: 6
    horizontalAlignment: Text.AlignRight
    wrapMode: Text.WordWrap
    elide: Text.ElideNone
}
