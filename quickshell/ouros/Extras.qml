import QtQuick
import Quickshell
import Quickshell.Io

// The panels that open from shortcuts (one instance, main screen). Shortcut -> desktop file -> qs ipc call <target> <fn>.
Scope {
    Notifications { id: notifs }
    Osd {}
    Launcher { id: launcher }
    Clipboard { id: clip }
    IpcHandler {
        target: "clipboard"
        function toggle(): void { clip.toggle(); }
    }
    IpcHandler {
        target: "launcher"
        function toggle(): void { launcher.toggle(); }
    }
    IpcHandler {
        target: "notifications"
        function toggle(): void { notifs.toggleHistory(); }
    }
    Connections {
        target: Sys
        function onNotificationsRequested() { notifs.toggleHistory(); }
    }
}
