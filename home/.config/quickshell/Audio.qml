// Audio.qml — output volume and mute (Pipewire), and the volume OSD when they
// change from outside the shell. Split out of ShellState.qml.
pragma Singleton

import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

Singleton {
    id: root

    // ═══════════════════════ audio (Pipewire) ═══════════════════════
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property int vol: (sink && sink.audio) ? Math.round(sink.audio.volume * 100) : 0
    readonly property bool muted: (sink && sink.audio) ? sink.audio.muted : false

    // THE OSD MUST NOT APPEAR BECAUSE OF AN OUTPUT CHANGE.
    //
    // `vol` is derived from `sink`, so plugging in headphones, switching off the
    // radio or choosing another output in Settings made `vol` jump without
    // anybody having touched the volume, and an OSD you had not asked for
    // appeared.
    //
    // Listening to onSinkChanged and lowering a flag is not enough: the order in
    // which QML notifies `sink` and the `vol` that depends on it is not
    // guaranteed, and if `vol` arrived first the notice would appear anyway.
    // Comparing the sink against the last one we saw makes the result
    // independent of the order. The grace window covers the burst of changes
    // that arrives while the new output settles. It is what impasto calls
    // suppressAudio() (OsdService.qml:33-35, called from
    // ControlsService.qml:164-165).
    property var _sinkVisto: null
    Timer { id: sinkGracia; interval: 500 }

    // The two paths, and both are needed. This one seeds the reference as soon
    // as the output changes, so that the FIRST volume change after a shell
    // reload does not swallow the notice. And the comparison in _audioEsTuyo()
    // is the safety net in case QML notified `vol` before `sink`, which is an
    // order that is not guaranteed.
    onSinkChanged: {
        root._sinkVisto = root.sink;
        sinkGracia.restart();
    }

    function _audioEsTuyo() {
        if (root.sink !== root._sinkVisto) {
            root._sinkVisto = root.sink;
            sinkGracia.restart();
            return false;
        }
        return !sinkGracia.running;
    }

    onVolChanged: if (ShellState.armed && _audioEsTuyo()) ShellState.flash("volume")
    onMutedChanged: if (ShellState.armed && _audioEsTuyo()) ShellState.flash("volume")

    function setVolume(pct) {
        if (!sink || !sink.audio) return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1.4, pct / 100));
    }
    function nudgeVolume(dir) {
        if (!sink || !sink.audio) return;
        // Unmutes, same as setVolume. Without this, the wheel over the notch
        // with the sound muted left the bar pinned at 0 while the real level
        // climbed behind its back up to 140%: you unmuted and got slapped in
        // the face. Moving the volume IS asking to hear.
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1.4, sink.audio.volume + dir * 0.02));
    }
    function toggleMute() { if (sink && sink.audio) sink.audio.muted = !sink.audio.muted; }

    // ═══════════════════════ mixer (MixerPage.qml) ═══════════════════════
    // Outputs (sound cards, HDMI, Bluetooth headphones) and the apps playing
    // sound right now. A playback stream is a node that is a stream AND a
    // sink (checked live: Stream/Input/Audio, a recording, is not a sink).
    // Untracked nodes have no properties and an unbound volume, so both lists
    // are tracked; it is a handful of nodes.
    readonly property var sinks: Pipewire.nodes.values.filter(n => n && !n.isStream && n.isSink && n.audio)
    readonly property var streams: Pipewire.nodes.values.filter(n => n && n.isStream && n.isSink && n.audio)
    PwObjectTracker { objects: root.sinks.concat(root.streams) }

    // A Windows game under Wine/Proton reaches Pipewire as its .exe run by
    // wine-preloader ("falloutwHR.exe", no icon), and with Flatpak Steam its
    // pid lives in the sandbox, so it cannot be traced to a Steam app. When a
    // Steam game is running (GameMode, from Steam's reaper), the Wine stream
    // is that game: its name and Steam's cached icon. Otherwise the .exe at
    // least loses its extension.
    function isWine(n) {
        const p = (n && n.properties) || {};
        return /wine|preloader/.test(String(p["application.process.binary"] || ""))
            || /\.exe$/i.test(String(p["application.name"] || ""));
    }
    function nodeLabel(n) {
        if (!n) return "";
        const p = n.properties || {};
        if (n.isStream && root.isWine(n)) {
            if (GameMode.steamGame && GameMode.gameName !== "") return GameMode.gameName;
            return String(p["application.name"] || n.name || "").replace(/\.exe$/i, "");
        }
        return p["application.name"] || n.nickname || n.description || n.name || "";
    }
    function nodeIcon(n) {
        if (!n) return "";
        const p = n.properties || {};
        if (n.isStream && root.isWine(n))
            return GameMode.steamGame && GameMode.gameIcon !== "" ? "file://" + GameMode.gameIcon : "";
        const names = [p["application.icon-name"],
                       String(p["application.process.binary"] || "").toLowerCase(),
                       String(p["application.name"] || "").toLowerCase()];
        for (const name of names) {
            if (!name) continue;
            const path = Quickshell.iconPath(name, true);
            if (path) return path;
        }
        return "";
    }
    function setDefaultSink(n) { if (n) Pipewire.preferredDefaultAudioSink = n; }
}
