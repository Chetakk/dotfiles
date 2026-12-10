pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Bluetooth

// System state: Bluetooth, battery, power mode and audio come live from Quickshell services;
// Wi-Fi/brightness/Focus/Night light from scripts/status.sh (re-read when NetworkManager reports a change); actions through scripts/act.sh.
Singleton {
    id: s
    readonly property string dir: Quickshell.shellDir + "/scripts"
    property var st: ({})
    property bool fast: false          // poll faster while the Control Center is open

    readonly property bool wifiOn: st.wifi === "enabled"
    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property bool btOn: btAdapter?.enabled ?? false
    function setBt(on) { if (btAdapter) btAdapter.enabled = on; }
    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery?.isLaptopBattery ?? false
    readonly property int batPct: Math.round((battery?.percentage ?? 0) * 100)
    readonly property bool charging: !(UPower.onBattery ?? true)
    readonly property string batTime: {          // "2 h 10 min left" / "40 min to full" / ""
        const t = charging ? (battery?.timeToFull ?? 0) : (battery?.timeToEmpty ?? 0);
        if (!hasBattery || t <= 0) return "";
        const h = Math.floor(t / 3600), m = Math.round(t % 3600 / 60);
        return (h ? h + " h " : "") + m + " min " + (charging ? "to full" : "left");
    }
    // power mode: 0 power saver, 1 balanced, 2 performance (PowerProfile enum order)
    readonly property int powerMode: PowerProfiles.profile
    readonly property bool hasPerformance: PowerProfiles.hasPerformanceProfile
    function setPowerMode(m) { PowerProfiles.profile = m; }
    readonly property real brightness: +st.brmax > 0 ? +st.br / +st.brmax : -1
    readonly property bool dndOn: {
        const p = (st.dnd || "").split(",").map(Number);
        return p.length >= 3 && new Date(p[0], p[1] - 1, p[2], p[3] || 0, p[4] || 0, p[5] || 0) > new Date();   // to the second, not to the day
    }
    readonly property bool nightOn: st.night === "true"

    function poke() { refresh.restart(); }      // re-read status soon
    // apps start in a systemd scope of their own: the bar's service ends its whole group on stop/restart,
    // and apps launched straight from the bar would go down with it
    function launch(cmd, dir) {
        Quickshell.execDetached({ command: ["systemd-run", "--user", "--scope", "--slice=app.slice", "--collect", "--quiet", "--"].concat(cmd), workingDirectory: dir || "" });
    }
    function run(entry) { if (entry) launch(entry.command, entry.workingDirectory); }   // a DesktopEntry or DesktopAction
    function act(args) {
        Quickshell.execDetached([dir + "/act.sh"].concat(args));
        refresh.restart();
    }

    Process {
        id: poll
        command: [s.dir + "/status.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {};
                for (const l of text.split("\n")) {
                    const i = l.indexOf("=");
                    if (i > 0) o[l.slice(0, i)] = l.slice(i + 1);
                }
                s.st = o;
            }
        }
    }
    // only Wi-Fi name, brightness, Focus and Night light are polled now, and slowly
    Timer { interval: s.fast ? 3000 : 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: poll.running = true }
    Timer { id: refresh; interval: 700; onTriggered: poll.running = true }
    Process {   // NetworkManager change -> re-read at once instead of waiting for the poll
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: _ => refresh.restart() }
    }

    // media: the playing player, else the first one
    readonly property var players: Mpris.players.values
    readonly property MprisPlayer player: players.find(p => p.isPlaying) ?? players[0] ?? null

    // audio through PipeWire directly (no polling)
    readonly property PwNode sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [s.sink] }
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    function setVolume(v) { if (sink?.audio) { sink.audio.muted = false; sink.audio.volume = Math.max(0, Math.min(1, v)); } }
    function toggleMute() { if (sink?.audio) sink.audio.muted = !sink.audio.muted; }

    signal ccToggleRequested()
    signal settingsRequested()
    signal notificationsRequested()

    // apps, wallpaper and Plasma colours follow the bar's day/night
    readonly property bool dark: Theme.dark
    onDarkChanged: applyTheme()
    function applyTheme() { Quickshell.execDetached([dir + "/theme.sh", dark ? "dark" : "light", Settings.accent, Settings.wallpaper]); }
    Connections { target: Settings; function onWallpaperChanged() { if (Settings.loaded) s.applyTheme(); } }
    Timer { running: true; interval: 500; onTriggered: s.applyTheme() }

    // workspaces
    property int wsCount: 5
    property int wsCur: 1
    Process {
        running: true
        command: [s.dir + "/ws-watch.sh"]
        stdout: SplitParser {
            onRead: l => {
                const p = l.trim().split(" ");
                if (p.length === 2 && +p[0] > 0) { s.wsCount = +p[0]; s.wsCur = +p[1]; }
            }
        }
    }
    function setWs(n) {
        if (n < 1 || n > wsCount) return;
        wsCur = n;
        Quickshell.execDetached(["qdbus6", "org.kde.KWin", "/KWin", "org.kde.KWin.setCurrentDesktop", String(n)]);
    }
}
