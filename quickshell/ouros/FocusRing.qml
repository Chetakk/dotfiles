import QtQuick
import Quickshell
import Quickshell.Wayland

// Pop Shell-style "active hint": an outline around the focused window that springs to the next one.
// A click-through layer over the screen; window positions come from the Win bridge.
PanelWindow {
    id: ring
    required property var shownOn
    screen: shownOn
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}                       // never takes clicks
    WlrLayershell.namespace: "ouros-focus"
    WlrLayershell.layer: WlrLayer.Top
    visible: Settings.focusRing

    readonly property var win: Win.wins.find(x => x.active && !x.min && !x.full &&
        (x.all || x.desk.indexOf(Win.cur) >= 0) && (!x.out || x.out === shownOn.name)) ?? null
    readonly property int pad: 3
    // nothing to tell apart when the focused window is alone or covers the rest (maximized)
    readonly property bool alone: win !== null && Win.shown(shownOn.name).every(x => x.id === win.id ||
        (x.g[0] >= win.g[0] && x.g[1] >= win.g[1] && x.g[0] + x.g[2] <= win.g[0] + win.g[2] && x.g[1] + x.g[3] <= win.g[1] + win.g[3]))

    Rectangle {
        id: box
        visible: ring.win !== null && !ring.alone
        x: ring.win ? ring.win.g[0] - ring.shownOn.x - ring.pad : 0
        y: ring.win ? ring.win.g[1] - ring.shownOn.y - ring.pad : 0
        width: ring.win ? ring.win.g[2] + 2 * ring.pad : 0
        height: ring.win ? ring.win.g[3] + 2 * ring.pad : 0
        radius: 14
        color: "transparent"
        border.width: 3
        border.color: Qt.rgba(216 / 255, 222 / 255, 233 / 255, 0.95)   // the SSH desktop's Pop Shell hint colour
        Behavior on x { SpringAnimation { spring: 5; damping: 0.42; epsilon: 0.3 } }
        Behavior on y { SpringAnimation { spring: 5; damping: 0.42; epsilon: 0.3 } }
        Behavior on width { SpringAnimation { spring: 5; damping: 0.42; epsilon: 0.3 } }
        Behavior on height { SpringAnimation { spring: 5; damping: 0.42; epsilon: 0.3 } }
    }
}
