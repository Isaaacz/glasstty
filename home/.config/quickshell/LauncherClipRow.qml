// LauncherClipRow.qml — one launcher row for a clipboard entry (#), on top of LauncherRow.
import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

LauncherRow {
    id: clipRow
    required property var modelData

    onActivated: function (button) {
        // The right one deletes, just as in the applications row the
        // right one is "this row's secondary action".
        if (button === Qt.RightButton) { clipRow.view.currentIndex = clipRow.index; clipRow.panel.deleteCurrent(); }
        else Launcher.clipCopy(clipRow.modelData);
    }

    RowLayout {
        anchors { fill: parent; leftMargin: 10; rightMargin: 14 }
        spacing: 13

        // The real thumbnail for images; a document icon for text. Both
        // go in a slot of the SAME size so that the text column always
        // starts on the same vertical: if each row started wherever it
        // happened to, the list would be an unreadable zigzag.
        Rectangle {
            Layout.preferredWidth: 46
            Layout.preferredHeight: 40
            radius: 8
            color: clipRow.modelData.image ? "#111111" : "transparent"
            clip: true

            Image {
                anchors.fill: parent
                visible: clipRow.modelData.image && clipRow.modelData.thumb.length > 0
                source: clipRow.modelData.thumb.length > 0 ? "file://" + clipRow.modelData.thumb : ""
                // Cropped and not fitted: filling the slot shows the
                // CONTENT of the screenshot; fitting it leaves it 12 px
                // high surrounded by black and nothing can be made out.
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 92
                sourceSize.height: 80
                asynchronous: true
                cache: true
            }

            Text {
                anchors.centerIn: parent
                visible: !clipRow.modelData.image
                text: Icons.textBox
                color: Colors.label3
                font.family: Appearance.font
                font.pixelSize: 20
            }
        }

        Text {
            Layout.fillWidth: true
            text: clipRow.modelData.label
            color: clipRow.modelData.image ? Colors.label2 : Colors.label
            // Two lines: what gets copied hardly ever fits in one, and
            // with a single line half the list looked like the same
            // entry repeated (everything starts with the same paragraph).
            maximumLineCount: 2
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            font.family: Appearance.fontUI
            font.pixelSize: Appearance.fsS
            // Here there ARE two lines, so the air between them is set by
            // the scale and not by whichever font happens to be chosen in
            // Ajustes (Settings).
            lineHeight: Appearance.leading(Appearance.fsS)
            lineHeightMode: Text.FixedHeight
            font.weight: clipRow.modelData.image ? Font.Normal : Font.Medium
        }

        // The bin only appears on the highlighted row: it is destructive
        // and there is no reason for it to be on offer in all fifteen at
        // once.
        Text {
            visible: clipRow.sel
            text: Icons.trash
            color: trashMa.containsMouse ? "#ff6b6b" : Colors.label3
            font.family: Appearance.font
            font.pixelSize: 15
            Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }

            MouseArea {
                id: trashMa
                anchors.fill: parent
                anchors.margins: -7
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { clipRow.view.currentIndex = clipRow.index; clipRow.panel.deleteCurrent(); }
            }
        }

        EnterMark { visible: clipRow.sel }
    }
}
