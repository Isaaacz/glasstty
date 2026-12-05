// NotchIdleFace.qml — the resting face: clock, and with music the cover art and the peaks.
// One face of the notch, split out of NotchContent.qml (which decides when
// it shows); NotchLayer handles how it comes in and goes out.
import Quickshell
import QtQuick
import QtQuick.Layouts

NotchLayer {

    // ---- time (+ date if enabled) ----
    // Centred: at rest there is only one piece of data, so anchoring it to
    // a side would leave the notch lopsided. With music it moves left to
    // make room for the cover art and the peaks.
    Row {
        anchors {
            horizontalCenter: parent.horizontalCenter
            horizontalCenterOffset: ShellState.mediaLive ? -52 : 0
            verticalCenter: parent.verticalCenter
        }
        Behavior on anchors.horizontalCenterOffset {
            NumberAnimation { duration: Appearance.mInScale; easing.type: Easing.OutBack; easing.overshoot: Appearance.mInOvershoot }
        }
        spacing: 11

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: Appearance.clockNudge(Config.clockSize)
                text: Qt.formatDateTime(ShellState.now, "HH:mm")
                color: Colors.label
                font.family: Appearance.fontClock
                font.pixelSize: Appearance.clockPixelSize(Config.clockSize)
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })   // fixed-width digits: no jitter when the minute changes

                // The notch dot (ShellState.notchDot): hangs off the clock's
                // right edge without taking room, so the time stays centred.
                Rectangle {
                    id: notchDot
                    readonly property bool on: ShellState.notchDot !== ""
                    x: parent.width + 6
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: -Appearance.clockNudge(Config.clockSize)
                    width: 7; height: 7; radius: 3.5
                    color: notchDot.on ? ShellState.notchDot : "transparent"
                    visible: notchDot.on
                    SequentialAnimation on opacity {
                        running: notchDot.on
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.2; duration: 750; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1; duration: 750; easing.type: Easing.InOutSine }
                    }
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -7
                        enabled: ShellState.notchDotCmd !== ""
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Quickshell.execDetached(["sh", "-c", ShellState.notchDotCmd])
                    }
                }
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            // fade instead of popping in/out abruptly when music starts
            opacity: (Config.showDate && !ShellState.mediaLive) ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }
            spacing: 0
            Text {
                height: 12
                verticalAlignment: Text.AlignVCenter
                text: Media.capitalize(ShellState.now.toLocaleDateString(ShellState.loc, "dddd"))
                color: Colors.label
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsXXS
                font.weight: Font.Medium
            }
            Text {
                height: 12
                verticalAlignment: Text.AlignVCenter
                text: ShellState.now.toLocaleDateString(ShellState.loc, I18n.tr("d 'de' MMMM"))
                color: Colors.label2
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsXXS
            }
        }
    }

    // ---- right pole at rest: battery ----
    Row {
        anchors { right: parent.right; rightMargin: 15; verticalCenter: parent.verticalCenter }
        spacing: 6
        opacity: (Config.showBattery && !ShellState.mediaLive && SystemStats.batt >= 0) ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: SystemStats.battIcon
            color: SystemStats.ac ? Colors.ok
                : SystemStats.batt < 15 ? Colors.crit
                : SystemStats.batt < 30 ? Colors.warn : Colors.label
            font.family: Appearance.font; font.pixelSize: Appearance.fsM
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: SystemStats.batt + "%"
            color: SystemStats.ac ? Colors.ok
                : SystemStats.batt < 15 ? Colors.crit
                : SystemStats.batt < 30 ? Colors.warn : Colors.label
            font.family: Appearance.fontUI
            font.pixelSize: Appearance.fsXS
            font.weight: Font.Medium
            font.features: ({ "tnum": 1 })   // the % must not change width as the charge drops
        }
    }

    // ---- right pole with music: cover art + peaks ----
    Row {
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 9
        opacity: ShellState.mediaLive ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 22; height: 22; radius: 7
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
                text: Icons.play; color: Media.mediaAccent
                font.family: Appearance.font; font.pixelSize: Appearance.fsXS
                Behavior on color { ColorAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }
            }
        }

        // THE BARS' BOX IS FIXED, not a Row that sizes itself.
        //
        // With a Row, the Row's height is that of its tallest child, and
        // each bar was centred on that Row. In other words: every time the
        // tallest bar changed, the box changed, and with it the vertical
        // position of ALL EIGHT at once. A kick drum hit moved the whole
        // strip, not just its bar — the collective tremor you could see on
        // top of each bar's own movement.
        //
        // Here the box is 18 px no matter what, and each bar lives in its
        // slot: 4 wide + 4 gap = 8 px pitch. One bar cannot move its
        // neighbours.
        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: AudioSpectrum.bands * 8 - 4
            height: 18

            Repeater {
                // One bar per cava band: bass on the left, treble on the
                // right. No Behavior, and it has been tested that this is
                // right: the motion is already carried by ShellState's
                // per-frame follower; an animation here restarts with
                // every sample, never finishes, and only adds judder.
                model: AudioSpectrum.bands
                Rectangle {
                    required property int index
                    x: index * 8
                    width: 4; radius: 2
                    color: Media.mediaAccent
                    Behavior on color { ColorAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }

                    // CONTINUOUS HEIGHT, WITH DECIMALS. There was once a
                    // rounding to whole pixels here with 0.7 px hysteresis,
                    // and it was exactly what kept this from being smooth:
                    // over a travel of only 14 px (4→18) that leaves fifteen
                    // possible heights, so the bar stayed STILL and then
                    // JUMPED 7% of its travel all at once. On top of that,
                    // being centred, each jump flipped the parity of the
                    // height and with it the subpixel split of the rounded
                    // caps: the bar alternated between sharp and blurry on
                    // every step. That is literally the flicker.
                    //
                    // (It is measured and noted in scripts/cava.conf:
                    // quantising left the visualiser MORE static, 2.6 px/s
                    // against 4.4. The rounding crept in after that test.)
                    //
                    // A Rectangle with radius is drawn antialiased, so it
                    // can paint half a pixel: the edge is split across two
                    // rows. That is NOT flicker, it is exactly the
                    // mechanism by which a screen shows motion finer than
                    // its own grid. What flickered was the step, not the
                    // decimal.
                    antialiasing: true
                    // The floor is the width: at rest each bar is a round
                    // dot, not a squashed pill.
                    height: Math.max(4, 18 * (AudioSpectrum.levels[index] || 0))
                    // It grows both ways from the centre of the box, which
                    // is a constant: the reference never moves.
                    y: (18 - height) / 2
                }
            }
        }
    }
}
