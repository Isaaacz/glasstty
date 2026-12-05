// NotchTrackFace.qml — "now playing" when the track changes.
// One face of the notch, split out of NotchContent.qml (which decides when
// it shows); NotchLayer handles how it comes in and goes out.
import Quickshell
import QtQuick
import QtQuick.Layouts

NotchLayer {

    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 14 }
        spacing: 10

        Rectangle {
            Layout.preferredWidth: 34; Layout.preferredHeight: 34
            Layout.alignment: Qt.AlignVCenter
            radius: 9
            color: Colors.fill3
            clip: true
            Image {
                anchors.fill: parent
                source: (Media.player && Media.player.trackArtUrl) ? Media.player.trackArtUrl : ""
                fillMode: Image.PreserveAspectCrop
                // Without sourceSize the cover art is decoded at its native
                // resolution (600-1000 px) to paint 22-34 px; 64 is plenty.
                sourceSize.width: 64
                visible: status === Image.Ready
            }
            Text {
                anchors.centerIn: parent
                visible: !(Media.player && Media.player.trackArtUrl)
                text: "󰎈"; color: Media.mediaAccent
                font.family: Appearance.font; font.pixelSize: Appearance.fsL
                Behavior on color { ColorAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: Media.player ? (Media.player.trackTitle || "") : ""
                color: Colors.label; elide: Text.ElideRight
                font.family: Appearance.font; font.pixelSize: Appearance.fsXS; font.bold: true
            }
            Text {
                Layout.fillWidth: true
                text: Media.player ? (Media.player.trackArtist || "") : ""
                color: Colors.label2; elide: Text.ElideRight
                font.family: Appearance.font; font.pixelSize: Appearance.fsXXS
            }
        }

        // Same fixed box and same continuous height as in the right pole
        // (see the why there), here over 22 px of height. It uses implicit*
        // because the parent is a RowLayout: the layout is what hands out
        // space, and what we tell it is how much we ask for, not our size.
        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: AudioSpectrum.bands * 8 - 4
            implicitHeight: 22

            Repeater {
                model: AudioSpectrum.bands
                Rectangle {
                    required property int index
                    x: index * 8
                    width: 4; radius: 2
                    color: Media.mediaAccent
                    Behavior on color { ColorAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }
                    antialiasing: true
                    height: Math.max(4, 22 * (AudioSpectrum.levels[index] || 0))
                    y: (22 - height) / 2
                }
            }
        }
    }
}
