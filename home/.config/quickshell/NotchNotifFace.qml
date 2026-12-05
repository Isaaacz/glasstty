// NotchNotifFace.qml — the pop-up notification notice.
// One face of the notch, split out of NotchContent.qml (which decides when
// it shows); NotchLayer handles how it comes in and goes out.
import Quickshell
import QtQuick
import QtQuick.Layouts

NotchLayer {
    id: notifLayer

    readonly property var n: NotificationCenter.lastNotif
    // drip-style cards from ~/.local/bin/notch: a coloured mark per kind
    // and the actions as buttons (see NotificationCenter.notifKind).
    readonly property string kind: NotificationCenter.notifKind(n)
    readonly property var buttons: kind !== "" ? NotificationCenter.notifButtons(n) : []
    readonly property color kindColor: kind === "ok" ? "#4ade80" : kind === "warn" ? "#fbbf24"
        : kind === "fail" ? "#f87171" : Colors.accent

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        // If the notice carries actions, clicking it DOES THAT instead of
        // opening the Control Centre: it is what anyone expects from a
        // notice with something to do behind it. The screenshot sends an
        // "Editar" (Edit) action that opens the picture in satty
        // (~/.config/glasstty/scripts/notify-shot.sh); the other notices, which
        // carry none, still open the Control Centre as before.
        onClicked: {
            const n = notifLayer.n;
            const acts = n ? n.actions : null;
            // A card's click is its "default" action; its other actions
            // are the buttons, so a click on the card never answers them.
            if (notifLayer.kind !== "") {
                const d = acts ? acts.find(a => a.identifier === "default") : null;
                if (d) { ShellState.activity = ""; d.invoke(); }
                else if (notifLayer.buttons.length === 0) { ShellState.activity = ""; ShellState.togglePanel("control"); }
                return;
            }
            ShellState.activity = "";
            if (acts && acts.length > 0) acts[0].invoke();
            else ShellState.togglePanel("control");
        }
    }

    RowLayout {
        anchors { fill: parent; leftMargin: 13; rightMargin: 15 }
        spacing: 11

        Rectangle {
            visible: notifLayer.kind !== ""
            Layout.preferredWidth: 34; Layout.preferredHeight: 34
            Layout.alignment: Qt.AlignVCenter
            radius: 17
            color: Qt.rgba(notifLayer.kindColor.r, notifLayer.kindColor.g, notifLayer.kindColor.b, 0.18)
            border.width: 1
            border.color: Qt.rgba(notifLayer.kindColor.r, notifLayer.kindColor.g, notifLayer.kindColor.b, 0.45)
            Text {
                anchors.centerIn: parent
                text: notifLayer.kind === "ok" ? "󰄬" : notifLayer.kind === "warn" ? "󰀦"
                    : notifLayer.kind === "fail" ? "󰅖" : "󰋽"
                color: notifLayer.kindColor
                font.family: Appearance.font; font.pixelSize: 18
            }
        }
        Image {
            visible: notifLayer.kind === ""
            Layout.preferredWidth: 34; Layout.preferredHeight: 34
            Layout.alignment: Qt.AlignVCenter
            source: {
                const n = notifLayer.n;
                if (!n) return "";
                return (n.image && n.image.length > 0) ? n.image
                    : Quickshell.iconPath(n.appIcon, "dialog-information");
            }
            sourceSize.width: 34; sourceSize.height: 34
            fillMode: Image.PreserveAspectFit
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: notifLayer.n ? NotificationCenter.tn(notifLayer.n.summary) : ""
                color: Colors.label; elide: Text.ElideRight
                font.family: Appearance.fontUI; font.pixelSize: Appearance.fsS; font.weight: Font.DemiBold
            }
            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: notifLayer.n ? NotificationCenter.tn(notifLayer.n.body) : ""
                color: Colors.label2; elide: Text.ElideRight
                textFormat: Text.StyledText
                font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXXS
            }
        }

        Text {
            visible: notifLayer.kind === ""
            Layout.alignment: Qt.AlignVCenter
            text: notifLayer.n ? (notifLayer.n.appName || "") : ""
            color: Colors.accentInk
            font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXXS; font.weight: Font.Medium
        }
        // The card's buttons; the first is the main one (filled).
        Row {
            visible: notifLayer.buttons.length > 0
            Layout.alignment: Qt.AlignVCenter
            spacing: 6
            Repeater {
                model: notifLayer.buttons.slice(0, 3)
                Rectangle {
                    id: btn
                    required property var modelData
                    required property int index
                    readonly property bool main: index === 0
                    width: btnText.implicitWidth + 22; height: 26; radius: 13
                    color: main ? notifLayer.kindColor
                        : (btnMa.containsMouse ? Colors.fill2 : Colors.fill3)
                    border.width: main ? 0 : 1
                    border.color: Colors.hairline
                    Text {
                        id: btnText
                        anchors.centerIn: parent
                        text: btn.modelData.text
                        color: btn.main ? "#101010" : Colors.label
                        font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXXS; font.weight: Font.DemiBold
                    }
                    MouseArea {
                        id: btnMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { ShellState.activity = ""; btn.modelData.invoke(); }
                    }
                }
            }
        }
    }
}
