import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.common
import qs.services

// Audio volume: speakers, microphone and apps, like Plasma's volume widget
PanelPopup {
    id: root

    popupName: "volume"
    popupWidth: 400
    popupHeight: Math.min(560, col.implicitHeight + 24)

    Flickable {
        anchors.fill: parent
        anchors.margins: 12
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: col
            width: parent.width
            spacing: 6

            PopupHeader {
                title: "Audio Volume"
                IconButton {
                    icon: "configure"
                    iconSize: 16
                    tooltip: "Configure Audio Devices…"
                    onClicked: { Ui.close(); Quickshell.execDetached(["systemsettings", "kcm_pulseaudio"]); }
                }
            }

            SectionTitle { text: "Playback Devices" }

            Repeater {
                model: Audio.sinks
                DeviceRow {
                    required property var modelData
                    node: modelData
                    isDefault: modelData === Audio.sink
                    onMakeDefault: Pipewire.preferredDefaultAudioSink = modelData
                }
            }

            SectionTitle { text: "Recording Devices"; visible: Audio.sources.length > 0 }

            Repeater {
                model: Audio.sources
                DeviceRow {
                    required property var modelData
                    node: modelData
                    mic: true
                    isDefault: modelData === Audio.source
                    onMakeDefault: Pipewire.preferredDefaultAudioSource = modelData
                }
            }

            SectionTitle { text: "Applications"; visible: Audio.streams.length > 0 }

            Repeater {
                model: Audio.streams
                DeviceRow {
                    required property var modelData
                    node: modelData
                    stream: true
                }
            }

            KText {
                visible: !Audio.ready
                text: "No audio devices found"
                color: Theme.textMuted
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 20
            }
        }
    }

    component SectionTitle: KText {
        color: Theme.textMuted
        font.weight: Font.DemiBold
        Layout.topMargin: 6
        Layout.leftMargin: 4
    }

    // A device or app with its volume slider
    component DeviceRow: ColumnLayout {
        id: row

        property var node: null
        property bool mic: false
        property bool stream: false
        property bool isDefault: false
        readonly property var audio: node ? node.audio : null
        readonly property real volume: audio ? audio.volume : 0
        readonly property bool muted: audio ? audio.muted : false

        signal makeDefault

        Layout.fillWidth: true
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            // Choose the default device, like the radio buttons in Plasma
            Rectangle {
                visible: !row.stream
                implicitWidth: 16
                implicitHeight: 16
                radius: 8
                color: "transparent"
                border.width: 2
                border.color: row.isDefault ? Theme.accent : Theme.alpha(Theme.text, 0.4)

                Rectangle {
                    anchors.centerIn: parent
                    width: 8
                    height: 8
                    radius: 4
                    color: Theme.accent
                    visible: row.isDefault
                }

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    onClicked: row.makeDefault()
                }
            }

            KIcon {
                visible: row.stream
                name: row.stream ? Audio.streamIcon(row.node) : ""
                fallback: "audio-volume-high"
                implicitSize: 16
            }

            KText {
                text: row.stream ? Audio.streamName(row.node) : Audio.nameOf(row.node)
                Layout.fillWidth: true
                font.weight: row.isDefault ? Font.DemiBold : Font.Normal
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            IconButton {
                icon: row.mic ? Audio.micIcon(row.volume, row.muted) : Audio.volumeIcon(row.volume, row.muted)
                iconSize: 18
                tooltip: row.muted ? "Unmute" : "Mute"
                onClicked: if (row.audio) row.audio.muted = !row.audio.muted
            }

            KSlider {
                Layout.fillWidth: true
                value: row.volume
                muted: row.muted
                to: 1.0
                step: 0.01
                onMoved: v => {
                    if (!row.audio) return;
                    row.audio.muted = false;
                    row.audio.volume = v;
                }
            }

            KText {
                text: Math.round(row.volume * 100) + "%"
                horizontalAlignment: Text.AlignRight
                Layout.preferredWidth: 40
                color: row.muted ? Theme.textMuted : Theme.text
            }
        }
    }
}
