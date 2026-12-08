import QtQuick

// Switch whose knob stretches while pressed and springs across with a little overshoot.
Item {
    id: sw
    property bool on: false
    signal toggled()
    implicitWidth: 46
    implicitHeight: 26

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: sw.on ? Theme.accent : Theme.off
        Behavior on color { ColorAnimation { duration: 200 } }
    }
    Rectangle {
        id: knob
        y: 3
        height: sw.height - 6
        radius: height / 2
        color: "white"
        width: ma.pressed ? height + 10 : height
        x: sw.on ? sw.width - width - 3 : 3
        Behavior on x { SpringAnimation { spring: 4.5; damping: 0.28; epsilon: 0.25 } }
        Behavior on width { SpringAnimation { spring: 6; damping: 0.4; epsilon: 0.25 } }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: sw.toggled()
    }
    Accessible.role: Accessible.CheckBox
    Accessible.checked: on
}
