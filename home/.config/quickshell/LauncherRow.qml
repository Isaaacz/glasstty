// LauncherRow.qml — the base of every launcher row: background, highlight and
// the "mouse in charge" rule. Each mode (apps, clipboard, actions, windows)
// supplies what goes inside. See the delegates note in LauncherPanel.qml.
import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: base
    required property int index
    // the launcher this row belongs to, and its list (LauncherPanel passes both)
    property var panel: null
    property ListView view: null

    readonly property bool sel: base.index === base.view.currentIndex
    readonly property bool hovered: baseMa.containsMouse
    signal activated(int button)

    width: base.view.width
    height: ShellState.launcherRowH
    radius: 12
    color: base.sel ? Colors.accentA(0.20)
         : (baseMa.containsMouse && base.panel.mouseNav) ? Colors.fill2
         : "transparent"
    Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }

    MouseArea {
        id: baseMa
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        // Same criterion on enter and on move: the mouse is only in charge if
        // the pointer has really moved.
        onPositionChanged: function (m) {
            const p = baseMa.mapToItem(null, m.x, m.y);
            if (base.panel.pointerMoved(p.x, p.y)) { base.panel.mouseNav = true; base.panel.calcSelected = false; base.view.currentIndex = base.index; }
        }
        onEntered: {
            const p = baseMa.mapToItem(null, baseMa.mouseX, baseMa.mouseY);
            if (base.panel.pointerMoved(p.x, p.y)) { base.panel.mouseNav = true; base.panel.calcSelected = false; base.view.currentIndex = base.index; }
        }
        onClicked: function (m) { base.activated(m.button); }
    }
}
