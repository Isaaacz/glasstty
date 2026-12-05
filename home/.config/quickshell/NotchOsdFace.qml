// NotchOsdFace.qml — the volume / brightness OSD.
// One face of the notch, split out of NotchContent.qml (which decides when
// it shows); NotchLayer handles how it comes in and goes out.
import Quickshell
import QtQuick
import QtQuick.Layouts

NotchLayer {
    id: osd

    readonly property bool isVol: ShellState.activity === "volume"
    // THE LEVEL IS NOT FAKED: THE ICON ALREADY SAYS IT IS MUTED.
    //
    // This was `muted ? 0 : vol`, and raising the volume does NOT unmute
    // (hyprland.lua:627 and :629 are different keys). So with the sound
    // muted you pressed up, the OSD showed 0%, you pressed again, 0%, and
    // on unmuting you got slapped at 140%. The mute icon was already right
    // here below, so this notice never lied about the mute: it lied about
    // the LEVEL, which is the only thing there is to show. It is what
    // impasto's OsdService.qml:51-58 documents.
    //
    // In the sliders (SettingsAudio.qml:123, ControlPanel.qml:50) the
    // `muted ? 0 : vol` stays, and rightly so: moving them calls
    // setVolume(), which unmutes. Here there is nothing to move.
    readonly property int value: isVol ? Audio.vol : Math.max(0, Brightness.bright)
    readonly property bool callado: isVol && Audio.muted
    // same reason: the notch widens on entering OSD mode, so the track
    // grows; animating the width would make the bar lag behind
    property real shown: osd.value
    Behavior on shown { NumberAnimation { duration: Appearance.mQuick; easing.type: Easing.OutCubic } }

    RowLayout {
        anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
        spacing: 12

        Text {
            text: osd.isVol
                ? (Audio.muted ? Icons.volMute
                    : Audio.vol > 55 ? Icons.volHigh
                    : Audio.vol > 20 ? Icons.volMed : Icons.volLow)
                : Icons.brightness
            color: Colors.label
            font.family: Appearance.font; font.pixelSize: Appearance.fsL
        }
        Rectangle {
            id: osdTrack
            Layout.fillWidth: true
            Layout.preferredHeight: 5
            radius: 3
            color: Colors.fill3
            Rectangle {
                width: osdTrack.width * Math.max(0, Math.min(1, osd.shown / 100))
                height: parent.height; radius: parent.radius
                color: osd.isVol ? Colors.accent : Colors.warn
                // Now that the bar tells the real level, you need to tell
                // "playing at 40" apart from "at 40 but muted". The icon
                // says it; this repeats it without hiding the value.
                opacity: osd.callado ? 0.35 : 1
                Behavior on opacity { NumberAnimation { duration: Appearance.mQuick } }
            }
        }
        Text {
            text: Math.round(osd.shown) + "%"
            // label4 is the level reserved for what is unavailable, and with
            // the sound muted the level is exactly that: there, but silent.
            color: osd.callado ? Colors.label4 : Colors.label
            Behavior on color { ColorAnimation { duration: Appearance.mQuick } }
            Layout.preferredWidth: 34
            horizontalAlignment: Text.AlignRight
            font.family: Appearance.font; font.pixelSize: Appearance.fsXS
        }
    }
}
