pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

// System state from scripts/status.sh and ws-watch.sh; actions through scripts/act.sh.
Singleton {
    id: s
    readonly property string dir: Quickshell.shellDir + "/scripts"
    property var st: ({})
    property bool fast: false          // poll faster while the Control Center is open

    readonly property bool wifiOn: st.wifi === "enabled"
    readonly property bool btOn: st.bt === "yes"
    readonly property bool hasBattery: (st.bat || "") !== ""
    readonly property real brightness: +st.brmax > 0 ? +st.br / +st.brmax : -1
    readonly property bool dndOn: {
        const p = (st.dnd || "").split(",").map(Number);
        return p.length >= 3 && new Date(p[0], p[1] - 1, p[2]) > new Date();
    }
    readonly property bool nightOn: st.night === "true"

    function poke() { refresh.restart(); }      // re-read status soon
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
    Timer { interval: s.fast ? 2000 : 10000; running: true; repeat: true; triggeredOnStart: true; onTriggered: poll.running = true }
    Timer { id: refresh; interval: 700; onTriggered: poll.running = true }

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

    // apps, wallpaper and Plasma colours follow the bar's day/night
    readonly property bool dark: Theme.dark
    onDarkChanged: applyTheme()
    function applyTheme() { Quickshell.execDetached([dir + "/theme.sh", dark ? "dark" : "light", Settings.accent]); }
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
