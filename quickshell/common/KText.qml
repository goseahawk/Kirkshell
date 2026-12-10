import QtQuick

// Text in the KDE font and colours
Text {
    color: Theme.text
    font.family: Theme.fontFamily
    font.pointSize: Theme.fontSize
    elide: Text.ElideRight
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
}
