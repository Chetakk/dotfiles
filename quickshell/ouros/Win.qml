pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Open windows, from KWin through scripts/windows.py (KWin offers Quickshell no window list of its own).
Singleton {
    id: w
    property var wins: []
    property int cur: 1

    Process {
        id: bridge
        running: true
        command: ["python3", "-I", Quickshell.shellDir + "/scripts/windows.py"]
        stdout: SplitParser {
            onRead: l => {
                try { const d = JSON.parse(l); if (Array.isArray(d.wins) && d.wins.every(x => Array.isArray(x.desk) && Array.isArray(x.g))) { w.cur = +d.cur || 1; w.wins = d.wins; } } catch (e) {}   // any bus client can send here: take only well-formed lists
            }
        }
        onRunningChanged: if (!running) restart.start()   // keep the dock alive if the bridge dies
    }
    Timer { id: restart; interval: 2000; onTriggered: bridge.running = true }

    // windows showing on an output's current desktop, and whether the focused one there is fullscreen
    function shown(out) { return wins.filter(x => !x.min && (x.all || x.desk.indexOf(cur) >= 0) && (!x.out || x.out === out)); }
    function fullOn(out) { return shown(out).some(x => x.active && x.full); }
    // the screen of the focused window, where the Command Bar and clipboard open; the first screen if none
    function activeScreen() { const o = wins.find(x => x.active)?.out; return Quickshell.screens.find(s => s.name === o) ?? Quickshell.screens[0]; }

    // KWin's window search runs an action on a window by id: 0 raise (switching desktop if needed), 1 close
    // (the app still asks about unsaved work), 2 minimize, 3 maximize, 4 fullscreen, 6 keep above; 2-6 toggle
    function run(action, id) {
        Quickshell.execDetached(["qdbus6", "org.kde.KWin", "/WindowsRunner", "org.kde.krunner1.Run", action + "_" + id, ""]);
    }
    function activate(id) { run(0, id); }
    function close(id) { run(1, id); }
    function minimize(id) { run(2, id); }
    function toDesktop(ids, n) {
        Quickshell.execDetached(["python3", "-I", Quickshell.shellDir + "/scripts/windows.py", "move", String(n)].concat(ids));
    }

    // badges apps send (unread count, progress, attention), by desktop id
    property var badges: ({})
    Process {
        id: badger
        running: true
        command: ["python3", "-I", Quickshell.shellDir + "/scripts/badges.py"]
        stdout: SplitParser { onRead: l => { try { w.badges = JSON.parse(l); } catch (e) {} } }
        onRunningChanged: if (!running) badgeRestart.start()
    }
    Timer { id: badgeRestart; interval: 2000; onTriggered: badger.running = true }
}
