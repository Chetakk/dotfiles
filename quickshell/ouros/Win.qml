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
                try { const d = JSON.parse(l); w.cur = d.cur; w.wins = d.wins; } catch (e) {}
            }
        }
        onRunningChanged: if (!running) restart.start()   // keep the dock alive if the bridge dies
    }
    Timer { id: restart; interval: 2000; onTriggered: bridge.running = true }

    // KWin's window search can raise a window by its id (switching desktop if needed)
    function activate(id) {
        Quickshell.execDetached(["qdbus6", "org.kde.KWin", "/WindowsRunner", "org.kde.krunner1.Run", "0_" + id, ""]);
    }
}
