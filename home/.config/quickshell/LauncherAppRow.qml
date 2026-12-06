// LauncherAppRow.qml — one launcher row for an application, on top of LauncherRow.
import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

LauncherRow {
    id: appRow
    required property var modelData
    // the entry, or {} for the instant a row outlives its app (the list
    // changed under an open launcher): never null to the bindings below
    readonly property var app: appRow.modelData || ({})

    onActivated: function (button) {
        if (!appRow.modelData) return;
        if (button === Qt.RightButton) Launcher.toggleFav(appRow.modelData);
        else Launcher.launchApp(appRow.modelData);
    }

    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 14 }
        spacing: 13

        Image {
            Layout.preferredWidth: 30
            Layout.preferredHeight: 30
            source: Quickshell.iconPath(appRow.app.icon || "", "application-x-executable")
            sourceSize.width: 30
            sourceSize.height: 30
            fillMode: Image.PreserveAspectFit
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                Layout.fillWidth: true
                text: appRow.app.name || ""
                color: Colors.label
                elide: Text.ElideRight
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsM
                font.weight: Font.Medium
            }
            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: appRow.app.comment || appRow.app.genericName || ""
                color: Colors.label2
                elide: Text.ElideRight
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsXS
            }
        }

        // Star: filled if it is already a favourite, hollow only on
        // hover. That way an ordinary row carries no noise, but the way
        // to pin it is always one click away.
        Text {
            visible: Launcher.isFav(appRow.modelData) || starMa.containsMouse || appRow.hovered
            text: Launcher.isFav(appRow.modelData) ? Icons.star : Icons.starOff
            color: Launcher.isFav(appRow.modelData) ? Colors.accent2Ink
                 : starMa.containsMouse ? Colors.label : Colors.label4
            font.family: Appearance.font
            font.pixelSize: 14
            Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }

            MouseArea {
                id: starMa
                anchors.fill: parent
                anchors.margins: -7      // comfortable click zone without enlarging the icon
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Launcher.toggleFav(appRow.modelData)
            }
        }

        EnterMark { visible: appRow.sel }
    }
}
