import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Bluetooth page of the Control Center: devices, connect / disconnect, find and pair new ones.
ColumnLayout {
    id: page
    signal back()
    spacing: 10
    property var devs: []
    property string status: ""

    function refresh() { lister.running = true; }
    onVisibleChanged: if (visible) { status = ""; refresh(); }

    Process {
        id: lister
        command: [Sys.dir + "/bt.sh", "list"]
        stdout: StdioCollector {
            onStreamFinished: page.devs = text.trim().split("\n").filter(l => l).map(l => {
                const p = l.split("|");
                return { connected: p[0] === "1", paired: p[1] === "1", icon: p[2], mac: p[3], name: p.slice(4).join("|") };
            })
        }
    }
    Process {
        id: doer
        property var args: []
        command: [Sys.dir + "/bt.sh"].concat(args)
        stdout: StdioCollector { onStreamFinished: if (text.trim()) page.status = text.trim() }
        onExited: page.refresh()
    }
    // one command at a time: a click during a scan or connect would be dropped while its message showed
    function run(args, msg) { if (doer.running) return; status = msg; doer.args = args; doer.running = true; }

    function glyph(icon) {
        return icon.indexOf("headset") >= 0 || icon.indexOf("headphone") >= 0 ? "󰋋"
             : icon.indexOf("audio") >= 0 ? "󰓃" : icon.indexOf("phone") >= 0 ? "󰏲"
             : icon.indexOf("keyboard") >= 0 ? "󰌌" : icon.indexOf("mouse") >= 0 ? "󰍽"
             : icon.indexOf("computer") >= 0 ? "󰌢" : "󰂯";
    }

    RowLayout {
        Layout.fillWidth: true
        Glyph { icon: "󰅁"; font.pixelSize: 20; MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: page.back() } }
        Label { text: "Bluetooth"; font.pixelSize: 16; font.weight: Font.DemiBold; Layout.fillWidth: true }
        LiquidSwitch {
            on: Sys.btOn
            onToggled: Sys.setBt(!on)
        }
    }

    Label { visible: !Sys.btOn; text: "Bluetooth is off"; color: Theme.muted }

    Repeater {
        model: Sys.btOn ? page.devs : []
        Rectangle {
            id: row
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: 52
            radius: 14
            color: modelData.connected ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18) : Theme.tile
            RowLayout {
                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                spacing: 10
                Glyph { icon: page.glyph(row.modelData.icon); font.pixelSize: 18 }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Label { text: row.modelData.name; Layout.fillWidth: true; font.weight: row.modelData.connected ? Font.DemiBold : Font.Medium }
                    Label { text: row.modelData.connected ? "Connected" : row.modelData.paired ? "Not connected" : "New device · click to pair"; font.pixelSize: 11; color: Theme.muted; font.weight: Font.Normal }
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const d = row.modelData;
                    if (d.connected) page.run(["disconnect", d.mac], "Disconnecting " + d.name + "…");
                    else if (d.paired) page.run(["connect", d.mac], "Connecting " + d.name + "…");
                    else page.run(["pair", d.mac], "Pairing " + d.name + "…");
                }
            }
        }
    }

    Rectangle {
        visible: Sys.btOn
        Layout.fillWidth: true
        implicitHeight: 38
        radius: 12
        color: Theme.tile
        Label { anchors.centerIn: parent; text: doer.running && doer.args[0] === "scan" ? "Looking for devices…" : "Find new devices" }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: page.run(["scan"], "Looking for devices for 8 seconds. Put your device in pairing mode.") }
    }

    Label { visible: page.status !== ""; text: page.status; color: Theme.muted; font.pixelSize: 12; Layout.fillWidth: true; wrapMode: Text.Wrap }
}
