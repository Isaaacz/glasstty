// LauncherActionRow.qml — one launcher row for an action (>), on top of LauncherRow.
import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

LauncherRow {
    id: cmdRow
    required property var modelData

    onActivated: Launcher.runAction(cmdRow.modelData)

    RowLayout {
        anchors { fill: parent; leftMargin: 16; rightMargin: 14 }
        spacing: 15

        Text {
            Layout.preferredWidth: 24
            text: cmdRow.modelData.icon
            color: cmdRow.sel ? Colors.accentInk : Colors.label2
            horizontalAlignment: Text.AlignHCenter
            font.family: Appearance.font
            font.pixelSize: 18
            Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                Layout.fillWidth: true
                text: cmdRow.modelData.name
                color: Colors.label
                elide: Text.ElideRight
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsM
                font.weight: Font.Medium
            }
            Text {
                Layout.fillWidth: true
                text: cmdRow.modelData.desc
                color: Colors.label2
                elide: Text.ElideRight
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsXS
            }
        }

        EnterMark { visible: cmdRow.sel }
    }
}
