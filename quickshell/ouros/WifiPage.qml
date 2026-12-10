import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Wi-Fi page of the Control Center: networks, join (with password), disconnect, forget.
ColumnLayout {
    id: page
    signal back()
    spacing: 10
    property var nets: []
    property string openSsid: ""      // row showing the password field
    property string status: ""
    property string forgetSsid: ""   // Forget armed for this network (a second click within 3 s forgets it)
    Timer { id: disarm; interval: 3000; onTriggered: page.forgetSsid = "" }
    property bool busy: false

    function refresh() { lister.running = true; }
    onVisibleChanged: if (visible) { status = ""; openSsid = ""; refresh(); }

    Process {
        id: lister
        command: [Sys.dir + "/wifi.sh", "list"]
        stdout: StdioCollector {
            onStreamFinished: page.nets = text.trim().split("\n").filter(l => l).map(l => {
                const p = l.split("|");
                return { inuse: p[0] === "1", signal: +p[1], secured: p[2] === "1", known: p[3] === "1", ssid: p.slice(4).join("|") };
            })
        }
    }
    Process {
        id: joiner
        property string ssid
        property string pw
        stdinEnabled: true
        command: [Sys.dir + "/wifi.sh", "connect", ssid]
        onStarted: { write(pw + "\n"); pw = ""; }
        stdout: StdioCollector { onStreamFinished: page.status = text.trim().split("\n").pop() }
        onExited: code => { page.busy = false; if (code === 0) page.openSsid = ""; page.refresh(); Sys.poke(); }
    }
    function join(ssid, pw) { if (busy) return; busy = true; status = "Connecting to " + ssid + "…"; joiner.ssid = ssid; joiner.pw = pw || ""; joiner.running = true; }
    function run(args) { Quickshell.execDetached([Sys.dir + "/wifi.sh"].concat(args)); later.restart(); }
    Timer { id: later; interval: 1200; onTriggered: { page.refresh(); Sys.poke(); } }

    RowLayout {
        Layout.fillWidth: true
        Glyph { icon: "󰅁"; font.pixelSize: 20; MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: page.back() } }
        Label { text: "Wi-Fi"; font.pixelSize: 16; font.weight: Font.DemiBold; Layout.fillWidth: true }
        Glyph { icon: "󰑐"; opacity: lister.running ? 0.4 : 1; MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: page.refresh() } }
        LiquidSwitch {
            on: Sys.wifiOn
            onToggled: { Sys.st = Object.assign({}, Sys.st, { wifi: on ? "disabled" : "enabled" }); Sys.act(["wifi", on ? "off" : "on"]); later.restart(); }
        }
    }

    Label { visible: !Sys.wifiOn; text: "Wi-Fi is off"; color: Theme.muted }
    Label { visible: Sys.wifiOn && page.nets.length === 0; text: lister.running ? "Looking for networks…" : "No networks found"; color: Theme.muted }

    Repeater {
        model: Sys.wifiOn ? page.nets : []
        Rectangle {
            id: row
            required property var modelData
            readonly property bool expanded: page.openSsid === modelData.ssid
            Layout.fillWidth: true
            implicitHeight: col.implicitHeight + 16
            radius: 14
            color: modelData.inuse ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18) : Theme.tile
            Behavior on implicitHeight { SpringAnimation { spring: 5; damping: 0.4 } }
            clip: true
            ColumnLayout {
                id: col
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8; leftMargin: 12; rightMargin: 12 }
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Glyph { icon: row.modelData.signal > 75 ? "󰤨" : row.modelData.signal > 50 ? "󰤥" : row.modelData.signal > 25 ? "󰤢" : "󰤟"; font.pixelSize: 18 }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Label { text: row.modelData.ssid; Layout.fillWidth: true; font.weight: row.modelData.inuse ? Font.DemiBold : Font.Medium }
                        Label { text: row.modelData.inuse ? "Connected" : row.modelData.known ? "Saved" : row.modelData.secured ? "Secured" : "Open"; font.pixelSize: 11; color: Theme.muted; font.weight: Font.Normal }
                    }
                    Glyph { icon: "󰌾"; visible: row.modelData.secured; font.pixelSize: 13; color: Theme.muted }
                    Label {   // small text actions for the current / saved network
                        visible: row.modelData.inuse || row.modelData.known
                        text: row.modelData.inuse ? "Disconnect" : page.forgetSsid === row.modelData.ssid ? "Click again to forget" : "Forget"
                        color: page.forgetSsid === row.modelData.ssid ? "#e5484d" : Theme.accent; font.pixelSize: 12
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (row.modelData.inuse) page.run(["disconnect"]);
                                else if (page.forgetSsid === row.modelData.ssid) { page.forgetSsid = ""; page.run(["forget", row.modelData.ssid]); }
                                else { page.forgetSsid = row.modelData.ssid; disarm.restart(); }
                            }
                        }
                    }
                }
                RowLayout {   // password field for a new secured network
                    visible: row.expanded
                    Layout.fillWidth: true
                    spacing: 8
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: 10
                        color: Theme.off
                        TextInput {
                            id: pw
                            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: TextInput.Password
                            color: Theme.text
                            font.family: Theme.font
                            font.pixelSize: 13
                            focus: row.expanded
                            onAccepted: page.join(row.modelData.ssid, text)
                            Text { anchors.verticalCenter: parent.verticalCenter; visible: !pw.text; text: "Password"; color: Theme.muted; font: pw.font }
                        }
                    }
                    Rectangle {
                        implicitWidth: 76; implicitHeight: 34; radius: 10
                        color: Theme.accent
                        Label { anchors.centerIn: parent; text: "Join"; color: "white" }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: page.join(row.modelData.ssid, pw.text) }
                    }
                }
            }
            MouseArea {
                anchors.fill: parent
                z: -1
                cursorShape: row.modelData.inuse ? Qt.ArrowCursor : Qt.PointingHandCursor
                onClicked: {
                    if (row.modelData.inuse || page.busy) return;
                    if (row.modelData.known || !row.modelData.secured) page.join(row.modelData.ssid, "");
                    else page.openSsid = row.expanded ? "" : row.modelData.ssid;
                }
            }
        }
    }

    Label { visible: page.status !== ""; text: page.status; color: Theme.muted; font.pixelSize: 12; Layout.fillWidth: true; wrapMode: Text.Wrap }
}
