// BarWorkspaces.qml — the bar's workspace indicator: one pill that travels
// between the dots (or numbers / roman / pills / app icons, per Settings).
// Split out of TopShell.qml, which places it in its bar slot.
import Quickshell
import QtQuick
import QtQuick.Effects

Item {
    id: wsGroup
    // the screen this bar is on, and its compositor monitor (TopShell's win.hlMon)
    property string screenName: ""
    property var monitor: null
    // Settings › Appearance › Bar › Workspace style: the
    // fluid dots, or numbers / roman / pills / app icons.
    readonly property bool fluid: Config.wsStyle === "dots" || Config.wsStyle === ""
    property int hovered: -1        // which dot the mouse points at
    // The pill is narrower and the dots further apart than
    // before, and it is not aesthetics: it is what makes the
    // fluid possible. With pill 22 and spacing 8 there was 1 px
    // between the pill and the neighbouring dot, so they were
    // MERGED AT REST -- and if they are already stuck together,
    // there is nothing to merge on the way past. Now there are
    // ~7 px of air: separate bodies that only join when the pill
    // arrives.
    readonly property int pill: 18
    readonly property int pad: (pill - 8) / 2   // how far the pill sticks out at the ends
    implicitWidth: wsGroup.fluid ? wsRow.implicitWidth + pill - 8 : wsAlt.implicitWidth
    implicitHeight: wsGroup.fluid ? 8 : 20

    Row {
        id: wsRow
        visible: wsGroup.fluid
        x: wsGroup.pad
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12
        Repeater {
            id: wsRepeater
            // Hyprland puts the SPECIAL workspaces in this
            // list (scratchpads, e.g. the AI panel's
            // special:ia). They have a NEGATIVE id, and since
            // the list comes sorted by id they came out FIRST:
            // that was the stray dot on the left that was not
            // any workspace. On top of that it could not be
            // clicked, because `dispatch workspace -98` is NOT
            // "go to -98": to Hyprland a bare negative number
            // is a RELATIVE jump (98 workspaces back). A
            // special one only opens with
            // togglespecialworkspace, and it already has its
            // shortcut for that. Here we only paint workspaces.
            // And with TWO screens, each bar talks about ITS
            // OWN. Unfiltered, both bars painted the whole
            // list of workspaces and the pill on the
            // right-hand screen pointed at one that was on the
            // left-hand one: an indicator pointing somewhere
            // else is worse than none.
            //
            // The fallback is NOT superfluous: when the shell
            // starts, workspaces arrive before monitors, so
            // `ws.monitor` is null for an instant and without
            // it the row of dots would flicker empty. If
            // nobody knows whose any of them is, they are all
            // painted — which is exactly what there was with a
            // single screen.
            model: ScriptModel {
                values: {
                    const all = Compositor.workspaces.filter(ws => ws.id > 0);
                    const mine = all.filter(ws => ws.monitor && ws.monitor.name === wsGroup.screenName);
                    return mine.length > 0 ? mine : all;
                }
            }
            Item {
                id: dot
                required property var modelData
                required property int index
                // The active one on THIS screen, not the one
                // with keyboard focus: with two monitors each
                // shows one workspace at a time, and both are
                // "the current one" of their bar. Only if it is
                // not yet known which monitor this is does the
                // global focus decide, since it is all there is.
                readonly property bool isActive: wsGroup.monitor
                    ? (wsGroup.monitor.activeWorkspace && wsGroup.monitor.activeWorkspace.id === modelData.id)
                    : (Compositor.focusedWorkspace && Compositor.focusedWorkspace.id === modelData.id)
                // It is no longer drawn: it only holds its
                // place in the row and listens to the mouse.
                // The shader PAINTS it, as one more body of the
                // same fluid. Drawing it here would also be
                // counterproductive: two separate shapes
                // cannot merge, and merging is exactly the
                // effect.
                width: 8
                height: 8
                anchors.verticalCenter: parent.verticalCenter

                // The active dot tells the pill where to go.
                // Also when it moves: if you create or destroy a
                // workspace the row shifts and the target changes.
                function aim() { if (isActive) worm.target = x + width / 2; }
                onIsActiveChanged: aim()
                onXChanged: aim()
                Component.onCompleted: aim()

                MouseArea {
                    id: wsMa
                    anchors.fill: parent
                    anchors.margins: -5
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    // Lua syntax (Hyprland 0.55+): here the
                    // target is a specific id, so it goes as a
                    // NUMBER, without quotes. ShellState's
                    // horizontal wheel does need them because it
                    // sends `e+1`, which is a string.
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.RightButton) ShellState.toggleStage();
                        else Compositor.focusWorkspace(dot.modelData.id);
                    }
                    onContainsMouseChanged: wsGroup.hovered = containsMouse ? dot.index : -1
                }
            }
        }
    }

    // The "worm" is no longer drawn: it is only the PHYSICS.
    // It works out where the pill's two ends are and how
    // thick, and the shader below takes care of painting it
    // merged with the dots.
    Item {
        id: worm
        visible: false
        property real target: 0
        // Two followers of the SAME target at different
        // speeds: the leading edge arrives in mIn and the
        // trailing one in mInScale, bouncing. While one waits
        // for the other the pill is stretched — that stretch
        // IS the effect. One target, two timings.
        property real lead: 0
        property real trail: 0
        onTargetChanged: { lead = target; trail = target; }
        // SPRINGS, and here is why. With a fixed duration,
        // switching workspace twice quickly in a row cut the
        // journey short and restarted it from zero: the pill
        // jerked. A spring keeps the velocity it had, so the
        // second jump CONTINUES the first. Exactly the case
        // where it shows most, because it is what you do
        // without thinking.
        // The stretch comes from the two springs pulling
        // differently: the leading one strong and contained,
        // the trailing one slack and with a tail. One gets
        // ahead of the other and that gap IS the stretched
        // pill.
        // The leading edge shoots off as soon as the target
        // changes.
        Behavior on lead {
            SpringAnimation {
                spring: Appearance.sprTight
                damping: Appearance.dmpTight
                epsilon: Appearance.eppPx
            }
        }

        // The trailing one HOLDS ON AND THEN LETS GO, and that
        // is the whole animation.
        //
        // Both used to be springs with only their stiffness
        // differing, on the idea that the softer one would lag
        // behind. MEASURED: on a two-workspace jump (40 px of
        // travel) the pill stretched 4 PX. Nothing. What I took
        // for stretch was almost all the metaball merging with
        // the neighbouring dot. Two different springs do not
        // produce a ligament; they produce two things that
        // arrive almost together.
        //
        // A liquid does not stretch because its tail is slower:
        // it stretches because the tail STAYS STUCK where it
        // was until the tension overcomes it, and then it lets
        // go all at once. That is a pause and then a yank, not
        // a different stiffness. During the pause the stretch is
        // the WHOLE journey, and on release the stiff spring
        // with little damping gives the whiplash and the
        // arrival tremor.
        Behavior on trail {
            SequentialAnimation {
                PauseAnimation { duration: Appearance.mStagger }
                SpringAnimation {
                    spring: Appearance.sprSquash
                    // Squash stiffness but panel damping, not
                    // squash damping. With 0.20 the trailing
                    // edge kept oscillating and the pill pulsed
                    // after arriving: a tremor is fine in the
                    // THICKNESS, where it reads as matter, and
                    // is a bug in the POSITION, where it reads
                    // as not knowing where to stop.
                    damping: Appearance.dmpPanel
                    epsilon: Appearance.eppPx
                }
            }
        }

        // SQUASH & STRETCH. There is no separate "squash"
        // animation: the deformation COMES from the journey
        // itself. 'fly' is how stretched it is right now, and
        // with that the pill THINS while it flies (8 -> 4.4 px)
        // and gets its thickness back as it lands. A body that
        // lengthens without narrowing gains mass on the way and
        // the eye reads it as a drawing being distorted;
        // narrowing, it reads as something elastic tensing.
        // It is the difference between stretching an image and
        // stretching a rubber band.
        readonly property real stretch: Math.abs(lead - trail)

        // Normalised TO THE GAP BETWEEN TWO DOTS, not to a fixed
        // number. It was at 45 px, which is a jump of two or
        // three workspaces; but the jump you always make is to
        // the next one, 20 px, and there the deformation stayed
        // halfway. The normal case has to be the one that looks
        // right, not the rare one.
        readonly property real fly: Math.min(1, stretch / (8 + wsRow.spacing))

        // The thickness comes STRAIGHT from the stretch, with no
        // spring of its own. I tried a spring so it would
        // overshoot on landing and IT CANNOT BE DONE THAT WAY: a
        // Behavior on a property whose binding changes every
        // frame restarts the spring 60 times a second, so it
        // never gets to simulate anything, and when the binding
        // stops changing it stays FROZEN at the last value. It
        // looked like a pill that thinned and never got its
        // thickness back. Springs are for targets that change on
        // EVENTS, not for following a continuous signal.
        //
        // The arrival tremor comes out anyway, for free: the
        // trailing edge overshoots as it brakes, so the stretch
        // ticks up a little after landing and the thickness with
        // it. An emergent bounce, not a painted one.
        readonly property real thick: 8 - 3.4 * fly

        readonly property bool live: target > 0
        x: wsGroup.pad + Math.min(lead, trail) - wsGroup.pill / 2
        width: stretch + wsGroup.pill
        height: thick
        anchors.verticalCenter: parent.verticalCenter
    }

    // ── THE FLUID ──
    // No shapes are drawn here, ONE FIELD is solved. The dots
    // and the pill go in as bodies and are joined with a smooth
    // union, so as they approach they merge through a NECK
    // before touching and as they separate the thread stretches
    // and snaps. That is surface tension, and it is what the eye
    // recognises as liquid: it cannot be faked by animating
    // scales or opacities of loose shapes.
    //
    // It has a margin (m) because the neck BULGES outside the
    // bodies' box; with no air around it, exactly the part that
    // makes the effect would be clipped.
    // SHADOW, which is not the same as OUTLINE. The shader warns
    // —rightly— that a LIGHT halo stuck to the edge is what
    // makes something look dirty. A dark shadow BEHIND is the
    // opposite: on a dark background it does not exist (black
    // on black) and it only shows where the wallpaper is light,
    // which is exactly where the bodies were dissolving. With
    // this the bar can stay without a surface of its own and
    // still read on any background.
    MultiEffect {
        visible: wsGroup.fluid
        anchors.fill: liquid
        source: liquid
        shadowEnabled: true
        shadowColor: "#000000"
        shadowOpacity: 0.5
        shadowBlur: 0.45
        shadowScale: 1.04
    }

    ShaderEffect {
        id: liquid
        readonly property real m: 10
        anchors.centerIn: parent
        width: wsGroup.implicitWidth + 2 * m
        height: 24
        // painted by the MultiEffect above, not the normal tree
        layer.enabled: true
        visible: false

        // MIND THE VERSIONED NAME: Qt CACHES the compiled shader
        // by URL. Recompiling the .qsb over the same name and
        // reloading the QML does NOT reload it -- the old one
        // keeps being painted, without any warning. When the
        // shader changes, bump the number here and in the file
        // name, or restart qs.
        fragmentShader: Qt.resolvedUrl("shaders/liquid.v5.frag.qsb")

        // Counts the dots ACTUALLY in the row, not the
        // workspaces Hyprland reports: since we filter out the
        // special ones they are no longer the same, and if the
        // shader painted one too many there would be a ghost dot
        // at the end with nothing clickable underneath.
        property real count: wsRepeater.count
        property real stepX: 8 + wsRow.spacing
        property real first: m + wsGroup.pad + 4
        property real dotR: 4
        property real pillR: Math.max(0.5, worm.height / 2)
        property real pillA: m + worm.x + pillR
        property real pillB: m + worm.x + worm.width - pillR
        property real hasPill: worm.live ? 1 : 0
        property real hoverIdx: wsGroup.hovered
        // 'k' is how wet it is: the size of the neck. Below ~4
        // the bodies ignore each other until they touch (and
        // then it is a collision, not a merge); far above it
        // everything stays permanently stuck and the row is lost.
        property real k: 4.5
        property real w: width
        property real h: height
        // Both come from Colors with the contrast already worked
        // out against the wallpaper: see the big block in
        // Colors.qml. With a fixed 50 % white and bare
        // Colors.accent, a monochrome wallpaper left the unlit
        // dots LIGHTER than the lit pill.
        property color dotColor: Colors.onWallDim
        property color pillColor: Colors.onWallAccent
    }

    // The other styles: one label per workspace, the active
    // one on an accent pill that slides between them.
    Item {
        id: wsAlt
        visible: !wsGroup.fluid
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: altRow.implicitWidth
        implicitHeight: 20
        width: implicitWidth; height: 20

        readonly property var romans: ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X",
            "XI", "XII", "XIII", "XIV", "XV", "XVI", "XVII", "XVIII", "XIX", "XX"]
        // the glyph of the app focused on a workspace (style "icons")
        readonly property var appGlyphs: [
            ["firefox", "󰈹"], ["zen", "󰈹"], ["librewolf", "󰈹"], ["chrom", "󰊯"], ["brave", "󰊯"],
            ["kitty", ""], ["alacritty", ""], ["foot", ""], ["ghostty", ""], ["terminal", ""],
            ["code", "󰨞"], ["nautilus", "󰉋"], ["files", "󰉋"], ["spotify", "󰓇"], ["discord", "󰙯"],
            ["vesktop", "󰙯"], ["steam", "󰓓"], ["telegram", ""], ["obsidian", "󰠮"], ["gimp", ""],
            ["claude", "󰚩"], ["mpv", "󰐊"], ["vlc", "󰕼"], ["libreoffice", "󰈙"], ["thunderbird", "󰇮"]]
        function glyphOf(ws) {
            const tls = Compositor.toplevels || [];
            let app = "";
            for (let i = 0; i < tls.length; i++)
                if (tls[i] && tls[i].niriId === ws.activeWindowId) { app = tls[i].appId.toLowerCase(); break; }
            if (app === "") return String(ws.idx || ws.id);
            for (const g of wsAlt.appGlyphs) if (app.indexOf(g[0]) >= 0) return g[1];
            return "󰣆";
        }
        function labelOf(ws, i) {
            const n = ws.idx || ws.id || (i + 1);
            if (Config.wsStyle === "roman") return wsAlt.romans[n - 1] || String(n);
            if (Config.wsStyle === "icons") return wsAlt.glyphOf(ws);
            if (Config.wsStyle === "pills") return "";
            return String(n);
        }

        // the active pill, sliding
        Rectangle {
            id: altPill
            property Item target: null
            visible: target !== null
            x: target ? target.x : 0
            width: target ? target.width : 0
            anchors.verticalCenter: parent.verticalCenter
            height: Config.wsStyle === "pills" ? 8 : 20
            radius: height / 2
            color: Colors.onWallAccent
            Behavior on x { SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.3 } }
            Behavior on width { SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.3 } }
        }

        Row {
            id: altRow
            anchors.verticalCenter: parent.verticalCenter
            spacing: Config.wsStyle === "pills" ? 6 : 2
            Repeater {
                model: wsRepeater.model
                Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property bool isActive: wsGroup.monitor
                        ? (wsGroup.monitor.activeWorkspace && wsGroup.monitor.activeWorkspace.id === modelData.id)
                        : (Compositor.focusedWorkspace && Compositor.focusedWorkspace.id === modelData.id)
                    readonly property bool pill: Config.wsStyle === "pills"
                    width: cell.pill ? (cell.isActive ? 22 : 8) : Math.max(20, cellText.implicitWidth + 12)
                    height: 20
                    Behavior on width { SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.3 } }
                    onIsActiveChanged: if (isActive) altPill.target = cell
                    Component.onCompleted: if (isActive) altPill.target = cell
                    Rectangle {
                        visible: cell.pill && !cell.isActive
                        anchors.centerIn: parent
                        width: 8; height: 8; radius: 4
                        color: Colors.onWallDim
                    }
                    Text {
                        id: cellText
                        visible: !cell.pill
                        anchors.centerIn: parent
                        text: wsAlt.labelOf(cell.modelData, cell.index)
                        color: cell.isActive ? Colors.inkOn(Colors.onWallAccent)
                            : (altMa.containsMouse ? Colors.fg : Colors.onWallDim)
                        font.family: Config.wsStyle === "icons" ? Appearance.font : Appearance.fontUI
                        font.pixelSize: Config.wsStyle === "icons" ? 13 : Appearance.fsXS
                        font.weight: cell.isActive ? Font.DemiBold : Font.Medium
                        font.features: ({ "tnum": 1 })
                    }
                    MouseArea {
                        id: altMa
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) ShellState.toggleStage();
                            else Compositor.focusWorkspace(cell.modelData.id);
                        }
                    }
                }
            }
        }
    }
}
