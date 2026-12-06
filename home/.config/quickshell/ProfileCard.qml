// ProfileCard.qml — the Control Centre's folded profile: a greeting, your
// picture as big as the album cover, name, user and distro, and chips with
// the uptime and kernel. Taken out of ControlPanel.qml (audit M2,
// 2026-12-05); the Centre feeds it who you are and how far the
// notifications strip has opened (fold: 0 folded … 1 open).
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

Item {
    id: bigBox
    property string fullName: ""
    property string user: ""
    property string distro: ""
    property string avatar: ""
    property bool opened: false        // the Centre is open: re-read uptime and kernel
    property real fold: 0              // 0 folded … 1 the notification list fully open
    clip: true

    // uptime, kernel and the hour (for the greeting), re-read each
    // time the Centre opens
    property string uptime: ""
    property string kernel: ""
    property int hour: new Date().getHours()
    Process {
        id: sysInfo
        running: bigBox.opened
        command: ["sh", "-c", "cut -d. -f1 /proc/uptime; uname -r | cut -d- -f1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = this.text.split("\n");
                const sec = parseInt(l[0]) || 0, h = Math.floor(sec / 3600), m = Math.floor(sec % 3600 / 60);
                bigBox.uptime = h > 0 ? h + " h " + m + " min" : m + " min";
                bigBox.kernel = (l[1] || "").trim();
                bigBox.hour = new Date().getHours();
            }
        }
    }

    // Room left at the top for the search field and the power button that
    // the Centre puts over this card, so the greeting does not sit under them.
    property int topInset: 40

    // Centred in what is left below the inset while there is room; as the
    // notifications open and the card shrinks, it is pushed up and clipped
    // from the top edge instead of drifting about the centre.
    ColumnLayout {
        id: bigProfile
        anchors.horizontalCenter: parent.horizontalCenter
        y: bigBox.topInset + Math.max(0, (bigBox.height - bigBox.topInset - bigProfile.implicitHeight) / 2)
           - 24 * bigBox.fold
        width: parent.width
        spacing: 3
        transformOrigin: Item.Top
        scale: 1 - 0.08 * bigBox.fold
        Text {
            Layout.fillWidth: true
            Layout.bottomMargin: 8
            horizontalAlignment: Text.AlignHCenter
            text: I18n.tr(bigBox.hour < 5 ? "Buenas noches" : bigBox.hour < 12 ? "Buenos días"
                : bigBox.hour < 19 ? "Buenas tardes" : "Buenas noches")
            color: Colors.accentInk
            font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXS; font.weight: Font.Medium
            font.letterSpacing: 0.4
        }
        ClippingRectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 116
            Layout.preferredHeight: 116
            Layout.bottomMargin: 10
            radius: 58
            color: Colors.fill3
            border.width: 2
            border.color: Colors.accentA(0.55)
            Image {
                id: bigAvatar
                anchors.fill: parent
                source: "file://" + bigBox.avatar
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 256
                sourceSize.height: 256
                asynchronous: true
                cache: false
            }
            Text {
                anchors.centerIn: parent
                visible: bigAvatar.status !== Image.Ready
                text: (bigBox.fullName || bigBox.user).charAt(0).toUpperCase()
                color: Colors.accent
                font.family: Appearance.fontUI; font.pixelSize: 44; font.weight: Font.DemiBold
            }
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: bigBox.fullName || bigBox.user
            color: Colors.label
            font.family: Appearance.fontUI; font.pixelSize: Appearance.fsL; font.weight: Font.DemiBold
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: "@" + bigBox.user
            color: Colors.label2
            font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXS
        }
        Text {
            Layout.fillWidth: true
            visible: bigBox.distro !== ""
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: bigBox.distro
            color: Colors.label3
            font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXS
        }
        // little facts about the machine
        Row {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 10
            spacing: 6
            Repeater {
                model: [
                    { icon: "󰔟", text: bigBox.uptime },
                    { icon: "󰌽", text: bigBox.kernel }
                ].filter(x => x.text !== "")
                Rectangle {
                    required property var modelData
                    implicitWidth: factRow.implicitWidth + 18
                    implicitHeight: 24
                    radius: 12
                    color: Colors.fill3
                    border.width: 1
                    border.color: Colors.hairline
                    Row {
                        id: factRow
                        anchors.centerIn: parent
                        spacing: 5
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.icon
                            color: Colors.accentInk
                            font.family: Appearance.font; font.pixelSize: 12
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.text
                            color: Colors.label2
                            font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXXS
                            font.features: ({ "tnum": 1 })
                        }
                    }
                }
            }
        }
    }
}
