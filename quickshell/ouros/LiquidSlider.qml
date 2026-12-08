import QtQuick
import QtQuick.Layouts

// Slider with a fat liquid track: the knob swells while dragged and the fill springs to the value.
RowLayout {
    id: sl
    property string icon
    property real value: 0          // 0..1, set from outside
    signal moved(real v)
    signal iconClicked()
    spacing: 10
    property real shown: drag.pressed ? drag.live : value

    Glyph {
        icon: sl.icon
        font.pixelSize: 18
        Layout.preferredWidth: 22
        horizontalAlignment: Text.AlignHCenter
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sl.iconClicked() }
    }
    Item {
        Layout.fillWidth: true
        implicitHeight: 28
        Rectangle {
            id: track
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: drag.pressed ? 14 : 10
            radius: height / 2
            color: Theme.off
            Behavior on height { SpringAnimation { spring: 6; damping: 0.4 } }
            Rectangle {
                height: parent.height
                radius: height / 2
                color: Theme.accent
                width: Math.max(height, parent.width * sl.shown)
                Behavior on width { enabled: !drag.pressed; SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.3 } }
            }
        }
        Rectangle {
            id: knob
            width: drag.pressed ? 26 : 20
            height: width
            radius: width / 2
            color: "white"
            border.color: Qt.rgba(0, 0, 0, 0.08)
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(parent.width - width, parent.width * sl.shown - width / 2))
            Behavior on width { SpringAnimation { spring: 6; damping: 0.35 } }
            Behavior on x { enabled: !drag.pressed; SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.3 } }
        }
        MouseArea {
            id: drag
            property real live: 0
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            function at(mx) { return Math.max(0, Math.min(1, mx / width)); }
            onPressed: m => live = at(m.x)
            onPositionChanged: m => { if (pressed) live = at(m.x); }
            onReleased: sl.moved(live)
            onWheel: e => sl.moved(Math.max(0, Math.min(1, sl.value + (e.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
    }
}
