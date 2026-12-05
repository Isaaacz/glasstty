// NotifList.qml — the Control Centre's notification list: one row per group
// of identical notices (NotificationCenter.notifHeads), newest first. Click a
// row to run its action, its cross to dismiss the whole group. Taken out of
// ControlPanel.qml (audit M2, 2026-12-05); the Centre places and sizes it.
import Quickshell
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// ─────────── the mouse is read ONCE, and it is read here ───────────
// Each row had its own MouseArea and the cross another one on top. Three
// bugs came out of that, and all three show up right when you go to close
// one:
//
//   · the body is in StyledText (whatever markup the app sends), and a
//     Text with markup ACCEPTS hover events so it can detect links: it
//     swallowed the row's. Measured: over the title the row lit up and
//     the cross came out; two lines further down, nothing. Most of the
//     surface of each row was a dead zone.
//   · the cross appeared with `visible`, so it went in and out of the
//     layout: the text column widened by 23 px as soon as you took the
//     mouse away. It is the least of the three, but it is geometry that
//     moves by itself right under the pointer.
//   · and when you dismiss one, the model is a NEW array (see
//     NotificationCenter.notifications): all the delegates are rebuilt with
//     hover at zero. Since the hand has not moved no event arrives to
//     correct it, and the list is left lying: cross lit over a row that
//     is off, and the second click in the same place closes nothing
//     because it lands in the gap.
//
// With a single MouseArea over the list there is one single owner of
// "what is under the pointer". And —this is what fixes the third one—
// that owner can look again when the list changes, without having to
// wait for the hand to move.
Item {
    id: notifBox

    ListView {
        id: notifList
        anchors.fill: parent
        clip: true
        spacing: 7
        // ScriptModel: with the bare array, dismissing a
        // notification reset the model and ALL the rows were
        // rebuilt; now only its own disappears and the rest keep
        // their delegate. The retrack further down is still
        // needed: the ones below move up and another row ends up
        // under a still pointer. Notifications are the same
        // server objects while they live -> identity.
        model: ScriptModel {
            // one row per group of identical notices (NotificationCenter.notifHeads)
            values: NotificationCenter.notifHeads
            comparisonMode: ObjectComparison.Identity
        }
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 4 }

        property int hoverIdx: -1        // row under the pointer; -1 = none
        property bool overClose: false   // ...and over its cross

        // (mx, my) in viewport coordinates, which is how the mouse gives them.
        function track(mx, my) {
            const y = my + notifList.contentY;
            const i = notifList.indexAt(notifList.width / 2, y);
            notifList.hoverIdx = i;
            const fila = i >= 0 ? notifList.itemAtIndex(i) : null;
            const equis = fila ? fila.closeItem : null;
            if (!equis) {
                notifList.overClose = false;
                return;
            }
            // The target is not written by hand: the layout is asked where
            // it left the cross and it is given the 6 px of margin that the
            // MouseArea that used to live there had. If the row spacing
            // changes tomorrow, the target moves by itself.
            const p = equis.mapToItem(fila, 0, 0);
            notifList.overClose = mx >= p.x - 6 && mx <= p.x + equis.width + 6
                && (y - fila.y) >= p.y - 6 && (y - fila.y) <= p.y + equis.height + 6;
        }

        // Look again without the mouse having moved: when a notification
        // is closed the ones below move up and what is under the pointer
        // is now another row. forceLayout because otherwise the old list
        // is measured and the cross comes out lit on the wrong row.
        function retrack() {
            if (!listMa.containsMouse) {
                notifList.hoverIdx = -1;
                notifList.overClose = false;
                return;
            }
            notifList.forceLayout();
            notifList.track(listMa.mouseX, listMa.mouseY);
        }

        onCountChanged: Qt.callLater(notifList.retrack)
        // With the wheel it is the rows that move, not the hand.
        onContentYChanged: if (listMa.containsMouse) notifList.track(listMa.mouseX, listMa.mouseY)

        delegate: Rectangle {
            id: nrow
            required property var modelData
            required property int index
            readonly property bool hovered: notifList.hoverIdx === nrow.index
            // The only thing the row tells the list: where its cross is,
            // so it knows who the click is meant for.
            readonly property Item closeItem: equis

            width: notifList.width
            height: ncol.implicitHeight + 20
            radius: 12
            color: nrow.hovered ? Colors.fill2 : Colors.fill3
            Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }

            // what this row shows, worked out once
            // null for an instant while a closed notification's row is torn down
            readonly property var n: nrow.modelData || null
            readonly property string kind: NotificationCenter.notifKind(nrow.n)
            readonly property color kindColor: NotificationCenter.notifKindColor(nrow.kind)
            readonly property string pic: NotificationCenter.notifImage(nrow.n)
            readonly property int dupes: NotificationCenter.notifDupes(nrow.n).length
            readonly property bool crit: nrow.n !== null && nrow.n.urgency === NotificationUrgency.Critical
            // `notch` cards and the shell's own notices say nothing with
            // their app name; real applications do.
            readonly property string app: (!nrow.n || nrow.kind !== "" || nrow.n.appName === "notch") ? ""
                : (nrow.n.appName || "")
            readonly property string meta: [nrow.app, NotificationCenter.notifAgo(nrow.n)]
                .filter(x => x !== "").join(" · ")

            RowLayout {
                anchors { fill: parent; leftMargin: 12; rightMargin: 10; topMargin: 10; bottomMargin: 10 }
                spacing: 11

                // icon: the picture (with the kind as a dot on its corner),
                // or a round mark in the kind's colour
                Item {
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    Layout.alignment: Qt.AlignTop
                    Rectangle {
                        anchors.fill: parent
                        visible: nrow.pic === ""
                        radius: 15
                        color: Qt.rgba(nrow.kindColor.r, nrow.kindColor.g, nrow.kindColor.b, 0.20)
                        Text {
                            anchors.centerIn: parent
                            text: NotificationCenter.notifMark(nrow.n)
                            color: nrow.kind !== "" ? nrow.kindColor : Colors.accentInk
                            font.family: Appearance.font; font.pixelSize: 16
                        }
                    }
                    Image {
                        anchors.fill: parent
                        visible: nrow.pic !== ""
                        source: nrow.pic
                        sourceSize.width: 60; sourceSize.height: 60
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                    }
                    Rectangle {
                        visible: nrow.pic !== "" && nrow.kind !== ""
                        width: 11; height: 11; radius: 6
                        anchors { right: parent.right; bottom: parent.bottom; margins: -2 }
                        color: nrow.kindColor
                        border.width: 2
                        border.color: nrow.color
                    }
                }

                ColumnLayout {
                    id: ncol
                    Layout.fillWidth: true
                    spacing: 2
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Text {
                            Layout.fillWidth: true
                            text: nrow.n ? NotificationCenter.tn(nrow.n.summary || nrow.n.appName || "") : ""
                            color: nrow.crit ? Colors.crit : Colors.label
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            font.family: Appearance.fontUI; font.pixelSize: Appearance.fsS; font.weight: Font.DemiBold
                        }
                        // ×5: five identical notices folded into this row
                        Rectangle {
                            visible: nrow.dupes > 1
                            Layout.alignment: Qt.AlignTop
                            implicitWidth: dupT.implicitWidth + 10
                            implicitHeight: 16
                            radius: 8
                            color: Colors.fill2
                            Text {
                                id: dupT
                                anchors.centerIn: parent
                                text: "×" + nrow.dupes
                                color: Colors.label2
                                font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXXS; font.weight: Font.DemiBold
                                font.features: ({ "tnum": 1 })
                            }
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: nrow.n ? NotificationCenter.tn(nrow.n.body) : ""
                        color: Colors.label2
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        textFormat: Text.StyledText
                        font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXS
                        lineHeight: Appearance.leading(Appearance.fsXS)
                        lineHeightMode: Text.FixedHeight
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: nrow.meta !== ""
                        text: nrow.meta
                        color: Colors.label3
                        elide: Text.ElideRight
                        font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXXS
                    }
                }

                Text {
                    id: equis
                    Layout.alignment: Qt.AlignTop
                    // Opacity, not `visible`: the cross takes up its slot whether
                    // it is lit or not, so the row measures the same with and
                    // without the mouse. Reserving the space costs nothing and
                    // gets rid of the class of bug in which what you are chasing
                    // moves because you are chasing it.
                    opacity: nrow.hovered ? 1 : 0
                    text: "󰅖"
                    color: nrow.hovered && notifList.overClose ? Colors.crit : Colors.label3
                    font.family: Appearance.font; font.pixelSize: Appearance.fsS
                    Behavior on opacity { NumberAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }
                    Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }
                }
            }
        }
    }

    MouseArea {
        id: listMa
        anchors.fill: parent
        z: 1                     // above the rows: the hover is its own
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        cursorShape: notifList.overClose ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPositionChanged: function (mouse) { notifList.track(mouse.x, mouse.y); }
        onEntered: notifList.track(listMa.mouseX, listMa.mouseY)
        onExited: { notifList.hoverIdx = -1; notifList.overClose = false; }
        onClicked: {
            // ShellState's list and NOT notifList.model: the model
            // is a ScriptModel, not an array, so `model[i]` would
            // return undefined and neither the cross nor a click on
            // the row would do anything. The index came from
            // indexAt() on this same list and the order is the same,
            // but the range is checked because one may have expired
            // between the hover and the click.
            const ns = NotificationCenter.notifHeads;
            const n = (notifList.hoverIdx >= 0 && notifList.hoverIdx < ns.length)
                ? ns[notifList.hoverIdx] : null;
            if (!n) return;
            // the cross closes the whole group of identical ones
            if (notifList.overClose) { NotificationCenter.dismissGroup(n); return; }
            const acts = n.actions;
            if (acts && acts.length > 0) { acts[0].invoke(); ShellState.closePanel(); }
        }
    }
}
