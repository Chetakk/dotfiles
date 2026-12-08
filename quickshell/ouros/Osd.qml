import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Glass on-screen display above the dock for the volume, brightness and mic keys, power mode, keyboard layout and
// Wi-Fi/Bluetooth/touchpad toggles. Fed by scripts/osd-watch.py, which listens to the calls Plasma's services make to its OSD.
Scope {
    id: root
    property string icon: ""
    property string text: ""
    property real value: -1          // 0..1 shows a bar; -1 shows text only
    property bool shown: false

    function show(icon, text, value) {
        root.icon = icon; root.text = text; root.value = value;
        win.visible = true; shown = true; hide.restart();
    }
    function onOff(what, v) { return what + (v === "True" ? " on" : " off"); }
    function handle(l) {
        const a = l.split("|"), m = a[0], n = +a[1];
        switch (m) {
        case "volumeChanged": {
            const v = n / Math.max(100, +(a[2] || 100));
            return show(n <= 0 ? "󰝟" : n < 34 ? "󰕿" : n < 67 ? "󰖀" : "󰕾", Math.round(n) + "%", Math.min(1, v));
        }
        case "mediaPlayerVolumeChanged": return show("󰝚", (a[2] || "Player") + " " + n + "%", n / 100);
        case "microphoneVolumeChanged": return show(n <= 0 ? "󰍭" : "󰍬", n + "%", n / 100);
        case "brightnessChanged":
        case "screenBrightnessChanged": return show(n < 50 ? "󰃞" : "󰃠", n + "%", n / 100);
        case "keyboardBrightnessChanged": return show("󰌌", n + "%", n / 100);
        case "powerProfileChanged":
            return show(a[1] === "power-saver" ? "󰌪" : a[1] === "performance" ? "󰓅" : "󰾅",
                        { "power-saver": "Power saver", "balanced": "Balanced", "performance": "Performance" }[a[1]] || a[1], -1);
        case "kbdLayoutChanged": return show("󰌌", a[1], -1);
        case "wifiEnabledChanged": return show(a[1] === "True" ? "󰖩" : "󰖪", onOff("Wi-Fi", a[1]), -1);
        case "bluetoothEnabledChanged": return show(a[1] === "True" ? "󰂯" : "󰂲", onOff("Bluetooth", a[1]), -1);
        case "touchpadEnabledChanged": return show("󰟸", onOff("Touchpad", a[1]), -1);
        case "wwanEnabledChanged": return show("󰒢", onOff("Mobile data", a[1]), -1);
        case "powerManagementInhibitedChanged": return show("󰅶", a[1] === "True" ? "Staying awake" : "Sleep allowed", -1);
        case "showText": return show("󰋼", a[2] || "", -1);
        }
    }

    Process {
        running: true
        command: ["python3", "-I", Quickshell.shellDir + "/scripts/osd-watch.py"]
        stdout: SplitParser { onRead: l => root.handle(l.trim()) }
    }
    Timer { id: hide; interval: 1500; onTriggered: { root.shown = false; closer.restart(); } }
    Timer { id: closer; interval: 200; onTriggered: if (!root.shown) win.visible = false }

    PanelWindow {
        id: win
        screen: Quickshell.screens[0]
        visible: false
        anchors.bottom: true
        margins.bottom: 110             // above the dock
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "dock"  // same pill-shaped glass as the bar
        color: "transparent"
        implicitWidth: 280
        implicitHeight: 52

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Theme.panel
            border.color: Theme.line
            border.width: 1
            scale: root.shown ? 1 : 0.85
            opacity: root.shown ? 1 : 0
            Behavior on scale { SpringAnimation { spring: 4.5; damping: 0.3; epsilon: 0.002 } }
            Behavior on opacity { NumberAnimation { duration: 140 } }

            RowLayout {
                anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
                spacing: 12
                Glyph { icon: root.icon; font.pixelSize: 20; color: Theme.accent }
                Rectangle {          // the level bar
                    visible: root.value >= 0
                    Layout.fillWidth: true
                    implicitHeight: 8
                    radius: 4
                    color: Theme.off
                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(1, root.value))
                        height: parent.height
                        radius: 4
                        color: Theme.accent
                        Behavior on width { SpringAnimation { spring: 5; damping: 0.4; epsilon: 0.5 } }
                    }
                }
                Label {
                    text: root.text
                    Layout.fillWidth: root.value < 0
                    Layout.preferredWidth: root.value >= 0 ? 42 : -1
                    horizontalAlignment: root.value >= 0 ? Text.AlignRight : Text.AlignHCenter
                }
            }
        }
    }
}
