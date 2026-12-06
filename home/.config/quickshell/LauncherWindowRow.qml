// LauncherWindowRow.qml — one launcher row for an open window (@), on top of LauncherRow.
import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

LauncherRow {
    id: winRow
    required property var modelData

    onActivated: Launcher.focusWindow(winRow.modelData)

    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 14 }
        spacing: 13

        Image {
            Layout.preferredWidth: 28
            Layout.preferredHeight: 28
            source: Quickshell.iconPath(winRow.modelData.icon, "application-x-executable")
            sourceSize.width: 28
            sourceSize.height: 28
            fillMode: Image.PreserveAspectFit
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                Layout.fillWidth: true
                // The title is read from the LIVE toplevel and not from
                // the model's copy: switching tabs in the browser has to
                // change the row without waiting for the next refresh.
                text: (winRow.modelData.tl && winRow.modelData.tl.title)
                      ? winRow.modelData.tl.title : winRow.modelData.title
                color: Colors.label
                elide: Text.ElideRight
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsM
                font.weight: Font.Medium
            }
            Text {
                Layout.fillWidth: true
                text: winRow.modelData.cls
                color: Colors.label2
                elide: Text.ElideRight
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsXS
            }
        }

        // Which workspace you are going to. It is the only information
        // the window list has and the compositor's Alt+Tab does not:
        // jumping from here can switch your workspace, and it is worth
        // knowing that beforehand.
        Rectangle {
            Layout.preferredWidth: 22
            Layout.preferredHeight: 20
            radius: 7
            color: winRow.modelData.ws === ShellState.activeWs
                   ? Colors.accentA(0.22)
                   : Colors.fill3

            Text {
                anchors.centerIn: parent
                text: String(winRow.modelData.ws)
                color: winRow.modelData.ws === ShellState.activeWs ? Colors.accentInk : Colors.label3
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsXS
                font.weight: Font.DemiBold
            }
        }

        EnterMark { visible: winRow.sel }
    }
}
