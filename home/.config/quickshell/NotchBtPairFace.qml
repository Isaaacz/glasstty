// NotchBtPairFace.qml — pairing a Bluetooth device: the code, and yes/no when asked.
// One face of the notch, split out of NotchContent.qml (which decides when
// it shows); NotchLayer handles how it comes in and goes out.
import Quickshell
import QtQuick
import QtQuick.Layouts

NotchLayer {
    id: btLayer

    readonly property bool ask: BluetoothPairing.btKind !== "display"

    ColumnLayout {
        anchors { fill: parent; leftMargin: 16; rightMargin: 16; topMargin: 8; bottomMargin: 10 }
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Text {
                text: BluetoothPairing.btKind === "display" ? Icons.keyboard : Icons.btPair
                color: Colors.accentInk
                font.family: Appearance.font
                font.pixelSize: Appearance.fsXL
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    Layout.fillWidth: true
                    text: BluetoothPairing.btName.length > 0 ? BluetoothPairing.btName : I18n.tr("Aparato desconocido")
                    color: Colors.label
                    elide: Text.ElideRight
                    font.family: Appearance.fontUI
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.fillWidth: true
                    text: BluetoothPairing.btKind === "display"
                            ? I18n.tr("Teclea este código y pulsa Enter")
                            : BluetoothPairing.btKind === "authorize"
                                ? I18n.tr("Quiere emparejarse con este equipo")
                                : I18n.tr("¿Sale este mismo código en el aparato?")
                    color: Colors.label2
                    elide: Text.ElideRight
                    font.family: Appearance.fontUI
                    font.pixelSize: Appearance.fsXS
                }
            }

            // The code, in large digits: it is what you compare at a glance
            // with what the device shows. tnum so it does not jitter as you
            // type.
            Text {
                visible: BluetoothPairing.btCode.length > 0
                text: BluetoothPairing.btCode
                color: Colors.label
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsXL
                font.weight: Font.DemiBold
                font.letterSpacing: 2
                font.features: ({ "tnum": 1 })
            }
        }

        // Typing progress: BlueZ keeps reporting how many digits you have
        // typed. It is the only sign the keyboard is talking to the machine.
        Rectangle {
            visible: BluetoothPairing.btKind === "display" && BluetoothPairing.btEntered >= 0
            Layout.fillWidth: true
            Layout.preferredHeight: 3
            radius: 2
            color: Colors.fill3
            Rectangle {
                // The fraction, not the width: the rail stretches with the
                // notch as it opens, and animating the width makes the code
                // progress seem to advance by itself. See MediaPanel.
                property real p: Math.min(1, BluetoothPairing.btEntered
                        / Math.max(1, BluetoothPairing.btCode.length))
                Behavior on p { NumberAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }

                height: parent.height
                radius: parent.radius
                color: Colors.accent
                width: parent.width * p
            }
        }

        RowLayout {
            visible: btLayer.ask
            Layout.fillWidth: true
            Layout.topMargin: 2
            spacing: 8

            Item { Layout.fillWidth: true }

            Repeater {
                model: [
                    { txt: I18n.tr("No"), ico: Icons.no, ok: false },
                    { txt: I18n.tr("Sí"), ico: Icons.yes, ok: true }
                ]
                delegate: Rectangle {
                    required property var modelData
                    implicitWidth: btBtnRow.implicitWidth + 26
                    implicitHeight: 30
                    radius: 15
                    color: modelData.ok
                        ? (btBtnMa.containsMouse ? Colors.accentA(0.34)
                                                 : Colors.accentA(0.20))
                        : (btBtnMa.containsMouse ? Colors.fill2 : Colors.fill3)
                    Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }

                    RowLayout {
                        id: btBtnRow
                        anchors.centerIn: parent
                        spacing: 7
                        Text {
                            text: modelData.ico
                            color: modelData.ok ? Colors.accentInk : Colors.label2
                            font.family: Appearance.font
                            font.pixelSize: Appearance.fsM
                        }
                        Text {
                            text: modelData.txt
                            color: modelData.ok ? Colors.label : Colors.label2
                            font.family: Appearance.fontUI
                            font.pixelSize: Appearance.fsS
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: btBtnMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: BluetoothPairing.btReply(modelData.ok)
                    }
                }
            }
        }
    }
}
