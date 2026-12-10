import QtQuick
import Quickshell
import Quickshell.Wayland

// One floating glass capsule = its own small layer-shell window, so the glass blur sits only behind the pill.
PanelWindow {
    id: w
    default property alias content: row.data
    property int side: 0            // -1 left edge, 0 centre, 1 right edge
    property int offset: 0          // extra distance from that edge (for pills stacked on the right)
    property bool reserve: false    // exactly one pill reserves the space so windows start below the bar
    property bool shown: true       // use instead of visible: fullscreen hides every pill
    // screen name read once into its own property: reading `screen` inside `visible` loops
    readonly property string outName: screen ? screen.name : ""
    visible: shown && !Win.fullOn(outName)
    property alias spacing: row.spacing
    property alias pressed: ma.pressed
    signal clicked(var mouse)
    signal wheel(int delta)

    anchors { top: true; left: side < 0; right: side > 0 }
    margins { top: 6; left: side < 0 ? 10 + offset : 0; right: side > 0 ? 10 + offset : 0 }
    // Don't set exclusiveZone here: setting it at all (even 0) flips the pill to Normal and it gets pushed below the bar.
    exclusionMode: reserve ? ExclusionMode.Auto : ExclusionMode.Ignore
    implicitWidth: row.implicitWidth + 28
    implicitHeight: Theme.pillH
    color: "transparent"
    WlrLayershell.namespace: "dock"   // KWin treats the "dock" namespace as a dock: pill-shaped glass (DockCornerRadius)
    WlrLayershell.layer: WlrLayer.Top

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.glass
        border.color: Theme.line
        border.width: 1
        scale: ma.pressed ? 0.96 : 1
        Behavior on scale { SpringAnimation { spring: 6; damping: 0.35 } }

        MouseArea {
            id: ma
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            onClicked: m => w.clicked(m)
            onWheel: e => w.wheel(e.angleDelta.y)
        }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 10
        }
    }
}
