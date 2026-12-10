import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.common
import qs.services

// Media player controls, like Plasma's media player widget
PanelPopup {
    id: root

    popupName: "media"
    popupWidth: 380
    popupHeight: 420

    readonly property var player: Media.player

    // Position updates while open
    Timer {
        interval: 1000
        repeat: true
        running: root.shown && root.player !== null && root.player.isPlaying
        onTriggered: if (root.player) root.player.positionChanged()
    }

    function time(secs) {
        if (!(secs > 0)) return "0:00";
        const s = Math.floor(secs % 60);
        const m = Math.floor(secs / 60) % 60;
        const h = Math.floor(secs / 3600);
        return (h > 0 ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(s).padStart(2, "0");
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10
        visible: root.player !== null

        // Player choice when there are several
        RowLayout {
            visible: Media.players.length > 1
            Layout.fillWidth: true
            spacing: 4

            Repeater {
                model: Media.players
                IconButton {
                    required property var modelData
                    text: modelData.identity
                    iconSize: 16
                    checked: modelData === root.player
                    onClicked: Media.chosen = modelData
                }
            }
        }

        ClippingRectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 200
            implicitHeight: 200
            radius: Theme.bigRadius
            color: Theme.viewAlt

            Image {
                id: art
                anchors.fill: parent
                source: root.player ? root.player.trackArtUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize: Qt.size(400, 400)
            }

            KIcon {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                name: "media-album-cover"
                fallback: "audio-x-generic"
                implicitSize: 96
            }
        }

        ColumnLayout {
            spacing: 2
            Layout.fillWidth: true

            KText {
                text: Media.title(root.player)
                font.pointSize: Theme.fontSize + 2
                font.weight: Font.DemiBold
                horizontalAlignment: Text.AlignHCenter
                Layout.fillWidth: true
            }
            KText {
                text: Media.artist(root.player) || (root.player ? root.player.identity : "")
                color: Theme.textMuted
                horizontalAlignment: Text.AlignHCenter
                Layout.fillWidth: true
            }
        }

        RowLayout {
            visible: root.player !== null && root.player.lengthSupported && root.player.length > 0
            Layout.fillWidth: true
            spacing: 8

            KText { text: root.time(root.player ? root.player.position : 0); color: Theme.textMuted; font.pointSize: Theme.smallFontSize }
            KSlider {
                Layout.fillWidth: true
                from: 0
                to: root.player && root.player.length > 0 ? root.player.length : 1
                step: 0
                value: root.player ? root.player.position : 0
                onMoved: v => { if (root.player && root.player.canSeek) root.player.position = v; }
            }
            KText { text: root.time(root.player ? root.player.length : 0); color: Theme.textMuted; font.pointSize: Theme.smallFontSize }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 12

            IconButton {
                icon: "media-skip-backward"
                iconSize: 22
                enabled: root.player !== null && root.player.canGoPrevious
                opacity: enabled ? 1 : 0.4
                onClicked: Media.previous()
            }
            IconButton {
                icon: Media.playing ? "media-playback-pause" : "media-playback-start"
                iconSize: 32
                flat: false
                onClicked: Media.playPause()
            }
            IconButton {
                icon: "media-skip-forward"
                iconSize: 22
                enabled: root.player !== null && root.player.canGoNext
                opacity: enabled ? 1 : 0.4
                onClicked: Media.next()
            }
        }

        Item { Layout.fillHeight: true }
    }

    KText {
        anchors.centerIn: parent
        visible: root.player === null
        text: "No media playing"
        color: Theme.textMuted
    }
}
