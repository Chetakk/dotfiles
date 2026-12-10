import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// "Our OS Settings": every choice from the picker, changeable live. Saved in settings.json.
// The window is created fresh on each open: a FloatingWindow closed by the compositor (Super+Q) can't be shown again.
Scope {
    id: root
    property bool visible: false
    LazyLoader {
    active: root.visible
    FloatingWindow {
    id: win
    title: "Our OS Settings"
    visible: true
    implicitWidth: 520
    implicitHeight: 760
    color: Theme.dark ? "#161824" : "#f3f4fa"

    // icon packs to choose from (cached by scripts/icon-previews.py) and the one in use
    property var packs: []
    property string currentIcons: ""
    onVisibleChanged: if (!visible) root.visible = false
    Component.onCompleted: { packReader.running = true; curReader.running = true; wallReader.running = true; }
    // wallpapers in ~/Pictures/Wallpapers: <name>-dark/-light pairs become one day/night choice
    property var walls: []
    Process {
        id: wallReader
        command: ["sh", "-c", "ls -1 \"$HOME/Pictures/Wallpapers\" | grep -iE '\\.(png|jpe?g|webp)$'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const dir = Quickshell.env("HOME") + "/Pictures/Wallpapers/", out = [], seen = {};
                for (const f of text.trim().split("\n").filter(l => l)) {
                    const m = f.match(/^(.*)-(dark|light)\.[a-z]+$/i);
                    const id = m ? m[1] : f;
                    if (seen[id]) { if (m && m[2] === (Theme.dark ? "dark" : "light")) seen[id].thumb = dir + f; continue; }
                    seen[id] = { id: id, name: (m ? m[1] + " · day/night" : f.replace(/\.[a-z]+$/i, "")).replace(/[-_]/g, " "), thumb: dir + f };
                    out.push(seen[id]);
                }
                win.walls = out;
            }
        }
    }
    Process {
        id: packReader
        command: ["sh", "-c", "cat \"$HOME/.cache/ouros-icon-previews.jsonl\" 2>/dev/null || python3 -I " + Quickshell.shellDir + "/scripts/icon-previews.py | tee \"$HOME/.cache/ouros-icon-previews.jsonl\""]
        stdout: StdioCollector { onStreamFinished: win.packs = text.trim().split("\n").filter(l => l).map(l => JSON.parse(l)) }
    }
    Process {
        id: curReader
        command: ["kreadconfig6", "--group", "Icons", "--key", "Theme"]
        stdout: StdioCollector { onStreamFinished: win.currentIcons = text.trim() }
    }

    component Section: Label { font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.muted; Layout.topMargin: 6 }
    component Row2: RowLayout { Layout.fillWidth: true; spacing: 12 }
    component Name: Label { Layout.preferredWidth: 150; font.pixelSize: 14 }

    component Seg: Rectangle {
        id: seg
        property var options: []        // [[value, label], ...]
        property string value
        signal picked(string v)
        Layout.fillWidth: true
        implicitHeight: 38
        radius: 12
        color: Theme.tile
        RowLayout {
            anchors { fill: parent; margins: 4 }
            spacing: 4
            Repeater {
                model: seg.options
                Rectangle {
                    required property var modelData
                    readonly property bool on: seg.value === modelData[0]
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 9
                    color: on ? Theme.accent : "transparent"
                    Behavior on color { ColorAnimation { duration: 160 } }
                    Label { anchors.centerIn: parent; text: parent.modelData[1]; color: parent.on ? "white" : Theme.text; font.pixelSize: 13 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: seg.picked(parent.modelData[0]) }
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: modelData[1]
                    Accessible.checked: on
                }
            }
        }
    }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight + 48
        clip: true
        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 24 }
            spacing: 12

            Label { text: "Our OS Settings"; font.pixelSize: 22; font.weight: Font.DemiBold }
            Label { text: "Changes apply right away and are saved."; color: Theme.muted; font.weight: Font.Normal }

            Section { text: "APPEARANCE" }
            Row2 {
                Name { text: "Light / dark" }
                Seg { options: [["auto", "Auto"], ["light", "Light"], ["dark", "Dark"]]; value: Settings.theme; onPicked: v => Settings.theme = v }
            }
            Row2 {
                Name { text: "Accent colour" }
                Repeater {
                    model: [["#4fb3a9", "Teal"], ["#6b7cf5", "Periwinkle"], ["#b48ce6", "Lilac"], ["#5aa9e6", "Sky"], ["#e58fb0", "Rose"], ["#e8a25a", "Amber"]]
                    Rectangle {
                        required property var modelData
                        readonly property bool on: Settings.accent.toLowerCase() === modelData[0]
                        implicitWidth: 30; implicitHeight: 30; radius: 15
                        color: modelData[0]
                        border.width: on ? 3 : 0
                        border.color: Theme.text
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Settings.accent = parent.modelData[0] }
                        Accessible.role: Accessible.RadioButton
                        Accessible.name: modelData[1]
                        Accessible.checked: on
                    }
                }
                Item { Layout.fillWidth: true }
            }
            Row2 {
                Name { text: "Glass" }
                Label { text: "Clear"; color: Theme.muted; font.pixelSize: 12 }
                LiquidSlider {
                    Layout.fillWidth: true
                    icon: "󰂵"
                    value: Settings.glass / 100
                    onMoved: v => Settings.glass = Math.round(v * 100)
                }
                Label { text: "Frosted"; color: Theme.muted; font.pixelSize: 12 }
            }

            Row2 {
                Name { text: "Wallpaper" }
                Label { text: "Add images to ~/Pictures/Wallpapers"; color: Theme.muted; font.pixelSize: 12; Layout.fillWidth: true }
            }
            Flow {
                Layout.fillWidth: true
                spacing: 10
                Repeater {
                    model: win.walls
                    Column {
                        id: wall
                        required property var modelData
                        readonly property bool on: Settings.wallpaper === modelData.id
                        spacing: 4
                        Rectangle {
                            width: 142; height: 82; radius: 12
                            color: Theme.tile
                            border.width: wall.on ? 3 : 0
                            border.color: Theme.accent
                            Image {
                                anchors { fill: parent; margins: wall.on ? 3 : 0 }
                                source: "file://" + wall.modelData.thumb
                                sourceSize: Qt.size(284, 164)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                layer.enabled: true
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Settings.wallpaper = wall.modelData.id }
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: "Wallpaper " + wall.modelData.name
                            Accessible.checked: wall.on
                        }
                        Label { text: wall.modelData.name; width: 142; font.pixelSize: 11; color: wall.on ? Theme.text : Theme.muted; horizontalAlignment: Text.AlignHCenter }
                    }
                }
            }

            Row2 {
                Name { text: "Icons"; Layout.alignment: Qt.AlignTop }
                Label { text: "Pick a pack: the same apps are shown in each."; color: Theme.muted; font.pixelSize: 12; Layout.fillWidth: true }
            }
            Repeater {
                model: win.packs
                Rectangle {
                    id: pack
                    required property var modelData
                    readonly property bool on: win.currentIcons === modelData.id
                    Layout.fillWidth: true
                    implicitHeight: 64
                    radius: 14
                    color: on ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.20) : Theme.tile
                    border.width: on ? 2 : 0
                    border.color: Theme.accent
                    RowLayout {
                        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                        spacing: 10
                        Label { text: pack.modelData.name; Layout.preferredWidth: 110; font.weight: pack.on ? Font.DemiBold : Font.Medium }
                        Repeater {
                            model: pack.modelData.icons
                            Image {
                                required property string modelData
                                source: "file://" + modelData
                                sourceSize: Qt.size(36, 36)
                                Layout.preferredWidth: 36
                                Layout.preferredHeight: 36
                                asynchronous: true
                            }
                        }
                        Item { Layout.fillWidth: true }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Settings.iconTheme = pack.modelData.id; win.currentIcons = pack.modelData.id; } }
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: modelData.name
                    Accessible.checked: on
                }
            }

            Section { text: "DOCK" }
            Row2 {
                Name { text: "Dock" }
                Seg { options: [["always", "Always visible"], ["dodge", "Hide for windows"], ["hidden", "Hidden"]]; value: Settings.dock; onPicked: v => Settings.dock = v }
            }

            Section { text: "WINDOWS" }
            Row2 {
                Name { text: "Window buttons" }
                Seg { options: [["right", "Right"], ["left", "Left"], ["hidden", "Hidden"]]; value: Settings.buttons; onPicked: v => Settings.buttons = v }
            }
            Row2 {
                Name { text: "Auto tiling" }
                Item { Layout.fillWidth: true }
                LiquidSwitch { on: Settings.tiling; onToggled: Settings.tiling = !Settings.tiling }
            }

            Row2 {
                Name { text: "Focus border" }
                Label { text: "White outline on the active window"; color: Theme.muted; font.pixelSize: 12; Layout.fillWidth: true }
                LiquidSwitch { on: Settings.focusRing; onToggled: Settings.focusRing = !Settings.focusRing }
            }

            Row2 {
                Name { text: "Starfield" }
                Label { text: "Drifting stars behind the terminal text"; color: Theme.muted; font.pixelSize: 12; Layout.fillWidth: true }
                LiquidSwitch { on: Settings.starfield; onToggled: Settings.starfield = !Settings.starfield }
            }

            Section { text: "SHORTCUTS" }
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 16
                rowSpacing: 4
                Repeater {
                    model: [
                        "Super", "Overview", "Super+Space", "Command Bar", "Super+A", "Control Center",
                        "Super+T / B / E / C", "Terminal / browser / files / VS Code",
                        "Super+Q / F / ,", "Close / maximize / minimize",
                        "Super+1–5", "Go to workspace", "Super+Shift+1–5", "Move window to workspace",
                        "Ctrl+Super+↑↓ or K/J", "Next / previous workspace",
                        "Super+Shift+S", "Area screenshot", "Super+L", "Lock",
                        "Super+V", "Clipboard", "Super+.", "Emoji", "Alt+Tab", "Switch windows"
                    ]
                    Label {
                        required property var modelData
                        required property int index
                        text: modelData
                        color: index % 2 === 0 ? Theme.text : Theme.muted
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Font.Normal
                    }
                }
            }

            Rectangle {
                Layout.topMargin: 10
                implicitWidth: more.implicitWidth + 28
                implicitHeight: 38
                radius: 12
                color: Theme.tile
                Label { id: more; anchors.centerIn: parent; text: "More in Plasma System Settings" }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Sys.act(["settings"]) }
            }
        }
    }
}
    }
}
