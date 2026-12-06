// MixerPage.qml — the Control Centre's sound mixer (page 6). Opened from the
// volume knob on the right rail: the first click makes the knob the active
// one, as before, and a second click opens this page (right-click mutes).
//
// Left: the general volume and the output it goes to; clicking an output
// makes it the default. Right: every app playing sound right now, each with
// its own volume. The icon at the start of a slider mutes that one.
import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: page
    spacing: 14

    // ── outputs ──
    ColumnLayout {
        Layout.preferredWidth: 250
        Layout.maximumWidth: 250
        Layout.fillHeight: true
        spacing: 10

        Text {
            text: I18n.tr("Salida")
            color: Colors.label3
            font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXS
            font.weight: Font.Medium
        }
        NotchSlider {
            Layout.fillWidth: true
            icon: Audio.muted ? Icons.volMute : Icons.volHigh
            value: Audio.muted ? 0 : Audio.vol
            onMoved: function (v) { Audio.setVolume(v); }
            onIconClicked: Audio.toggleMute()
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentHeight: outs.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ColumnLayout {
                id: outs
                width: parent.width
                spacing: 4
                Repeater {
                    model: Audio.sinks
                    Rectangle {
                        id: out
                        required property var modelData
                        readonly property bool isNow: out.modelData === Audio.sink
                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: 10
                        color: out.isNow ? Colors.accentA(0.20)
                             : outMa.containsMouse ? Colors.fill2 : "transparent"
                        Behavior on color { ColorAnimation { duration: Appearance.mQuick } }
                        RowLayout {
                            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                            spacing: 9
                            Text {
                                text: /bluez/.test(out.modelData.name) ? "󰋋"
                                    : /hdmi/i.test(out.modelData.name) ? "󰡁" : "󰓃"
                                color: out.isNow ? Colors.accentInk : Colors.label3
                                font.family: Appearance.font; font.pixelSize: Appearance.fsM
                            }
                            Text {
                                Layout.fillWidth: true
                                text: Audio.nodeLabel(out.modelData)
                                elide: Text.ElideRight
                                color: out.isNow ? Colors.label : Colors.label2
                                font.family: Appearance.fontUI; font.pixelSize: Appearance.fsS
                            }
                        }
                        MouseArea {
                            id: outMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Audio.setDefaultSink(out.modelData)
                        }
                    }
                }
            }
        }
    }

    Rectangle { Layout.fillHeight: true; width: 1; color: Colors.hairline }

    // ── apps ──
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 10

        Text {
            text: I18n.tr("Aplicaciones")
            color: Colors.label3
            font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXS
            font.weight: Font.Medium
        }

        ListView {
            id: apps
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            boundsBehavior: Flickable.StopAtBounds
            model: Audio.streams

            delegate: Rectangle {
                id: app
                required property var modelData
                readonly property var props: app.modelData.properties || {}
                readonly property bool ok: app.modelData.audio !== null
                readonly property string iconPath: {
                    const names = [app.props["application.icon-name"],
                                   String(app.props["application.process.binary"] || "").toLowerCase(),
                                   String(app.props["application.name"] || "").toLowerCase()];
                    for (const n of names) {
                        if (!n) continue;
                        const p = Quickshell.iconPath(n, true);
                        if (p) return p;
                    }
                    return "";
                }
                width: apps.width
                implicitHeight: 58
                radius: 12
                color: Colors.fill3

                Item {
                    id: appIcon
                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    width: 28; height: 28
                    Image {
                        anchors.fill: parent
                        visible: app.iconPath !== ""
                        source: app.iconPath
                        sourceSize: Qt.size(56, 56)
                        smooth: true
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: app.iconPath === ""
                        text: "󰝚"
                        color: Colors.label3
                        font.family: Appearance.font; font.pixelSize: 20
                    }
                }
                ColumnLayout {
                    anchors { left: appIcon.right; leftMargin: 12; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    spacing: 2
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text {
                            text: Audio.nodeLabel(app.modelData)
                            color: Colors.label
                            font.family: Appearance.fontUI; font.pixelSize: Appearance.fsS
                            font.weight: Font.Medium
                        }
                        // what it is playing (a song, a tab, a call), when it says
                        Text {
                            Layout.fillWidth: true
                            text: app.props["media.name"] && app.props["media.name"] !== Audio.nodeLabel(app.modelData)
                                ? app.props["media.name"] : ""
                            elide: Text.ElideRight
                            color: Colors.label3
                            font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXS
                        }
                    }
                    NotchSlider {
                        Layout.fillWidth: true
                        icon: app.ok && app.modelData.audio.muted ? Icons.volMute : Icons.volHigh
                        value: app.ok && !app.modelData.audio.muted ? Math.round(app.modelData.audio.volume * 100) : 0
                        onMoved: function (v) {
                            if (!app.ok) return;
                            app.modelData.audio.muted = false;
                            app.modelData.audio.volume = Math.max(0, Math.min(1, v / 100));
                        }
                        onIconClicked: if (app.ok) app.modelData.audio.muted = !app.modelData.audio.muted
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: apps.count === 0
                text: I18n.tr("Ningún programa está reproduciendo sonido")
                color: Colors.label3
                font.family: Appearance.fontUI; font.pixelSize: Appearance.fsS
            }
        }
    }
}
