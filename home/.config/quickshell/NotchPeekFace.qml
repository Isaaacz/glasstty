// NotchPeekFace.qml — the hover face: the idle clock in more detail, with the battery.
// One face of the notch, split out of NotchContent.qml (which decides when
// it shows); NotchLayer handles how it comes in and goes out.
import Quickshell
import QtQuick
import QtQuick.Layouts

NotchLayer {

    // Centred just as at rest: on hover the group grows and re-centres,
    // instead of jumping from one anchor to another.
    Row {
        anchors {
            horizontalCenter: parent.horizontalCenter
            horizontalCenterOffset: -26
            verticalCenter: parent.verticalCenter
        }
        spacing: 13

        // THE PEEK CLOCK FOLLOWS THE SETTING, NOT THE OTHER WAY ROUND.
        //
        // It was pinned at 21 while the idle one uses Config.clockSize,
        // which is 17 by default. So the peek was 4 px bigger, and that is
        // fine -- what was wrong is that it was a fixed number: if you
        // raise the clock size in Settings above 21, on hover it SHRINKS,
        // which is exactly the opposite of what a peek does.
        // Now the +4 step holds whatever the size is.
        readonly property int pxPeek: Config.clockSize + 4

        Text {
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: Appearance.clockNudge(parent.pxPeek)
            text: Qt.formatDateTime(ShellState.now, "HH:mm")
            color: Colors.label
            font.family: Appearance.fontClock
            font.pixelSize: Appearance.clockPixelSize(parent.pxPeek)
            font.weight: Font.DemiBold
            font.features: ({ "tnum": 1 })
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0
            Text {
                height: 14
                verticalAlignment: Text.AlignVCenter
                text: Media.capitalize(ShellState.now.toLocaleDateString(ShellState.loc, "dddd"))
                color: Colors.label
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsXS
                font.weight: Font.Medium
            }
            Text {
                height: 14
                verticalAlignment: Text.AlignVCenter
                text: ShellState.now.toLocaleDateString(ShellState.loc, I18n.tr("d 'de' MMMM 'de' yyyy"))
                color: Colors.label2
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsXS
            }
        }
    }

    Row {
        anchors { right: parent.right; rightMargin: 15; verticalCenter: parent.verticalCenter }
        spacing: 6
        visible: SystemStats.batt >= 0
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: SystemStats.battIcon
            color: SystemStats.ac ? Colors.ok
                : SystemStats.batt < 15 ? Colors.crit
                : SystemStats.batt < 30 ? Colors.warn : Colors.label
            font.family: Appearance.font; font.pixelSize: Appearance.fsL
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: SystemStats.batt + "%"
            color: SystemStats.ac ? Colors.ok
                : SystemStats.batt < 15 ? Colors.crit
                : SystemStats.batt < 30 ? Colors.warn : Colors.label
            font.family: Appearance.fontUI
            font.pixelSize: Appearance.fsS
            font.weight: Font.Medium
            font.features: ({ "tnum": 1 })
        }
    }
}
