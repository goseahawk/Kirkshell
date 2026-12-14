import QtQuick
import QtQuick.Layouts
import qs.common

// A part of a settings page: a heading, a line of explanation, then its
// settings
ColumnLayout {
    id: section

    property string title: ""
    property string note: ""
    default property alias body: sectionBody.data

    Layout.fillWidth: true
    spacing: 6

    KText {
        text: section.title
        font.weight: Font.DemiBold
    }
    Note {
        visible: section.note !== ""
        text: section.note
    }
    ColumnLayout {
        id: sectionBody
        Layout.fillWidth: true
        Layout.topMargin: 4
        spacing: 8
    }
}
