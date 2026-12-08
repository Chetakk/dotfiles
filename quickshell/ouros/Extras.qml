import QtQuick
import Quickshell
import Quickshell.Io

// The panels that open from shortcuts (one instance, main screen). Shortcut -> desktop file -> qs ipc call <target> <fn>.
Scope {
    Notifications { id: notifs }
    Osd {}
    IpcHandler {
        target: "notifications"
        function toggle(): void { notifs.toggleHistory(); }
    }
    Connections {
        target: Sys
        function onNotificationsRequested() { notifs.toggleHistory(); }
    }
}
