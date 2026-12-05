pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick

Singleton {
    id: root
    readonly property bool onBattery: UPower.onBattery
    property bool available: false
    property string backend: ""          // "tlp" | "ppd" | "" (none found)
    property string error: ""
    readonly property bool busy: change.running || probe.running
    readonly property string active: !available ? "" :
        PowerProfiles.profile === PowerProfile.PowerSaver ? "power-saver" :
        PowerProfiles.profile === PowerProfile.Performance ? "performance" : "balanced"
    readonly property var ids: ["power-saver", "balanced", "performance"]
    readonly property var labels: [I18n.tr("Ahorro"), I18n.tr("Equilibrado"), I18n.tr("Rendimiento")]

    function valid(value) { return root.ids.indexOf(value) >= 0; }
    function label(value) {
        const i = root.ids.indexOf(value);
        return i >= 0 ? root.labels[i] : I18n.tr("No disponible");
    }
    function choose(battery, label) {
        const i = root.labels.indexOf(label);
        if (i < 0 || !Config.loaded) return;
        if (battery) Config.energyOnBattery = root.ids[i];
        else Config.energyOnAC = root.ids[i];
        Config.save();
        if (battery === root.onBattery) settle.restart();
    }
    function apply() {
        if (!Config.loaded || !root.available) return;
        if (root.busy) { settle.restart(); return; }
        // Game mode forces Performance for as long as it is on; turning it
        // off lands back on the saved preference for the current power source.
        const selected = GameMode.gameMode ? "performance"
            : root.onBattery ? Config.energyOnBattery : Config.energyOnAC;
        if (!root.valid(selected)) return;
        root.selfAt = Date.now();
        root.error = "";
        if (root.backend === "ppd") {
            // power-profiles-daemon / tuned-ppd (Fedora's default): set it over
            // D-Bus through Quickshell; polkit lets the active session do it.
            const want = selected === "performance" ? PowerProfile.Performance
                : selected === "power-saver" ? PowerProfile.PowerSaver : PowerProfile.Balanced;
            if (PowerProfiles.profile !== want) PowerProfiles.profile = want;
            return;
        }
        change.command = ["tlpctl", "set", selected];
        change.running = true;
    }
    function refresh() {
        if (!root.busy) probe.running = true;
    }
    function syncDesktop() {
        if (!Config.loaded || !root.available) return;
        if (desktop.running) { desktopUpdate.restart(); return; }
        const saving = root.active === "power-saver";
        Config.powerSaverActive = saving;
        desktop.command = [Quickshell.env("HOME") + "/.local/bin/energy-desktop",
            saving && Config.dimOnSaver ? "on" : "off",
            String(Math.max(10, Math.min(80, Config.saverBrightness)))];
        desktop.running = true;
    }
    onActiveChanged: {
        desktopUpdate.restart();
        // A profile changed from outside (the laptop's performance key, GNOME,
        // powerprofilesctl) gets the notch's "profile" face. glasstty's own
        // switches (charger, game mode, Settings) do not: the charger and game
        // mode already say so, and Settings is in front of you.
        // With a firmware profile the notch follows that one instead (below):
        // the daemon changes a moment before the firmware settles, and would
        // show the old step first.
        if (ShellState.armed && root.available && root.active !== "" && root.firmware === ""
                && Date.now() - root.selfAt > 4000)
            ShellState.flash("profile");
    }
    property real selfAt: 0            // when apply() last asked for a profile

    // ───── the firmware's own profile (a laptop's performance key) ─────
    // Many laptops cycle the ACPI platform profile from a key, often through
    // MORE steps than power-profiles-daemon knows (here: low-power, quiet,
    // balanced, performance). The daemon follows only the steps it maps, so
    // "quiet" changed nothing it could see and the press looked lost. The
    // notch follows the firmware itself, every step, as soon as it changes.
    // Read only on change (inotify), so the daemon's own watch is not disturbed.
    readonly property string fwPath: "/sys/firmware/acpi/platform_profile"
    property string firmware: ""
    property var firmwareSteps: []      // platform_profile_choices, in order
    FileView {
        path: root.fwPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const v = text().trim();
            if (root.firmware === "") { root.firmware = v; return; }   // first read: no flash
            if (v === root.firmware) { fwSettle.stop(); return; }      // a blip ended, or nothing new
            // tuned, while switching to the profile the key just picked, puts
            // an older step back for a quarter of a second and then the new one
            // (measured 2026-12-05: balanced -> low-power -> balanced, and
            // performance -> quiet -> performance, each in ~0.5 s). So a change
            // that comes right after another one waits to see whether it holds;
            // if the firmware goes back, it is dropped. A real second press that
            // quick only shows 0.7 s late; the first one always shows at once.
            if (Date.now() - root.fwChangedAt < 700) {
                root.firmwarePending = v;
                fwSettle.restart();
                return;
            }
            root.acceptFirmware(v);
        }
    }
    property string firmwarePending: ""
    property real fwChangedAt: 0
    function acceptFirmware(v) {
        root.firmware = v;
        root.fwChangedAt = Date.now();
        if (ShellState.armed && Date.now() - root.selfAt > 4000)
            ShellState.flash("profile");
    }
    Timer {
        id: fwSettle
        interval: 700
        onTriggered: if (root.firmwarePending !== root.firmware) root.acceptFirmware(root.firmwarePending)
    }
    FileView {
        path: "/sys/firmware/acpi/platform_profile_choices"
        printErrors: false
        onLoaded: root.firmwareSteps = text().trim().split(/\s+/).filter(s => s !== "")
    }
    // What the notch face shows: the firmware step when there is one.
    readonly property string shownProfile: root.firmware !== "" ? root.firmware : root.active
    function profileLabel(p) {
        return p === "low-power" || p === "power-saver" ? I18n.tr("Ahorro")
            : p === "quiet" ? I18n.tr("Silencioso")
            : p === "cool" ? I18n.tr("Frío")
            : p === "balanced" || p === "balanced-performance" ? I18n.tr("Equilibrado")
            : p === "performance" ? I18n.tr("Rendimiento") : p;
    }
    // TLP also receives the charger event. We apply the session preference after
    // its boot profile, without polling continuously.
    onOnBatteryChanged: settle.restart()
    Component.onCompleted: root.refresh()
    Connections {
        target: Config
        function onLoadedChanged() {
            if (Config.loaded) { settle.restart(); desktopUpdate.restart(); }
        }
        function onDimOnSaverChanged() { desktopUpdate.restart(); }
        function onSaverBrightnessChanged() { desktopUpdate.restart(); }
    }
    Connections {
        target: GameMode
        function onGameModeChanged() { settle.restart(); }
    }
    // The D-Bus properties arrive asynchronously: the first probe can run
    // before the daemon has answered, so look again once it does.
    Connections {
        target: PowerProfiles
        function onHasPerformanceProfileChanged() { root.refresh(); }
    }
    Timer { id: desktopUpdate; interval: 250; onTriggered: root.syncDesktop() }
    Process {
        id: desktop
        stderr: StdioCollector {}
        onExited: function(code) {
            if (code !== 0) console.warn("Power saver desktop:", stderr.text.trim());
        }
    }
    Timer { id: settle; interval: 1500; onTriggered: root.apply() }
    IpcHandler {
        target: "energy"
        function status(): string {
            return JSON.stringify({ available: root.available, active: root.active,
                onBattery: root.onBattery, onAC: Config.energyOnAC,
                onBatteryProfile: Config.energyOnBattery, backend: root.backend, error: root.error });
        }
        function refresh(): void { root.refresh(); }
        function settings(): void { ShellState.openSettingsAt("system"); }
    }
    Process {
        id: probe
        command: ["sh", "-c", "command -v tlpctl >/dev/null 2>&1 && tlpctl get"]
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: function(code) {
            const wasAvailable = root.available;
            if (code === 0 && root.valid(stdout.text.trim())) root.backend = "tlp";
            // No TLP: fall back to power-profiles-daemon (tuned-ppd on Fedora).
            // Without this, a stock Fedora install had the whole energy section
            // silently doing nothing.
            else if (PowerProfiles.hasPerformanceProfile) root.backend = "ppd";
            else root.backend = "";
            root.available = root.backend.length > 0;
            if (root.available && !wasAvailable) settle.restart();
        }
    }
    Process {
        id: change
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: function(code) {
            if (code !== 0) {
                root.error = I18n.tr("No se pudo cambiar el perfil. Pulsa Reintentar.");
                console.warn("TLP profile change failed:", stderr.text.trim());
            }
        }
    }
}
