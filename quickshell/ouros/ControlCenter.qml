import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris

// Nava-style Control Center: liquid toggles, liquid sliders, media card, quick actions.
SpringPopup {
    id: cc
    align: 1
    panelWidth: 360
    property string page: "main"          // main | wifi | bt
    onShownChanged: { Sys.fast = shown; if (!shown) page = "main"; }

    // Tile: icon and liquid switch on top, full name below (never cut off). With "details", a › opens its page.
    component Tile: Rectangle {
        id: t
        property string icon
        property string title
        property string sub
        property bool on
        property bool details: false
        signal toggled()
        signal opened()
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 84
        radius: 16
        color: on ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.20) : Theme.tile
        Behavior on color { ColorAnimation { duration: 200 } }
        scale: tm.pressed ? 0.97 : 1
        Behavior on scale { SpringAnimation { spring: 6; damping: 0.4 } }
        MouseArea {   // the tile body: open details if it has them, else toggle
            id: tm
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: t.details ? t.opened() : t.toggled()
        }
        ColumnLayout {
            anchors { fill: parent; margins: 10 }
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                Rectangle {
                    implicitWidth: 30; implicitHeight: 30; radius: 15
                    color: t.on ? Theme.accent : Theme.off
                    Behavior on color { ColorAnimation { duration: 200 } }
                    Glyph { anchors.centerIn: parent; icon: t.icon; font.pixelSize: 15; color: t.on ? "white" : Theme.text }
                }
                Item { Layout.fillWidth: true }
                LiquidSwitch { on: t.on; onToggled: t.toggled(); implicitWidth: 42; implicitHeight: 24 }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Label { text: t.title; Layout.fillWidth: true; font.weight: Font.DemiBold }
                    Label { text: t.sub; Layout.fillWidth: true; font.pixelSize: 11; font.weight: Font.Normal; color: Theme.muted }
                }
                Glyph { visible: t.details; icon: "󰅂"; font.pixelSize: 16; color: Theme.muted }
            }
        }
        Accessible.role: Accessible.CheckBox
        Accessible.name: title
        Accessible.checked: on
    }

    component RoundButton: Rectangle {
        id: rb
        property string icon
        property string tip
        signal clicked()
        implicitWidth: 44; implicitHeight: 44; radius: 22
        color: rbm.containsMouse ? Theme.off : Theme.tile
        scale: rbm.pressed ? 0.9 : 1
        Behavior on scale { SpringAnimation { spring: 6; damping: 0.35 } }
        Glyph { anchors.centerIn: parent; icon: rb.icon; font.pixelSize: 18 }
        MouseArea { id: rbm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: rb.clicked() }
        Accessible.name: tip
        Accessible.role: Accessible.Button
    }

    ColumnLayout {
        id: mainPage
        Layout.fillWidth: true
        visible: cc.page === "main"
        spacing: 12
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 8
            rowSpacing: 8
            Tile {
                icon: Sys.wifiOn ? "󰖩" : "󰖪"; title: "Wi-Fi"
                sub: !Sys.wifiOn ? "Off" : (Sys.st.ssid || (Sys.st.wired === "yes" ? "Wired" : "Not connected"))
                on: Sys.wifiOn
                details: true
                onOpened: cc.page = "wifi"
                onToggled: { Sys.st = Object.assign({}, Sys.st, { wifi: on ? "disabled" : "enabled" }); Sys.act(["wifi", on ? "off" : "on"]); }
            }
            Tile {
                icon: "󰂯"; title: "Bluetooth"; sub: on ? "On" : "Off"
                on: Sys.btOn
                details: true
                onOpened: cc.page = "bt"
                onToggled: Sys.setBt(!on)
            }
            Tile {
                icon: "󰂛"; title: "Focus"; sub: on ? "Notifications silenced" : "Off"
                on: Sys.dndOn
                onToggled: { Sys.st = Object.assign({}, Sys.st, { dnd: on ? "" : "2100,1,1,0,0,0" }); Sys.act(["dnd", on ? "off" : "on"]); }
            }
            Tile {
                icon: "󰖔"; title: "Night light"; sub: on ? "Warm screen" : "Off"
                on: Sys.nightOn
                onToggled: { Sys.st = Object.assign({}, Sys.st, { night: on ? "false" : "true" }); Sys.act(["night", on ? "false" : "true"]); }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: sliders.implicitHeight + 20
            radius: 16
            color: Theme.tile
            ColumnLayout {
                id: sliders
                anchors { fill: parent; margins: 10 }
                spacing: 4
                LiquidSlider {
                    Layout.fillWidth: true
                    visible: Sys.brightness >= 0
                    icon: "󰃠"
                    value: Math.max(0, Sys.brightness)
                    onMoved: v => { const max = +Sys.st.brmax; Sys.st = Object.assign({}, Sys.st, { br: String(Math.round(v * max)) }); Sys.act(["br", String(Math.max(1, Math.round(v * max)))]); }
                }
                LiquidSlider {
                    Layout.fillWidth: true
                    icon: Sys.muted ? "󰝟" : "󰕾"
                    value: Sys.muted ? 0 : Sys.volume
                    onMoved: v => Sys.setVolume(v)
                    onIconClicked: Sys.toggleMute()
                }
            }
        }

        // power mode (power-profiles-daemon) and, on a laptop, battery level and time left
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: powerCol.implicitHeight + 20
            radius: 16
            color: Theme.tile
            ColumnLayout {
                id: powerCol
                anchors { fill: parent; margins: 10 }
                spacing: 8
                RowLayout {
                    visible: Sys.hasBattery
                    Layout.fillWidth: true
                    Glyph { icon: Sys.charging ? "󰂄" : Sys.batPct > 60 ? "󰁹" : Sys.batPct > 25 ? "󰁾" : "󰁻"; font.pixelSize: 18 }
                    Label { text: Sys.batPct + "%"; font.weight: Font.DemiBold }
                    Label { text: Sys.batTime || (Sys.charging ? "Charging" : ""); color: Theme.muted; Layout.fillWidth: true; font.weight: Font.Normal }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: [
                            { m: 0, icon: "󰌪", name: "Saver" },
                            { m: 1, icon: "󰾅", name: "Balanced" },
                            { m: 2, icon: "󰓅", name: "Performance" }
                        ].filter(x => x.m !== 2 || Sys.hasPerformance)
                        Rectangle {
                            id: pm
                            required property var modelData
                            readonly property bool cur: Sys.powerMode === modelData.m
                            Layout.fillWidth: true
                            implicitHeight: 36
                            radius: 12
                            color: cur ? Theme.accent : pmm.containsMouse ? Theme.off : "transparent"
                            Behavior on color { ColorAnimation { duration: 180 } }
                            scale: pmm.pressed ? 0.95 : 1
                            Behavior on scale { SpringAnimation { spring: 6; damping: 0.4 } }
                            Row {
                                anchors.centerIn: parent
                                spacing: 6
                                Glyph { icon: pm.modelData.icon; font.pixelSize: 14; color: pm.cur ? "white" : Theme.text; anchors.verticalCenter: parent.verticalCenter }
                                Label { text: pm.modelData.name; font.pixelSize: 12; color: pm.cur ? "white" : Theme.text; anchors.verticalCenter: parent.verticalCenter }
                            }
                            MouseArea { id: pmm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Sys.setPowerMode(pm.modelData.m) }
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: "Power mode " + modelData.name
                            Accessible.checked: cur
                        }
                    }
                }
            }
        }

        MediaCard { Layout.fillWidth: true; visible: Sys.player !== null }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            RoundButton { icon: "󰹑"; tip: "Screenshot"; onClicked: { cc.close(); Sys.act(["shot"]); } }
            Item { Layout.fillWidth: true }
            RoundButton { icon: "󰂚"; tip: "Notifications"; onClicked: { cc.close(); Sys.notificationsRequested(); } }
            RoundButton { icon: "󰒓"; tip: "Our OS Settings"; onClicked: { cc.close(); Sys.settingsRequested(); } }
            RoundButton { icon: "󰌾"; tip: "Lock"; onClicked: { cc.close(); Sys.act(["lock"]); } }
            RoundButton { icon: "󰐥"; tip: "Power"; onClicked: { cc.close(); Sys.act(["power"]); } }
        }
    }
    WifiPage { Layout.fillWidth: true; visible: cc.page === "wifi"; onBack: cc.page = "main" }
    BtPage { Layout.fillWidth: true; visible: cc.page === "bt"; onBack: cc.page = "main" }
}
