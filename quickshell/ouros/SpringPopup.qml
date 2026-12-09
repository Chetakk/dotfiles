import QtQuick
import QtQuick.Layouts
import Quickshell

// Glass panel that springs out of the pill it belongs to, and shrinks back into it on close.
PopupWindow {
    id: p
    required property var pill          // the Pill window it grows from
    property int align: 0                // -1 left, 0 centre, 1 right edge of the pill
    property int panelWidth: 340
    default property alias content: body.data
    property bool shown: false
    property bool armed: false           // takes clicks only once the click that opened it is over

    // KWin + Qt don't redraw a grabbing popup that resizes while open (it showed the old frame squashed),
    // so the size is fixed at open; content that grows or shrinks meanwhile scrolls inside.
    readonly property real wantH: body.implicitHeight + 28
    property real openH: wantH
    onWantHChanged: if (!visible) openH = wantH

    anchor.window: pill
    anchor.rect.x: align < 0 ? 0 : align > 0 ? pill.width : pill.width / 2
    anchor.rect.y: pill.height + 8
    anchor.gravity: align < 0 ? (Edges.Bottom | Edges.Right) : align > 0 ? (Edges.Bottom | Edges.Left) : Edges.Bottom
    implicitWidth: panelWidth
    implicitHeight: openH
    color: "transparent"
    grabFocus: true
    visible: false

    // fromKey: opened by a shortcut. Wayland only allows a grabbing popup right after a click on the bar,
    // so a shortcut opens it without the grab (close it with the same shortcut or Escape).
    function open(fromKey) { openH = wantH; armed = false; arm.restart(); grabFocus = !fromKey; visible = true; shown = true; }
    function close() { shown = false; closer.restart(); }
    function toggle(fromKey) { if (visible && shown) close(); else open(fromKey === true); }
    onVisibleChanged: if (!visible) { shown = false; openH = wantH; }   // closed by a click outside

    Timer { id: closer; interval: 170; onTriggered: if (!p.shown) p.visible = false }
    // the opening click also reaches the new grabbing popup, where it pressed whatever sat under the pointer
    // (the Control Center's Wi-Fi tile); clicks only count after this
    Timer { id: arm; interval: 300; onTriggered: p.armed = true }

    Rectangle {
        id: bubble
        anchors.fill: parent
        radius: 12                       // matches the glass effect's menu corner radius
        color: Theme.panel
        border.color: Theme.line
        border.width: 1
        transformOrigin: p.align < 0 ? Item.TopLeft : p.align > 0 ? Item.TopRight : Item.Top
        scale: p.shown ? 1 : 0.86
        opacity: p.shown ? 1 : 0
        Behavior on scale { SpringAnimation { spring: 4.2; damping: 0.3; epsilon: 0.002 } }
        Behavior on opacity { NumberAnimation { duration: 140 } }

        Flickable {
            id: flick
            anchors.fill: parent
            enabled: p.armed
            clip: true
            contentWidth: width
            contentHeight: p.wantH
            interactive: contentHeight > height + 1
            boundsBehavior: Flickable.StopAtBounds
            ColumnLayout {
                id: body
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                spacing: 12
            }
        }
        focus: true
        Keys.onEscapePressed: p.close()
    }
}
